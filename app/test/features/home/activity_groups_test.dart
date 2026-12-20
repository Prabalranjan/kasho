// CEO 2026-12-18: All activity reads by category; one-off payees are
// "Other payments"; money in and own transfers get a line each.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/home_view.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/ledger/ledger.dart';
import 'package:kasho/features/home/activity_groups.dart';

DayEntry _e(
  String id,
  int rupees,
  String? merchant, {
  TxnType type = TxnType.spend,
  TxnDirection direction = TxnDirection.debit,
}) => DayEntry(
  transaction: LedgerTransaction(
    id: id,
    accountId: 'hdfc',
    amount: Money.rupees(rupees),
    direction: direction,
    type: type,
    date: CalendarDate(2026, 12, 15),
    timestamp: DateTime(2026, 12, 15, 10),
    source: TxnSource.manual,
    merchant: merchant,
  ),
  accountName: 'HDFC',
);

void main() {
  test('categories biggest first, then other, money in, own moves', () {
    final groups = groupActivity(
      [
        _e('1', 50, 'Swiggy'),
        _e('2', 70, 'Swiggy'),
        _e('3', 200, 'Uber'),
        _e('4', 30, 'Corner shop'),
        _e(
          '5',
          500,
          'Boss',
          type: TxnType.income,
          direction: TxnDirection.credit,
        ),
        _e('6', 900, null, type: TxnType.transfer),
      ],
      {'swiggy': 'Food', 'uber': 'Travel'},
    );
    expect(
      [for (final g in groups) g.label],
      ['Travel', 'Food', 'Other payments', 'Money in', 'Between your accounts'],
    );
    expect(groups[1].total, const Money.rupees(120));
    expect(groups[1].entries, hasLength(2));
    expect(groups[1].category, 'Food');
    expect(groups[2].category, isNull);
  });
}
