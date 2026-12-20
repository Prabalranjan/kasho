import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/categories/spend_categories.dart';
import 'package:kasho/domain/ledger/ledger.dart';

CalendarDate dec(int d) => CalendarDate(2026, 12, d);
CalendarDate nov(int d) => CalendarDate(2026, 11, d);

var _id = 0;
LedgerTransaction pay(
  CalendarDate on,
  int rupees,
  String? to, {
  TxnType type = TxnType.spend,
  TxnStatus status = TxnStatus.confirmed,
}) => LedgerTransaction(
  id: 't${_id++}',
  accountId: 'bank',
  amount: Money.rupees(rupees),
  date: on,
  type: type,
  direction: type == TxnType.spend ? TxnDirection.debit : TxnDirection.credit,
  timestamp: DateTime.utc(on.year, on.month, on.day, 9),
  source: TxnSource.manual,
  merchant: to,
  status: status,
);

SpendCategories view(
  List<LedgerTransaction> txns, [
  Map<String, String> answers = const {},
]) => SpendCategories.of(txns, answers: answers, monthStart: dec(5));

void main() {
  group('regular payees', () {
    test('three days in a row, whatever the number of payments a day', () {
      expect(isRegularPayee([dec(5), dec(6)]), isFalse);
      expect(isRegularPayee([dec(5), dec(5), dec(6)]), isFalse);
      expect(isRegularPayee([dec(5), dec(6), dec(6), dec(7)]), isTrue);
      expect(isRegularPayee([nov(29), nov(30), dec(1)]), isTrue);
      expect(isRegularPayee([dec(1), dec(3), dec(5)]), isFalse);
      expect(isRegularPayee(const []), isFalse);
    });

    test('or four payments within two weeks', () {
      expect(isRegularPayee([dec(1), dec(5), dec(9), dec(14)]), isTrue);
      expect(isRegularPayee([dec(1), dec(5), dec(9), dec(15)]), isFalse);
    });
  });

  test('a regular payee asks once; the answer covers every payment', () {
    final txns = [
      for (var d = 6; d <= 8; d++) pay(dec(d), 50, 'SWIGGY PVT LTD FOOD$d'),
      pay(dec(9), 200, 'Uber'),
    ];
    final before = view(txns);
    expect(before.needed.single.name, 'SWIGGY PVT LTD FOOD8');
    expect(before.needed.single.payments, 3);
    expect(before.needed.single.total, const Money.rupees(150));
    expect(before.needed.single.suggestion, 'Food');
    expect(before.others, isEmpty, reason: 'a one-off Uber ride stays out');
    expect(before.totals, isEmpty, reason: 'nothing has a category yet');

    final after = view(txns, {'swiggy': 'Food'});
    expect(after.needed, isEmpty);
    expect(after.totals, [(name: 'Food', total: const Money.rupees(150))]);
    expect([for (final p in after.others) p.name], ['SWIGGY PVT LTD FOOD8']);
  });

  test('suggestions come from words in the name', () {
    expect(suggestCategory('ZOMATO LTD'), 'Food');
    expect(suggestCategory('uber india'), 'Travel');
    expect(suggestCategory('Blinkit'), 'Groceries');
    expect(suggestCategory('AIRTEL PAYMENTS'), 'Bills');
    expect(suggestCategory('Apollo Pharmacy'), 'Health');
    expect(suggestCategory('AMAZON PAY'), 'Shopping');
    expect(suggestCategory('Ravi Kumar'), isNull);
    expect(suggestCategory('9000000001@ybl'), isNull);
  });

  test('totals are this month only, less refunds', () {
    final v = view(
      [
        pay(dec(2), 900, 'Swiggy'),
        pay(dec(6), 300, 'Swiggy'),
        pay(dec(7), 100, 'Swiggy', type: TxnType.refund),
      ],
      {'swiggy': 'Food'},
    );
    expect(v.totals.single.total, const Money.rupees(200));
    expect(v.others.single.monthTotal, const Money.rupees(200));
    expect(v.others.single.total, const Money.rupees(1200));
  });

  test('income, transfers, ignored entries and unnamed payments make no '
      'payee', () {
    final v = view([
      pay(dec(6), 1, 'Boss', type: TxnType.income),
      pay(dec(6), 1, 'Me', type: TxnType.transfer),
      pay(dec(6), 1, 'Scam', status: TxnStatus.ignored),
      pay(dec(6), 40, null),
      for (var d = 6; d < 10; d++) pay(dec(d), 10, missedPaymentName),
      pay(dec(6), 5, 'Shop', type: TxnType.refund),
    ]);
    expect(v.payees, isEmpty);
    expect(v.totals, isEmpty);
  });

  test('a UPI id that is only a phone number still counts as a payee', () {
    expect(payeeKeyOf('9000000001@ybl'), '9000000001@ybl');
    expect(payeeKeyOf('Swiggy '), 'swiggy');
    expect(payeeKeyOf('  '), isNull);
  });

  test('a typed name reuses a known category', () {
    expect(categoryNamed(' food '), 'Food');
    expect(categoryNamed('Tea   stall'), 'Tea stall');
    expect(categoryNamed(' '), isNull);
  });

  test('equal totals keep a steady order', () {
    final v = view(
      [pay(dec(6), 10, 'Beta'), pay(dec(6), 10, 'Alpha')],
      {'alpha': 'B', 'beta': 'A'},
    );
    expect([for (final p in v.payees) p.key], ['alpha', 'beta']);
    expect([for (final t in v.totals) t.name], ['A', 'B']);
  });
}
