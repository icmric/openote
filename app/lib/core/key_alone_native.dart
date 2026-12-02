/// The Win32 half of `key_alone.dart`, behind a conditional import
/// (`dart:ffi` does not exist on the web).
library;

import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:flutter/services.dart';

const int _vkShift = 0x10;
const int _vkCapital = 0x14;

/// `MAPVK_VSC_TO_VK_EX`: a scan code to the virtual key, telling left from
/// right where they differ.
const int _mapVscToVkEx = 3;

/// `ToUnicodeEx` flag 4: do not change the keyboard state, so asking cannot
/// eat a dead key the person is in the middle of (Windows 10 1607 and later).
const int _keepState = 4;

/// Physical key to Windows scan code, the reverse of Flutter's own table.
final Map<PhysicalKeyboardKey, int> _scanCodes = {
  for (final e in kWindowsToPhysicalKey.entries) e.value: e.key,
};

String? platformCharacterOfKeyAlone(KeyEvent e) {
  if (!Platform.isWindows) return null;
  final scan = _scanCodes[e.physicalKey];
  if (scan == null) return null;
  try {
    final layout = _layoutOfForeground();
    final vk = _mapVirtualKeyExW(scan, _mapVscToVkEx, layout);
    if (vk == 0) return null;
    final state = calloc<Uint8>(256);
    final out = calloc<Uint16>(8);
    try {
      final hw = HardwareKeyboard.instance;
      if (hw.isShiftPressed) state[_vkShift] = 0x80;
      if (hw.lockModesEnabled.contains(KeyboardLockMode.capsLock)) {
        state[_vkCapital] = 0x01;
      }
      final n = _toUnicodeEx(vk, scan, state, out, 8, _keepState, layout);
      // Negative: the key is itself a dead key. Zero: it types nothing.
      if (n <= 0) return null;
      final text = String.fromCharCodes(out.asTypedList(n));
      final printable = text.runes.every((r) => r > 0x20 && r != 0x7f);
      return printable ? text : null;
    } finally {
      calloc
        ..free(state)
        ..free(out);
    }
  } catch (_) {
    // A missing export or anything else unexpected: say we do not know,
    // and the caller types nothing rather than a guess.
    return null;
  }
}

/// The keyboard layout of the window the person is typing in. Layouts are
/// per thread on Windows, and the thread running Dart may not be the one
/// that owns the window.
int _layoutOfForeground() {
  final hwnd = _getForegroundWindow();
  final thread = hwnd == 0 ? 0 : _getWindowThreadProcessId(hwnd, nullptr);
  return _getKeyboardLayout(thread);
}

final _user32 = DynamicLibrary.open('user32.dll');

final _getForegroundWindow = _user32
    .lookupFunction<IntPtr Function(), int Function()>('GetForegroundWindow');

final _getWindowThreadProcessId = _user32.lookupFunction<
    Uint32 Function(IntPtr hwnd, Pointer<Uint32> pid),
    int Function(int hwnd, Pointer<Uint32> pid)>('GetWindowThreadProcessId');

final _getKeyboardLayout = _user32.lookupFunction<IntPtr Function(Uint32),
    int Function(int)>('GetKeyboardLayout');

final _mapVirtualKeyExW = _user32.lookupFunction<
    Uint32 Function(Uint32 code, Uint32 mapType, IntPtr layout),
    int Function(int code, int mapType, int layout)>('MapVirtualKeyExW');

final _toUnicodeEx = _user32.lookupFunction<
    Int32 Function(Uint32 vk, Uint32 scan, Pointer<Uint8> state,
        Pointer<Uint16> out, Int32 size, Uint32 flags, IntPtr layout),
    int Function(int vk, int scan, Pointer<Uint8> state, Pointer<Uint16> out,
        int size, int flags, int layout)>('ToUnicodeEx');
