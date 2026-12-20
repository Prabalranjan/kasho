/// A spend typed by hand and the bank alert for the same payment (backlog
/// B-26, Architect ruling 2026-12-18; ADR-0012 §4 extended to manual
/// entries; BLUEPRINT D3 review).
///
/// Pure: no clock, no I/O. The caller decides what to do with a match; a
/// captured spend that matches is never dropped silently, it waits in To
/// review with "Same payment" / "Different payment".
library;

import '../ledger/ledger.dart';

/// How far apart in time a typed spend and an alert may be and still be one
/// payment: ±3 hours (Architect ruling 2026-12-18, B-26).
const typedMatchWindow = Duration(hours: 3);

/// A counted spend: money out of type [TxnType.spend] that counts,
/// confirmed or waiting in To review (counted provisionally, BLUEPRINT D3).
bool _countedSpend(LedgerTransaction t) =>
    t.direction == TxnDirection.debit && t.type == TxnType.spend && t.isCounted;

/// The entry among [others] that is most likely the same payment as
/// [candidate], or null.
///
/// Rule (B-26): both are spends (debit, [TxnType.spend]); the other one is
/// counted (confirmed, or waiting in To review), comes from the other side (a typed
/// [candidate] looks only at captured entries and the other way round), is
/// not in [linked], has the same amount to the paisa, the same `date`, and
/// a timestamp at most [window] away (inclusive). Ties: the closest
/// timestamp, then the smallest id.
LedgerTransaction? findSamePayment(
  LedgerTransaction candidate,
  Iterable<LedgerTransaction> others, {
  Set<String> linked = const {},
  Duration window = typedMatchWindow,
}) {
  if (candidate.direction != TxnDirection.debit ||
      candidate.type != TxnType.spend) {
    return null;
  }
  final typed = candidate.source == TxnSource.manual;
  LedgerTransaction? best;
  Duration? bestGap;
  for (final t in others) {
    if (t.id == candidate.id || linked.contains(t.id)) continue;
    if (!_countedSpend(t)) continue;
    if ((t.source == TxnSource.manual) == typed) continue;
    if (t.amount != candidate.amount || t.date != candidate.date) continue;
    final gap = t.timestamp.difference(candidate.timestamp).abs();
    if (gap > window) continue;
    if (best == null ||
        gap < bestGap! ||
        (gap == bestGap && t.id.compareTo(best.id) < 0)) {
      best = t;
      bestGap = gap;
    }
  }
  return best;
}
