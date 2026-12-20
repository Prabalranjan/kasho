// UI-04: AmountEntry rules and AmountKeypad behaviour (ui-direction §7.3).

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/theme/kasho_motion.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/persona/rupee_format.dart';
import 'package:kasho/features/inputs/inputs.dart';
import 'package:material_ui/material_ui.dart';

import 'haptics_probe.dart';

AmountEntry _type(String keys) {
  var e = AmountEntry.empty;
  for (final k in keys.split('')) {
    e = (k == '.' ? e.point() : e.digit(int.parse(k)))!;
  }
  return e;
}

Future<void> _press(WidgetTester tester, String keys) async {
  for (final k in keys.split('')) {
    final id = switch (k) {
      '.' => 'point',
      '<' => 'delete',
      _ => k,
    };
    KashoHaptics.reset();
    await tester.tap(find.byKey(ValueKey('kasho-key-$id')));
    await tester.pump();
  }
}

void main() {
  group('AmountEntry', () {
    test('builds ₹1,50,000 from "150000"', () {
      final e = _type('150000');
      expect(e.display, '1,50,000');
      expect(e.money, const Money.rupees(150000));
      expect(formatRupees(e.money), '₹1,50,000');
    });

    test('keeps paise exactly, up to two decimals', () {
      final e = _type('499.5');
      expect(e.display, '499.5');
      expect(e.money, const Money.paise(49950));
      expect(_type('499.05').money, const Money.paise(49905));
      expect(_type('499.05').digit(1), isNull, reason: '3rd decimal');
      expect(e.point(), isNull, reason: 'second point');
      expect(AmountEntry.empty.point()!.text, '0.');
    });

    test('rejects a 10th digit', () {
      final nine = _type('999999999');
      expect(nine.display, '99,99,99,999');
      expect(nine.digit(9), isNull);
      expect(nine.point()!.digit(5)!.money, const Money.paise(99999999950));
    });

    test('backspace removes the last key; nothing to remove → null', () {
      expect(_type('1500').backspace(), _type('150'));
      expect(_type('1.').backspace(), _type('1'));
      expect(_type('7').backspace(), AmountEntry.empty);
      expect(AmountEntry.empty.backspace(), isNull);
    });

    test('no leading zeros; empty shows 0 and is zero', () {
      expect(_type('0').digit(0), isNull);
      expect(_type('0').digit(5), _type('5'));
      expect(AmountEntry.empty.display, '0');
      expect(AmountEntry.empty.money, Money.zero);
    });

    test('fromMoney round-trips what people type', () {
      expect(AmountEntry.fromMoney(const Money.paise(49950)).text, '499.5');
      expect(AmountEntry.fromMoney(const Money.paise(49905)).text, '499.05');
      expect(AmountEntry.fromMoney(const Money.rupees(1500)).text, '1500');
      expect(AmountEntry.fromMoney(Money.zero), AmountEntry.empty);
      expect(AmountEntry.fromMoney(const Money.rupees(-5)), AmountEntry.empty);
    });

    test('a range is valid when highest ≥ lowest', () {
      const low = Money.rupees(8000);
      expect(
        const AmountRange(lowest: low, highest: Money.rupees(12000)).isValid,
        isTrue,
      );
      expect(const AmountRange(lowest: low, highest: low).isValid, isTrue);
      expect(
        const AmountRange(lowest: low, highest: Money.rupees(500)).isValid,
        isFalse,
      );
    });
  });

  group('AmountKeypad', () {
    testWidgets('typing 150000 shows ₹1,50,000 with a light haptic per key', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final haptics = recordHaptics(tester);
      final values = <Money>[];
      await pumpInApp(tester, AmountKeypad(onChanged: values.add));

      await _press(tester, '150000');
      await tester.pumpAndSettle();

      expect(values.last, const Money.rupees(150000));
      expect(find.bySemanticsLabel('Amount, ₹1,50,000'), findsOneWidget);
      expect(haptics, List.filled(6, 'HapticFeedbackType.lightImpact'));
      handle.dispose();
    });

    testWidgets('an invalid key shakes and plays no haptic', (tester) async {
      final haptics = recordHaptics(tester);
      final values = <Money>[];
      await pumpInApp(
        tester,
        AmountKeypad(
          initial: const Money.rupees(999999999),
          onChanged: values.add,
        ),
      );
      await tester.tap(find.byKey(const ValueKey('kasho-key-9')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));

      expect(values, isEmpty);
      expect(haptics, isEmpty);
      final shaken = tester.widgetList<Transform>(
        find.ancestor(
          of: find.text('99,99,99,999'),
          matching: find.byType(Transform),
        ),
      );
      expect(
        shaken.any((t) => t.transform.getTranslation().x.abs() > 0.5),
        isTrue,
      );
      await tester.pumpAndSettle();
    });

    testWidgets('reduced motion: an invalid key does not shake', (
      tester,
    ) async {
      await pumpInApp(tester, const AmountKeypad(), reduceMotion: true);
      await tester.tap(find.byKey(const ValueKey('kasho-key-delete')));
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('backspace and long-press clear', (tester) async {
      final values = <Money>[];
      await pumpInApp(tester, AmountKeypad(onChanged: values.add));
      await _press(tester, '12.5<');
      expect(values.last, const Money.rupees(12));
      await tester.longPress(find.byKey(const ValueKey('kasho-key-delete')));
      await tester.pumpAndSettle();
      expect(values.last, Money.zero);
    });

    testWidgets('a third decimal is rejected', (tester) async {
      final values = <Money>[];
      await pumpInApp(tester, AmountKeypad(onChanged: values.add));
      await _press(tester, '9.999');
      await tester.pumpAndSettle();
      expect(values.last, const Money.paise(999));
      expect(values, hasLength(4));
    });

    testWidgets('varies: "Up to" below "From" shows the validation', (
      tester,
    ) async {
      final ranges = <AmountRange>[];
      await pumpInApp(
        tester,
        AmountKeypad(allowRange: true, onRangeChanged: ranges.add),
      );
      await tester.tap(find.text('Varies'));
      await tester.pumpAndSettle();
      await _press(tester, '8000');
      await tester.tap(find.text('Up to'));
      await tester.pumpAndSettle();
      await _press(tester, '500');
      await tester.pumpAndSettle();

      expect(
        ranges.last,
        const AmountRange(
          lowest: Money.rupees(8000),
          highest: Money.rupees(500),
        ),
      );
      expect(ranges.last.isValid, isFalse);
      expect(find.text(amountRangeError), findsOneWidget);

      await _press(tester, '00');
      await tester.pumpAndSettle();
      expect(ranges.last.highest, const Money.rupees(50000));
      expect(ranges.last.isValid, isTrue);
      expect(find.text(amountRangeError), findsNothing);
    });

    testWidgets('keys and displays carry semantics labels', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpInApp(
        tester,
        const AmountKeypad(
          allowRange: true,
          initialRange: AmountRange(
            lowest: Money.rupees(8000),
            highest: Money.rupees(12000),
          ),
        ),
      );
      for (final label in ['0', '5', '9', 'Decimal point', 'Delete']) {
        expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
      }
      expect(find.bySemanticsLabel('From ₹8,000'), findsOneWidget);
      expect(find.bySemanticsLabel('Up to ₹12,000'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('lays out at 200% text scale in both modes', (tester) async {
      await pumpInApp(
        tester,
        const AmountKeypad(initial: Money.rupees(999999999), allowRange: true),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Varies'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('turning range mode off falls back to one amount', (
    tester,
  ) async {
    Money? fixed;
    Widget keypad({required bool range}) => MaterialApp(
      home: Scaffold(
        body: AmountKeypad(
          allowRange: range,
          initialRange: const AmountRange(
            lowest: Money.rupees(800),
            highest: Money.rupees(1200),
          ),
          onChanged: (m) => fixed = m,
        ),
      ),
    );
    await tester.pumpWidget(keypad(range: true));
    await tester.pumpWidget(keypad(range: false));
    await tester.pump();
    expect(fixed, const Money.rupees(1200));
    expect(find.text('Up to'), findsNothing);
  });
}
