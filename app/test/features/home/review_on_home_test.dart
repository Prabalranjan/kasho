// WP 1b-UI-07 item 3: captured items are reviewed on home, not in
// Settings (ui-direction v3 §5).

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/domain/ledger/ledger.dart';
import 'package:kasho/features/common/voice.dart';
import 'package:material_ui/material_ui.dart';

import 'home_support.dart';

Finder _inReview(String text) => find.descendant(
  of: find.byKey(const Key('review-section')),
  matching: find.text(text),
);

void main() {
  testWidgets('home lists waiting items with a count; swipe right confirms', (
    tester,
  ) async {
    await calmHome(tester);
    final h = await seedCaptures(tester);
    final home = await pumpHome(tester, h);

    expect(find.byKey(const Key('review-section')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('review-count')),
        matching: find.text('2'),
      ),
      findsOneWidget,
    );
    expect(_inReview('SAMPLE RESTAURANT'), findsOneWidget);
    expect(_inReview('Which account was this?'), findsOneWidget);
    expect(_inReview('Priya'), findsOneWidget);

    await tester.drag(_inReview('SAMPLE RESTAURANT'), const Offset(600, 0));
    await settleHome(tester);
    expect(_inReview('SAMPLE RESTAURANT'), findsNothing);
    final txns = await tester.runAsync(h.all);
    expect(
      txns!.firstWhere((t) => t.merchant == 'SAMPLE RESTAURANT').status,
      TxnStatus.confirmed,
    );
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('tap: change the type and the account in a sheet', (
    tester,
  ) async {
    await calmHome(tester);
    final h = await seedCaptures(tester);
    final home = await pumpHome(tester, h);

    await tester.tap(_inReview('Priya'));
    await settleHome(tester);
    expect(find.text('Repayment of money I lent'), findsOneWidget);
    await tester.tap(find.text('Repayment of money I lent'));
    await tester.pump();
    await tester.tap(find.text('TMB').last);
    await tester.pump();
    await tester.tap(find.byKey(const Key('review-save')));
    await settleHome(tester);

    expect(_inReview('Priya'), findsNothing);
    final txns = await tester.runAsync(h.all);
    final t = txns!.firstWhere((t) => t.merchant == 'Priya');
    expect(
      (t.type, t.accountId, t.status),
      (TxnType.lentRepaid, 'tmb', TxnStatus.confirmed),
    );
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('swipe left ignores; the section goes when nothing waits', (
    tester,
  ) async {
    await calmHome(tester);
    final h = await seedCaptures(tester);
    final home = await pumpHome(tester, h);

    await tester.drag(_inReview('Priya'), const Offset(-600, 0));
    await settleHome(tester);
    await tester.drag(_inReview('SAMPLE RESTAURANT'), const Offset(-600, 0));
    await settleHome(tester);
    expect(find.byKey(const Key('review-section')), findsNothing);
    final txns = await tester.runAsync(h.all);
    expect(txns!.every((t) => t.status == TxnStatus.ignored), isTrue);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('amounts in the review list follow the privacy mask', (
    tester,
  ) async {
    await calmHome(tester);
    final h = await seedCaptures(tester);
    final home = await pumpHome(tester, h, hidden: true);
    expect(_inReview('−₹480'), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const Key('review-section')),
        matching: find.textContaining(amountMask),
      ),
      findsWidgets,
    );
    home.dispose();
    await tester.runAsync(h.close);
  });
}
