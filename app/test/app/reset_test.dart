// WP 1b-UI-06 item 6: "Erase all data and start again".

import 'dart:io';

import 'package:drift/native.dart';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/kasho_app.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/app/onboarding.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/platform/document_bridge.dart';
import 'package:kasho/platform/notification_bridge.dart';
import 'package:material_ui/material_ui.dart';

import '../data/support/fixtures.dart' show openTestDatabase;
import 'backup/fake_backup_key_bridge.dart' show FakeBackupKeyBridge;

final _today = CalendarDate(2026, 12, 1);

Future<void> _onboard(KashoServices services) async {
  final profile = await completeOnboarding(
    services,
    const OnboardingAnswers(
      salaryDay: 1,
      expectedSalary: Money.rupees(78000),
      bankName: 'HDFC',
      bankBalance: Money.rupees(95000),
      salaryAlreadyArrived: true,
      displayName: 'Asha',
      bills: [
        BillAnswer(name: 'Rent', maxAmount: Money.rupees(18000), dueDay: 5),
      ],
    ),
    today: _today,
  );
  final home = services.home(profile, today: () => _today);
  await home.refresh();
  await home.addSpend(
    amount: const Money.rupees(240),
    accountId: OnboardingIds.bank,
    merchant: 'Swiggy',
  );
  home.dispose();
  await services.settings.setHideAmounts(false);
}

void main() {
  test('eraseAll empties every table, settings included', () async {
    final db = openTestDatabase();
    final services = KashoServices(db);
    await _onboard(services);
    expect(await services.settings.load(), isNotNull);

    await services.eraseAll();

    for (final table in db.allTables) {
      expect(
        await db.select(table).get(),
        isEmpty,
        reason: table.actualTableName,
      );
    }
    expect(await services.settings.load(), isNull);
    expect(await services.settings.hideAmounts(), isTrue, reason: 'default');
    await db.close();
  });

  group('settings reset', () {
    late List<KashoDatabase> opened;
    late int deletes;

    /// Calls to the Android capture channel (ADR-0012), in order.
    late List<String> captureCalls;
    late FakeBackupKeyBridge keys;

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pumpAndSettle();
    }

    Future<void> openResetSheet(
      WidgetTester tester, {
      bool failBoth = false,
    }) async {
      await tester.binding.setSurfaceSize(const Size(420, 2000));
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      // The failure case reopens the same file afterwards, like the app.
      final file = failBoth
          ? File(
              '${Directory.systemTemp.createTempSync('kasho_reset').path}'
              '/kasho.db',
            )
          : null;
      KashoDatabase open() => file == null
          ? openTestDatabase()
          : KashoDatabase(NativeDatabase(file));
      final first = open();
      await tester.runAsync(() => _onboard(KashoServices(first)));
      if (failBoth) {
        // The wipe fails (a delete is refused inside its transaction)...
        await tester.runAsync(
          () => first.customStatement(
            'CREATE TRIGGER refuse_delete BEFORE DELETE ON transactions '
            "BEGIN SELECT RAISE(ABORT, 'busy'); END",
          ),
        );
      }
      opened = [];
      deletes = 0;
      captureCalls = [];
      keys = FakeBackupKeyBridge()..credential = 'password-manager-secret';
      // The app lock always tells the window its FLAG_SECURE choice.
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel(MethodChannelDocumentBridge.channelName),
        (call) async => null,
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel(MethodChannelDocumentBridge.channelName),
          null,
        ),
      );
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel(MethodChannelNotificationBridge.methodChannelName),
        (call) async {
          captureCalls.add(call.method);
          return null;
        },
      );
      // The live arrivals stream (EventChannel listen/cancel).
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel(MethodChannelNotificationBridge.eventChannelName),
        (call) async => null,
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel(MethodChannelNotificationBridge.eventChannelName),
          null,
        ),
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel(
            MethodChannelNotificationBridge.methodChannelName,
          ),
          null,
        ),
      );
      await tester.pumpWidget(
        KashoApp(
          firstPaymentGuide: false,
          openDatabase: () {
            final db = opened.isEmpty ? first : open();
            opened.add(db);
            return db;
          },
          deleteDatabase: () async {
            // ...and so does deleting the file.
            if (failBoth) throw const FileSystemException('locked');
            deletes++;
          },
          today: () => _today,
          backupKeyBridge: keys,
        ),
      );
      await settle(tester);
      expect(find.text('1 payment'), findsOneWidget, reason: 'home is up');
      expect(captureCalls, contains('pending'), reason: 'capture started');
      await tester.tap(find.byKey(const Key('open-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open-settings')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('cat-data')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('reset-kasho')));
      await tester.pumpAndSettle();
      expect(find.text('Erase everything?'), findsOneWidget);
      expect(
        find.textContaining('Every account, bill, goal, entry and setting'),
        findsOneWidget,
      );
    }

    testWidgets('holding to confirm wipes everything and lands on step 1', (
      tester,
    ) async {
      await openResetSheet(tester);
      keys.cacheValue = 'cached-secret';
      final hold = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('reset-hold'))),
      );
      await tester.pump(); // the hold starts on this frame
      await tester.pump(const Duration(milliseconds: 1700));
      await hold.up();
      await settle(tester);

      expect(find.text('Know what you can spend, every day.'), findsOneWidget);
      expect(find.byKey(const Key('setup-back')), findsNothing);
      expect(deletes, 1, reason: 'the file is deleted');
      expect(keys.cacheValue, isNull, reason: 'backup_key.enc is deleted');
      expect(
        keys.credential,
        'password-manager-secret',
        reason: 'the Password Manager key is left alone (ADR-0015)',
      );
      expect(
        captureCalls,
        contains('eraseAll'),
        reason: 'the notification queue is cleared too (B-34)',
      );
      expect(opened, hasLength(2), reason: 'a fresh database is opened');
      final fresh = KashoServices(opened.last);
      expect(
        await tester.runAsync(fresh.settings.load),
        isNull,
        reason: 'no profile',
      );
      await tester.runAsync(opened.last.close);
    });

    testWidgets('coming back to the app drains the capture queue again', (
      tester,
    ) async {
      await openResetSheet(tester);
      final before = captureCalls.where((c) => c == 'pending').length;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      expect(
        captureCalls.where((c) => c == 'pending').length,
        greaterThan(before),
      );
      await tester.pumpWidget(const SizedBox());
      await settle(tester);
      await tester.runAsync(opened.last.close);
    });

    testWidgets('when nothing could be erased, says so and keeps the data', (
      tester,
    ) async {
      await openResetSheet(tester, failBoth: true);
      final hold = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('reset-hold'))),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1700));
      await hold.up();
      await settle(tester);

      expect(find.text("Couldn't erase your data"), findsOneWidget);
      expect(
        captureCalls,
        isNot(contains('eraseAll')),
        reason: 'a failed erase keeps the pending alerts too',
      );
      expect(find.text('Know what you can spend, every day.'), findsNothing);
      expect(deletes, 0);

      await tester.tap(find.byKey(const Key('reset-failed-back')));
      await settle(tester);
      expect(
        find.text('1 payment'),
        findsOneWidget,
        reason: 'data still there',
      );
      await tester.pumpWidget(const SizedBox());
      await settle(tester);
    });

    testWidgets('letting go early or cancelling changes nothing', (
      tester,
    ) async {
      await openResetSheet(tester);
      // Let go halfway.
      final hold = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('reset-hold'))),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.text('Keep holding'), findsOneWidget);
      await hold.up();
      await tester.pumpAndSettle();
      expect(find.text('Erase everything?'), findsOneWidget, reason: 'open');

      await tester.tap(find.byKey(const Key('reset-cancel')));
      await tester.pumpAndSettle();
      expect(find.text('Erase everything?'), findsNothing);
      await tester.tap(find.byKey(const Key('settings-back')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-back')));
      await settle(tester);

      expect(find.text('1 payment'), findsOneWidget, reason: 'home, unchanged');
      expect(deletes, 0);
      expect(opened, hasLength(1));
      final services = KashoServices(opened.single);
      expect(await tester.runAsync(services.settings.load), isNotNull);
      expect(
        await tester.runAsync(services.settings.hideAmounts),
        isFalse,
        reason: 'settings kept',
      );
      await tester.pumpWidget(const SizedBox());
      await settle(tester);
    });
  });
}
