// WP 1e-02 and 1e-05 in the app: the lock gate, Back up now (no password),
// Restore from backup and Export payments (CSV), with the phone's picker and unlock faked.

import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/backup/backup_service.dart';
import 'package:kasho/app/kasho_app.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/app/onboarding.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/features/settings/data_section.dart'
    show groupedRecoveryKey, recoveryKeyFrom;
import 'package:kasho/platform/device_auth.dart';
import 'package:kasho/platform/document_bridge.dart';
import 'package:kasho/platform/notification_bridge.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/backup/backup_crypto_test.dart' show fastCrypto;
import '../../app/backup/fake_backup_key_bridge.dart' show FakeBackupKeyBridge;
import '../../data/support/fixtures.dart' show openTestDatabase;

final _today = CalendarDate(2026, 12, 1);

final class FakeAuth implements DeviceAuth {
  final answers = <bool>[];
  int asked = 0;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<bool> authenticate(String reason) async {
    asked++;
    return answers.isEmpty ? true : answers.removeAt(0);
  }
}

/// A stopwatch that reads whatever the test says is the time away.
final class _Watch implements Stopwatch {
  _Watch(this._read);
  final Duration Function() _read;

  @override
  Duration get elapsed => _read();
  @override
  int get elapsedTicks => elapsed.inMicroseconds;
  @override
  int get elapsedMicroseconds => elapsed.inMicroseconds;
  @override
  int get elapsedMilliseconds => elapsed.inMilliseconds;
  @override
  int get frequency => 1000000;
  @override
  bool get isRunning => true;
  @override
  void start() {}
  @override
  void stop() {}
  @override
  void reset() {}
}

final class FakeDocuments implements DocumentBridge {
  final saved = <(String, String, Uint8List)>[];
  final secure = <bool>[];
  Uint8List? toOpen;

  /// When set, saving fails like an activity destroyed under the picker.
  bool destroyed = false;

  @override
  Future<bool> createDocument(String name, String mime, Uint8List bytes) async {
    if (destroyed) throw PlatformException(code: 'destroyed');
    saved.add((name, mime, bytes));
    return true;
  }

  @override
  Future<Uint8List?> openDocument() async => toOpen;

  @override
  Future<void> setSecure(bool on) async => secure.add(on);
}

Future<void> _onboard(KashoServices services, {bool lock = false}) async {
  final profile = await completeOnboarding(
    services,
    const OnboardingAnswers(
      salaryDay: 1,
      expectedSalary: Money.rupees(78000),
      bankName: 'HDFC',
      bankBalance: Money.rupees(95000),
      salaryAlreadyArrived: true,
    ),
    today: _today,
  );
  final home = services.home(profile, today: () => _today);
  await home.refresh();
  await home.addSpend(
    amount: const Money.paise(123450),
    accountId: OnboardingIds.bank,
    merchant: 'Ravi, Kumar',
  );
  home.dispose();
  await services.settings.setHideAmounts(false);
  await services.settings.setLockEnabled(lock);
}

void main() {
  late KashoDatabase db;
  late FakeAuth auth;
  late FakeDocuments documents;
  late FakeBackupKeyBridge bridge;
  var clock = DateTime(2026, 12, 1, 10);
  var away = Duration.zero;

  Future<void> settle(WidgetTester tester, {int rounds = 10}) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  }

  /// Waits (in real time: the key derivation runs in an isolate) until
  /// [finder] shows.
  Future<void> waitFor(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 400 && finder.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
    expect(finder, findsWidgets);
  }

  Future<void> launch(WidgetTester tester, {bool lock = false}) async {
    await tester.binding.setSurfaceSize(const Size(420, 2000));
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    db = openTestDatabase();
    await tester.runAsync(() => _onboard(KashoServices(db), lock: lock));
    for (final name in [
      MethodChannelNotificationBridge.methodChannelName,
      MethodChannelNotificationBridge.eventChannelName,
    ]) {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        MethodChannel(name),
        (call) async => null,
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          MethodChannel(name),
          null,
        ),
      );
    }
    auth = FakeAuth();
    documents = FakeDocuments();
    bridge = FakeBackupKeyBridge();
    clock = DateTime(2026, 12, 1, 10);
    await tester.pumpWidget(
      KashoApp(
        firstPaymentGuide: false,
        openDatabase: () => db,
        deleteDatabase: () async {},
        today: () => _today,
        deviceAuth: auth,
        documents: documents,
        backupKeyBridge: bridge,
        now: () => clock,
        lockStopwatch: () => _Watch(() => away),
      ),
    );
    await settle(tester);
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  }

  Future<void> openSecurity(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('open-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-settings')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('cat-security')));
    await tester.pumpAndSettle();
  }

  Future<void> openData(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('open-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-settings')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('cat-data')));
    await tester.pumpAndSettle();
  }

  testWidgets('lock off: home at once, nothing hidden', (tester) async {
    await launch(tester);
    expect(find.text('1 payment'), findsOneWidget);
    expect(find.byKey(const Key('lock-unlock')), findsNothing);
    expect(documents.secure, [false]);
    expect(auth.asked, 0);
    await finish(tester);
  });

  testWidgets('lock on: a quick trip away locks and closes every page', (
    tester,
  ) async {
    await launch(tester, lock: true);
    expect(documents.secure, [true]);
    expect(auth.asked, 1, reason: 'the lock screen asked at once');
    expect(find.text('1 payment'), findsOneWidget, reason: 'unlocked');

    void goAway(Duration d) {
      final b = tester.binding;
      b.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      b.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      b.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      away = d;
      b.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      b.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      b.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    }

    await openSecurity(tester);
    expect(find.byKey(const Key('backup-now')), findsOneWidget);
    expect(auth.asked, 1);

    // Every return locks, even a quick one (CEO 2026-12-20).
    auth.answers.add(false);
    goAway(const Duration(seconds: 2));
    await settle(tester);
    expect(find.byKey(const Key('lock-unlock')), findsOneWidget);
    expect(find.byKey(const Key('backup-now')), findsNothing);
    expect(find.text('1 payment'), findsNothing);

    await tester.tap(find.byKey(const Key('lock-unlock')));
    await settle(tester);
    expect(
      find.text('1 payment'),
      findsOneWidget,
      reason: 'home, not settings',
    );
    expect(find.byKey(const Key('backup-now')), findsNothing);
    await finish(tester);
  });

  testWidgets('cold start with the lock on builds no home', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 2000));
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    db = openTestDatabase();
    await tester.runAsync(() => _onboard(KashoServices(db), lock: true));
    for (final name in [
      MethodChannelNotificationBridge.methodChannelName,
      MethodChannelNotificationBridge.eventChannelName,
    ]) {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        MethodChannel(name),
        (call) async => null,
      );
    }
    auth = FakeAuth()..answers.addAll([false]);
    documents = FakeDocuments();
    await tester.pumpWidget(
      KashoApp(
        firstPaymentGuide: false,
        openDatabase: () => db,
        deleteDatabase: () async {},
        today: () => _today,
        deviceAuth: auth,
        documents: documents,
      ),
    );
    await settle(tester);
    expect(find.byKey(const Key('lock-unlock')), findsOneWidget);
    expect(find.text('1 payment'), findsNothing);
    expect(find.byKey(const Key('open-menu')), findsNothing);
    expect(
      find.text('Not unlocked. Try again when you’re ready.'),
      findsOneWidget,
      reason: 'a refused prompt stays locked',
    );

    await tester.tap(find.byKey(const Key('lock-unlock')));
    await settle(tester);
    expect(find.byKey(const Key('lock-unlock')), findsNothing);
    expect(find.text('1 payment'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('Lock Kasho in settings asks the phone before turning on', (
    tester,
  ) async {
    await launch(tester);
    await tester.tap(find.byKey(const Key('open-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-settings')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('cat-security')));
    await tester.pumpAndSettle();
    final toggle = find.descendant(
      of: find.byKey(const Key('lock-kasho')),
      matching: find.byType(Switch),
    );
    auth.answers.add(false);
    await tester.tap(toggle);
    await settle(tester);
    expect(tester.widget<Switch>(toggle).value, isFalse);
    expect(find.byKey(const Key('lock-note')), findsOneWidget);

    await tester.tap(toggle);
    await settle(tester);
    expect(tester.widget<Switch>(toggle).value, isTrue);
    expect(documents.secure.last, isTrue);
    expect(
      await tester.runAsync(KashoServices(db).settings.lockEnabled),
      isTrue,
    );
    await finish(tester);
  });

  Future<void> backUpNow(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('backup-now')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('backup-save')));
  }

  /// Taps Restore from backup, holds through the warning and lets the file
  /// be picked.
  Future<void> startRestore(WidgetTester tester, Uint8List file) async {
    documents.toOpen = file;
    await tester.tap(find.byKey(const Key('backup-restore')));
    await tester.pumpAndSettle();
    expect(find.text('Replace everything?'), findsOneWidget);
    final hold = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('restore-hold'))),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1700));
    await hold.up();
    await tester.pumpAndSettle();
  }

  Future<List<Object?>> payeeRows(WidgetTester tester) async =>
      (await tester.runAsync(
        () => db
            .customSelect(
              "SELECT value FROM settings WHERE key = 'payee_categories'",
            )
            .get(),
      ))!;

  testWidgets('Security has both rows; Data keeps only the export', (
    tester,
  ) async {
    await launch(tester);
    await openSecurity(tester);
    expect(find.byKey(const Key('lock-kasho')), findsOneWidget);
    expect(find.text('Secure app'), findsWidgets);
    expect(
      find.text('Ask for your fingerprint, face or PIN to open Kasho'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('backup-now')), findsOneWidget);
    expect(find.byKey(const Key('backup-restore')), findsOneWidget);
    expect(find.byKey(const Key('export-csv')), findsNothing);
    await tester.binding.handlePopRoute();
    await settle(tester);
    await tester.tap(find.byKey(const Key('cat-data')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('export-csv')), findsOneWidget);
    expect(find.byKey(const Key('backup-now')), findsNothing);
    expect(find.byKey(const Key('lock-kasho')), findsNothing);
    await finish(tester);
  });

  testWidgets('no password: back up with the phone’s unlock, restore on a '
      'new phone from the Password Manager secret', (tester) async {
    await launch(tester);
    await openSecurity(tester);
    await backUpNow(tester);
    await waitFor(tester, find.text('Backup saved'));
    final (name, mime, bytes) = documents.saved.single;
    expect(name, 'kasho-backup-2026-12-01.kasho');
    expect(mime, 'application/octet-stream');
    expect(ascii.decode(bytes.sublist(0, 8)), 'KASHOBAK');
    expect(bytes[8], 2, reason: 'format version 2: Password Manager secret');
    expect(auth.asked, 1, reason: 'the phone’s unlock came first');
    expect(bridge.credential, hasLength(43));
    expect(bridge.cacheValue, bridge.credential);

    // A second backup reuses the secret: no new credential, no new prompt.
    await backUpNow(tester);
    await waitFor(tester, find.text('Backup saved'));
    expect(bridge.saves, 1);
    expect(auth.asked, 2);

    // Something changes, then a "new phone": nothing cached, the secret only
    // in Password Manager.
    await tester.runAsync(
      () => KashoServices(db).settings.setPayeeCategory('ravi kumar', 'Family'),
    );
    expect(await payeeRows(tester), isNotEmpty);
    bridge.cacheValue = null;
    await startRestore(tester, bytes);
    await tester.tap(find.byKey(const Key('restore-go')));
    await waitFor(tester, find.text('1 payment'));
    expect(auth.asked, 3);
    expect(
      bridge.picks,
      2,
      reason: 'one look before the first backup, one restore',
    );
    expect(
      await payeeRows(tester),
      isEmpty,
      reason: 'the later answer is gone',
    );
    expect(
      bridge.cacheValue,
      bridge.credential,
      reason: 'later backups keep the same secret',
    );
    await finish(tester);
  });

  testWidgets('a second phone reuses the Password Manager key: an older '
      'backup still restores; a closed picker makes no key', (tester) async {
    await launch(tester);
    await openSecurity(tester);
    await backUpNow(tester);
    await waitFor(tester, find.text('Backup saved'));
    final secret = bridge.credential!;
    final older = documents.saved.single.$3;

    bridge
      ..cacheValue = null
      ..pickerCancelled = true;
    await backUpNow(tester);
    await settle(tester);
    expect(
      find.text('Choose your saved Kasho backup key to continue.'),
      findsOneWidget,
    );
    expect(documents.saved, hasLength(1));

    bridge.pickerCancelled = false;
    await tester.tap(find.byKey(const Key('backup-save')));
    await waitFor(tester, find.text('Backup saved'));
    expect(bridge.saves, 1, reason: 'never saved again');
    expect(bridge.credential, secret);
    expect(bridge.cacheValue, secret);

    bridge.cacheValue = null;
    await startRestore(tester, older);
    await tester.tap(find.byKey(const Key('restore-go')));
    await waitFor(tester, find.text('1 payment'));
    await finish(tester);
  });

  testWidgets('a failed unlock means no backup and no restore', (tester) async {
    await launch(tester);
    await openSecurity(tester);
    auth.answers.add(false);
    await backUpNow(tester);
    await settle(tester);
    expect(
      find.text('Your phone didn’t confirm it’s you. Nothing was saved.'),
      findsOneWidget,
    );
    expect(documents.saved, isEmpty);
    expect(bridge.saves, 0);
    expect(bridge.credential, isNull);

    final file = await tester.runAsync(() async {
      final svc = BackupService(db, now: () => clock, crypto: fastCrypto());
      return svc.create('some-password');
    });
    auth.answers.add(false);
    await tester.tapAt(const Offset(5, 5)); // close the backup sheet
    await tester.pumpAndSettle();
    await startRestore(tester, file!);
    await tester.enterText(
      find.byKey(const Key('restore-pass')),
      'some-password',
    );
    await tester.tap(find.byKey(const Key('restore-go')));
    await settle(tester);
    expect(
      find.text('Your phone didn’t confirm it’s you. Nothing was changed.'),
      findsOneWidget,
    );
    await finish(tester);
  });

  testWidgets('no credential: the guidance, then the recovery password', (
    tester,
  ) async {
    await launch(tester);
    await openSecurity(tester);
    await backUpNow(tester);
    await waitFor(tester, find.text('Backup saved'));
    final secret = bridge.credential!;
    final bytes = documents.saved.single.$3;
    bridge
      ..credential = null
      ..cacheValue = null;

    await startRestore(tester, bytes);
    // Closing the picker is not "no key": it says so, and asks again.
    bridge.pickerCancelled = true;
    await tester.tap(find.byKey(const Key('restore-go')));
    await settle(tester);
    expect(
      find.text('Choose your saved Kasho backup key to continue.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('restore-recovery')), findsNothing);
    bridge.pickerCancelled = false;
    await tester.tap(find.byKey(const Key('restore-go')));
    await settle(tester);
    expect(
      find.text(
        'This backup is protected by the Google account that made it. Sign '
        'in to that Google account on this phone (Settings → Passwords), '
        'then try again.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('restore-recovery')));
    await tester.pumpAndSettle();
    // Typed as Settings shows it (B-160): in groups of four.
    await tester.enterText(
      find.byKey(const Key('restore-pass')),
      groupedRecoveryKey(secret),
    );
    await tester.tap(find.byKey(const Key('restore-go')));
    await waitFor(tester, find.text('1 payment'));
    expect(
      bridge.cacheValue,
      secret,
      reason: 'the next backup reuses the recovered key, not a new one',
    );
    await finish(tester);
  });

  testWidgets('B-160: the recovery password shows only after the phone’s '
      'unlock', (tester) async {
    await launch(tester);
    await openSecurity(tester);
    // Before any backup there is no key to show.
    await tester.tap(find.byKey(const Key('backup-recovery')));
    await settle(tester);
    expect(find.byKey(const Key('recovery-none')), findsOneWidget);
    await tester.tap(find.byKey(const Key('recovery-done')));
    await tester.pumpAndSettle();

    await backUpNow(tester);
    await waitFor(tester, find.text('Backup saved'));
    final secret = bridge.credential!;

    // A failed unlock shows nothing.
    auth.answers.add(false);
    final asked = auth.asked;
    await tester.tap(find.byKey(const Key('backup-recovery')));
    await settle(tester);
    expect(auth.asked, asked + 1);
    expect(find.byKey(const Key('recovery-key')), findsNothing);
    await waitFor(tester, find.text('Not confirmed'));

    await tester.tap(find.byKey(const Key('backup-recovery')));
    await settle(tester);
    expect(auth.asked, asked + 2);
    final shown = tester.widget<Text>(find.byKey(const Key('recovery-key')));
    expect(shown.data, groupedRecoveryKey(secret));
    expect(recoveryKeyFrom(shown.data!), secret);
    await tester.tap(find.byKey(const Key('recovery-done')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('recovery-key')), findsNothing);
    await finish(tester);
  });

  test('recovery password groups of four, read back without spaces', () {
    expect(groupedRecoveryKey('abcdefghij'), 'abcd efgh ij');
    expect(recoveryKeyFrom(' abcd efgh\nij '), 'abcdefghij');
    expect(groupedRecoveryKey(''), '');
  });

  testWidgets('a phone that can’t save the key falls back to a password '
      '(version 1), and that file restores', (tester) async {
    await launch(tester);
    await openSecurity(tester);
    bridge.canSave = false;
    await backUpNow(tester);
    await settle(tester);
    expect(
      find.text(
        'Your phone can’t save the backup key. Choose a password instead.',
      ),
      findsOneWidget,
    );
    expect(documents.saved, isEmpty);
    expect(bridge.cacheValue, isNull);

    await tester.enterText(find.byKey(const Key('backup-pass-1')), 'short');
    await tester.enterText(find.byKey(const Key('backup-pass-2')), 'short');
    await tester.tap(find.byKey(const Key('backup-save')));
    await tester.pumpAndSettle();
    expect(find.text('Use at least 8 characters.'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('backup-pass-1')),
      'paise-are-sacred',
    );
    await tester.enterText(
      find.byKey(const Key('backup-pass-2')),
      'paise-are-sacreD',
    );
    await tester.tap(find.byKey(const Key('backup-save')));
    await tester.pumpAndSettle();
    expect(find.text('The two don’t match.'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('backup-pass-2')),
      'paise-are-sacred',
    );
    await tester.tap(find.byKey(const Key('backup-save')));
    await waitFor(tester, find.text('Backup saved'));
    final bytes = documents.saved.single.$3;
    expect(bytes[8], 1, reason: 'format version 1: typed password');

    await tester.runAsync(
      () => KashoServices(db).settings.setPayeeCategory('ravi kumar', 'Family'),
    );
    await startRestore(tester, bytes);
    await tester.enterText(find.byKey(const Key('restore-pass')), 'wrong-one!');
    await tester.tap(find.byKey(const Key('restore-go')));
    await waitFor(
      tester,
      find.text(
        'That key or password doesn’t open this backup. Nothing was changed.',
      ),
    );
    await tester.enterText(
      find.byKey(const Key('restore-pass')),
      'paise-are-sacred',
    );
    await tester.tap(find.byKey(const Key('restore-go')));
    await waitFor(tester, find.text('1 payment'));
    expect(await payeeRows(tester), isEmpty);
    expect(
      bridge.picks,
      1,
      reason: 'only the look before the backup, none for v1',
    );
    await finish(tester);
  });

  testWidgets('export warns it is not encrypted, then saves the CSV', (
    tester,
  ) async {
    await launch(tester);
    await openData(tester);
    await tester.tap(find.byKey(const Key('export-csv')));
    await tester.pumpAndSettle();
    expect(find.text('This file is not encrypted.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('export-go')));
    await settle(tester);
    expect(find.text('Payments exported'), findsOneWidget);
    final (name, mime, bytes) = documents.saved.single;
    expect(name, 'kasho-payments-2026-12-01.csv');
    expect(mime, 'text/csv');
    final csv = utf8.decode(bytes);
    expect(csv, contains(',1234.50,HDFC,"Ravi, Kumar",,typed'));
    await finish(tester);
  });

  testWidgets(
    'a picker lost with its activity stops the spinner; retry works',
    (tester) async {
      await launch(tester);
      await openData(tester);
      documents.destroyed = true;
      await tester.tap(find.byKey(const Key('export-csv')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('export-go')));
      await tester.pumpAndSettle();
      expect(
        find.text('Couldn’t save the file. Try another place.'),
        findsOneWidget,
      );
      documents.destroyed = false;
      await tester.tap(find.byKey(const Key('export-go')));
      await settle(tester);
      expect(find.text('Payments exported'), findsOneWidget);
      await finish(tester);
    },
  );

  group('on an iPhone (ADR-0017)', () {
    const iPhone = TargetPlatformVariant({TargetPlatform.iOS});

    testWidgets('Settings hides what only Android can do', (tester) async {
      await launch(tester);
      await tester.tap(find.byKey(const Key('open-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open-settings')));
      await settle(tester);
      expect(find.byKey(const Key('cat-security')), findsOneWidget);
      expect(find.byKey(const Key('cat-alerts')), findsNothing);
      expect(find.byKey(const Key('cat-reminders')), findsNothing);

      await tester.enterText(find.byKey(const Key('settings-search')), 'widg');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('settings-none')), findsOneWidget);
      await finish(tester);
    }, variant: iPhone);

    testWidgets('Automatic tracking explains Shortcuts (ADR-0018)', (
      tester,
    ) async {
      await launch(tester);
      await tester.tap(find.byKey(const Key('open-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open-settings')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('cat-tracking')));
      await settle(tester);
      expect(find.text('Not set up yet'), findsOneWidget);
      expect(find.byKey(const Key('iphone-open-shortcuts')), findsOneWidget);
      expect(find.textContaining('Android'), findsNothing);
      await finish(tester);
    }, variant: iPhone);

    testWidgets('a backup uses a typed password and restores with it', (
      tester,
    ) async {
      await launch(tester);
      await openSecurity(tester);
      expect(find.byKey(const Key('backup-recovery')), findsNothing);
      expect(find.textContaining('Google'), findsNothing);

      await tester.tap(find.byKey(const Key('backup-now')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Google'), findsNothing);
      for (final key in ['backup-pass-1', 'backup-pass-2']) {
        await tester.enterText(find.byKey(Key(key)), 'paise-are-sacred');
      }
      await tester.tap(find.byKey(const Key('backup-save')));
      await waitFor(tester, find.text('Backup saved'));
      final bytes = documents.saved.single.$3;
      expect(bytes[8], 1, reason: 'format version 1: typed password');
      expect(bridge.saves, 0);
      expect(bridge.picks, 0);

      await startRestore(tester, bytes);
      await tester.enterText(
        find.byKey(const Key('restore-pass')),
        'paise-are-sacred',
      );
      await tester.tap(find.byKey(const Key('restore-go')));
      await waitFor(tester, find.text('1 payment'));
      await finish(tester);
    }, variant: iPhone);
  });
}
