// Openote: what the app links on Linux. It holds no WebKitGTK. The first time
// Dart asks for a browser window it loads libdww_impl.so (the real plugin) from
// beside this library. When WebKitGTK is not installed the load fails, and the
// answer is the error `webkit_missing`: Openote then says what to install, and
// everything else keeps working.
#include "include/desktop_webview_window/desktop_webview_window_plugin.h"

#include <dlfcn.h>
#include <flutter_linux/flutter_linux.h>

#include <cstring>
#include <string>

namespace {

typedef void (*RegisterImpl)(FlPluginRegistrar *, FlMethodCall *);

struct Stub {
  FlPluginRegistrar *registrar;  // owned reference
  void *impl = nullptr;
  bool tried = false;
};

void *LoadImpl(Stub *stub) {
  if (stub->tried) return stub->impl;
  stub->tried = true;
  Dl_info info;
  if (dladdr(reinterpret_cast<void *>(&LoadImpl), &info) == 0 ||
      info.dli_fname == nullptr) {
    return nullptr;
  }
  std::string path(info.dli_fname);
  auto slash = path.rfind('/');
  path = (slash == std::string::npos ? std::string(".")
                                     : path.substr(0, slash)) +
         "/libdww_impl.so";
  stub->impl = dlopen(path.c_str(), RTLD_NOW | RTLD_LOCAL);
  return stub->impl;
}

void OnCall(FlMethodChannel *, FlMethodCall *call, gpointer user_data) {
  auto *stub = static_cast<Stub *>(user_data);
  const char *method = fl_method_call_get_name(call);
  void *impl = LoadImpl(stub);
  if (strcmp(method, "isWebviewAvailable") == 0) {
    g_autoptr(FlValue) value = fl_value_new_bool(impl != nullptr);
    fl_method_call_respond_success(call, value, nullptr);
    return;
  }
  if (impl == nullptr) {
    fl_method_call_respond_error(call, "webkit_missing",
                                 "WebKitGTK is not installed", nullptr,
                                 nullptr);
    return;
  }
  auto reg = reinterpret_cast<RegisterImpl>(dlsym(impl, "dww_impl_register"));
  if (reg == nullptr) {
    fl_method_call_respond_error(call, "webkit_missing",
                                 "the browser part is incomplete", nullptr,
                                 nullptr);
    return;
  }
  // The real plugin takes this channel over and answers this call and all after.
  reg(stub->registrar, call);
}

}  // namespace

void desktop_webview_window_plugin_register_with_registrar(
    FlPluginRegistrar *registrar) {
  auto *stub = new Stub();
  stub->registrar = FL_PLUGIN_REGISTRAR(g_object_ref(registrar));
  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  g_autoptr(FlMethodChannel) channel =
      fl_method_channel_new(fl_plugin_registrar_get_messenger(registrar),
                            "desktop_webview_window", FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(channel, OnCall, stub, nullptr);
}
