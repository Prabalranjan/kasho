import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/capture/seen_log.dart';
import 'package:kasho/domain/capture/alert_anonymiser.dart';
import 'package:kasho/domain/capture/capture_packages.dart';
import 'package:kasho/domain/capture/raw_notification.dart';
import 'package:kasho/domain/capture/seen_alert.dart';
import 'package:kasho/domain/repositories.dart';

RawNotification _n(String text, {String title = 'VM-SAMPLEB-S'}) =>
    RawNotification(
      id: 'x',
      packageName: CapturePackages.googleMessages,
      title: title,
      text: text,
      postedAt: DateTime(2026, 12, 15, 10),
    );

final class _Store implements SettingsRepository {
  final map = <String, String>{};
  @override
  Future<String?> read(String key) async => map[key];
  @override
  Future<void> write(String key, String value) async => map[key] = value;
}

void main() {
  group('anonymiseAlert', () {
    test('removes names, accounts, cards, UPI ids, phones and references', () {
      final out = anonymiseAlert(
        _n(
          'Rs 1,250.00 debited from A/c XX123456 on 05-12-26 to RAVI KUMAR '
          '(ravi.kumar@okbank) UPI Ref 600000000999. Card 4111111111111111. '
          'Not you? Call 9876543210. Mail help@samplebank.com. '
          'Avl Bal Rs 8,000.50',
        ),
      );
      expect(out, contains('1,250.00'), reason: 'the amount stays');
      expect(out, contains('debited'));
      expect(out, contains('[upi-id]@okbank'), reason: 'only the bank handle');
      for (final leak in [
        'RAVI',
        'KUMAR',
        'ravi.kumar',
        '123456',
        '600000000999',
        '4111',
        '9876543210',
        'help@',
        '8,000',
      ]) {
        expect(out, isNot(contains(leak)), reason: '$leak leaked: [$out]');
      }
      expect(RegExp(r'\d{4,}').hasMatch(out), isFalse, reason: out);
    });

    test('masks a name that follows "to" and a link', () {
      final out = anonymiseAlert(
        _n('Paid Rs 40.00 to priya sharma via https://pay.example/x'),
      );
      expect(out, isNot(contains('priya')));
      expect(out, isNot(contains('sharma')));
      expect(out, isNot(contains('example')));
      expect(out, contains('40.00'));
    });

    test('masks a lowercase payee in a slash-separated UPI field', () {
      final out = anonymiseAlert(
        _n(
          'Credit INR 800.00 Axis Bank A/c XX1234 05-12-26 '
          'UPI/P2A/600000000407/ravi kumar/sbi',
        ),
      );
      expect(out, isNot(contains('ravi')), reason: out);
      expect(out, isNot(contains('kumar')), reason: out);
      expect(out, contains('800.00'));
    });

    test('a payee named like a bank (Jana, Navi) is still masked', () {
      final out = anonymiseAlert(
        _n('Rs 300.00 sent to JANA from A/c XX1234. Paid NAVI Rs 300.00'),
      );
      expect(out, isNot(contains('JANA')), reason: out);
      expect(out, isNot(contains('NAVI')), reason: out);
    });
  });

  group('CaptureSeenLog', () {
    test('keeps the first outcome and prunes old entries', () async {
      final now = DateTime(2026, 12, 15, 12);
      final log = CaptureSeenLog(_Store(), now: () => now);
      SeenAlert a(String k, DateTime at, SeenOutcome o) => SeenAlert(
        key: k,
        at: at,
        packageName: CapturePackages.googleMessages,
        outcome: o,
      );
      await log.record(
        [
          a('k1', now, SeenOutcome.added),
          a('old', now.subtract(const Duration(days: 9)), SeenOutcome.otp),
        ],
        samples: const {'k2': 'Rs 5.00 debited to [name]'},
      );
      await log.record([a('k1', now, SeenOutcome.unread)]);
      final all = await log.all();
      expect(all.map((e) => e.key), ['k1']);
      expect(all.single.outcome, SeenOutcome.added);
      final day = SeenDay.of(now, all);
      expect(day.total, 1);
      expect(day.added, 1);
      expect(await log.sample('k2'), 'Rs 5.00 debited to [name]');
    });
  });
}
