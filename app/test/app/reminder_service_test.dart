// WP 1e-03 reminders: exactly home's numbers. A morning reminder on
// Persona A's Dec 14 (golden ₹943) fixes today's limit once; home opened
// afterwards shows the same ₹943.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/home_controller.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/app/kasho_settings.dart';
import 'package:kasho/app/reminders/reminder_service.dart';
import 'package:kasho/app/reminders/reminder_settings.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/ledger/ledger.dart';
import 'package:kasho/domain/persona/persona.dart';
import 'package:kasho/domain/persona/reminder_lines.dart';
import 'package:kasho/platform/reminder_bridge.dart';

import '../data/support/fixtures.dart' show openTestDatabase;
import '../fixtures/persona_a.dart';

final class _FakeReminders implements ReminderBridge {
  final posted = <ReminderMessage>[];
  final scheduled = <(bool, int, int)>[];

  @override
  Future<bool> post({
    required String title,
    required String text,
    required String publicText,
  }) async {
    posted.add((title: title, text: text, publicText: publicText));
    return true;
  }

  @override
  Future<void> schedule({
    required bool enabled,
    required int morning,
    required int night,
  }) async => scheduled.add((enabled, morning, night));
}

void main() {
  late KashoDatabase db;
  late KashoServices services;
  const dec = PersonaA.dec;
  Money rs(int r) => Money.rupees(r);
  final dec14 = dec(14);

  final profile = KashoProfile(
    salaryDay: 5,
    expectedSalary: rs(78000),
    trackingStart: dec(5),
    firstCycleAlreadyPaid: false,
  );

  ReminderService service() => ReminderService(
    services: services,
    today: () => dec14,
    now: () => DateTime.utc(2026, 12, 14, 3),
  );

  setUp(() async {
    db = openTestDatabase();
    services = KashoServices(db);
    for (final a in PersonaA.accounts()) {
      await services.accounts.upsert(a);
    }
    for (final c in PersonaA.fixedCosts()) {
      await services.fixedCosts.upsert(c);
    }
    await services.goals.upsert(PersonaA.savingsGoal());
    await services.goals.upsert(PersonaA.nyeTripGoal());
    await services.settings.save(profile);
    // Amounts start hidden until the user shows them (UI-06).
    await services.settings.setHideAmounts(false);
    // A-15: salary Dec 5, ₹17,000 spent Dec 5–13, trip goal from Dec 14.
    final ledger = PersonaALedger()
      ..salary(dec(5))
      ..spendEveryDay(total: rs(17000), from: dec(5), through: dec(13));
    for (final t in ledger.transactions) {
      await services.transactions.upsert(t);
    }
  });
  tearDown(() => db.close());

  test('morning on Dec 14 says ₹943 and home then shows ₹943', () async {
    expect(await services.snapshots.allowanceFor(dec14), isNull);
    final m = await service().compute(ReminderKind.morning);
    expect(m!.text, 'Today you can spend ₹943.');
    expect(m.publicText, isNot(contains('₹')));
    expect(m.title, isNot(contains('₹')));
    expect(
      await services.snapshots.allowanceFor(dec14),
      rs(943),
      reason: 'the reminder was the first computation of the day',
    );

    final home = services.home(
      profile,
      today: () => dec14,
      now: () => DateTime.utc(2026, 12, 14, 9),
    );
    await home.refresh();
    final s = switch (home.state) {
      HomeReady(:final snapshot) => snapshot,
      final other => fail('not ready: $other'),
    };
    expect(s.day.allowance, rs(943));
    expect(s.limitDay.allowance, rs(943));
    home.dispose();
  });

  test('night after ₹300 spent: "Today you spent ₹300 of ₹943"', () async {
    await service().compute(ReminderKind.morning);
    await services.transactions.upsert(
      LedgerTransaction(
        id: 'night-300',
        accountId: PersonaA.hdfcId,
        amount: rs(300),
        direction: TxnDirection.debit,
        type: TxnType.spend,
        date: dec14,
        timestamp: DateTime.utc(2026, 12, 14, 13),
        source: TxnSource.manual,
      ),
    );
    final m = await service().compute(ReminderKind.night);
    expect(m!.text, startsWith('Today you spent ₹300 of ₹943.'));
    expect(m.publicText, isNot(contains('₹')));
    expect(await services.snapshots.allowanceFor(dec14), rs(943));
  });

  test('hidden amounts: no amount anywhere', () async {
    await services.settings.setHideAmounts(true);
    final morning = await service().compute(ReminderKind.morning);
    final night = await service().compute(ReminderKind.night);
    for (final m in [morning!, night!]) {
      expect('${m.title} ${m.text} ${m.publicText}', isNot(contains('₹')));
    }
  });

  test('Hinglish', () async {
    await services.settings.save(
      KashoProfile(
        salaryDay: 5,
        expectedSalary: rs(78000),
        trackingStart: dec(5),
        firstCycleAlreadyPaid: false,
        persona: const PersonaSettings(language: PurseLanguage.hinglish),
      ),
    );
    final m = await service().compute(ReminderKind.morning);
    expect(m!.text, 'Aaj aap ₹943 kharch kar sakte ho.');
  });

  test('off by default: nothing posted, alarms cancelled', () async {
    final bridge = _FakeReminders();
    expect(
      await services.settings.reminderSettings(),
      const ReminderSettings(),
    );
    expect(await service().run(ReminderKind.morning, bridge), isFalse);
    expect(bridge.posted, isEmpty);
    expect(bridge.scheduled, [(false, 8 * 60 + 30, 21 * 60 + 30)]);
    expect(
      await services.snapshots.allowanceFor(dec14),
      isNull,
      reason: 'no computation when reminders are off',
    );
  });

  test('on: posts home\'s number', () async {
    final bridge = _FakeReminders();
    await services.settings.setReminderSettings(
      const ReminderSettings(enabled: true),
    );
    expect(await service().run(ReminderKind.morning, bridge), isTrue);
    expect(bridge.posted.single.text, 'Today you can spend ₹943.');
    expect(bridge.scheduled, isEmpty);
  });

  test('the headless run opens, posts and closes', () async {
    final bridge = _FakeReminders();
    await services.settings.setReminderSettings(
      const ReminderSettings(enabled: true),
    );
    await runBackgroundReminder(
      kind: 'night',
      open: () async => null,
      bridge: bridge,
    );
    expect(bridge.posted, isEmpty, reason: 'no database yet: nothing');
    await runBackgroundReminder(
      kind: 'lunch',
      open: () async => fail('an unknown kind never opens the database'),
      bridge: bridge,
    );
    await runBackgroundReminder(
      kind: 'night',
      open: () async => throw StateError('locked'),
      bridge: bridge,
    );
    expect(bridge.posted, isEmpty);
  });

  test('settings round-trip and bad values fall back', () async {
    const s = ReminderSettings(enabled: true, morning: 7 * 60, night: 22 * 60);
    await services.settings.setReminderSettings(s);
    expect(await services.settings.reminderSettings(), s);
    expect(
      ReminderSettings.fromJson({
        'enabled': true,
        'morning': -1,
        'night': 9999,
      }),
      const ReminderSettings(enabled: true),
    );
    expect(ReminderSettings.fromJson('x'), const ReminderSettings());
    expect(formatClock(8 * 60 + 30), '8:30 AM');
    expect(formatClock(21 * 60 + 5), '9:05 PM');
    expect(formatClock(0), '12:00 AM');
    expect(ReminderKind.parse('night'), ReminderKind.night);
    expect(ReminderKind.parse(null), isNull);
  });
}
