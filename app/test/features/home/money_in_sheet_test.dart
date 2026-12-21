// CEO ruling B-90: where an extra money in goes. The sheet pops the part
// kept for spending.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/home_controller.dart';
import 'package:kasho/app/theme/kasho_theme.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/ledger/ledger.dart';
import 'package:kasho/features/common/components/components.dart';
import 'package:kasho/features/home/money_in_sheet.dart';
import 'package:material_ui/material_ui.dart';

final _bonus = LedgerTransaction(
  id: 'bonus',
  accountId: 'hdfc',
  amount: const Money.rupees(5000),
  direction: TxnDirection.credit,
  type: TxnType.income,
  date: CalendarDate(2026, 12, 14),
  timestamp: DateTime(2026, 12, 14, 10),
  source: TxnSource.manual,
);

void main() {
  Money? popped;
  var closed = false;

  Future<void> open(
    WidgetTester tester, {
    Money? forSpending,
    bool hidden = false,
  }) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    popped = null;
    closed = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: KashoTheme.dark,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                popped = await showKashoSheet<Money>(
                  context: context,
                  builder: (_) => MoneyInSheet(
                    question: MoneyInQuestion(
                      entry: _bonus,
                      goalsTake: const Money.rupees(2246),
                      forSpending: forSpending,
                    ),
                    hidden: hidden,
                  ),
                );
                closed = true;
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> done(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('money-in-done')));
    await tester.pumpAndSettle();
    expect(closed, isTrue);
  }

  testWidgets('says how far behind goals are; goals first keeps nothing '
      'for spending', (tester) async {
    await open(tester);
    expect(find.textContaining('₹2,246 behind'), findsOneWidget);
    await done(tester);
    expect(popped, Money.zero);
  });

  testWidgets('all to spending keeps the whole ₹5,000', (tester) async {
    await open(tester);
    await tester.tap(find.text('All to spending'));
    await tester.pumpAndSettle();
    await done(tester);
    expect(popped, const Money.rupees(5000));
  });

  testWidgets('choose starts at what goals need and shows the keypad', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('Choose'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('money-in-keypad')), findsOneWidget);
    await done(tester);
    // ₹2,246 to goals, ₹2,754 kept for spending.
    expect(popped, const Money.rupees(2754));
  });

  testWidgets('reopened later: the earlier answer is selected', (
    tester,
  ) async {
    await open(tester, forSpending: const Money.rupees(5000));
    await done(tester);
    expect(popped, const Money.rupees(5000));
    await open(tester, forSpending: const Money.rupees(4000));
    expect(find.byKey(const Key('money-in-keypad')), findsOneWidget);
    await done(tester);
    expect(popped, const Money.rupees(4000));
  });

  testWidgets('amounts stay hidden while Hide amounts is on', (tester) async {
    await open(tester, hidden: true);
    expect(find.textContaining('₹2,246'), findsNothing);
    expect(find.textContaining('••••'), findsOneWidget);
  });
}
