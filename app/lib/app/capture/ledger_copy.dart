/// Copy helper for [LedgerTransaction] used by capture and review (the
/// contract class has none; kept here so `ledger.dart` stays unchanged).
library;

import '../../domain/ledger/ledger.dart';

/// Field-wise copies of a transaction.
extension LedgerTransactionCopy on LedgerTransaction {
  /// A copy with the given fields replaced. Pass [clearTransferPair] to drop
  /// the transfer link and [clearFixedCost] to drop the bill link.
  LedgerTransaction copyWith({
    String? id,
    String? accountId,
    TxnType? type,
    TxnStatus? status,
    String? merchant,
    String? transferPairId,
    String? fixedCostId,
    bool clearTransferPair = false,
    bool clearFixedCost = false,
  }) => LedgerTransaction(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    amount: amount,
    direction: direction,
    type: type ?? this.type,
    date: date,
    timestamp: timestamp,
    source: source,
    status: status ?? this.status,
    categoryId: categoryId,
    merchant: merchant ?? this.merchant,
    note: note,
    goalId: goalId,
    fixedCostId: clearFixedCost ? null : (fixedCostId ?? this.fixedCostId),
    transferPairId: clearTransferPair
        ? null
        : (transferPairId ?? this.transferPairId),
    refundOfId: refundOfId,
    counterpartyName: counterpartyName,
  );
}
