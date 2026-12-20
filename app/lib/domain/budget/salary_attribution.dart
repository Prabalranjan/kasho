/// Which cycle each salary pays for (BLUEPRINT §4.2, backlog B-02).
///
/// Derived, never stored: every read walks all counted salaries in date
/// order, so an edited date, an ignored duplicate or a restored salary is
/// reflected at once and nothing can go stale.
///
/// Rule (local, so it can never cascade): a salary funds **the next cycle**
/// when its own cycle (the one containing its date) is already **paid**:
/// salary dated earlier in that same cycle, net of reversals, has reached
/// [salaryPaidShare]% of the expected salary. Otherwise it funds **its own
/// cycle**. The decision looks only at salaries dated in the same cycle, so
/// one unusual credit moves at most itself, by at most one cycle, and never
/// shifts the salaries after it. A low bar (a quarter) means a ₹1 test
/// credit doesn't count as pay, while unpaid leave or a raise of up to 4×
/// never re-opens history. So:
/// - on-time and late salaries (even on the 29th) fund their own cycle;
/// - an early salary before a holiday, or a festival advance, funds the next
///   cycle when this cycle's pay already came;
/// - a reversal (salary debit) goes with the latest salary credit, unless
///   that credit funded a cycle before the reversal's own: then it lowers
///   its own (open) cycle, never a closed one.
///
/// Known limit: split pay or arrears inside one cycle: the later part funds
/// the next cycle. Totals are right; only timing moves, by one cycle.
///
/// The cycle tracking started in: if onboarding says its salary already
/// arrived (`firstCycleAlreadyPaid`), salaries dated in it after the
/// tracking start fund the next cycle, as if the earlier pay were recorded.
///
/// Closed cycles are frozen (ADR-0010 §7): re-attributing history after a
/// late edit is part of backlog B-16.
library;

import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../ledger/ledger.dart';
import 'cycle.dart';

/// Share of the expected salary, in percent, of salary dated in a cycle
/// after which that cycle counts as paid and further salaries dated in it
/// fund the next cycle (BLUEPRINT §4.2, B-02).
const int salaryPaidShare = 25;

/// Share of the expected salary, in percent, below which an early-only
/// cycle (no pay dated in it yet) is propped up to the expected salary, so a
/// small festival advance never starves the next cycle
/// (BLUEPRINT §4.2, B-02; `DefaultBudgetEngine`).
const int salaryTopUpShare = 50;

/// [share]% of [expectedSalary], rounded up (BLUEPRINT §4.2, B-02).
Money shareOfSalary(Money expectedSalary, int share) =>
    expectedSalary.times(share).ceilDiv(100);

/// Groups counted [salaries] by the start of the cycle each one funds
/// (BLUEPRINT §4.2, B-02).
///
/// Only [TxnType.salary] transactions that are counted are used; anything
/// else in [salaries] is ignored. Deterministic for any input order.
Map<CalendarDate, List<LedgerTransaction>> attributeSalaries({
  required Iterable<LedgerTransaction> salaries,
  required CycleCalendar calendar,
  required Money expectedSalary,
  required CalendarDate trackingStart,
  required bool firstCycleAlreadyPaid,
}) {
  final paidAt = shareOfSalary(expectedSalary, salaryPaidShare);
  final ordered =
      salaries.where((t) => t.type == TxnType.salary && t.isCounted).toList()
        ..sort((a, b) {
          final byDate = a.date.compareTo(b.date);
          if (byDate != 0) return byDate;
          final byTime = a.timestamp.compareTo(b.timestamp);
          return byTime != 0 ? byTime : a.id.compareTo(b.id);
        });
  final firstCycle = calendar.cycleContaining(trackingStart);

  // Net salary dated in each cycle so far (by date, not by attribution).
  final datedIn = <CalendarDate, Money>{};
  final funded = <CalendarDate, List<LedgerTransaction>>{};
  CalendarDate? lastCredit;

  for (final t in ordered) {
    final own = calendar.cycleContaining(t.date);
    final CalendarDate target;
    if (t.direction == TxnDirection.debit) {
      // A reversal goes with the credit it reverses, but never to a cycle
      // before its own (that one may be closed and frozen).
      final credit = lastCredit;
      target = credit != null && !credit.isBefore(own.start)
          ? credit
          : own.start;
    } else {
      final alreadyPaid =
          ((datedIn[own.start] ?? Money.zero) >= paidAt && paidAt.isPositive) ||
          (firstCycleAlreadyPaid &&
              own == firstCycle &&
              t.date.isAfter(trackingStart));
      target = alreadyPaid ? calendar.nextCycle(own).start : own.start;
      lastCredit = target;
    }
    datedIn[own.start] = (datedIn[own.start] ?? Money.zero) + signedSalary(t);
    (funded[target] ??= []).add(t);
  }
  return funded;
}

/// A salary's signed amount: a credit adds, a debit (reversal) subtracts
/// (BLUEPRINT §4.2, B-02).
Money signedSalary(LedgerTransaction t) =>
    t.direction == TxnDirection.credit ? t.amount : -t.amount;
