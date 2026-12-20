/// Mappers between Drift rows and domain objects.
///
/// Each entity has a `toDomain()` on its row class and a `toCompanion()` on
/// its domain class. Domain invariants that the contracts delegate to the
/// data layer are enforced by the `validate*` functions here, so invalid
/// data is rejected before it reaches SQLite (where CHECK constraints act as
/// a second line of defence).
library;

import 'package:drift/drift.dart';

import '../domain/budget/cycle.dart';
import '../domain/goals/goal.dart';
import '../domain/ledger/ledger.dart';
import 'database/kasho_database.dart';

/// Maps [AccountRow] to [Account].
extension AccountRowMapper on AccountRow {
  /// Converts this row to the domain type.
  Account toDomain() => Account(
    id: id,
    name: name,
    kind: kind,
    openingBalance: openingBalancePaise,
    openedOn: openedOn,
    billDay: billDay,
    dueDay: dueDay,
    isArchived: isArchived,
  );
}

/// Maps [Account] to an insertable companion.
extension AccountMapper on Account {
  /// Converts this account to a full-row companion.
  AccountsCompanion toCompanion() => AccountsCompanion.insert(
    id: id,
    name: name,
    kind: kind,
    openingBalancePaise: openingBalance,
    openedOn: openedOn,
    billDay: Value(billDay),
    dueDay: Value(dueDay),
    isArchived: Value(isArchived),
  );
}

/// Maps [TransactionRow] to [LedgerTransaction].
extension TransactionRowMapper on TransactionRow {
  /// Converts this row to the domain type. The timestamp comes back as a UTC
  /// instant (see `UtcMicrosConverter`).
  LedgerTransaction toDomain() => LedgerTransaction(
    id: id,
    accountId: accountId,
    amount: amountPaise,
    direction: direction,
    type: type,
    date: date,
    timestamp: timestampUs,
    source: source,
    status: status,
    categoryId: categoryId,
    merchant: merchant,
    note: note,
    goalId: goalId,
    fixedCostId: fixedCostId,
    transferPairId: transferPairId,
    refundOfId: refundOfId,
    counterpartyName: counterpartyName,
  );
}

/// Maps [LedgerTransaction] to an insertable companion.
extension TransactionMapper on LedgerTransaction {
  /// Converts this transaction to a companion covering every domain column.
  ///
  /// `raw_text_hash` is not part of the domain model, so it is left absent:
  /// an upsert of an existing row keeps the stored hash.
  TransactionsCompanion toCompanion() => TransactionsCompanion.insert(
    id: id,
    accountId: accountId,
    amountPaise: amount,
    direction: direction,
    type: type,
    date: date,
    timestampUs: timestamp,
    source: source,
    status: status,
    categoryId: Value(categoryId),
    merchant: Value(merchant),
    note: Value(note),
    goalId: Value(goalId),
    fixedCostId: Value(fixedCostId),
    transferPairId: Value(transferPairId),
    refundOfId: Value(refundOfId),
    counterpartyName: Value(counterpartyName),
  );
}

/// Maps [FixedCostRow] to [FixedCost].
extension FixedCostRowMapper on FixedCostRow {
  /// Converts this row to the domain type.
  FixedCost toDomain() => FixedCost(
    id: id,
    name: name,
    minAmount: minPaise,
    maxAmount: maxPaise,
    dueDayOfMonth: dueDayOfMonth,
    accountId: accountId,
    isActive: isActive,
    activeFrom: activeFrom,
  );
}

/// Maps [FixedCost] to an insertable companion.
extension FixedCostMapper on FixedCost {
  /// Converts this fixed cost to a full-row companion.
  FixedCostsCompanion toCompanion() => FixedCostsCompanion.insert(
    id: id,
    name: name,
    minPaise: minAmount,
    maxPaise: maxAmount,
    dueDayOfMonth: dueDayOfMonth,
    accountId: Value(accountId),
    isActive: Value(isActive),
    activeFrom: Value(activeFrom),
  );
}

/// Maps [GoalRow] to [Goal].
extension GoalRowMapper on GoalRow {
  /// Converts this row to the domain type.
  Goal toDomain() => Goal(
    id: id,
    name: name,
    kind: kind,
    priority: priority,
    createdOn: createdOn,
    targetMin: targetMinPaise,
    targetMax: targetMaxPaise,
    recurringAmount: recurringAmountPaise,
    deadline: deadline,
    savingStyle: savingStyle,
    isSurprise: isSurprise,
    status: status,
    emoji: emoji,
  );
}

/// Maps [Goal] to an insertable companion.
extension GoalMapper on Goal {
  /// Converts this goal to a companion covering every domain column.
  ///
  /// `shared_goal_id` (v2) is left absent so an upsert keeps it.
  GoalsCompanion toCompanion() => GoalsCompanion.insert(
    id: id,
    name: name,
    kind: kind,
    priority: priority,
    createdOn: createdOn,
    targetMinPaise: Value(targetMin),
    targetMaxPaise: Value(targetMax),
    recurringAmountPaise: Value(recurringAmount),
    deadline: Value(deadline),
    savingStyle: savingStyle,
    isSurprise: Value(isSurprise),
    status: status,
    emoji: Value(emoji),
  );
}

/// Rejects transactions that break the `LedgerTransaction` contract
/// invariant: `amount > 0`, the sign comes from the direction.
void validateTransaction(LedgerTransaction txn) {
  if (!txn.amount.isPositive) {
    // The amount itself is deliberately left out of the message: errors may
    // end up in logs, and logs must never carry financial data.
    throw ArgumentError('Transaction amount must be positive');
  }
}

/// Rejects fixed costs that break the `FixedCost` contract invariant
/// `0 ≤ minAmount ≤ maxAmount`, or an impossible due day.
void validateFixedCost(FixedCost cost) {
  if (cost.minAmount.isNegative || cost.minAmount > cost.maxAmount) {
    throw ArgumentError('Fixed cost needs 0 <= minAmount <= maxAmount');
  }
  if (cost.dueDayOfMonth < 1 || cost.dueDayOfMonth > 31) {
    throw ArgumentError.value(
      cost.dueDayOfMonth,
      'dueDayOfMonth',
      'must be 1..31',
    );
  }
}
