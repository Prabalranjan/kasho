// Code review of WP 1b-UI-07: the home sheets (breakdown, review choice,
// line-item details).

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/capture/capture_review_controller.dart';
import 'package:kasho/app/home_controller.dart';
import 'package:kasho/app/home_view.dart';
import 'package:kasho/app/theme/kasho_theme.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/budget/budget_engine.dart';
import 'package:kasho/domain/budget/cycle.dart';
import 'package:kasho/domain/ledger/ledger.dart';
import 'package:kasho/features/common/components/components.dart';
import 'package:kasho/features/home/home_sheets.dart';
import 'package:material_ui/material_ui.dart';

import '../../capture/support.dart';
import 'home_support.dart';

Future<void> _pump(WidgetTester tester, Widget sheet) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: KashoTheme.dark,
      home: Scaffold(body: sheet),
    ),
  );
  await tester.pump();
}

final _debit = LedgerTransaction(
  id: 'd1',
  accountId: 'hdfc',
  amount: const Money.rupees(12000),
  direction: TxnDirection.debit,
  type: TxnType.spend,
  date: CalendarDate(2026, 12, 15),
  timestamp: DateTime(2026, 12, 15, 10),
  source: TxnSource.notification,
  status: TxnStatus.needsReview,
);

FixedCost _bill(String id, String name) => FixedCost(
  id: id,
  name: name,
  minAmount: const Money.rupees(12000),
  maxAmount: const Money.rupees(12000),
  dueDayOfMonth: 5,
);

VoidCallback? _save(WidgetTester tester) => tester
    .widget<PrimaryButton>(find.byKey(const Key('review-save')))
    .onPressed;

void main() {
  testWidgets('review finding 4: a negative carry-over reads −₹X', (
    tester,
  ) async {
    await calmHome(tester);
    final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
    final home = h.services.home(
      captureProfile(),
      today: () => homeToday,
      now: () => DateTime(2026, 12, 15, 18),
    );
    await tester.runAsync(home.refresh);
    final s = (home.state as HomeReady).snapshot;
    final b = s.budget;
    final snapshot = HomeSnapshot(
      today: s.today,
      cycle: s.cycle,
      day: s.day,
      mood: s.mood,
      greeting: s.greeting,
      pendingLeftovers: const [],
      entries: const [],
      budget: CycleBudget(
        cycle: b.cycle,
        asOf: b.asOf,
        income: b.income,
        carriedOver: const Money.rupees(-1200),
        fixedCostReserve: b.fixedCostReserve,
        openingLiabilities: b.openingLiabilities,
        goalPlan: b.goalPlan,
        freePool: b.freePool,
        netSpend: b.netSpend,
        goalOverflow: b.goalOverflow,
        extraGoalSaving: b.extraGoalSaving,
        releasedGoalSurplus: b.releasedGoalSurplus,
        releasedByGoal: b.releasedByGoal,
        remaining: b.remaining,
        truthCheck: b.truthCheck,
      ),
    );
    await _pump(
      tester,
      AllowanceBreakdownSheet(snapshot: snapshot, hidden: false),
    );
    expect(find.text('−₹1,200'), findsOneWidget);
    expect(find.textContaining('+-'), findsNothing);
    expect(find.textContaining('+−'), findsNothing);
    home.dispose();
    await tester.runAsync(h.close);
  });

  group('review finding 6: a bill answer needs a bill', () {
    testWidgets('Save waits until a bill is picked', (tester) async {
      await calmHome(tester);
      await _pump(
        tester,
        ReviewChoiceSheet(
          item: ReviewItem(transaction: _debit),
          accounts: const [],
          bills: [_bill('emi', 'Home loan EMI'), _bill('rent', 'Rent')],
        ),
      );
      await tester.tap(find.text(ReviewChoice.bill.label));
      await tester.pump();
      expect(_save(tester), isNull, reason: 'no bill picked yet');
      await tester.tap(find.text('Rent'));
      await tester.pump();
      expect(_save(tester), isNotNull);
    });

    testWidgets('the only bill is picked for you', (tester) async {
      await calmHome(tester);
      await _pump(
        tester,
        ReviewChoiceSheet(
          item: ReviewItem(transaction: _debit),
          accounts: const [],
          bills: [_bill('emi', 'Home loan EMI')],
        ),
      );
      await tester.tap(find.text(ReviewChoice.bill.label));
      await tester.pump();
      expect(_save(tester), isNotNull);
    });

    testWidgets('no bills: a bill answer cannot be saved', (tester) async {
      await calmHome(tester);
      await _pump(
        tester,
        ReviewChoiceSheet(
          item: ReviewItem(transaction: _debit),
          accounts: const [],
          bills: const [],
        ),
      );
      await tester.tap(find.text(ReviewChoice.bill.label));
      await tester.pump();
      expect(_save(tester), isNull);
      expect(find.byKey(const Key('review-no-bills')), findsOneWidget);
    });
  });

  testWidgets('review finding 3: the details never pair a date with '
      "another day's time", (tester) async {
    await calmHome(tester);
    final txn = LedgerTransaction(
      id: 'x',
      accountId: 'hdfc',
      amount: const Money.rupees(90),
      direction: TxnDirection.debit,
      type: TxnType.spend,
      date: CalendarDate(2026, 12, 13),
      timestamp: DateTime(2026, 12, 15, 9, 30),
      source: TxnSource.notification,
      merchant: 'LATE SHOP',
    );
    final [entry] = buildDayEntries(
      [txn],
      prints: const {},
      accountNames: const {'hdfc': 'HDFC Salary'},
    );
    await _pump(tester, EntryDetailSheet(entry: entry, hidden: false));
    expect(find.textContaining('13 Dec, 9:30 AM'), findsNothing);
    expect(find.text('13 Dec'), findsOneWidget);
    expect(find.text('15 Dec, 9:30 AM'), findsOneWidget, reason: 'alert time');
  });
}
