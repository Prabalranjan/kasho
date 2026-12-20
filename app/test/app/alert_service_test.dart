// ADR-0013 §3–4: a captured payment sets off at most one alert, by
// threshold or size, against today's limit; nothing when alerts are off.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/alerts/alert_service.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/domain/alerts/alert_policy.dart';
import 'package:kasho/domain/capture/capture_packages.dart';

import '../capture/support.dart';

void main() {
  late CaptureHarness h;
  late AlertService alerts;
  final today = CalendarDate(2026, 12, 15);

  setUp(() async {
    h = await CaptureHarness.create();
    alerts = AlertService(
      services: h.services,
      bridge: h.bridge,
      today: () => today,
    );
  });
  tearDown(() => h.close());

  Future<SpendAlert?> pay(int rupees, int ref) async {
    h.post(
      CapturePackages.googleMessages,
      'Sent Rs.$rupees.00\nFrom HDFC Bank A/C *1234\nTo SAMPLE SHOP\n'
      'On 15/12/26\nRef 6000000001$ref\nNot You?',
      at: DateTime(2026, 12, 15, 9, ref),
    );
    return alerts.afterRun(await h.service.run());
  }

  test('off until turned on: nothing is posted', () async {
    expect(await pay(5000, 10), isNull);
    expect(h.bridge.posted, isEmpty);
  });

  test('a big captured payment posts one alert, amounts kept off the lock '
      'screen', () async {
    await h.services.settings.setAlertSettings(
      const AlertSettings(enabled: true),
    );
    final alert = await pay(5000, 11);
    expect(alert, isNotNull);
    expect(h.bridge.posted, hasLength(1));
    final (title, text, public) = h.bridge.posted.single;
    expect(title, isNotEmpty);
    expect(text, contains('₹5,000'));
    expect(public, isNot(contains('₹')));
  });

  test('a small payment stays quiet; thresholds fire once a day', () async {
    await h.services.settings.setAlertSettings(
      const AlertSettings(enabled: true, bigShare: 0),
    );
    expect(await pay(1, 12), isNull);
    final first = await pay(100000, 13);
    expect(first?.kind, AlertKind.threshold);
    expect(await pay(1, 14), isNull, reason: 'already fired today');
    expect(await h.services.settings.alertsFired(today), contains(100));
    expect(await h.services.settings.alertsFired(today.addDays(1)), isEmpty);
  });

  test('Android refusing to post is not an alert', () async {
    await h.services.settings.setAlertSettings(
      const AlertSettings(enabled: true),
    );
    h.bridge.notifyAllowed = false;
    expect(await pay(5000, 15), isNull);
  });
}
