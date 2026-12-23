import Flutter
import UIKit
import UniformTypeIdentifiers

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var documents: DocumentChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    documents = DocumentChannel(messenger: engineBridge.applicationRegistrar.messenger())
  }
}

/// Backup, restore and CSV files, and hiding Kasho in the app switcher
/// (ADR-0014, ADR-0017). The iOS side of lib/platform/document_bridge.dart;
/// Android's is DocumentChannel.kt.
///
/// Files go through the system picker, so the bytes only reach the place the
/// user chose. File names and contents are never logged.
final class DocumentChannel: NSObject, UIDocumentPickerDelegate {
  private static let name = "com.kashoapp.kasho/documents"
  private static let secureKey = "kasho_window_secure"

  /// Backups are kilobytes; refuse anything absurd (as on Android).
  private static let maxBytes = 64 * 1024 * 1024

  /// The Dart call waiting on the open picker.
  private var pending: FlutterResult?

  /// The temporary folder of the file being saved; nil while opening one.
  private var exportFolder: URL?

  private var cover: UIView?

  init(messenger: FlutterBinaryMessenger) {
    super.init()
    FlutterMethodChannel(name: Self.name, binaryMessenger: messenger)
      .setMethodCallHandler { [weak self] call, result in
        self?.handle(call, result)
      }
    let center = NotificationCenter.default
    center.addObserver(
      self, selector: #selector(hide),
      name: UIApplication.willResignActiveNotification, object: nil)
    center.addObserver(
      self, selector: #selector(show),
      name: UIApplication.didBecomeActiveNotification, object: nil)
  }

  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    switch call.method {
    case "createDocument":
      guard let args = call.arguments as? [String: Any],
        let name = args["name"] as? String,
        let bytes = args["bytes"] as? FlutterStandardTypedData
      else {
        result(FlutterError(code: "args", message: "name and bytes are required", details: nil))
        return
      }
      save(bytes.data, as: name, result)
    case "openDocument":
      present(UIDocumentPickerViewController(forOpeningContentTypes: [.item], asCopy: true), result)
    case "setSecure":
      let on = call.arguments as? Bool ?? false
      UserDefaults.standard.set(on, forKey: Self.secureKey)
      if !on { show() }
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  // MARK: Files

  /// iOS exports a file that already exists: write it to a private temporary
  /// folder, let the picker copy it, then delete it (a CSV isn't encrypted).
  private func save(_ data: Data, as name: String, _ result: @escaping FlutterResult) {
    guard pending == nil else {
      result(FlutterError(code: "busy", message: "a picker is already open", details: nil))
      return
    }
    let folder = FileManager.default.temporaryDirectory
      .appendingPathComponent(UUID().uuidString, isDirectory: true)
    let file = folder.appendingPathComponent((name as NSString).lastPathComponent)
    do {
      try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
      try data.write(to: file, options: [.atomic, .completeFileProtection])
    } catch {
      try? FileManager.default.removeItem(at: folder)
      result(FlutterError(code: "io", message: "could not prepare the file", details: nil))
      return
    }
    exportFolder = folder
    present(UIDocumentPickerViewController(forExporting: [file], asCopy: true), result)
  }

  private func present(_ picker: UIDocumentPickerViewController, _ result: @escaping FlutterResult) {
    guard pending == nil else {
      result(FlutterError(code: "busy", message: "a picker is already open", details: nil))
      return
    }
    guard var top = Self.window?.rootViewController else {
      removeExport()
      result(FlutterError(code: "picker", message: "no document picker", details: nil))
      return
    }
    while let next = top.presentedViewController { top = next }
    pending = result
    picker.delegate = self
    // Swiping it away might not report a cancel, and Dart would wait forever.
    picker.isModalInPresentation = true
    top.present(picker, animated: true)
  }

  func documentPicker(
    _ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]
  ) {
    guard let result = take() else { return }
    if exportFolder != nil {
      removeExport()
      result(!urls.isEmpty)
      return
    }
    guard let url = urls.first else {
      result(nil)
      return
    }
    DispatchQueue.global(qos: .userInitiated).async {
      let answer: Any
      do {
        answer = FlutterStandardTypedData(bytes: try Self.read(url))
      } catch {
        answer = FlutterError(code: "io", message: "could not read the file", details: nil)
      }
      // asCopy gave Kasho its own temporary copy.
      try? FileManager.default.removeItem(at: url)
      DispatchQueue.main.async { result(answer) }
    }
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    guard let result = take() else { return }
    let saving = exportFolder != nil
    removeExport()
    result(saving ? false : nil)
  }

  private static func read(_ url: URL) throws -> Data {
    let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
    guard size <= maxBytes else { throw CocoaError(.fileReadTooLarge) }
    return try Data(contentsOf: url)
  }

  private func take() -> FlutterResult? {
    let result = pending
    pending = nil
    return result
  }

  private func removeExport() {
    if let folder = exportFolder { try? FileManager.default.removeItem(at: folder) }
    exportFolder = nil
  }

  // MARK: App switcher

  /// iOS has no FLAG_SECURE: cover the window before the system takes the
  /// app-switcher picture. Screenshots can't be blocked.
  @objc private func hide() {
    guard cover == nil, UserDefaults.standard.bool(forKey: Self.secureKey),
      let window = Self.window
    else { return }
    let view = UIView(frame: window.bounds)
    view.backgroundColor = .systemBackground
    view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    window.addSubview(view)
    cover = view
  }

  @objc private func show() {
    cover?.removeFromSuperview()
    cover = nil
  }

  private static var window: UIWindow? {
    let windows = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
    return windows.first { $0.isKeyWindow } ?? windows.first
  }
}
