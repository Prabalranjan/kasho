/// Words for plan advice (ADR-0013 §2): calm, companion tone.
///
/// English and Hinglish; Tamlish and Tenglish fall back to English until
/// the persona writer adds them (backlog B-50).
library;

import '../../core/money.dart';
import '../persona/persona.dart';
import '../persona/rupee_format.dart';
import 'plan_projection.dart';
import 'spending_plan.dart';

/// One advice line for [outcome] of a [scope] plan, in [language].
String planAdvice(
  PlanOutcome outcome, {
  required PlanScope scope,
  required PurseLanguage language,
}) {
  final hinglish = language == PurseLanguage.hinglish;
  String rs(Money m) => formatRupees(m);
  return switch (outcome) {
    OnTrack() =>
      hinglish
          ? 'Bilkul plan ke hisaab se. Aaram se chalo.'
          : 'Right in line with your month. Nice and steady.',
    SaveMore(:final extra) => switch (scope) {
      PlanScope.today =>
        hinglish
            ? 'Aaj ${rs(extra)} bachenge, aage ke dinon ke liye.'
            : '${rs(extra)} stays with you for the days ahead.',
      PlanScope.untilSalary =>
        hinglish
            ? 'Salary tak lagbhag ${rs(extra)} zyada bachoge.'
            : 'You’d save about ${rs(extra)} more by salary day.',
    },
    LeavesLess(:final perDayAfter, :final usualPerDay) =>
      hinglish
          ? 'Iske baad roz ${rs(perDayAfter)} milega, '
                '${rs(usualPerDay)} ki jagah.'
          : 'After today you’d have ${rs(perDayAfter)} a day instead of '
                '${rs(usualPerDay)}.',
    SavingShort(:final amount) =>
      hinglish
          ? 'Is hisaab se mahine ki saving ${rs(amount)} kam padegi.'
          : 'At this pace your monthly saving falls short by ${rs(amount)}.',
    GoalShort(:final publicName, :final isSurprise, :final amount) => () {
      final goal = isSurprise
          ? (hinglish ? 'aapka surprise' : 'your surprise')
          : publicName;
      return hinglish
          ? 'Is hisaab se $goal ke liye ${rs(amount)} kam padenge.'
          : 'At this pace $goal would be ${rs(amount)} short.';
    }(),
  };
}
