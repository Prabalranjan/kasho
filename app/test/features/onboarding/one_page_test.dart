// UI-06 item 2: every setup step and sheet fits one page, also with the
// keyboard open, on a small phone (360×740) and the S26 Ultra (412×915).

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/app/onboarding.dart';
import 'package:kasho/app/theme/kasho_theme.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/features/onboarding/companion/companion_setup.dart';
import 'package:kasho/features/onboarding/companion/setup_draft.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/support/fixtures.dart' show openTestDatabase;
import '../screen.dart';

void main() {
  late KashoDatabase db;

  setUpAll(loadKashoFonts);
  setUp(() => db = openTestDatabase());
  tearDown(() => db.close());

  Future<void> pumpSetup(WidgetTester tester, Screen screen) async {
    screen.apply(tester);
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
  }

  Future<void> next(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('setup-continue')));
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String digits) async {
    for (final d in digits.split('')) {
      await tester.tap(find.byKey(ValueKey('kasho-key-$d')).first);
      await tester.pump();
    }
  }

  for (final screen in Screen.all) {
    testWidgets('${screen.name}: name step with the keyboard open fits', (
      tester,
    ) async {
      await pumpSetup(tester, screen);
      await next(tester); // welcome
      screen.openKeyboard(tester);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'no overflow');
      expectOnScreen(tester, find.byKey(const Key('setup-name')), screen);
      expectOnScreen(tester, find.byKey(const Key('setup-continue')), screen);
      expect(
        find.byKey(const Key('setup-voice')),
        findsNothing,
        reason: 'the voice line folds away while typing',
      );
      expect(find.text('What should we call you?'), findsOneWidget);
    });

    testWidgets('${screen.name}: every step fits without scrolling', (
      tester,
    ) async {
      await pumpSetup(tester, screen);
      Future<void> check(String step) async {
        expect(tester.takeException(), isNull, reason: '$step overflow');
        expectOnScreen(
          tester,
          find.byKey(const Key('setup-continue')),
          screen,
          reason: step,
        );
      }

      await check('welcome');
      await next(tester);
      await tester.enterText(find.byKey(const Key('setup-name')), 'Asha');
      await check('name');
      await next(tester);
      await check('birthday');
      await tester.tap(find.byKey(const Key('setup-skip')));
      await tester.pumpAndSettle();
      await check('salary');
      expectOnScreen(tester, find.byKey(const ValueKey('kasho-key-0')), screen);
      await type(tester, '78000');
      await next(tester);
      await check('salary day');
      await next(tester);
      await tester.tap(find.byKey(const Key('arrived-yes')));
      await tester.pump();
      await check('arrived');
      await next(tester);
      await check('bank');
      expectOnScreen(tester, find.byKey(const ValueKey('kasho-key-0')), screen);
      await type(tester, '95000');
      await next(tester);
      await check('cash');
      await next(tester);
      await tester.tap(find.byKey(const Key('card-yes')));
      await tester.pumpAndSettle();
      await check('card');
      await next(tester);
      await check('card owed');
      expectOnScreen(tester, find.byKey(const ValueKey('kasho-key-0')), screen);
      await next(tester);
      await check('card due');
      await next(tester);
      await check('bills');
      await tester.tap(find.byKey(const Key('setup-skip')));
      await tester.pumpAndSettle();
      await check('savings');
      expectOnScreen(tester, find.byKey(const ValueKey('kasho-key-0')), screen);
      await next(tester);
      await check('voice');
      await next(tester);
      expect(find.text('Check the details'), findsOneWidget);
      await check('review');
    });

    testWidgets('${screen.name}: bill sheet name page with the keyboard', (
      tester,
    ) async {
      screen.apply(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: KashoTheme.dark,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => BillSheet(
                      initial: DraftBill(
                        name: '',
                        amount: Money.zero,
                        dueDay: 5,
                      ),
                    ),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      screen.openKeyboard(tester);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expectOnScreen(tester, find.byKey(const Key('bill-sheet-name')), screen);
      expectOnScreen(tester, find.byKey(const Key('bill-sheet-save')), screen);
      await tester.enterText(find.byKey(const Key('bill-sheet-name')), 'Rent');
      await tester.pump();
      screen.closeKeyboard(tester);
      await tester.tap(find.byKey(const Key('bill-sheet-save')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'amount page fits');
      expectOnScreen(tester, find.byKey(const ValueKey('kasho-key-0')), screen);
      expectOnScreen(tester, find.byKey(const Key('bill-sheet-save')), screen);
      await tester.tap(find.text('Varies'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'range page fits');
      expectOnScreen(tester, find.byKey(const Key('bill-sheet-save')), screen);
    });
  }

  test('setup answers still produce a valid profile', () async {
    final draft = SetupDraft()
      ..salary = const Money.rupees(78000)
      ..salaryArrived = true
      ..bankBalance = const Money.rupees(95000);
    expect(draft.toAnswers(), isA<OnboardingAnswers>());
  });
}
