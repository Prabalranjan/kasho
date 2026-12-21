// Tester, 2026-12-19 (ICICI + PhonePe): money a friend sent was shown as a
// payment of −₹25 to "your bank account ICICI…". Someone else's "has sent
// ₹N to your bank account" is money in; the user's own "sent ₹N to …" stays
// a payment, and the bank SMS wordings read as before.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/capture/capture_packages.dart';
import 'package:kasho/domain/capture/notification_parser.dart';
import 'package:kasho/domain/capture/parsed_transaction.dart';
import 'package:kasho/domain/capture/raw_notification.dart';
import 'package:kasho/domain/ledger/ledger.dart';

void main() {
  final registry = ParserRegistry.standard();

  ParsedTransaction read(String package, String text, {String title = ''}) {
    final outcome = registry.parse(
      RawNotification(
        id: 'x',
        packageName: package,
        title: title,
        text: text,
        postedAt: DateTime(2026, 12, 19, 22),
      ),
    );
    return (outcome as Parsed).transaction;
  }

  test('PhonePe: a friend sent money to your bank account is money in', () {
    final t = read(
      CapturePackages.phonePe,
      'KIRAN SAMPLE has sent ₹25 to your bank account ICICI Bank - 1234',
      title: 'Received ₹25',
    );
    expect(t.direction, TxnDirection.credit);
    expect(t.kind, CaptureKind.income);
    expect(t.amount, const Money.rupees(25));
    expect(t.payee, 'KIRAN SAMPLE');
  });

  test('your own "sent ₹N to" stays a payment', () {
    final t = read(CapturePackages.phonePe, 'You sent ₹530 to KIRAN SAMPLE');
    expect(t.direction, TxnDirection.debit);
    expect(t.amount, const Money.rupees(530));
  });

  test('the ICICI SMS wordings read as before', () {
    final inSms = read(
      CapturePackages.googleMessages,
      'Dear Customer, Acct XX123 is credited with Rs 25.00 on 19-Dec-26 '
      'from KIRAN SAMPLE. UPI:600000000999-ICICI Bank.',
      title: 'AX-ICICIT-S',
    );
    expect(inSms.direction, TxnDirection.credit);
    expect(inSms.amount, const Money.rupees(25));
    final outSms = read(
      CapturePackages.googleMessages,
      'ICICI Bank Acct XX123 debited for Rs 530.00 on 19-Dec-26; KIRAN SAMPLE '
      'credited. UPI:600000000998. Call 18002662 for dispute. SMS BLOCK 123 '
      'to 9215676766.',
      title: 'AX-ICICIT-S',
    );
    expect(outSms.direction, TxnDirection.debit);
    expect(outSms.amount, const Money.rupees(530));
  });

  // CEO device, 2026-12-21: Google Pay names the sender in the title and
  // writes "Paid you ₹25"; it was read as a −₹25 payment beside the bank
  // SMS's +₹25. Every "you are the one paid" wording is money in.
  group('you as the one paid is money in', () {
    final cases = <(String, String, String, String?)>[
      (
        CapturePackages.googlePay,
        'KIRAN SAMPLE',
        'Paid you ₹25',
        'KIRAN SAMPLE',
      ),
      (
        CapturePackages.googlePay,
        'KIRAN SAMPLE',
        'Sent you ₹25.00',
        'KIRAN SAMPLE',
      ),
      (
        CapturePackages.googlePay,
        'KIRAN SAMPLE',
        'Paid you ₹25 · Tap to view',
        'KIRAN SAMPLE',
      ),
      (
        CapturePackages.googlePay,
        'Payment received',
        'KIRAN SAMPLE paid you ₹25',
        'KIRAN SAMPLE',
      ),
      (
        CapturePackages.phonePe,
        'PhonePe',
        'KIRAN SAMPLE sent ₹25 to you',
        'KIRAN SAMPLE',
      ),
      (
        CapturePackages.phonePe,
        'Money received – KIRAN SAMPLE',
        'has sent ₹25 to your bank account Tamilnad Mercantile Bank -1234',
        'KIRAN SAMPLE',
      ),
      (
        CapturePackages.paytm,
        'Paytm',
        'KIRAN SAMPLE paid ₹25 to you',
        'KIRAN SAMPLE',
      ),
      (
        CapturePackages.paytm,
        'Payment Received',
        '₹25 paid by KIRAN SAMPLE',
        'KIRAN SAMPLE',
      ),
      (
        CapturePackages.samsungMessages,
        'Messages',
        'KIRAN SAMPLE paid you Rs.25',
        null,
      ),
    ];
    for (final (package, title, text, payee) in cases) {
      test('$title | $text', () {
        final t = read(package, text, title: title);
        expect(t.direction, TxnDirection.credit);
        expect(t.kind, CaptureKind.income);
        expect(t.amount, const Money.rupees(25));
        if (payee != null) expect(t.payee, payee);
      });
    }

    test('your own payments stay payments', () {
      for (final (package, text) in [
        (CapturePackages.googlePay, 'You paid ₹25 to KIRAN SAMPLE'),
        (CapturePackages.phonePe, 'Paid ₹25 to KIRAN SAMPLE'),
        (CapturePackages.paytm, '₹25 sent to your friend KIRAN SAMPLE'),
        (
          CapturePackages.googleMessages,
          'Rs.25 paid by your HDFC Bank card xx1234 at SHOP',
        ),
      ]) {
        expect(read(package, text).direction, TxnDirection.debit, reason: text);
      }
    });
  });
}
