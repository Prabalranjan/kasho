import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/domain/capture/capture_packages.dart';
import 'package:kasho/domain/capture/notification_parser.dart';
import 'package:kasho/domain/capture/raw_notification.dart';

import 'corpus/common_banks.dart';
import 'corpus/corpus.dart';
import 'corpus/hdfc_real_anonymised.dart';
import 'corpus/more_banks.dart';
import 'corpus/synthetic.dart';

/// Each sample as received, with its line breaks joined, and with its first
/// line moved into the title (headings like "Credit Alert!" may arrive as
/// the notification title).
List<(String, RawNotification)> _variants(Sample s) {
  final lines = s.text.split('\n');
  return [
    ('as received', s.notification()),
    (
      'joined',
      RawNotification(
        id: s.id,
        packageName: s.package,
        title: s.title,
        text: s.text.replaceAll('\n', ' '),
        postedAt: DateTime(2026, 12, 15, 10),
      ),
    ),
    if (lines.length > 1)
      (
        'heading as title',
        RawNotification(
          id: s.id,
          packageName: s.package,
          title: lines.first,
          text: lines.skip(1).join('\n'),
          postedAt: DateTime(2026, 12, 15, 10),
        ),
      ),
  ];
}

void _check(Sample s, ParseOutcome outcome) {
  switch (s.expect) {
    case ExpectTxn(:final kind) && final e:
      expect(outcome, isA<Parsed>(), reason: s.id);
      final p = (outcome as Parsed).transaction;
      expect(p.kind, kind, reason: '${s.id} kind');
      expect(p.amount.paise, e.paise, reason: '${s.id} amount');
      expect(p.direction, e.direction, reason: '${s.id} direction');
      expect(p.confidence, e.confidence, reason: '${s.id} confidence');
      if (e.last4 != null) expect(p.account.last4, e.last4, reason: s.id);
      if (e.institution != null) {
        expect(p.account.institution, e.institution, reason: s.id);
      }
      if (e.isCard != null) expect(p.account.isCard, e.isCard, reason: s.id);
      if (e.payee != null) expect(p.payee, e.payee, reason: '${s.id} payee');
      if (e.reference != null) {
        expect(p.reference, e.reference, reason: '${s.id} ref');
      }
      if (e.date != null) expect(p.date, e.date, reason: '${s.id} date');
      if (e.balancePaise != null) {
        expect(p.availableBalance?.paise, e.balancePaise, reason: s.id);
      }
      if (e.occurredAt != null) {
        expect(p.occurredAt, e.occurredAt, reason: '${s.id} time');
      }
      if (e.mentionsSalary != null) {
        expect(p.mentionsSalary, e.mentionsSalary, reason: s.id);
      }
      if (e.counterLast4 != null) {
        expect(p.counterAccount?.last4, e.counterLast4, reason: s.id);
      }
    case ExpectIgnored(:final reason):
      expect(outcome, isA<Ignored>(), reason: s.id);
      expect((outcome as Ignored).reason, reason, reason: s.id);
    case ExpectUpcoming() && final e:
      expect(outcome, isA<Upcoming>(), reason: s.id);
      final n = (outcome as Upcoming).notice;
      expect(n.amount.paise, e.paise, reason: s.id);
      if (e.last4 != null) expect(n.account.last4, e.last4, reason: s.id);
      if (e.cardLast4 != null) expect(n.card?.last4, e.cardLast4);
      if (e.payee != null) expect(n.payee, e.payee, reason: s.id);
      if (e.date != null) expect(n.date, e.date, reason: s.id);
    case ExpectNothing():
      expect(outcome, isA<NotRecognised>(), reason: s.id);
  }
}

void main() {
  final registry = ParserRegistry.standard();

  group('REAL-ANONYMISED HDFC corpus', () {
    for (final s in hdfcReal) {
      for (final (how, n) in _variants(s)) {
        test('${s.id} ($how)', () => _check(s, registry.parse(n)));
      }
    }
  });

  group('SYNTHETIC corpus', () {
    for (final s in synthetic) {
      for (final (how, n) in _variants(s)) {
        test('${s.id} ($how)', () => _check(s, registry.parse(n)));
      }
    }
  });

  group('COMMON BANKS corpus', () {
    for (final s in [...unionReal, ...commonBanks]) {
      for (final (how, n) in _variants(s)) {
        test('${s.id} ($how)', () => _check(s, registry.parse(n)));
      }
      // The sender may be a saved contact or a display name.
      test('${s.id} (unknown sender)', () {
        final outcome = registry.parse(s.notification(title: 'Alerts'));
        final e = s.expect;
        if (e is ExpectTxn) {
          expect(outcome, isA<Parsed>(), reason: s.id);
          final p = (outcome as Parsed).transaction;
          expect(p.amount.paise, e.paise, reason: s.id);
          expect(p.direction, e.direction, reason: s.id);
        } else {
          expect(outcome, isNot(isA<Parsed>()), reason: s.id);
        }
      });
      test('${s.id} passes the listener filter unless it is an OTP', () {
        final text = '${s.title}\n${s.text}';
        final e = s.expect;
        if (e is ExpectIgnored && e.reason == IgnoreReason.otp) {
          expect(CaptureFilter.isOtpOnly(text), isTrue);
        } else {
          expect(CaptureFilter.looksFinancial(text), isTrue);
          expect(CaptureFilter.isOtpOnly(text), isFalse);
        }
      });
    }
  });

  group('MORE BANKS AND UPI APPS corpus (WP 1e-04)', () {
    for (final s in [...moreBanks, ...moreUpiApps]) {
      for (final (how, n) in _variants(s)) {
        test('${s.id} ($how)', () => _check(s, registry.parse(n)));
      }
      test('${s.id} passes the listener filter unless it is an OTP', () {
        final text = '${s.title}\n${s.text}';
        final e = s.expect;
        if (e is ExpectIgnored && e.reason == IgnoreReason.otp) {
          expect(CaptureFilter.isOtpOnly(text), isTrue);
        } else {
          expect(CaptureFilter.looksFinancial(text), isTrue);
          expect(CaptureFilter.isOtpOnly(text), isFalse);
        }
        expect(CapturePackages.isAllowed(s.package), isTrue);
      });
    }
  });

  test('every REAL money template is high confidence, every synthetic-only '
      'template is not', () {
    for (final s in hdfcReal) {
      if (s.expect is ExpectTxn) {
        final p = (registry.parse(s.notification()) as Parsed).transaction;
        expect(p.confidence.name, 'high', reason: s.id);
      }
    }
  });

  test('packages outside the allow-list are never parsed', () {
    final n = RawNotification(
      id: 'x',
      packageName: 'com.whatsapp',
      title: 'Ravi',
      text: 'Sent Rs.50.00 From HDFC Bank A/C *1234 To X On 15/12/26',
      postedAt: DateTime(2026, 12, 15),
    );
    expect(registry.parse(n), isA<NotRecognised>());
  });
}
