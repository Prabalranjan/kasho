// UI-04: RoughDate mapping/clamping and RoughDatePicker modes
// (ui-direction §7.2, §8.1).

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/theme/kasho_motion.dart';
import 'package:kasho/features/inputs/inputs.dart';
import 'package:material_ui/material_ui.dart';

import 'haptics_probe.dart';

void main() {
  group('RoughDate', () {
    test('rough parts map to days 5 / 15 / 25', () {
      expect(RoughDate.rough(DayPrecision.early).day, 5);
      expect(RoughDate.rough(DayPrecision.mid).day, 15);
      expect(RoughDate.rough(DayPrecision.late).day, 25);
      expect(RoughDate.rough(DayPrecision.late).isRough, isTrue);
      expect(
        () => RoughDate.dayForPart(DayPrecision.exact),
        throwsArgumentError,
      );
    });

    test('day 31 clamps to the month end, leap years included', () {
      expect(RoughDate.clampDay(31, year: 2027, month: 2), 28);
      expect(RoughDate.clampDay(31, year: 2028, month: 2), 29);
      expect(RoughDate.clampDay(31, year: 2100, month: 2), 28);
      expect(RoughDate.clampDay(31, year: 2026, month: 4), 30);
      expect(RoughDate.clampDay(31, year: 2026, month: 12), 31);
      expect(RoughDate.clampDay(15, year: 2027, month: 2), 15);
      expect(const RoughDate.exact(30).dayIn(2028, 2), 29);
      expect(RoughDate.maxDaysIn(2), 29);
    });

    test('labels use ordinals, month names and a tilde when rough', () {
      expect(const RoughDate.exact(5).label, '5th');
      expect(const RoughDate.exact(5, month: 3).label, '5 Mar');
      expect(RoughDate.rough(DayPrecision.early).label, '~early month');
      expect(RoughDate.rough(DayPrecision.mid, month: 3).label, '~mid-March');
      expect(
        RoughDate.rough(DayPrecision.late, month: 12).label,
        '~late December',
      );
      expect([1, 2, 3, 4, 11, 12, 13, 21, 22, 23, 31].map(RoughDate.ordinal), [
        '1st',
        '2nd',
        '3rd',
        '4th',
        '11th',
        '12th',
        '13th',
        '21st',
        '22nd',
        '23rd',
        '31st',
      ]);
    });

    test('value equality', () {
      expect(
        RoughDate.rough(DayPrecision.mid, month: 3),
        const RoughDate(month: 3, day: 15, precision: DayPrecision.mid),
      );
      expect(
        const RoughDate.exact(15),
        isNot(RoughDate.rough(DayPrecision.mid)),
      );
    });
  });

  group('RoughDatePicker', () {
    Future<List<RoughDate>> pumpPicker(
      WidgetTester tester, {
      RoughDateKind kind = RoughDateKind.monthly,
      RoughDate? initial,
      double textScale = 1,
    }) async {
      final values = <RoughDate>[];
      await pumpInApp(
        tester,
        RoughDatePicker(kind: kind, initial: initial, onChanged: values.add),
        textScale: textScale,
      );
      return values;
    }

    testWidgets('monthly: Roughly → Late gives day 25, precision late', (
      tester,
    ) async {
      final haptics = recordHaptics(tester);
      final values = await pumpPicker(tester);
      expect(find.text('1st'), findsOneWidget);

      await tester.tap(find.text('Roughly'));
      await tester.pumpAndSettle();
      expect(values.last, RoughDate.rough(DayPrecision.mid));

      KashoHaptics.reset();
      await tester.tap(find.text('Late'));
      await tester.pumpAndSettle();
      expect(values.last, RoughDate.rough(DayPrecision.late));
      expect(values.last.day, 25);
      expect(find.text('~late month'), findsOneWidget);
      expect(haptics, everyElement('HapticFeedbackType.selectionClick'));
      expect(haptics, hasLength(2));
    });

    testWidgets('monthly exact: the day wheel reports the day', (tester) async {
      final values = await pumpPicker(
        tester,
        initial: const RoughDate.exact(10),
      );
      final wheel = tester.widget<ListWheelScrollView>(
        find.byType(ListWheelScrollView),
      );
      (wheel.controller! as FixedExtentScrollController).jumpToItem(30);
      await tester.pumpAndSettle();
      expect(values.last, const RoughDate.exact(31));
      expect(
        find.text('In shorter months, this is the last day.'),
        findsOneWidget,
      );
    });

    testWidgets('yearly exact: 31 Jan → Feb clamps the day to 29', (
      tester,
    ) async {
      final values = await pumpPicker(
        tester,
        kind: RoughDateKind.yearly,
        initial: const RoughDate.exact(31, month: 1),
      );
      expect(find.text('31 Jan'), findsOneWidget);
      final month = tester
          .widgetList<ListWheelScrollView>(find.byType(ListWheelScrollView))
          .first;
      unawaited(
        (month.controller! as FixedExtentScrollController).animateToItem(
          1,
          duration: const Duration(milliseconds: 200),
          curve: Curves.linear,
        ),
      );
      await tester.pumpAndSettle();
      expect(values.last, const RoughDate.exact(29, month: 2));
      expect(find.text('29 Feb'), findsOneWidget);
      // The day wheel itself rolled back to 29.
      final day = tester
          .widgetList<ListWheelScrollView>(find.byType(ListWheelScrollView))
          .last;
      expect(
        (day.controller! as FixedExtentScrollController).selectedItem % 31,
        28,
      );
    });

    testWidgets('yearly rough: month wheel plus Early/Mid/Late chips', (
      tester,
    ) async {
      final values = await pumpPicker(
        tester,
        kind: RoughDateKind.yearly,
        initial: RoughDate.rough(DayPrecision.mid, month: 3),
      );
      expect(find.text('~mid-March'), findsOneWidget);
      expect(find.byType(ListWheelScrollView), findsOneWidget);
      await tester.tap(find.text('Early'));
      await tester.pumpAndSettle();
      expect(values.last, RoughDate.rough(DayPrecision.early, month: 3));
    });

    testWidgets('chips and segments carry semantics labels', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpPicker(tester, initial: RoughDate.rough(DayPrecision.mid));
      expect(find.bySemanticsLabel('Early, days 1–10'), findsOneWidget);
      expect(find.bySemanticsLabel('Mid, days 11–20'), findsOneWidget);
      expect(find.bySemanticsLabel('Late, days 21–end'), findsOneWidget);
      final mid = tester.getSemantics(find.bySemanticsLabel('Mid, days 11–20'));
      expect(mid, isSemantics(isSelected: true, isButton: true));
      handle.dispose();
    });

    testWidgets('lays out at 200% text scale (chips stack)', (tester) async {
      await pumpPicker(
        tester,
        kind: RoughDateKind.yearly,
        initial: RoughDate.rough(DayPrecision.late, month: 6),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      final early = tester.getCenter(find.text('Early'));
      final late = tester.getCenter(find.text('Late'));
      expect(late.dy, greaterThan(early.dy));
    });
  });
}
