// Home-screen widgets (WP 1g-03, CEO 2026-12-21): display data and sync.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/demo/demo_seed.dart';
import 'package:kasho/app/home_controller.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/app/widgets/home_widget_data.dart';
import 'package:kasho/app/widgets/home_widget_publisher.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/persona/rupee_format.dart';
import 'package:kasho/platform/widget_bridge.dart';

import '../../data/support/fixtures.dart' show openTestDatabase;

final class _FakeBridge implements HomeWidgetBridge {
  final sent = <Map<String, Object?>>[];

  @override
  Future<void> update(Map<String, Object?> data) async => sent.add(data);

  @override
  Future<String?> takeLaunchAction() async => null;
}

void main() {
  late KashoDatabase db;
  late KashoServices services;

  setUp(() {
    db = openTestDatabase();
    services = KashoServices(db);
  });
  tearDown(() => db.close());

  Future<(HomeController, HomeSnapshot)> homeOn(CalendarDate today) async {
    await seedDemo(services, today: today);
    final profile = (await services.settings.load())!;
    final home = services.home(profile, today: () => today);
    addTearDown(home.dispose);
    await home.refresh();
    return (home, (home.state as HomeReady).snapshot);
  }

  test('amounts are hidden unless shown; the tank level always is', () async {
    final (_, s) = await homeOn(CalendarDate(2026, 12, 24));
    final hidden = homeWidgetData(s, showAmounts: false);
    for (final k in ['spentToday', 'leftToday', 'limit', 'weekTotal']) {
      expect(hidden[k], widgetMask, reason: k);
    }
    expect(hidden['monthLeft'], widgetMask);
    expect(hidden['shown'], isFalse);
    expect(hidden['used'], isA<double>());
    expect(jsonEncode(hidden), isNot(contains(RegExp('₹ ?[0-9]'))));

    final shown = homeWidgetData(s, showAmounts: true);
    expect(shown['limit'], formatRupees(s.day.allowance));
    expect(shown['spentToday'], formatRupees(s.day.spentToday));
    expect(shown['used'], hidden['used']);
  });

  test('the week runs Monday to today; days to come have no bar', () async {
    // 2026-12-24 is a Thursday.
    final (_, s) = await homeOn(CalendarDate(2026, 12, 24));
    final d = homeWidgetData(s, showAmounts: true);
    final bars = (d['weekBars']! as List).cast<double>();
    expect(bars, hasLength(7));
    expect(d['todayIndex'], 3);
    expect(bars.sublist(4), everyElement(-1.0));
    expect(bars.sublist(0, 4), everyElement(inInclusiveRange(0.0, 1.0)));
    expect(d['day'], '2026-12-24');
  });

  test('days to salary count to the next cycle start', () async {
    final (_, s) = await homeOn(CalendarDate(2026, 12, 24));
    final d = homeWidgetData(s, showAmounts: true);
    expect(
      d['daysToSalary'],
      CalendarDate(2026, 12, 24).daysUntil(s.cycle.end.addDays(1)),
    );
    expect(d['daysToSalary'], greaterThan(0));
  });

  test('the publisher follows home and skips repeats', () async {
    final (home, _) = await homeOn(CalendarDate(2026, 12, 24));
    final bridge = _FakeBridge();
    final publisher = HomeWidgetPublisher(
      bridge: bridge,
      settings: services.settings,
    )..follow(home);
    addTearDown(publisher.stop);
    await pumpEventQueue();
    expect(bridge.sent, hasLength(1));
    expect(bridge.sent.single['spentToday'], widgetMask);

    await home.refresh();
    await pumpEventQueue();
    expect(bridge.sent, hasLength(1), reason: 'nothing changed');

    await services.settings.setWidgetShowAmounts(true);
    publisher.invalidate();
    await pumpEventQueue();
    expect(bridge.sent, hasLength(2));
    expect(bridge.sent.last['shown'], isTrue);
  });

  test('a background run refreshes the widgets', () async {
    await homeOn(CalendarDate.fromDateTime(DateTime.now()));
    final bridge = _FakeBridge();
    await refreshWidgets(services, bridge: bridge);
    expect(bridge.sent, hasLength(1));
  });

  test('the widget amounts setting is off by default', () async {
    expect(await services.settings.widgetShowAmounts(), isFalse);
    await services.settings.setWidgetShowAmounts(true);
    expect(await services.settings.widgetShowAmounts(), isTrue);
  });
}
