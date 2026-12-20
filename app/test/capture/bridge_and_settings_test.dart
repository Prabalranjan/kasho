import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/capture/capture_module.dart';
import 'package:kasho/app/capture/capture_settings.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/platform/notification_bridge.dart';

import '../data/support/fixtures.dart';
import 'support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MethodChannelNotificationBridge', () {
    test('without the Android listener, arrivals just ends', () async {
      final bridge = MethodChannelNotificationBridge(
        channel: const MethodChannel('test/no-plugin'),
        events: const EventChannel('test/no-plugin/events'),
      );
      expect(await bridge.arrivals.toList(), isEmpty);
    });

    const channel = MethodChannel(
      MethodChannelNotificationBridge.methodChannelName,
    );
    final calls = <MethodCall>[];

    setUp(() {
      calls.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return switch (call.method) {
              'pending' || 'sampleInbox' => [
                {
                  'id': 'a',
                  'package': 'com.phonepe.app',
                  'title': 'PhonePe',
                  'text': 'Paid ₹5 to X',
                  'postedAt': 1765790000000,
                  'key': 'k',
                },
                {'id': 'broken'},
                'not a map',
                {
                  'id': 'b',
                  'package': 'p',
                  'title': null,
                  'text': null,
                  'postedAt': 1,
                  'key': null,
                },
              ],
              'isAccessGranted' => true,
              'isBatteryOptimised' => true,
              'unlistedPackages' => ['com.x', 3],
              _ => null,
            };
          });
    });

    tearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );

    test('decodes queue items and skips malformed ones', () async {
      final bridge = MethodChannelNotificationBridge();
      final items = await bridge.pending();
      expect(items.map((n) => n.id), ['a', 'b']);
      expect(items.first.text, 'Paid ₹5 to X');
      expect(items.first.key, 'k');
      expect(items.last.title, '');
      expect(await bridge.sampleInbox(), hasLength(2));
      expect(await bridge.unlistedPackages(), ['com.x']);
      expect(await bridge.isAccessGranted(), isTrue);
      expect(await bridge.isBatteryOptimised(), isTrue);
    });

    test('forwards commands', () async {
      final bridge = MethodChannelNotificationBridge();
      await bridge.acknowledge(const []);
      await bridge.acknowledge(['a']);
      await bridge.openAccessSettings();
      await bridge.openBatterySettings();
      await bridge.setSampleInboxEnabled(enabled: false);
      await bridge.clearSampleInbox();
      await bridge.eraseAll();
      expect(calls.map((c) => c.method), [
        'acknowledge',
        'openAccessSettings',
        'openBatterySettings',
        'setSampleInboxEnabled',
        'clearSampleInbox',
        'eraseAll',
      ]);
      expect(calls.first.arguments, ['a']);
      expect(calls[3].arguments, false);
    });

    test('off Android everything is a safe default', () async {
      final bridge = MethodChannelNotificationBridge(
        channel: const MethodChannel('nowhere'),
      );
      expect(await bridge.pending(), isEmpty);
      expect(await bridge.isAccessGranted(), isFalse);
      expect(await bridge.isBatteryOptimised(), isFalse);
      expect(await bridge.unlistedPackages(), isEmpty);
      expect((await bridge.trackingInfo()).connected, isTrue);
    });
  });

  group('CaptureSettings', () {
    late KashoDatabase db;
    late CaptureSettings s;
    setUp(() {
      db = openTestDatabase();
      s = CaptureSettings(DriftSettingsRepository(db));
    });
    tearDown(() => db.close());

    test('round-trips and survives junk', () async {
      expect(await s.learnedAccounts(), isEmpty);
      await s.learnAccount('k', 'a');
      await s.addOwnName('me');
      await s.addOwnName('');
      await s.addSalaryRemitter('acme');
      await s.recordConsent('2026-12-15');
      expect(await s.learnedAccounts(), {'k': 'a'});
      expect(await s.ownNames(), {'me'});
      expect(await s.salaryRemitters(), {'acme'});
      expect(await s.consentOn(), '2026-12-15');
      await DriftSettingsRepository(db)
          .write('capture.learned_accounts', '{not json');
      expect(await s.learnedAccounts(), isEmpty);
      await s.clear();
      expect(await s.ownNames(), isEmpty);
      expect(await s.consentOn(), isNull);
    });

    test('kashoDev is off in tests (no --dart-define)', () {
      expect(kashoDev, isFalse);
    });
  });

  group('CaptureModule', () {
    test('one module per services; start drains and stops', () async {
      final db = openTestDatabase();
      final services = KashoServices(db);
      await services.settings.save(captureProfile());
      final bridge = FakeBridge();
      final module = CaptureModule(services, bridge: bridge);
      expect(CaptureModule.of(services), same(CaptureModule.of(services)));
      await module.start();
      expect(bridge.inboxEnabled, isFalse);
      expect(module.review(), isNotNull);
      await module.stop();
      await module.service.dispose();
      await db.close();
    });
  });
}
