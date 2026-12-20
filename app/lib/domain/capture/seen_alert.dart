/// What happened to each bank-like alert Kasho saw (WP 1e-04, backlog
/// B-23): added, waiting in To review, couldn't read, or skipped and why.
///
/// Holds no message text: only when the alert was posted, which app posted
/// it, a hash that tells the same alert seen twice apart, and the outcome
/// (ADR-0012 §3, §11). Pure Dart.
library;

import 'capture_packages.dart';
import 'notification_parser.dart';

/// What became of one alert.
enum SeenOutcome {
  /// Saved and confirmed.
  added('Added'),

  /// Saved, waiting in To review.
  waiting('Waiting for you in To review'),

  /// Looked like a payment, but no parser could read it (unread alert).
  unread("Kasho couldn't read this one"),

  /// Another alert for a payment already added (two SMS apps, the UPI app
  /// and the bank).
  duplicate('Already added'),

  /// A one-time password.
  otp('An OTP, not a payment'),

  /// An offer or advert.
  promotion('A promotion'),

  /// A balance or statement with no money moving.
  balanceOnly('A balance update, no payment'),

  /// A request, reminder or upcoming debit: no money moved yet.
  reminder('A reminder or request: no money moved yet'),

  /// A failed or declined payment.
  failed('A failed payment: no money moved'),

  /// "Credited to the beneficiary": the debit alert already counted it.
  confirmation('A confirmation of a payment already counted'),

  /// A card spend in another currency, which Kasho can't convert.
  foreignCurrency('A spend in another currency: add it yourself'),

  /// Mentions money but is not a payment alert (a chat, a notice).
  notPayment('Mentions money, but not a payment'),

  /// Dated before tracking started, or no account to put it in.
  beforeTracking('From before you set up Kasho'),

  /// Posted by an app Kasho does not read yet.
  otherApp('From an app Kasho doesn\'t read yet');

  const SeenOutcome(this.words);

  /// The reason in plain words, for the Today list.
  final String words;

  /// True for every outcome that is neither saved nor waiting nor unread.
  bool get skipped => this != added && this != waiting && this != unread;

  /// Short plural label for the skipped summary ("2 OTPs").
  String shortLabel(int n) => switch (this) {
    otp => n == 1 ? 'OTP' : 'OTPs',
    promotion => n == 1 ? 'promotion' : 'promotions',
    balanceOnly => n == 1 ? 'balance update' : 'balance updates',
    reminder => n == 1 ? 'reminder' : 'reminders',
    failed => n == 1 ? 'failed payment' : 'failed payments',
    confirmation => n == 1 ? 'confirmation' : 'confirmations',
    foreignCurrency => n == 1 ? 'other currency' : 'other currency',
    duplicate => n == 1 ? 'already added' : 'already added',
    notPayment => n == 1 ? 'not a payment' : 'not payments',
    beforeTracking => 'before setup',
    otherApp => n == 1 ? 'other app' : 'other apps',
    added || waiting || unread => name,
  };

  /// The outcome for a parser's [reason] to ignore an alert.
  static SeenOutcome ofIgnored(IgnoreReason reason) => switch (reason) {
    IgnoreReason.otp => otp,
    IgnoreReason.promotion => promotion,
    IgnoreReason.balanceOnly => balanceOnly,
    IgnoreReason.failed => failed,
    IgnoreReason.notYetHappened => reminder,
    IgnoreReason.confirmationOnly => confirmation,
    IgnoreReason.foreignCurrency => foreignCurrency,
  };

  /// Reads a stored [name]; null if unknown.
  static SeenOutcome? byName(Object? name) {
    for (final o in values) {
      if (o.name == name) return o;
    }
    return null;
  }
}

/// One alert Kasho saw. No text.
final class SeenAlert {
  /// Creates an entry.
  const SeenAlert({
    required this.key,
    required this.at,
    required this.packageName,
    required this.outcome,
  });

  /// Reads [json]; null if malformed.
  static SeenAlert? fromJson(Object? json) {
    if (json is! Map) return null;
    final key = json['k'], at = json['t'], package = json['p'];
    final outcome = SeenOutcome.byName(json['r']);
    if (key is! String || at is! int || package is! String) return null;
    if (outcome == null) return null;
    return SeenAlert(
      key: key,
      at: DateTime.fromMillisecondsSinceEpoch(at),
      packageName: package,
      outcome: outcome,
    );
  }

  /// Identity: the same alert seen again (a Refresh re-reads the shade)
  /// has the same key and is counted once. For a couldn't-read alert this
  /// is the `UnreadAlert` key.
  final String key;

  /// When the alert was posted.
  final DateTime at;

  /// App that posted it (`sms:` prefix for the default SMS app).
  final String packageName;

  /// What happened to it.
  final SeenOutcome outcome;

  /// The reason in plain words; names the app for [SeenOutcome.otherApp].
  String get reason => outcome == SeenOutcome.otherApp
      ? 'From ${CapturePackages.label(packageName)}, which Kasho doesn\'t '
            'read yet'
      : outcome.words;

  /// Storage form.
  Map<String, Object> toJson() => {
    'k': key,
    't': at.millisecondsSinceEpoch,
    'p': packageName,
    'r': outcome.name,
  };
}

/// The alerts of one day and what happened to them.
final class SeenDay {
  /// Summarises [alerts] (one day's, any order).
  SeenDay(Iterable<SeenAlert> alerts)
    : alerts = List.unmodifiable(
        <SeenAlert>[...alerts]..sort((a, b) => b.at.compareTo(a.at)),
      );

  /// The alerts of [day] (local date) among [all], each key once.
  factory SeenDay.of(DateTime day, Iterable<SeenAlert> all) {
    final seen = <String>{};
    return SeenDay([
      for (final a in all)
        if (_sameDay(a.at, day) && seen.add(a.key)) a,
    ]);
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Newest first.
  final List<SeenAlert> alerts;

  /// How many alerts were seen.
  int get total => alerts.length;

  /// How many have [outcome].
  int count(SeenOutcome outcome) =>
      alerts.where((a) => a.outcome == outcome).length;

  /// Added and confirmed.
  int get added => count(SeenOutcome.added);

  /// Waiting in To review.
  int get waiting => count(SeenOutcome.waiting);

  /// Couldn't be read.
  int get unread => count(SeenOutcome.unread);

  /// Skipped, of any reason.
  int get skipped => alerts.where((a) => a.outcome.skipped).length;

  /// "Kasho saw 7 bank alerts: 3 added · 1 waiting for you · 1 couldn't
  /// read · 2 skipped (1 OTP, 1 promotion)".
  String get summary {
    if (total == 0) return 'No bank alerts seen yet today.';
    final why = <String>[
      for (final o in SeenOutcome.values)
        if (o.skipped && count(o) > 0) '${count(o)} ${o.shortLabel(count(o))}',
    ];
    final parts = [
      '$added added',
      '$waiting waiting for you',
      "$unread couldn't read",
      if (skipped > 0) '$skipped skipped (${why.join(', ')})' else '0 skipped',
    ];
    return 'Kasho saw $total bank ${total == 1 ? 'alert' : 'alerts'}: '
        '${parts.join(' · ')}';
  }
}
