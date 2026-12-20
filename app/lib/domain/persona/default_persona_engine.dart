/// Default persona engine: the purse's moods and voice (BLUEPRINT §5, D8,
/// D9, D13).
library;

import '../../core/money.dart';
import 'message_bank.dart';
import 'persona.dart';
import 'rupee_format.dart';

/// Implements [PersonaEngine] with the curated [MessageBank].
///
/// Pure and deterministic: the same inputs and seed always give the same
/// message. No logging (messages can contain amounts and merchants).
final class DefaultPersonaEngine implements PersonaEngine {
  /// Creates the engine.
  const DefaultPersonaEngine();

  /// Share of the allowance (in percent) at which the purse turns
  /// [Mood.nervous]: spending ≥ 80% of today's allowance (BLUEPRINT §5).
  static const int nervousAtPercent = 80;

  /// Days without opening the app after which the purse shows
  /// [Mood.missingYou]. Takes precedence over every other mood.
  static const int missingYouAfterDays = 3;

  /// Cash balance strictly below this shows [Mood.lowCash] (unless dizzy).
  static const Money lowCashBelow = Money.rupees(200);

  @override
  Mood moodFor({
    required Money allowance,
    required Money spentToday,
    int daysSinceLastOpen = 0,
    Money? cashBalance,
  }) {
    if (daysSinceLastOpen >= missingYouAfterDays) return Mood.missingYou;
    final dayMood = _dayMood(allowance, spentToday);
    if (dayMood == Mood.dizzy) return Mood.dizzy;
    if (cashBalance != null && cashBalance < lowCashBelow) {
      return Mood.lowCash;
    }
    return dayMood;
  }

  /// happy / nervous / dizzy from today's numbers alone.
  ///
  /// Integer-only comparison (ADR-0004): `spent × 100 ≥ allowance × 80`.
  /// A zero allowance with zero spend is happy; any spend over it is dizzy.
  static Mood _dayMood(Money allowance, Money spent) {
    if (spent > allowance) return Mood.dizzy;
    if (spent.isPositive &&
        spent.paise * 100 >= allowance.paise * nervousAtPercent) {
      return Mood.nervous;
    }
    return Mood.happy;
  }

  @override
  PurseMessage messageFor(
    PersonaEvent event, {
    required PersonaSettings settings,
    required MessageSurface surface,
    int seed = 0,
  }) {
    final lang = settings.language;
    final (kind, mood, values, secretName) = switch (event) {
      IncomeArrived(:final amount, :final isSalary) => (
        isSalary ? MessageKind.salaryArrived : MessageKind.extraIncome,
        isSalary ? Mood.excited : Mood.happy,
        {'amount': formatRupees(amount)},
        null,
      ),
      SpendRecorded() => _spend(event, lang),
      MorningBriefing(:final allowance) => (
        allowance.isPositive ? MessageKind.morning : MessageKind.morningZero,
        Mood.happy,
        {'allowance': formatRupees(allowance)},
        null,
      ),
      NightRecap(:final spent, :final allowance) => _night(spent, allowance),
      GoalReached(:final goalName, :final isSurprise) =>
        _redact(isSurprise, surface)
            ? (
                MessageKind.goalReachedSurprise,
                Mood.celebrating,
                const <String, String>{},
                goalName,
              )
            : (
                MessageKind.goalReached,
                Mood.celebrating,
                {'goal': goalName},
                null,
              ),
      GoalProgress(
        :final goalName,
        :final isSurprise,
        :final percent,
        :final remaining,
      ) =>
        (
          _redact(isSurprise, surface)
              ? MessageKind.goalProgressSurprise
              : MessageKind.goalProgress,
          Mood.happy,
          {
            'goal': goalName,
            'percent': '${percent.clamp(0, 100)}',
            // Money still needed rounds up, never shows ₹0 while unfunded.
            'remaining': formatRupeesUp(Money.max(remaining, Money.zero)),
          },
          _redact(isSurprise, surface) ? goalName : null,
        ),
      ZeroSpendDay() => (
        MessageKind.zeroSpendDay,
        Mood.proud,
        const <String, String>{},
        null,
      ),
      StreakMilestone(:final days) => (
        MessageKind.streakMilestone,
        Mood.proud,
        {'days': '$days'},
        null,
      ),
      LeftoverAvailable(:final amount) => (
        MessageKind.leftover,
        Mood.proud,
        {'amount': formatRupees(amount)},
        null,
      ),
      // Callers send Inactive only from missingYouAfterDays (3) onward, the
      // same threshold as moodFor; the templates say "{days} days" (plural).
      Inactive(:final days) => (
        MessageKind.inactive,
        Mood.missingYou,
        {'days': '$days'},
        null,
      ),
      LowCash(:final cashBalance) => (
        MessageKind.lowCash,
        Mood.lowCash,
        {'cash': formatRupees(cashBalance)},
        null,
      ),
      FixedCostExceeded(:final costName, :final excess) => (
        MessageKind.fixedCostExceeded,
        Mood.nervous,
        {'cost': costName, 'excess': formatRupeesUp(excess)},
        null,
      ),
      GoalSurplusReleased(:final goalName, :final isSurprise, :final amount) =>
        (
          MessageKind.goalSurplus,
          Mood.happy,
          {
            'goal': _goalLabel(goalName, isSurprise, surface),
            'amount': formatRupees(amount),
          },
          _redact(isSurprise, surface) ? goalName : null,
        ),
      GoalReserveChanged(
        :final goalName,
        :final isSurprise,
        :final previous,
        :final current,
      ) =>
        (
          current > previous ? MessageKind.reserveUp : MessageKind.reserveDown,
          current > previous ? Mood.nervous : Mood.happy,
          {
            'goal': _goalLabel(goalName, isSurprise, surface),
            'from': formatRupeesUp(previous),
            'to': formatRupeesUp(current),
          },
          _redact(isSurprise, surface) ? goalName : null,
        ),
      GoalUnrealistic(
        :final goalName,
        :final isSurprise,
        :final neededPerCycle,
        :final shortPerCycle,
      ) =>
        (
          MessageKind.goalUnrealistic,
          Mood.nervous,
          {
            'goal': _goalLabel(goalName, isSurprise, surface),
            'needed': formatRupeesUp(neededPerCycle),
            'short': formatRupeesUp(shortPerCycle),
          },
          _redact(isSurprise, surface) ? goalName : null,
        ),
    };

    final template = MessageBank.pick(kind, settings.personality, lang, seed);
    var text = _capitalise(_fill(template, values));
    if (secretName != null) text = _scrub(text, secretName);
    return PurseMessage(text: text, mood: mood);
  }

  /// `{goal}` value: the name, or 🎁 where a surprise must stay hidden (D13).
  static String _goalLabel(
    String name,
    bool isSurprise,
    MessageSurface surface,
  ) => _redact(isSurprise, surface) ? '🎁' : name;

  /// D13: a surprise goal's name may appear only on [MessageSurface.goalDetail].
  static bool _redact(bool isSurprise, MessageSurface surface) =>
      isSurprise && surface != MessageSurface.goalDetail;

  static (MessageKind, Mood, Map<String, String>, String?) _spend(
    SpendRecorded e,
    PurseLanguage lang,
  ) {
    final merchant =
        _nonEmpty(e.merchant) ??
        _nonEmpty(e.categoryName) ??
        MessageBank.unknownMerchant[lang]!;
    final values = {
      'amount': formatRupees(e.amount),
      'merchant': merchant,
      'left': formatRupees(e.leftToday),
      // A shortfall rounds up: 58 paise over reads "₹1 over", not "₹0".
      'over': formatRupeesUp(Money.max(-e.leftToday, Money.zero)),
    };
    // A-13: a negative leftToday is an overspend → dizzy, gentle tone.
    if (e.leftToday.isNegative) {
      return (MessageKind.spendOver, Mood.dizzy, values, null);
    }
    // Under one rupee left would read "₹0 left"; treat it as all used.
    if (e.leftToday < _oneRupee) {
      return (MessageKind.spendAllUsed, Mood.nervous, values, null);
    }
    return (MessageKind.spendOk, Mood.happy, values, null);
  }

  static (MessageKind, Mood, Map<String, String>, String?) _night(
    Money spent,
    Money allowance,
  ) {
    final values = {
      'spent': formatRupees(spent),
      'saved': formatRupees(allowance - spent),
      // A shortfall rounds up: under a rupee over reads "₹1 over".
      'over': formatRupeesUp(Money.max(spent - allowance, Money.zero)),
    };
    // Zero or net-negative spend (refunds outweigh spends) both read as
    // "nothing went out today": in net terms that is true.
    if (!spent.isPositive) {
      return (MessageKind.nightZero, Mood.proud, values, null);
    }
    return switch (_dayMood(allowance, spent)) {
      Mood.dizzy => (MessageKind.nightOver, Mood.dizzy, values, null),
      Mood.nervous => (MessageKind.nightNear, Mood.nervous, values, null),
      _ => (MessageKind.nightUnder, Mood.happy, values, null),
    };
  }

  static const Money _oneRupee = Money.rupees(1);

  static String? _nonEmpty(String? s) {
    final t = s?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  static final RegExp _placeholder = RegExp(r'\{(\w+)\}');

  /// Replaces `{key}` tokens in one pass, so user text (merchant or goal
  /// names containing braces) is never re-expanded.
  static String _fill(String template, Map<String, String> values) =>
      template.replaceAllMapped(_placeholder, (m) => values[m[1]!] ?? m[0]!);

  /// Upper-cases the first letter, for templates that open with a filled-in
  /// word (e.g. the Hinglish unknown-merchant fallback "is cheez").
  static String _capitalise(String text) =>
      text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

  /// Belt and braces for D13: if a hidden goal's name somehow appears in a
  /// redacted message (e.g. it is a common word used by a template), replace
  /// it with 🎁, case-insensitively. Matches whole words only, so a short
  /// name like "Go" does not mangle "goal".
  static String _scrub(String text, String secret) {
    final name = secret.trim();
    if (name.isEmpty) return text;
    return text.replaceAll(
      RegExp('(?<!\\w)${RegExp.escape(name)}(?!\\w)', caseSensitive: false),
      '🎁',
    );
  }
}
