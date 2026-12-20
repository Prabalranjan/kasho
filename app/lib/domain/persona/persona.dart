/// Purse persona contract: moods, events and messages (BLUEPRINT §5, D8, D9, D13).
///
/// Rules every implementation must follow:
/// - **Never shame, never fear.** Overspending is met with humour and a
///   path forward, not blame.
/// - Surprise goals (D13) are referred to only as 🎁 in any message where
///   [MessageSurface] is not [MessageSurface.goalDetail].
/// - Deterministic given a seed, so tests are stable.
library;

import '../../core/money.dart';

/// The purse's visible mood (drives the character's face).
enum Mood {
  /// Comfortably under today's allowance.
  happy,

  /// Close to today's allowance (≥ 80% used).
  nervous,

  /// Over today's allowance.
  dizzy,

  /// Salary just arrived.
  excited,

  /// A goal was reached.
  celebrating,

  /// Zero-spend day or a streak milestone.
  proud,

  /// App not opened for a while.
  missingYou,

  /// Cash wallet nearly empty.
  lowCash,
}

/// Voice of the purse (D8).
enum Personality {
  /// Default: friendly, funny, slightly sassy.
  sassy,

  /// Warm and caring.
  sweet,

  /// Calm and wise.
  calm,
}

/// Language of messages (D9). Stored by name, so only append new values.
enum PurseLanguage {
  /// English.
  english,

  /// Hinglish (Roman-script Hindi-English mix).
  hinglish,

  /// Tamlish (Roman-script Tamil-English mix, Chennai casual).
  tamlish,

  /// Tenglish (Roman-script Telugu-English mix, Hyderabad casual).
  tenglish,
}

/// Where a message will be shown; controls surprise redaction.
enum MessageSurface {
  /// Home screen.
  home,

  /// System notification (lock screen visible!).
  notification,

  /// Daily review list.
  review,

  /// Inside the goal's own screen, after unlock. Only place a surprise
  /// goal's real name may appear.
  goalDetail,
}

/// Something that happened, worth a reaction.
sealed class PersonaEvent {
  const PersonaEvent();
}

/// Salary or other income arrived.
final class IncomeArrived extends PersonaEvent {
  /// Creates the event.
  const IncomeArrived(this.amount, {required this.isSalary});

  /// Amount.
  final Money amount;

  /// Salary vs extra income (extras prompt allocation, D1).
  final bool isSalary;
}

/// A transaction was captured or added.
final class SpendRecorded extends PersonaEvent {
  /// Creates the event.
  const SpendRecorded({
    required this.amount,
    required this.leftToday,
    this.merchant,
    this.categoryName,
  });

  /// Amount spent.
  final Money amount;

  /// Allowance left after it (may be negative).
  final Money leftToday;

  /// Merchant if known.
  final String? merchant;

  /// Category if known.
  final String? categoryName;
}

/// Morning briefing with today's allowance.
final class MorningBriefing extends PersonaEvent {
  /// Creates the event.
  const MorningBriefing(this.allowance);

  /// Today's allowance.
  final Money allowance;
}

/// Night recap.
final class NightRecap extends PersonaEvent {
  /// Creates the event.
  const NightRecap({required this.spent, required this.allowance});

  /// Spent today.
  final Money spent;

  /// Today's allowance.
  final Money allowance;
}

/// A goal hit its target.
final class GoalReached extends PersonaEvent {
  /// Creates the event.
  const GoalReached({required this.goalName, required this.isSurprise});

  /// Goal name (redacted when surprise and surface is public).
  final String goalName;

  /// Surprise mode.
  final bool isSurprise;
}

/// Progress milestone on a goal (e.g. 25/50/75%).
final class GoalProgress extends PersonaEvent {
  /// Creates the event.
  const GoalProgress({
    required this.goalName,
    required this.isSurprise,
    required this.percent,
    required this.remaining,
  });

  /// Goal name.
  final String goalName;

  /// Surprise mode.
  final bool isSurprise;

  /// Whole percent 0–100.
  final int percent;

  /// Amount still needed.
  final Money remaining;
}

/// A day ended with zero spending.
final class ZeroSpendDay extends PersonaEvent {
  /// Creates the event.
  const ZeroSpendDay();
}

/// A streak reached a milestone.
final class StreakMilestone extends PersonaEvent {
  /// Creates the event.
  const StreakMilestone(this.days);

  /// Streak length in days.
  final int days;
}

/// Money left over at cycle end (D4).
final class LeftoverAvailable extends PersonaEvent {
  /// Creates the event.
  const LeftoverAvailable(this.amount);

  /// Leftover amount.
  final Money amount;
}

/// The app has not been opened for [days] days.
final class Inactive extends PersonaEvent {
  /// Creates the event.
  const Inactive(this.days);

  /// Days since last open.
  final int days;
}

/// Cash wallet is low.
final class LowCash extends PersonaEvent {
  /// Creates the event.
  const LowCash(this.cashBalance);

  /// Current cash.
  final Money cashBalance;
}

/// A fixed cost debited more than its maximum (A-03): the excess came out
/// of free money (BLUEPRINT §4.2 variable fixed costs; backlog B-05).
final class FixedCostExceeded extends PersonaEvent {
  /// Creates the event.
  const FixedCostExceeded({required this.costName, required this.excess});

  /// Fixed cost name, e.g. "Home loan EMI".
  final String costName;

  /// Amount above the maximum.
  final Money excess;
}

/// A goal's unused money went back to free money after its deadline
/// (A-18, A-25; BLUEPRINT §4.2 range goals; `CycleBudget.releasedByGoal`).
/// The purse asks where it should go.
final class GoalSurplusReleased extends PersonaEvent {
  /// Creates the event.
  const GoalSurplusReleased({
    required this.goalName,
    required this.isSurprise,
    required this.amount,
  });

  /// Goal name (redacted to 🎁 when surprise and surface is public).
  final String goalName;

  /// Surprise mode (D13).
  final bool isSurprise;

  /// Amount released.
  final Money amount;
}

/// A goal's per-cycle reserve changed: a shortfall spread over the
/// remaining cycles (A-23) or a new deadline (A-24).
final class GoalReserveChanged extends PersonaEvent {
  /// Creates the event.
  const GoalReserveChanged({
    required this.goalName,
    required this.isSurprise,
    required this.previous,
    required this.current,
  });

  /// Goal name (redacted to 🎁 when surprise and surface is public).
  final String goalName;

  /// Surprise mode (D13).
  final bool isSurprise;

  /// Reserve per cycle before.
  final Money previous;

  /// Reserve per cycle now.
  final Money current;
}

/// A goal cannot be fully funded by its date from the money available
/// (A-24; BLUEPRINT D6 "suggests deadline changes if unrealistic"). The
/// purse offers options: lower the amount, move the date, or move money.
final class GoalUnrealistic extends PersonaEvent {
  /// Creates the event.
  const GoalUnrealistic({
    required this.goalName,
    required this.isSurprise,
    required this.neededPerCycle,
    required this.shortPerCycle,
  });

  /// Goal name (redacted to 🎁 when surprise and surface is public).
  final String goalName;

  /// Surprise mode (D13).
  final bool isSurprise;

  /// Reserve the goal needs each cycle.
  final Money neededPerCycle;

  /// How much of that cannot be covered each cycle.
  final Money shortPerCycle;
}

/// A message from the purse.
final class PurseMessage {
  /// Creates a message.
  const PurseMessage({required this.text, required this.mood});

  /// Text to show.
  final String text;

  /// Mood to render alongside it.
  final Mood mood;
}

/// User's persona settings.
final class PersonaSettings {
  /// Creates settings.
  const PersonaSettings({
    this.personality = Personality.sassy,
    this.language = PurseLanguage.english,
  });

  /// Voice.
  final Personality personality;

  /// Language.
  final PurseLanguage language;
}

/// Turns budget state and events into moods and messages.
abstract interface class PersonaEngine {
  /// Mood for the home screen given today's numbers.
  /// [daysSinceLastOpen] and [cashBalance] may trigger missingYou / lowCash.
  Mood moodFor({
    required Money allowance,
    required Money spentToday,
    int daysSinceLastOpen = 0,
    Money? cashBalance,
  });

  /// A message reacting to [event], in the user's voice and language,
  /// redacted for [surface]. [seed] picks among variants deterministically.
  PurseMessage messageFor(
    PersonaEvent event, {
    required PersonaSettings settings,
    required MessageSurface surface,
    int seed = 0,
  });
}
