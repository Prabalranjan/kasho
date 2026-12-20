/// Ledger contract: accounts and typed transactions (ADR-0006, BLUEPRINT §4.1).
///
/// Money never moves inside Kasho. The ledger records what happened in the
/// user's real accounts and classifies each movement with exactly one
/// [TxnType], which decides how it affects the budget.
///
/// Owner: Chief Architect (contract). Changes require an ADR or BLUEPRINT update.
library;

import '../../core/calendar_date.dart';
import '../../core/money.dart';

/// Kind of real-world account.
enum AccountKind {
  /// Savings/current account (e.g. HDFC, TMB).
  bank,

  /// Credit card. Spending on it counts on the swipe day (BLUEPRINT D2).
  creditCard,

  /// Physical cash wallet (BLUEPRINT D5).
  cash,

  /// Prepaid wallet (e.g. Paytm wallet balance).
  wallet,
}

/// A real-world account the user tracks.
final class Account {
  /// Creates an account.
  const Account({
    required this.id,
    required this.name,
    required this.kind,
    required this.openingBalance,
    required this.openedOn,
    this.billDay,
    this.dueDay,
    this.isArchived = false,
  });

  /// Stable identifier.
  final String id;

  /// Display name, e.g. "HDFC Salary".
  final String name;

  /// Account kind.
  final AccountKind kind;

  /// Balance when tracking started. For a credit card this is the amount
  /// **owed** at install, stored as a positive number, and becomes a one-time
  /// opening liability in cycle 1 (BLUEPRINT §4.2).
  final Money openingBalance;

  /// Date tracking started for this account.
  final CalendarDate openedOn;

  /// Credit card statement day of month, if [kind] is [AccountKind.creditCard].
  final int? billDay;

  /// Credit card payment due day of month, if [kind] is [AccountKind.creditCard].
  final int? dueDay;

  /// Hidden from pickers but kept for history.
  final bool isArchived;
}

/// Whether money left or entered the account.
enum TxnDirection {
  /// Money left the account (or card balance owed increased).
  debit,

  /// Money entered the account (or card balance owed decreased).
  credit,
}

/// How a transaction affects the budget. Exactly one per transaction.
enum TxnType {
  /// Everyday spending. Reduces free-to-spend.
  spend,

  /// Extra money received: bonus, cashback, gift, cash received. Adds to
  /// the cycle's income on top of the salary (BLUEPRINT §4.1 "extras prompt
  /// allocation").
  income,

  /// Pay that funds a cycle (BLUEPRINT §4.1, §4.2). It **replaces** the
  /// expected salary rather than adding to it. Which cycle it funds is
  /// derived from all salaries in date order (`attributeSalaries`), never
  /// stored, so edits and ignored duplicates can't leave it stale. Stored by
  /// name, so adding this value is schema-safe.
  salary,

  /// Undoes (part of) an earlier spend: returns, failed/reversed UPI.
  /// Not income. Links to the original via `refundOfId` when known.
  refund,

  /// Movement between the user's own accounts: ATM (bank → cash),
  /// own-account transfers, **credit card bill payment** (bank → card).
  /// Never affects free-to-spend. Recorded as a linked pair.
  transfer,

  /// Money set aside for a goal (virtual reserve or real deposit).
  goalSaving,

  /// Spending paid from a goal (e.g. trip costs). Consumes the goal,
  /// **not** the daily allowance.
  goalSpending,

  /// A debit matched to a fixed cost (EMI, subscription). Consumes that
  /// fixed cost's reserve; never counted as a spend (BLUEPRINT §4.2).
  fixedCostPayment,

  /// Money lent to someone; expected back.
  lent,

  /// Repayment received for an earlier [lent].
  lentRepaid,

  /// Money borrowed from someone; to be repaid.
  borrowed,

  /// Repayment made for an earlier [borrowed].
  borrowedRepaid,
}

/// Where a transaction came from.
enum TxnSource {
  /// Entered by the user.
  manual,

  /// Parsed from a bank/UPI notification (ADR-0002).
  notification,
}

/// Review state of a transaction.
enum TxnStatus {
  /// Counted in the budget.
  confirmed,

  /// Auto-captured but uncertain; counted provisionally, shown in the daily
  /// review list (BLUEPRINT D3).
  needsReview,

  /// User dismissed it (duplicate, irrelevant). Not counted.
  ignored,
}

/// One movement of money in one account.
final class LedgerTransaction {
  /// Creates a transaction.
  const LedgerTransaction({
    required this.id,
    required this.accountId,
    required this.amount,
    required this.direction,
    required this.type,
    required this.date,
    required this.timestamp,
    required this.source,
    this.status = TxnStatus.confirmed,
    this.categoryId,
    this.merchant,
    this.note,
    this.goalId,
    this.fixedCostId,
    this.transferPairId,
    this.refundOfId,
    this.counterpartyName,
  });
  // Invariant (validated by the data layer and tests): amount > 0;
  // the sign comes from [direction].

  /// Stable identifier.
  final String id;

  /// Account the money moved in.
  final String accountId;

  /// Always positive. Sign comes from [direction].
  final Money amount;

  /// Debit or credit.
  final TxnDirection direction;

  /// Budget classification.
  final TxnType type;

  /// Budget day this transaction belongs to.
  final CalendarDate date;

  /// Exact moment, for ordering and dedup.
  final DateTime timestamp;

  /// Manual or captured.
  final TxnSource source;

  /// Review state. Only confirmed and needsReview are counted.
  final TxnStatus status;

  /// Spending category, if any.
  final String? categoryId;

  /// Merchant or payee as shown to the user.
  final String? merchant;

  /// Free-text note.
  final String? note;

  /// Goal for [TxnType.goalSaving] / [TxnType.goalSpending].
  final String? goalId;

  /// Fixed cost for [TxnType.fixedCostPayment].
  final String? fixedCostId;

  /// The other leg of a [TxnType.transfer].
  final String? transferPairId;

  /// Original spend for a [TxnType.refund].
  final String? refundOfId;

  /// Person for lent/borrowed.
  final String? counterpartyName;

  /// True if this transaction counts toward the budget.
  bool get isCounted => status != TxnStatus.ignored;
}
