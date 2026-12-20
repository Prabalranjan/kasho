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
}
