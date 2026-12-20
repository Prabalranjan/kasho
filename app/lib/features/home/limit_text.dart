/// How a change moved today's limit, in words (CEO 2026-12-16/18). With the
/// user's own plan active the shown limit is the plan, so the message says
/// Kasho's number changed and the plan stays (review of WP 1d-06).
library;

import '../../core/money.dart';
import '../../domain/persona/rupee_format.dart';
import '../../domain/plan/spending_plan.dart';

/// "[done]. Today's limit is now ₹X (was ₹Y)", or the plan-aware and
/// hidden-amount forms.
String limitMovedText({
  required String done,
  required Money? before,
  required Money? after,
  required SpendingPlan? plan,
  required bool hidden,
}) {
  if (before == null || after == null) return done;
  if (after == before) return '$done. Today’s limit stays the same';
  if (hidden) return '$done. Your daily limit changed';
  final moved = '${formatRupees(after)} (was ${formatRupees(before)})';
  return plan == null
      ? '$done. Today’s limit is now $moved'
      : '$done. Kasho’s number is now $moved; your plan stays '
            '${formatRupees(plan.daily)} a day';
}
