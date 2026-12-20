// ADR-0013 §5 and the WP 1d-04 review: a background run never creates the
// database; alerts run inside the serialized capture run, so two runs back
// to back can't post the same alert twice.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/alerts/alert_service.dart';
import 'package:kasho/app/background_capture.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/domain/alerts/alert_policy.dart';
import 'package:kasho/domain/capture/capture_packages.dart';
import 'package:kasho/domain/capture/raw_notification.dart';

import '../capture/support.dart';

void main() {
  test('no database yet: nothing happens, the queue stays', () async {
    final bridge = FakeBridge();
    bridge.queue.add(
      RawNotification(
        id: 'q0',
        packageName: CapturePackages.googleMessages,
        title: '',
        text: 'Sent Rs.500.00\nFrom HDFC Bank A/C *1234\nTo SHOP',
        postedAt: DateTime(2026, 12, 15, 10),
      ),
    );
    await runBackgroundCapture(open: () async => null, bridge: bridge);
    expect(bridge.queue, hasLength(1));
    expect(bridge.posted, isEmpty);
  });

  test('two runs back to back post a threshold alert once', () async {
    final h = await CaptureHarness.create();
    addTearDown(h.close);
    h.service.onSaved = AlertService(
      services: h.services,
      bridge: h.bridge,
      today: () => CalendarDate(2026, 12, 15),
    ).afterRun;
    await h.services.settings.setAlertSettings(
      const AlertSettings(enabled: true, bigShare: 0, thresholds: [50]),
    );
    Future<void> pay(int rupees, int i) {
      h.post(
        CapturePackages.googleMessages,
        'Sent Rs.$rupees.00\nFrom HDFC Bank A/C *1234\nTo SAMPLE SHOP\n'
        'On 15/12/26\nRef 6000000002$i\nNot You?',
        at: DateTime(2026, 12, 15, 9, i),
      );
      return h.service.run();
    }

    await Future.wait([pay(5000, 1), pay(5000, 2)]);
    expect(h.bridge.posted, hasLength(1));
  });
}
