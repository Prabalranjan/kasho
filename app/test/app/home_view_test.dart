// Code review of WP 1b-UI-07: the home view models (entries, bills due).

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/home_view.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/budget/cycle.dart';
import 'package:kasho/domain/capture/capture_packages.dart';
import 'package:kasho/domain/capture/fingerprint.dart';
import 'package:kasho/domain/capture/parsed_transaction.dart';
import 'package:kasho/domain/goals/goal.dart';
import 'package:kasho/domain/ledger/ledger.dart';

LedgerTransaction _txn(
  String id, {
  required CalendarDate date,
  DateTime? at,
  TxnDirection direction = TxnDirection.debit,
  TxnType type = TxnType.spend,
  TxnSource source = TxnSource.notification,
  String accountId = 'hdfc',
  String? pair,
  String? fixedCostId,
}) => LedgerTransaction(
  id: id,
  accountId: accountId,
  amount: const Money.rupees(50),
  direction: direction,
  type: type,
  date: date,
  timestamp: at ?? DateTime(date.year, date.month, date.day, 12),
  source: source,
  transferPairId: pair,
  fixedCostId: fixedCostId,
);

CaptureFingerprint _print(String txnId, {String last4 = '4321'}) =>
    CaptureFingerprint(
      textHash: 'h-$txnId',
      packageName: CapturePackages.phonePe,
      postedAt: DateTime(2026, 12, 15, 12),
      amount: const Money.rupees(50),
      direction: TxnDirection.credit,
      kind: CaptureKind.spend,
      hint: AccountHint(institution: Institution.tmb, last4: last4),
      transactionId: txnId,
    );

void main() {
  final dec15 = CalendarDate(2026, 12, 15);

  group('v4 §5: yearly-bill pots are not goals', () {
    Goal goal(String id, String name) => Goal(
      id: id,
      name: name,
      kind: GoalKind.recurring,
      priority: 1,
      createdOn: CalendarDate(2026, 12, 1),
      recurringAmount: const Money.rupees(500),
    );

    test('billfund-* is a bill pot; anything else is a savings goal', () {
      final prime = GoalStanding(
        goal: goal('billfund-prime', 'Prime'),
        setAside: const Money.rupees(299),
      );
      final savings = GoalStanding(
        goal: goal('goal-savings', 'Savings'),
        setAside: const Money.rupees(25500),
        plannedThisMonth: const Money.rupees(15000),
      );
      expect(prime.isBillPot, isTrue);
      expect(savings.isBillPot, isFalse);
      expect(savings.plannedThisMonth, const Money.rupees(15000));
      expect(prime.plannedThisMonth, Money.zero, reason: 'default');
    });
  });

  group('review finding 1: an entry learns only from its own alert', () {
    test('a transfer leg without its own alert does not borrow the '
        "partner's hint", () {
      final out = _txn('out', date: dec15, pair: 'in', type: TxnType.transfer);
      final into = _txn(
        'in',
        date: dec15,
        pair: 'out',
        type: TxnType.transfer,
        direction: TxnDirection.credit,
        accountId: 'tmb',
      );
      final [entry] = buildDayEntries(
        [out, into],
        prints: {'in': _print('in')},
        accountNames: const {},
      );
      expect(entry.id, 'out', reason: 'a pair shows from its debit leg');
      expect(entry.toReviewItem().hintIsOwn, isFalse);
    });

    test('an entry with its own alert keeps hintIsOwn', () {
      final t = _txn('a', date: dec15, direction: TxnDirection.credit);
      final [entry] = buildDayEntries(
        [t],
        prints: {'a': _print('a')},
        accountNames: const {},
      );
      expect(entry.toReviewItem().hintIsOwn, isTrue);
    });
  });

  group('review finding 3: dates, not alert times, order the list', () {
    test('a captured entry dated earlier than it was posted sorts by '
        'its date', () {
      // Dated 13 Dec from the SMS text, posted on 15 Dec.
      final late = _txn(
        'late',
        date: CalendarDate(2026, 12, 13),
        at: DateTime(2026, 12, 15, 9),
      );
      final yesterday = _txn(
        'y',
        date: CalendarDate(2026, 12, 14),
        at: DateTime(2026, 12, 14, 8),
      );
      final today = _txn('t', date: dec15, at: DateTime(2026, 12, 15, 7));
      final out = buildDayEntries(
        [late, yesterday, today],
        prints: const {},
        accountNames: const {},
      );
      expect([for (final e in out) e.id], ['t', 'y', 'late']);
    });

    test('the time is shown only when it falls on the entry date', () {
      final same = _txn('s', date: dec15, at: DateTime(2026, 12, 15, 18, 2));
      final other = _txn(
        'o',
        date: CalendarDate(2026, 12, 13),
        at: DateTime(2026, 12, 15, 9, 30),
      );
      final [a, b] = buildDayEntries(
        [same, other],
        prints: const {},
        accountNames: const {},
      );
      expect(a.timeIsOnDate, isTrue);
      expect(b.timeIsOnDate, isFalse);
    });
  });

  group('review finding 7: one row per bill, the next unpaid date', () {
    // Salary day 30: the cycle 28 Feb – 29 Mar holds two due dates for a
    // bill due on the 29th (28 Feb, clamped, and 29 Mar).
    final cycle = Cycle(
      start: CalendarDate(2027, 2, 28),
      end: CalendarDate(2027, 3, 29),
    );
    const rent = FixedCost(
      id: 'rent',
      name: 'Rent',
      minAmount: Money.rupees(18000),
      maxAmount: Money.rupees(18000),
      dueDayOfMonth: 29,
    );

    test('two due dates in one cycle make one row', () {
      final due = billsDueIn(cycle, [rent], const <LedgerTransaction>[]);
      expect(due, hasLength(1));
      expect(due.single.dueOn, CalendarDate(2027, 2, 28));
    });

    test('one payment moves it to the next due date, two clear it', () {
      final paid = _txn(
        'p1',
        date: CalendarDate(2027, 3, 1),
        type: TxnType.fixedCostPayment,
        fixedCostId: 'rent',
      );
      expect(
        billsDueIn(cycle, [rent], [paid]).single.dueOn,
        CalendarDate(2027, 3, 29),
      );
      final again = _txn(
        'p2',
        date: CalendarDate(2027, 3, 20),
        type: TxnType.fixedCostPayment,
        fixedCostId: 'rent',
      );
      expect(billsDueIn(cycle, [rent], [paid, again]), isEmpty);
    });
  });
}
