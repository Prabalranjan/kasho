/// The line under home's greeting (CEO 2026-12-18, ADR-0013 "companion,
/// not just a tracker"): something new every time the app is opened, from
/// the user's own numbers: today's pace, yesterday's spending, a goal's
/// progress, this month's saving, the days to salary.
///
/// Pure: the same facts and [open] count always give the same line. Lines
/// encourage and never shame; a surprise goal is named only by its public
/// name (D13).
library;

import '../../core/money.dart';
import 'persona.dart';
import 'rupee_format.dart';

/// What the companion can talk about today.
final class CompanionFacts {
  /// Creates the facts.
  const CompanionFacts({
    required this.allowance,
    required this.spentToday,
    required this.daysToSalary,
    this.spentYesterday,
    this.savingThisMonth = Money.zero,
    this.goalName,
    this.goalSaved = Money.zero,
    this.goalTarget,
  });

  /// Today's limit.
  final Money allowance;

  /// Spent so far today.
  final Money spentToday;

  /// Days left in the cycle, today included.
  final int daysToSalary;

  /// Spent yesterday; null when tracking started today.
  final Money? spentYesterday;

  /// Planned for savings goals this month.
  final Money savingThisMonth;

  /// The goal to mention (already the public name for a surprise).
  final String? goalName;

  /// Set aside for it so far.
  final Money goalSaved;

  /// Its target, if it has one.
  final Money? goalTarget;
}

typedef _Lines = Map<PurseLanguage, String>;

/// The line for the [open]-th opening of the app on [day] (day of month):
/// every opening moves to the next topic that applies.
String companionLine(
  CompanionFacts f,
  PurseLanguage language, {
  required int open,
  int day = 0,
}) {
  final options = _options(f);
  final pick = options[(open + day) % options.length];
  return pick[language] ?? pick[PurseLanguage.english]!;
}

List<_Lines> _options(CompanionFacts f) {
  String r(Money m) => formatRupees(m);
  final left = f.allowance - f.spentToday;
  final used = f.allowance.isPositive
      ? f.spentToday.paise / f.allowance.paise
      : (f.spentToday.isPositive ? 1.0 : 0.0);
  final a = r(f.allowance), l = r(left.isNegative ? -left : left);

  final today = switch (used) {
    <= 0 => {
      PurseLanguage.english: 'A fresh day: $a is yours to spend today.',
      PurseLanguage.hinglish: 'Naya din: aaj $a aapke kharch ke liye hai.',
      PurseLanguage.tamlish: 'Pudhu naal: innaikku $a unga selavukku.',
      PurseLanguage.tenglish: 'Kotha roju: ivvala $a mee kharchu ki.',
    },
    < 0.5 => {
      PurseLanguage.english:
          'Nice pace. ${r(f.spentToday)} spent, $l still free today.',
      PurseLanguage.hinglish:
          'Badhiya pace. ${r(f.spentToday)} kharch, aaj abhi $l free hai.',
      PurseLanguage.tamlish:
          'Super pace. ${r(f.spentToday)} selavu, innum $l free.',
      PurseLanguage.tenglish:
          'Manchi pace. ${r(f.spentToday)} kharchu, inka $l free undi.',
    },
    < 0.9 => {
      PurseLanguage.english: 'Gently now: $l left for today. You’ve got this.',
      PurseLanguage.hinglish: 'Aaram se: aaj ke liye $l bacha hai. Ho jayega.',
      PurseLanguage.tamlish:
          'Mella: innaikku $l dhaan irukku. Neenga manage pannuveenga.',
      PurseLanguage.tenglish:
          'Nemmadiga: ivvala $l migilindi. Meeru cheyagalaru.',
    },
    _ when left.isNegative => {
      PurseLanguage.english:
          'A little over today. A lighter day soon evens it out.',
      PurseLanguage.hinglish:
          'Aaj thoda zyada ho gaya. Ek halka din sab balance kar dega.',
      PurseLanguage.tamlish:
          'Innaikku konjam over. Oru light day ellaam balance pannidum.',
      PurseLanguage.tenglish:
          'Ivvala koncham ekkuva. Oka light day anni balance chestundi.',
    },
    _ => {
      PurseLanguage.english:
          'Today’s limit is nearly used. Spend carefully; tomorrow the tank '
          'is full again.',
      PurseLanguage.hinglish:
          'Aaj ki limit lagbhag khatam. Dhyan se; kal tank phir full.',
      PurseLanguage.tamlish:
          'Innaikku limit kitta vandhaachu. Kavanamaa; naalaikku tank full.',
      PurseLanguage.tenglish:
          'Ivvala limit dadapu ayipoyindi. Jagratta; repu tank full.',
    },
  };

  final options = <_Lines>[today];

  final y = f.spentYesterday;
  if (y != null) {
    options.add(
      !y.isPositive
          ? {
              PurseLanguage.english:
                  'Nothing spent yesterday. That money is still with you.',
              PurseLanguage.hinglish:
                  'Kal kuch kharch nahi hua. Woh paisa abhi bhi aapke paas.',
              PurseLanguage.tamlish:
                  'Nethu onnum selavu illa. Andha kaasu ungakitta dhaan.',
              PurseLanguage.tenglish:
                  'Ninna emi kharchu ledu. Aa dabbu inka mee daggare.',
            }
          : y <= f.allowance
          ? {
              PurseLanguage.english:
                  'Yesterday you spent ${r(y)}, well within the plan. Nicely '
                  'done.',
              PurseLanguage.hinglish:
                  'Kal ${r(y)} kharch kiye, plan ke andar. Shabaash.',
              PurseLanguage.tamlish: 'Nethu ${r(y)} selavu, plan-kulla. Semma.',
              PurseLanguage.tenglish:
                  'Ninna ${r(y)} kharchu, plan lopale. Super.',
            }
          : {
              PurseLanguage.english:
                  'Yesterday ran to ${r(y)}. A calm day today keeps the month '
                  'on track.',
              PurseLanguage.hinglish:
                  'Kal ${r(y)} gaye. Aaj shaant din, mahina track pe rahega.',
              PurseLanguage.tamlish:
                  'Nethu ${r(y)} aachu. Innaikku calm-aa irundha month track-la.',
              PurseLanguage.tenglish:
                  'Ninna ${r(y)} ayyindi. Ivvala calm ga unte nela track lo.',
            },
    );
  }

  final g = f.goalName;
  if (g != null) {
    final target = f.goalTarget;
    if (target != null && target.isPositive) {
      final pct = (f.goalSaved.paise * 100 ~/ target.paise).clamp(0, 100);
      options.add({
        PurseLanguage.english:
            '$g: ${r(f.goalSaved)} of ${r(target)} set aside. $pct% there.',
        PurseLanguage.hinglish:
            '$g: ${r(target)} mein se ${r(f.goalSaved)} jama. $pct% ho gaya.',
        PurseLanguage.tamlish:
            '$g: ${r(target)}-la ${r(f.goalSaved)} serthaachu. $pct% mudinjudhu.',
        PurseLanguage.tenglish:
            '$g: ${r(target)} lo ${r(f.goalSaved)} daachaaru. $pct% ayyindi.',
      });
    } else if (f.goalSaved.isPositive) {
      options.add({
        PurseLanguage.english: '${r(f.goalSaved)} set aside for $g so far.',
        PurseLanguage.hinglish: '$g ke liye ab tak ${r(f.goalSaved)} jama.',
        PurseLanguage.tamlish: '$g-kku ippo varaikkum ${r(f.goalSaved)}.',
        PurseLanguage.tenglish: '$g kosam ippati varaku ${r(f.goalSaved)}.',
      });
    }
  }

  if (f.savingThisMonth.isPositive) {
    final m = r(f.savingThisMonth);
    options.add({
      PurseLanguage.english:
          'This month you’re putting $m towards your goals. Future you says '
          'thanks.',
      PurseLanguage.hinglish:
          'Is mahine $m goals ke liye ja rahe hain. Future aap shukriya kahenge.',
      PurseLanguage.tamlish:
          'Indha maasam $m goals-kku poguthu. Future neenga thanks solluveenga.',
      PurseLanguage.tenglish:
          'Ee nela $m goals ki veltundi. Future meeru thanks cheptaru.',
    });
  }

  if (f.daysToSalary > 1) {
    final n = f.daysToSalary;
    options.add({
      PurseLanguage.english: '$n days to salary. Steady days get you there.',
      PurseLanguage.hinglish:
          'Salary mein $n din. Steady chalo, pahunch jaoge.',
      PurseLanguage.tamlish:
          'Salary-kku $n naal. Steady-aa pona reach aagidalaam.',
      PurseLanguage.tenglish:
          'Salary ki $n rojulu. Steady ga unte cherukuntaam.',
    });
  }
  return options;
}
