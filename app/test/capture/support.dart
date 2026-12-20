import 'dart:async';

import 'package:kasho/app/capture/capture_service.dart';
import 'package:kasho/app/capture/capture_settings.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/app/kasho_settings.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/budget/cycle.dart';
import 'package:kasho/domain/capture/raw_notification.dart';
import 'package:kasho/domain/capture/seen_alert.dart';
import 'package:kasho/domain/ledger/ledger.dart';
import 'package:kasho/platform/notification_bridge.dart';

import '../data/support/fixtures.dart';

/// In-memory stand-in for the Android listener queue.
final class FakeBridge implements NotificationBridge {
  final queue = <RawNotification>[];
  final inbox = <RawNotification>[];
  // Closed by the test process; a broadcast controller holds no resources.
  // ignore: close_sinks
  final arrivalsController = StreamController<void>.broadcast();
  bool granted = false;
  bool batteryOptimised = true;
  bool? inboxEnabled;
  int erased = 0;
  int accessOpened = 0;
  int batteryOpened = 0;

  @override
  Future<List<RawNotification>> pending() async => [...queue];

  @override
  Future<void> acknowledge(Iterable<String> ids) async {
    final done = ids.toSet();
    queue.removeWhere((n) => done.contains(n.id));
  }

  @override
  Stream<void> get arrivals => arrivalsController.stream;

  @override
  Future<bool> isAccessGranted() async => granted;

  @override
  Future<bool> rescan() async => granted;

  /// Alerts posted, as (title, text, public text).
  final posted = <(String, String, String)>[];

  /// Notification permission.
  bool notifyAllowed = true;

  @override
  Future<bool> notify({
    required String title,
    required String text,
    required String publicText,
  }) async {
    if (!notifyAllowed) return false;
    posted.add((title, text, publicText));
    return true;
  }

  @override
  Future<bool> canNotify() async => notifyAllowed;

  @override
  Future<bool> requestNotifyPermission() async => notifyAllowed;

  TrackingInfo info = const TrackingInfo(maker: 'samsung', androidSdk: 36);

  @override
  Future<TrackingInfo> trackingInfo() async => info;

  @override
  Future<void> openAccessSettings() async => accessOpened++;

  @override
  Future<bool> isBatteryOptimised() async => batteryOptimised;

  @override
  Future<void> openBatterySettings() async => batteryOpened++;

  @override
  Future<void> setSampleInboxEnabled({required bool enabled}) async =>
      inboxEnabled = enabled;

  @override
  Future<List<RawNotification>> sampleInbox() async => [...inbox];

  @override
  Future<List<String>> unlistedPackages() async => const ['com.example.bank'];

  @override
  Future<void> clearSampleInbox() async => inbox.clear();

  /// What the listener dropped (OTPs, other apps).
  final dropped = <SeenAlert>[];

  /// Texts handed to the share sheet.
  final shared = <String>[];

  @override
  Future<List<SeenAlert>> listenerSeen() async => [...dropped];

  @override
  Future<bool> share(String text) async {
    shared.add(text);
    return true;
  }

  @override
  Future<void> eraseAll() async {
    erased++;
    queue.clear();
    inbox.clear();
  }
}

/// Salary day 5, ₹78,000, tracking since Dec 1 2026, name "Arun Kumar S".
KashoProfile captureProfile({String? name = 'Arun Kumar S'}) => KashoProfile(
  salaryDay: 5,
  expectedSalary: const Money.rupees(78000),
  trackingStart: CalendarDate(2026, 12, 1),
  firstCycleAlreadyPaid: true,
  displayName: name,
);

/// HDFC savings (no digits in its name), HDFC credit card "HDFC Card 9876",
/// TMB savings and cash.
List<Account> captureAccounts() => [
  Account(
    id: 'hdfc',
    name: 'HDFC Salary',
    kind: AccountKind.bank,
    openingBalance: const Money.rupees(20000),
    openedOn: CalendarDate(2026, 12, 1),
  ),
  Account(
    id: 'card',
    name: 'HDFC Card 9876',
    kind: AccountKind.creditCard,
    openingBalance: Money.zero,
    openedOn: CalendarDate(2026, 12, 1),
  ),
  Account(
    id: 'tmb',
    name: 'TMB',
    kind: AccountKind.bank,
    openingBalance: const Money.rupees(5000),
    openedOn: CalendarDate(2026, 12, 1),
  ),
  Account(
    id: 'cash',
    name: 'Cash',
    kind: AccountKind.cash,
    openingBalance: const Money.rupees(500),
    openedOn: CalendarDate(2026, 12, 1),
  ),
];

/// Home-loan EMI ₹8,000–12,000 due on the 5th from HDFC (Persona A).
FixedCost emi() => const FixedCost(
  id: 'emi',
  name: 'Home loan EMI',
  minAmount: Money.rupees(8000),
  maxAmount: Money.rupees(12000),
  dueDayOfMonth: 5,
  accountId: 'hdfc',
);

/// A database with the capture profile and accounts, plus a service over
/// [bridge].
final class CaptureHarness {
  CaptureHarness._(this.db, this.services, this.bridge, this.service);

  static Future<CaptureHarness> create({
    KashoProfile? profile,
    List<FixedCost> bills = const [],
    DateTime? now,
  }) async {
    final db = openTestDatabase();
    final services = KashoServices(db);
    await services.settings.save(profile ?? captureProfile());
    for (final a in captureAccounts()) {
      await services.accounts.upsert(a);
    }
    for (final b in bills) {
      await services.fixedCosts.upsert(b);
    }
    final bridge = FakeBridge();
    final service = CaptureService(
      bridge: bridge,
      capture: DriftCaptureRepository(db),
      transactions: services.transactions,
      accounts: services.accounts,
      fixedCosts: services.fixedCosts,
      closes: services.closes,
      profile: services.settings,
      settings: CaptureSettings(DriftSettingsRepository(db)),
      now: () => now ?? DateTime(2026, 12, 15, 12),
    );
    return CaptureHarness._(db, services, bridge, service);
  }

  final KashoDatabase db;
  final KashoServices services;
  final FakeBridge bridge;
  final CaptureService service;

  CaptureSettings get settings => service.settings;

  int _seq = 0;

  /// Queues a notification.
  RawNotification post(
    String package,
    String text, {
    String title = '',
    DateTime? at,
    String? key,
  }) {
    final n = RawNotification(
      id: 'q${_seq++}',
      packageName: package,
      title: title,
      text: text,
      postedAt: at ?? DateTime(2026, 12, 15, 10),
      key: key,
    );
    bridge.queue.add(n);
    return n;
  }

  /// Every transaction in December 2026 – January 2027.
  Future<List<LedgerTransaction>> all() => services.transactions.between(
    CalendarDate(2026, 11, 1),
    CalendarDate(2027, 2, 28),
  );

  Future<void> close() => db.close();
}
