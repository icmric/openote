import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  // An opened openote://join link: held until Dart asks for it at start, and
  // sent straight over once the app is open (core/opened_links.dart).
  private var linkChannel: FlutterMethodChannel?
  private var firstLink: String?
  private var dartIsListening = false

  func listenForLinks(_ messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "org.openote/links", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "initialLink" else {
        result(FlutterMethodNotImplemented)
        return
      }
      self?.dartIsListening = true
      result(self?.firstLink)
      self?.firstLink = nil
    }
    linkChannel = channel
  }

  override func application(_ application: NSApplication, open urls: [URL]) {
    let links = urls.filter { $0.scheme?.lowercased() == "openote" }
    if let link = links.first?.absoluteString {
      if dartIsListening {
        linkChannel?.invokeMethod("link", arguments: link)
      } else {
        firstLink = link
      }
    }
    let others = urls.filter { $0.scheme?.lowercased() != "openote" }
    if !others.isEmpty {
      super.application(application, open: others)
    }
  }

  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }
}
