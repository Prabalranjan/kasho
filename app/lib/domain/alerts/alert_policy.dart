/// Spend alerts, not noise (ADR-0013 §3; CEO 2026-12-15).
///
/// No notification per small payment. One alert at most per payment:
/// - a **big payment** (at least [AlertSettings.bigShare] percent of the
///   day's limit, or at least [AlertSettings.bigAmount]) wins;
/// - otherwise the highest **threshold** of the limit (default 50, 70, 90,
///   100%) that this payment crossed and that hasn't fired today.
///
/// Thresholds fire once a day; a big payment also marks the thresholds it
/// crossed as fired, so the next small payment stays quiet. Pure: no clock,
/// no I/O.
library;

import '../../core/money.dart';
import '../persona/persona.dart';
import '../persona/rupee_format.dart';

/// What the user chose (Settings → Spend alerts). Off until turned on.
final class AlertSettings {
  /// Creates settings.
  const AlertSettings({
    this.enabled = false,
    this.thresholds = defaultThresholds,
    this.bigShare = 20,
    this.bigAmount,
  });

  /// Shares of the limit (percent) that alert once a day.
  static const defaultThresholds = [50, 70, 90, 100];

  /// Alerts are on.
  final bool enabled;

  /// Shares of the limit that alert, ascending.
  final List<int> thresholds;

  /// A payment of at least this share (percent) of the limit alerts on its
  /// own; 0 turns big-payment alerts off.
  final int bigShare;

  /// A payment of at least this amount alerts on its own; null: no such
  /// rule.
  final Money? bigAmount;

  /// A copy with the given values.
  AlertSettings copyWith({
    bool? enabled,
    List<int>? thresholds,
    int? bigShare,
    Money? bigAmount,
    bool clearBigAmount = false,
  }) => AlertSettings(
    enabled: enabled ?? this.enabled,
    thresholds: thresholds ?? this.thresholds,
    bigShare: bigShare ?? this.bigShare,
    bigAmount: clearBigAmount ? null : bigAmount ?? this.bigAmount,
  );

  /// Stored form.
  Map<String, Object?> toJson() => {
    'on': enabled,
    't': thresholds,
    'b': bigShare,
    if (bigAmount case final m?) 'a': m.paise,
  };

  /// Reads [json]; anything unreadable falls back to the defaults.
  static AlertSettings fromJson(Object? json) {
    if (json is! Map) return const AlertSettings();
    final t = json['t'];
    final thresholds = t is List
        ? ([
            for (final v in t)
              if (v is int && v > 0 && v <= 100) v,
          ]..sort())
        : defaultThresholds;
    final b = json['b'];
    final a = json['a'];
    return AlertSettings(
      enabled: json['on'] == true,
      thresholds: thresholds.toSet().toList(),
      bigShare: b is int && b >= 0 && b <= 100 ? b : 20,
      bigAmount: a is int && a > 0 ? Money.paise(a) : null,
    );
  }
}

/// Why an alert fires.
enum AlertKind {
  /// One payment was big.
  bigPayment,

  /// A share of the day's limit was reached.
  threshold,
}

/// One alert to post.
final class SpendAlert {
  /// Creates an alert.
  const SpendAlert({
    required this.kind,
    required this.payment,
    required this.spentToday,
    required this.limit,
  });

  /// Why.
  final AlertKind kind;

  /// The payment that set it off.
  final Money payment;

  /// Spent today, this payment included.
  final Money spentToday;

  /// The day's limit (the plan, else Kasho's allowance).
  final Money limit;

  /// Share of the limit used, in whole percent (100+ when over).
  int get percentUsed => limit.isPositive
      ? spentToday.paise * 100 ~/ limit.paise
      : (spentToday.isPositive ? 100 : 0);

  /// Money left today (negative when over).
  Money get left => limit - spentToday;
}

/// The outcome for one payment: the alert to post, if any, and the
/// thresholds fired today afterwards.
typedef AlertDecision = ({SpendAlert? alert, Set<int> fired});

/// Decides the alert for one [payment] that brought today's spending from
/// [spentBefore] to `spentBefore + payment`, against [limit], given the
/// thresholds already [fired] today.
AlertDecision decideAlert({
  required AlertSettings settings,
  required Money limit,
  required Money spentBefore,
  required Money payment,
  required Set<int> fired,
}) {
  if (!settings.enabled || !payment.isPositive) {
    return (alert: null, fired: fired);
  }
  final after = spentBefore + payment;
  int percentOf(Money m) => limit.isPositive
      ? m.paise * 100 ~/ limit.paise
      : (m.isPositive ? 100 : 0);
  final crossed = {
    for (final t in settings.thresholds)
      if (percentOf(after) >= t && !fired.contains(t)) t,
  };
  final nowFired = {...fired, ...crossed};
  final bigByShare =
      settings.bigShare > 0 &&
      limit.isPositive &&
      payment.paise * 100 >= limit.paise * settings.bigShare;
  final bigByAmount = switch (settings.bigAmount) {
    final m? => payment >= m,
    null => false,
  };
  if (bigByShare || bigByAmount) {
    return (
      alert: SpendAlert(
        kind: AlertKind.bigPayment,
        payment: payment,
        spentToday: after,
        limit: limit,
      ),
      fired: nowFired,
    );
  }
  if (crossed.isEmpty) return (alert: null, fired: fired);
  return (
    alert: SpendAlert(
      kind: AlertKind.threshold,
      payment: payment,
      spentToday: after,
      limit: limit,
    ),
    fired: nowFired,
  );
}

/// The notification's title and text in [language] (Tamlish and Tenglish
/// fall back to English, ADR-0013), and a public version without amounts
/// for the lock screen.
({String title, String text, String publicText}) alertMessage(
  SpendAlert a,
  PurseLanguage language,
) {
  final hi = language == PurseLanguage.hinglish;
  final pct = a.percentUsed;
  final limit = formatRupees(a.limit);
  final left = formatRupees(a.left.isNegative ? -a.left : a.left);
  final paid = formatRupees(a.payment);
  final over = a.left.isNegative;
  final title = switch (a.kind) {
    AlertKind.bigPayment => hi ? 'Bada payment' : 'Big payment',
    AlertKind.threshold when over =>
      hi ? 'Aaj ki limit se upar' : 'Over today’s limit',
    AlertKind.threshold when pct >= 100 =>
      hi ? 'Aaj ki limit poori' : 'Today’s limit is used',
    AlertKind.threshold =>
      hi ? 'Aaj ki limit ka $pct% use hua' : '$pct% of today’s limit used',
  };
  final text = over
      ? (hi
            ? '$paid kharch. Aaj ke $limit se $left upar. Kal ka tank phir '
                  'full hoga.'
            : '$paid spent. $left over today’s $limit. Tomorrow starts '
                  'fresh.')
      : (hi
            ? '$paid kharch, aaj ke $limit ka $pct% use hua. $left baaki.'
            : '$paid spent, $pct% of today’s $limit used. $left left.');
  return (
    title: title,
    text: text,
    publicText: hi ? 'Kasho: kharch ka update' : 'Kasho: spending update',
  );
}
