// Home-screen widgets (WP 1g-03, CEO 2026-12-21): display data and sync.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/demo/demo_seed.dart';
import 'package:kasho/app/home_controller.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/app/widgets/home_widget_data.dart';
import 'package:kasho/app/widgets/home_widget_publisher.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/persona/rupee_format.dart';
import 'package:kasho/features/common/voice.dart';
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

  test('amounts come plain and masked; they start masked', () async {
    final (_, s) = await homeOn(CalendarDate(2026, 12, 24));
    final d = homeWidgetData(s, showAmounts: false);
    expect(d['shown'], isFalse);
    final masked = d['masked']! as Map<String, Object?>;
    for (final k in [
      'spentToday',
      'leftToday',
      'limit',
      'weekTotal',
      'monthLeft',
    ]) {
      expect(masked[k], widgetMask, reason: k);
    }
    expect(jsonEncode(masked), isNot(contains(RegExp('₹ ?[0-9]'))));
    expect(masked['message'], isNotEmpty);

    final plain = d['plain']! as Map<String, Object?>;
    expect(plain['limit'], formatRupees(s.day.allowance));
    expect(plain['spentToday'], formatRupees(s.day.spentToday));
    expect(d['used'], isA<double>());
    expect(homeWidgetData(s, showAmounts: true)['shown'], isTrue);
  });

  test('the purse line is the one home shows', () async {
    final (_, s) = await homeOn(CalendarDate(2026, 12, 24));
    final plain =
        homeWidgetData(s, showAmounts: true)['plain']! as Map<String, Object?>;
    expect(plain['message'], voiceText(s.greeting.text));
  });

  test('the bars are the last seven days, today last', () async {
    // 2026-12-24 is a Thursday: Fri … Thu.
    final (_, s) = await homeOn(CalendarDate(2026, 12, 24));
    final d = homeWidgetData(s, showAmounts: true);
    final bars = (d['weekBars']! as List).cast<double>();
    expect(bars, hasLength(7));
    expect(bars, everyElement(inInclusiveRange(0.0, 1.0)));
    expect(d['todayIndex'], 6);
    expect(d['weekLetters'], ['F', 'S', 'S', 'M', 'T', 'W', 'T']);
    expect(bars.reduce((a, b) => a > b ? a : b), 1.0);
    final plain = d['plain']! as Map<String, Object?>;
    final seven = s.week.fold(Money.zero, (a, w) => a + w.spent);
    expect(plain['weekTotal'], formatRupees(seven));
    expect(d['day'], '2026-12-24');
  });

  test('each bar knows how much of its day was used', () async {
    final (_, s) = await homeOn(CalendarDate(2026, 12, 24));
    final d = homeWidgetData(
      s,
      showAmounts: false,
      pastUsed: [null, 0.2, 0.6, 0.8, 1.0, 1.4],
    );
    expect(d['weekUsed'], [-1.0, 0.2, 0.6, 0.8, 1.0, 1.4, d['used']]);
  });

  test('the publisher sends each past day against its own limit', () async {
    final (home, _) = await homeOn(CalendarDate(2026, 12, 24));
    final bridge = _FakeBridge();
    final publisher = HomeWidgetPublisher(
      bridge: bridge,
      settings: services.settings,
      settle: Duration.zero,
    )..follow(home);
    addTearDown(publisher.stop);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await pumpEventQueue();
    final used = (bridge.sent.single['weekUsed']! as List).cast<double>();
    expect(used, hasLength(7));
    // Each past day against its own recorded limit (home's 7 days).
    final s = (home.state as HomeReady).snapshot;
    for (var i = 0; i < 6; i++) {
      expect(used[i], s.week[i].used ?? -1.0, reason: '${s.week[i].date}');
    }
    expect(s.week[5].used, isNotNull, reason: 'the demo records limits');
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
      settle: Duration.zero,
    )..follow(home);
    addTearDown(publisher.stop);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await pumpEventQueue();
    expect(bridge.sent, hasLength(1));
    expect(bridge.sent.single['shown'], isFalse);

    await home.refresh();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await pumpEventQueue();
    expect(bridge.sent, hasLength(1), reason: 'nothing changed');

    await services.settings.setWidgetShowAmounts(true);
    publisher.invalidate();
    await Future<void>.delayed(const Duration(milliseconds: 20));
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

  test('the widgets keep one purse line until a spend or a new day', () async {
    final (home, s) = await homeOn(CalendarDate(2026, 12, 24));
    final bridge = _FakeBridge();
    final publisher = HomeWidgetPublisher(
      bridge: bridge,
      settings: services.settings,
    );
    await services.settings.setWidgetLine(
      '${s.today}|${s.day.spentToday.paise}',
      'A line picked earlier today.',
    );
    await publisher.publish(s);
    final plain = bridge.sent.single['plain']! as Map<String, Object?>;
    expect(plain['message'], 'A line picked earlier today.');

    await services.settings.setWidgetLine('2026-12-23|0', 'Yesterday.');
    await HomeWidgetPublisher(
      bridge: bridge,
      settings: services.settings,
    ).publish(s);
    final fresh = bridge.sent.last['plain']! as Map<String, Object?>;
    expect(fresh['message'], voiceText(s.greeting.text));
    expect(home.state, isA<HomeReady>());
  });

  test('the widget amounts setting is off by default', () async {
    expect(await services.settings.widgetShowAmounts(), isFalse);
    await services.settings.setWidgetShowAmounts(true);
    expect(await services.settings.widgetShowAmounts(), isTrue);
  });
}
