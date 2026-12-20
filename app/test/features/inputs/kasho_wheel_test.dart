// UI-04: KashoWheel haptics, throttle, tap, looping and semantics
// (ui-direction §7.1).

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/theme/kasho_motion.dart';
import 'package:kasho/app/theme/kasho_theme.dart';
import 'package:kasho/features/inputs/inputs.dart';
import 'package:material_ui/material_ui.dart';

import 'haptics_probe.dart';

FixedExtentScrollController _controller(WidgetTester tester) =>
    tester
            .widget<ListWheelScrollView>(find.byType(ListWheelScrollView))
            .controller!
        as FixedExtentScrollController;

void main() {
  final days = [for (var d = 1; d <= 31; d++) d];

  Future<List<int>> pumpWheel(
    WidgetTester tester, {
    bool looping = false,
    int initialIndex = 0,
    double textScale = 1,
    ThemeData? theme,
  }) async {
    final changes = <int>[];
    await pumpInApp(
      tester,
      KashoWheel<int>(
        items: days,
        initialIndex: initialIndex,
        looping: looping,
        labelOf: (d) => '$d',
        semanticLabel: 'Day of month',
        semanticValueOf: RoughDate.ordinal,
        onChanged: changes.add,
      ),
      textScale: textScale,
      theme: theme,
    );
    return changes;
  }

  testWidgets('plays one selection haptic per item change', (tester) async {
    final haptics = recordHaptics(tester);
    final changes = await pumpWheel(tester);

    for (final i in [1, 2, 3]) {
      KashoHaptics.reset();
      _controller(tester).jumpToItem(i);
      await tester.pump();
    }

    expect(changes, [2, 3, 4]);
    expect(haptics, List.filled(3, 'HapticFeedbackType.selectionClick'));
  });

  testWidgets('a fast fling is throttled to one haptic per 35 ms', (
    tester,
  ) async {
    final haptics = recordHaptics(tester);
    final changes = await pumpWheel(tester);

    // Three items passed in the same instant: three changes, one buzz.
    _controller(tester)
      ..jumpToItem(1)
      ..jumpToItem(2)
      ..jumpToItem(3);
    await tester.pump();

    expect(changes, [2, 3, 4]);
    expect(haptics, ['HapticFeedbackType.selectionClick']);
  });

  testWidgets('tapping a row below the centre animates to it', (tester) async {
    final changes = await pumpWheel(tester, initialIndex: 4);
    await tester.tap(find.text('7'));
    await tester.pumpAndSettle();
    expect(changes.last, 7);
    expect(_controller(tester).selectedItem, 6);
  });

  testWidgets('looping wheels wrap from the first item to the last', (
    tester,
  ) async {
    final changes = await pumpWheel(tester, looping: true);
    _controller(tester).jumpToItem(-1);
    await tester.pump();
    expect(changes, [31]);
  });

  testWidgets('animateToIndex takes the short way round when looping', (
    tester,
  ) async {
    final key = GlobalKey<KashoWheelState<int>>();
    final changes = <int>[];
    await pumpInApp(
      tester,
      KashoWheel<int>(
        key: key,
        items: days,
        looping: true,
        labelOf: (d) => '$d',
        onChanged: changes.add,
      ),
      reduceMotion: true,
    );
    await key.currentState!.animateToIndex(30);
    await tester.pump();
    expect(key.currentState!.selectedIndex, 30);
    expect(_controller(tester).selectedItem, -1);
    expect(changes, [31]);
  });

  testWidgets('semantics are adjustable with spoken ordinals', (tester) async {
    final handle = tester.ensureSemantics();
    final changes = await pumpWheel(tester, initialIndex: 4);

    final node = tester.getSemantics(find.bySemanticsLabel('Day of month'));
    expect(node.value, '5th');
    expect(node.increasedValue, '6th');
    expect(node.decreasedValue, '4th');
    expect(node.getSemanticsData().hasAction(SemanticsAction.increase), isTrue);

    tester.semantics.performAction(
      find.semantics.byLabel('Day of month'),
      SemanticsAction.increase,
    );
    await tester.pumpAndSettle();
    expect(changes.last, 6);
    handle.dispose();
  });

  testWidgets('a finite wheel cannot decrease past its first item', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpWheel(tester);
    final node = tester.getSemantics(find.bySemanticsLabel('Day of month'));
    expect(
      node.getSemanticsData().hasAction(SemanticsAction.decrease),
      isFalse,
    );
    expect(node.decreasedValue, isEmpty);
    handle.dispose();
  });

  testWidgets('renders at 200% text scale and in dark theme', (tester) async {
    await pumpWheel(tester, textScale: 2, theme: KashoTheme.dark);
    expect(tester.takeException(), isNull);
    expect(find.byType(KashoWheelBand), findsOneWidget);
  });
}
