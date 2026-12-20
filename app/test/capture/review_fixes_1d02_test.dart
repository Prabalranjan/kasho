import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/onboarding.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/capture/capture_packages.dart';
import 'package:kasho/domain/capture/parsers/fallback_parser.dart';
import 'package:kasho/domain/capture/raw_notification.dart';
import 'package:kasho/domain/capture/unread_alert.dart';
import 'package:kasho/domain/ledger/ledger.dart';

/// Regression tests for the code review of WP 1c-03 / 1c-04 / 1d-02.
void main() {
  RawNotification n(String text, {String title = ''}) => RawNotification(
    id: 'x',
    packageName: CapturePackages.googleMessages,
    title: title,
    text: text,
    postedAt: DateTime(2026, 12, 18, 10),
  );

  test('a bare "Amt" is the payment, not a balance', () {
    final alert = n(
      'Amt Rs.250.00 paid to SWIGGY from A/c XX1234. Bal Rs.4,000',
      title: 'VM-NEWBNK',
    );
    expect(statedAmount(alert), const Money.rupees(250));
  });

  test('a total due is never the amount', () {
    final alert = n(
      'Rs 500.00 spent on card XX1234. Total due Rs 3,000.00',
      title: 'VM-NEWBNK',
    );
    expect(statedAmount(alert), const Money.rupees(500));
  });

  test('a contact saved as a one-word name is not a sender id', () {
    expect(
      UnreadAlert.of(n('sent Rs 500.00 to you on upi', title: 'Ramesh')),
      isNull,
    );
  });

  test('an archived account never funds the daily limit', () {
    final archived = Account(
      id: '${OnboardingIds.otherBankPrefix}1',
      name: 'Old bank',
      kind: AccountKind.bank,
      openingBalance: const Money.rupees(30000),
      openedOn: CalendarDate(2026, 12, 1),
      isArchived: true,
    );
    expect(usedForSpending(archived, const {}), isFalse);
    expect(
      usedForSpending(archived, {'${OnboardingIds.otherBankPrefix}1': true}),
      isFalse,
    );
  });
}
