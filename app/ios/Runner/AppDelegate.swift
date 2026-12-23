import AppIntents
import Flutter
import UIKit
import UniformTypeIdentifiers

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var documents: DocumentChannel?
  private var capture: CaptureChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    documents = DocumentChannel(messenger: engineBridge.applicationRegistrar.messenger())
    capture = CaptureChannel(messenger: engineBridge.applicationRegistrar.messenger())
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

// MARK: Bank messages (ADR-0018)

/// The action a Shortcuts automation runs for each bank SMS. iOS lets no app
/// read Messages, so the user's own automation hands the message over. It
/// only queues it: Dart reads the queue the next time Kasho is open.
@available(iOS 16.0, *)
struct AddBankMessageIntent: AppIntent {
  static var title: LocalizedStringResource = "Add bank message"
  static var description = IntentDescription(
    "Gives Kasho a bank SMS, so the payment is added for you. It stays on this device.")
  static var openAppWhenRun = false
  static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed

  @Parameter(title: "Message")
  var message: String

  @Parameter(title: "Sender")
  var sender: String?

  static var parameterSummary: some ParameterSummary {
    Summary("Add \(\.$message) from \(\.$sender)")
  }

  func perform() async throws -> some IntentResult {
    try CaptureQueue.add(text: message, sender: sender ?? "")
    return .result()
  }
}

/// Bank messages waiting for Dart: one file each in app-private storage,
/// encrypted by iOS until the first unlock after a restart, and left out of
/// iCloud backups. Contents are never logged.
enum CaptureQueue {
  static let changed = Notification.Name("kasho_capture_changed")

  /// Dart's `CapturePackages.smsPrefix` marks it as an SMS app.
  private static let package = "sms:com.apple.MobileSMS"
  private static let receivedKey = "kasho_capture_received"
  private static let lock = NSLock()

  /// True once an automation has handed over any message: iOS can't say
  /// whether an automation exists.
  static var hasReceived: Bool { UserDefaults.standard.bool(forKey: receivedKey) }

  private static func folder() throws -> URL {
    var url = try FileManager.default.url(
      for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
    ).appendingPathComponent("capture-queue", isDirectory: true)
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    var values = URLResourceValues()
    values.isExcludedFromBackup = true
    try url.setResourceValues(values)
    return url
  }

  static func add(text: String, sender: String) throws {
    UserDefaults.standard.set(true, forKey: receivedKey)
    let full = "\(sender)\n\(text)"
    guard CaptureFilter.looksFinancial(full), !CaptureFilter.isOtpOnly(full) else { return }
    let id = UUID().uuidString
    let item: [String: Any] = [
      "id": id, "package": package, "title": sender, "text": text,
      "postedAt": Int64(Date().timeIntervalSince1970 * 1000), "key": id,
    ]
    let data = try JSONSerialization.data(withJSONObject: item)
    lock.lock()
    defer { lock.unlock() }
    try data.write(
      to: try folder().appendingPathComponent("\(id).json"),
      options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    NotificationCenter.default.post(name: changed, object: nil)
  }

  /// Everything waiting, oldest first.
  static func pending() throws -> [[String: Any]] {
    lock.lock()
    defer { lock.unlock() }
    return try FileManager.default
      .contentsOfDirectory(at: folder(), includingPropertiesForKeys: nil)
      .compactMap { (file: URL) -> [String: Any]? in
        guard let data = try? Data(contentsOf: file) else { return nil }
        return try? JSONSerialization.jsonObject(with: data) as? [String: Any]
      }
      .sorted { ($0["postedAt"] as? Int64 ?? 0) < ($1["postedAt"] as? Int64 ?? 0) }
  }

  static func remove(_ ids: [String]) throws {
    lock.lock()
    defer { lock.unlock() }
    let queue = try folder()
    // Only ids this queue made, never a path.
    for id in ids where UUID(uuidString: id) != nil {
      try? FileManager.default.removeItem(at: queue.appendingPathComponent("\(id).json"))
    }
  }

  static func erase() throws {
    lock.lock()
    defer { lock.unlock() }
    try FileManager.default.removeItem(at: folder())
    UserDefaults.standard.removeObject(forKey: receivedKey)
  }
}

/// What may be queued: the same patterns as `CaptureFilter` in Dart and
/// `CapturePackages.kt`. Keep them identical.
enum CaptureFilter {
  private static let money = #"(\brs[.:]?|\binr|₹)\s*[0-9]|\b(a/c|acct|debited|credited|upi)\b"#
  private static let otp = #"\b(otp|one[- ]time password|verification code|security code)\b"#
  private static let moved =
    #"\b(debited|credited|spent|deducted|withdrawn|transferred|paid|"#
    + #"sent(?=\s*:?\s*(?:rs|inr|₹))|received|dr|cr)\b"#
  private static let otpCode =
    #"\b(?:otp|one[- ]time password)\s*(?:is\s*)?:?\s*[0-9]{4,8}\b|"#
    + #"\b[0-9]{4,8} is (?:your |the )?(?:otp|one[- ]time password)\b|"#
    + #"\b(?:otp|one[- ]time password)\b[^\n]{0,60}?\bis\s*:?\s*[0-9]{4,8}\b"#

  private static func has(_ pattern: String, _ text: String) -> Bool {
    text.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
  }

  static func looksFinancial(_ text: String) -> Bool { has(money, text) }

  static func isOtpOnly(_ text: String) -> Bool {
    has(otpCode, text) || (has(otp, text) && !has(moved, text))
  }
}

/// The iOS side of lib/platform/notification_bridge.dart. Methods that only
/// make sense on Android are not implemented, which Dart reads as "off".
final class CaptureChannel: NSObject, FlutterStreamHandler {
  private var sink: FlutterEventSink?

  init(messenger: FlutterBinaryMessenger) {
    super.init()
    FlutterMethodChannel(name: "com.kashoapp.kasho/capture", binaryMessenger: messenger)
      .setMethodCallHandler { [weak self] call, result in
        self?.handle(call, result)
      }
    FlutterEventChannel(name: "com.kashoapp.kasho/capture/events", binaryMessenger: messenger)
      .setStreamHandler(self)
    NotificationCenter.default.addObserver(
      self, selector: #selector(queued), name: CaptureQueue.changed, object: nil)
  }

  @objc private func queued() {
    DispatchQueue.main.async { self.sink?("new") }
  }

  func onListen(
    withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink
  ) -> FlutterError? {
    sink = events
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    sink = nil
    return nil
  }

  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    do {
      switch call.method {
      case "pending":
        result(try CaptureQueue.pending())
      case "acknowledge":
        try CaptureQueue.remove(call.arguments as? [String] ?? [])
        result(nil)
      case "eraseAll":
        try CaptureQueue.erase()
        result(nil)
      case "isAccessGranted":
        result(CaptureQueue.hasReceived)
      case "rescan":
        // Nothing to re-read: every message is queued as it arrives.
        result(true)
      case "openAccessSettings":
        if let url = URL(string: "shortcuts://") { UIApplication.shared.open(url) }
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    } catch {
      result(FlutterError(code: "io", message: "the message queue failed", details: nil))
    }
  }
}
