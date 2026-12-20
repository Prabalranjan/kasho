// B-26: the pure rule matching a typed spend and a bank alert (±3 h, same
// amount to the paisa, same day, counted spends only).

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/capture/typed_match.dart';
import 'package:kasho/domain/ledger/ledger.dart';

import '../../fixtures/persona_a.dart';

void main() {
  DateTime at(int h, [int m = 0]) => DateTime(2026, 12, 10, h, m);

  LedgerTransaction spend(
    String id, {
    required TxnSource source,
    DateTime? time,
    Money? amount,
    TxnType type = TxnType.spend,
    TxnStatus status = TxnStatus.confirmed,
    TxnDirection direction = TxnDirection.debit,
  }) {
    final t = time ?? at(13);
    return LedgerTransaction(
      id: id,
      accountId: PersonaA.hdfcId,
      amount: amount ?? rs(250),
      direction: direction,
      type: type,
      date: PersonaA.dec(t.day),
      timestamp: t,
      source: source,
      status: status,
    );
  }

  LedgerTransaction typed(String id, {DateTime? time, Money? amount}) =>
      spend(id, source: TxnSource.manual, time: time, amount: amount);

  LedgerTransaction alert(String id, {DateTime? time, Money? amount}) =>
      spend(id, source: TxnSource.notification, time: time, amount: amount);

  test('typed ₹250 at 13:00 and its ₹250 alert at 15:30 are one', () {
    final t = typed('m1');
    expect(findSamePayment(alert('c1', time: at(15, 30)), [t]), t);
    // And the other way round: typing after the alert.
    final c = alert('c1', time: at(15, 30));
    expect(findSamePayment(typed('m2'), [c]), c);
  });

  test('exactly 3 h apart matches; 3 h 1 min does not', () {
    final t = typed('m1');
    expect(findSamePayment(alert('c1', time: at(16)), [t]), t);
    expect(findSamePayment(alert('c1', time: at(16, 1)), [t]), isNull);
    expect(findSamePayment(alert('c1', time: at(10)), [t]), t);
    expect(findSamePayment(alert('c1', time: at(9, 59)), [t]), isNull);
  });

  test('3 h 30 min, another day, or one rupee more: no match', () {
    final t = typed('m1');
    expect(findSamePayment(alert('c1', time: at(16, 30)), [t]), isNull);
    expect(
      findSamePayment(alert('c1', time: DateTime(2026, 12, 11, 0, 30)), [
        typed('m1', time: at(23)),
      ]),
      isNull,
      reason: '1 h 30 min apart but a different day',
    );
    expect(findSamePayment(alert('c1', amount: rs(251)), [t]), isNull);
    expect(
      findSamePayment(alert('c1', amount: const Money.paise(25001)), [t]),
      isNull,
      reason: 'one paisa more',
    );
  });

  test('only counted spends of the other side, not linked ones', () {
    final pool = [
      typed('m-ignored').copyWithStatus(TxnStatus.ignored),
      spend('m-income', source: TxnSource.manual, type: TxnType.income),
      spend('m-bill', source: TxnSource.manual, type: TxnType.transfer),
      alert('c-same-side'),
      typed('m-linked'),
    ];
    expect(findSamePayment(alert('c1'), pool, linked: {'m-linked'}), isNull);
    // A candidate that isn't a spend never matches.
    expect(
      findSamePayment(
        spend('c2', source: TxnSource.notification, type: TxnType.income),
        [typed('m1')],
      ),
      isNull,
    );
    // An entry never matches itself.
    final self = typed('m1');
    expect(findSamePayment(self, [self]), isNull);
  });

  test('two candidates: the closest time wins, then the smaller id', () {
    final early = typed('m2', time: at(12));
    final near = typed('m3', time: at(14, 30));
    expect(findSamePayment(alert('c1', time: at(15)), [early, near]), near);
    final a = typed('m-a', time: at(14));
    final b = typed('m-b', time: at(16));
    expect(findSamePayment(alert('c1', time: at(15)), [b, a]), a);
  });
}

extension on LedgerTransaction {
  LedgerTransaction copyWithStatus(TxnStatus s) => LedgerTransaction(
    id: id,
    accountId: accountId,
    amount: amount,
    direction: direction,
    type: type,
    date: date,
    timestamp: timestamp,
    source: source,
    status: s,
  );
}
