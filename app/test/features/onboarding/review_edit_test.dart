// UI-06 item 3: a step opened from the review saves straight back to it.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/app/theme/kasho_theme.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/features/onboarding/companion/companion_setup.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/support/fixtures.dart' show openTestDatabase;
import '../screen.dart';

void main() {
  late KashoDatabase db;

  setUpAll(loadKashoFonts);
  setUp(() => db = openTestDatabase());
  tearDown(() => db.close());

  Future<void> next(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('setup-continue')));
    await tester.pumpAndSettle();
  }

  Future<void> skip(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('setup-skip')));
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String digits) async {
    for (final d in digits.split('')) {
      await tester.tap(find.byKey(ValueKey('kasho-key-$d')).first);
      await tester.pump();
    }
  }

  String buttonLabel(WidgetTester tester) =>
      tester.getSemantics(find.byKey(const Key('setup-continue'))).label;

  Future<void> toReview(WidgetTester tester) async {
    Screen.s26.apply(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: KashoTheme.dark,
        home: CompanionSetup(
          services: KashoServices(db),
          today: () => CalendarDate(2026, 12, 1),
          onDone: (_, _) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await next(tester); // welcome
    await next(tester); // name
    await skip(tester); // birthday
    await type(tester, '78000');
    await next(tester); // salary
    await next(tester); // salary day
    await tester.tap(find.byKey(const Key('arrived-yes')));
    await tester.pump();
    await next(tester); // arrived
    await type(tester, '95000');
    await next(tester); // bank
    await skip(tester); // cash
    await tester.tap(find.byKey(const Key('card-no')));
    await tester.pump();
    await next(tester); // card
    await skip(tester); // bills
    await skip(tester); // savings
    await next(tester); // voice
    expect(find.text('Check the details'), findsOneWidget);
  }

  Future<void> openRow(WidgetTester tester, String step) async {
    final row = find.byKey(Key('review-$step'));
    await tester.ensureVisible(row);
    await tester.tap(row);
    await tester.pumpAndSettle();
  }

  testWidgets('Save on an edited step returns to the review', (tester) async {
    await toReview(tester);
    await openRow(tester, 'salary');
    expect(find.text('Monthly salary'), findsOneWidget);
    expect(buttonLabel(tester), 'Save');
    await tester.tap(find.byKey(const ValueKey('kasho-key-0')));
    await tester.pump();
    await next(tester);
    expect(find.text('Check the details'), findsOneWidget, reason: 'back');
    expect(find.text('₹7,80,000'), findsOneWidget, reason: 'edit kept');
  });

  testWidgets('Back on an edited step returns to the review', (tester) async {
    await toReview(tester);
    await openRow(tester, 'cash');
    expect(find.text('Cash in your wallet'), findsOneWidget);
    await tester.tap(find.byKey(const Key('setup-back')));
    await tester.pumpAndSettle();
    expect(find.text('Check the details'), findsOneWidget);
  });

  testWidgets('Back after clearing an answer undoes the edit', (tester) async {
    await toReview(tester);
    await openRow(tester, 'salary');
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.byKey(const ValueKey('kasho-key-delete')));
      await tester.pump();
    }
    await tester.tap(find.byKey(const Key('setup-back')));
    await tester.pumpAndSettle();
    expect(find.text('Check the details'), findsOneWidget);
    expect(find.text('₹78,000'), findsOneWidget, reason: 'old salary kept');
  });

  testWidgets('Back after switching the card to Yes undoes it (the '
      'follow-ups were never asked)', (tester) async {
    await toReview(tester);
    await openRow(tester, 'card');
    await tester.tap(find.byKey(const Key('card-yes')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('setup-back')));
    await tester.pumpAndSettle();
    expect(find.text('Check the details'), findsOneWidget);
    expect(find.textContaining('owed'), findsNothing, reason: 'still no card');
  });

  testWidgets('a card added from the review asks its follow-ups, then '
      'returns', (tester) async {
    await toReview(tester);
    await openRow(tester, 'card');
    await tester.tap(find.byKey(const Key('card-yes')));
    await tester.pumpAndSettle();
    expect(buttonLabel(tester), 'Continue');
    await next(tester);
    expect(find.text('Owed on the card'), findsOneWidget);
    await type(tester, '3100');
    await next(tester);
    expect(find.text('Card bill due'), findsOneWidget);
    expect(buttonLabel(tester), 'Save');
    await next(tester);
    expect(find.text('Check the details'), findsOneWidget);
    expect(find.textContaining('₹3,100 owed'), findsOneWidget);
  });
}
