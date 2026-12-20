/// The "Your plan" chip under home's tank (ADR-0013; CEO 2026-12-15):
/// shows the user's own limit beside Kasho's number, or invites setting one.
library;

import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/kasho_motion.dart';
import '../../app/theme/kasho_tokens.dart';
import '../../core/money.dart';
import '../../domain/persona/rupee_format.dart';
import '../../domain/plan/spending_plan.dart';
import '../common/components/components.dart';

/// "Your plan ₹500 a day · Kasho says ₹1,350", or "Plan your own limit".
String planChipLabel(
  SpendingPlan? plan,
  Money kashoSays, {
  bool hidden = false,
}) {
  if (plan == null) return 'Plan your own limit';
  String r(Money m) => hidden ? amountMask : formatRupees(m);
  final when = switch (plan.scope) {
    PlanScope.today => 'today',
    PlanScope.untilSalary => 'a day',
  };
  return 'Your plan ${r(plan.daily)} $when · Kasho says ${r(kashoSays)}';
}

/// [planChipLabel] in two lines, so the chip never cuts it short with "…"
/// on a narrow phone or with large text (CEO 2026-12-20): the plan, then
/// Kasho's number; the second line is null when no plan is set.
(String, String?) planChipLines(
  SpendingPlan? plan,
  Money kashoSays, {
  bool hidden = false,
}) {
  final label = planChipLabel(plan, kashoSays, hidden: hidden);
  final at = label.indexOf(' · ');
  if (at < 0) return (label, null);
  return (label.substring(0, at), label.substring(at + 3));
}

/// The chip.
class PlanChip extends StatelessWidget {
  /// Creates the chip.
  const PlanChip({
    required this.plan,
    required this.kashoSays,
    required this.hidden,
    required this.onTap,
    super.key,
  });

  /// The active plan, if any.
  final SpendingPlan? plan;

  /// Kasho's safe-to-spend for today (never changed by the plan).
  final Money kashoSays;

  /// Amounts masked.
  final bool hidden;

  /// Opens the plan sheet.
  final Future<void> Function() onTap;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final lines = planChipLines(plan, kashoSays, hidden: hidden);
    return Semantics(
      button: true,
      hint: 'Set what you plan to spend',
      child: Pressable(
        key: const Key('plan-chip'),
        haptic: KashoHaptic.light,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: KashoTokens.s3,
            vertical: KashoTokens.s2,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                LucideIcons300.target,
                size: 16,
                color: plan == null ? t.textSecondary : t.accent,
              ),
              const SizedBox(width: KashoTokens.s2),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lines.$1,
                      softWrap: true,
                      style: KashoType.callout.copyWith(
                        color: plan == null ? t.textSecondary : t.textPrimary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (lines.$2 case final second?)
                      Text(
                        second,
                        softWrap: true,
                        style: KashoType.caption.copyWith(
                          color: t.textSecondary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
