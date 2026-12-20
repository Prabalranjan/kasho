/// A bank alert Kasho could not read (backlog B-60, ADR-0012 §10): kept so
/// it can be shown in Review instead of disappearing.
///
/// Holds no message text: only who sent it, when, and the amount and
/// direction if they could be guessed.
library;

import '../../core/money.dart';
import 'capture_packages.dart';
import 'capture_text.dart';
import 'fingerprint.dart';
import 'notification_parser.dart';
import 'parsers/fallback_parser.dart';
import 'raw_notification.dart';

/// "AX-UNIONB-S", "VM-SBIINB", "HDFCBK": a registered sender, not a person.
/// Case-sensitive: sender IDs are upper case, while a contact saved as
/// "Ramesh" or "Priya" must not pass for one.
final _senderId = RegExp(r'^(?:[A-Z]{2}-)?[A-Z0-9]{5,9}(?:-[A-Z])?$');
final _letters = RegExp('[A-Za-z]{3}');

final _account = pattern(
  r'\b(?:a/c|acct|account|card)\b[^.\n]{0,24}?[x*]+\s*\d{3,4}\b',
);
final _movement = pattern(
  r'\b(?:a/c|acct|dr|cr|debit|credit|withdraw\w*|deposit\w*|txn|transaction|'
  r'trf|neft|imps|rtgs|upi)\b',
);
final _number = pattern(r'\d[\d,]*\.\d{2}\b');
final _creditWord = pattern(r'\b(?:cr|credit|credited|received|deposited)\b');
final _debitWord = pattern(
  r'\b(?:dr|debit|debited|paid|sent|spent|withdrawn|purchase)\b',
);

/// One alert waiting for the user to type it in.
final class UnreadAlert {
  /// Creates an alert.
  const UnreadAlert({
    required this.key,
    required this.packageName,
    required this.postedAt,
    this.sender,
    this.amount,
    this.moneyIn = false,
    this.handled = false,
  });

  /// The unread alert in [n], or null when it does not look like a payment
  /// (a chat that mentions UPI, an offer): those stay dropped.
  static UnreadAlert? of(RawNotification n) {
    if (!CapturePackages.isAllowed(n.packageName)) return null;
    if (NoiseFilter.classify(n) != null || NoiseFilter.looksPromotional(n)) {
      return null;
    }
    final text = n.normalisedText;
    final title = n.title.trim();
    final registered = _senderId.hasMatch(title) && _letters.hasMatch(title);
    // In an SMS app anyone can write; a masked account number or a
    // registered sender id is what makes it a bank's message.
    if (CapturePackages.isSms(n.packageName) &&
        !registered &&
        !_account.hasMatch(text)) {
      return null;
    }
    if (!NoiseFilter.hasMoneyVerb(n) && !_movement.hasMatch(text)) return null;
    final amount = statedAmount(n);
    if (amount == null && !_number.hasMatch(text)) return null;
    return UnreadAlert(
      key: keyOf(n),
      packageName: n.packageName,
      postedAt: n.postedAt,
      sender: registered ? title : null,
      amount: amount,
      moneyIn: _creditWord.hasMatch(text) && !_debitWord.hasMatch(text),
    );
  }

  /// Reads [json]; null if it is malformed.
  static UnreadAlert? fromJson(Object? json) {
    if (json is! Map) return null;
    final key = json['k'], package = json['p'], at = json['t'];
    if (key is! String || package is! String || at is! int) return null;
    final sender = json['s'], paise = json['a'];
    return UnreadAlert(
      key: key,
      packageName: package,
      postedAt: DateTime.fromMillisecondsSinceEpoch(at),
      sender: sender is String ? sender : null,
      amount: paise is int ? Money.paise(paise) : null,
      moneyIn: json['in'] == true,
      handled: json['h'] == true,
    );
  }

  /// Identity of [n]: the same message seen again has the same key.
  static String keyOf(RawNotification n) =>
      '${CaptureFingerprint.textHashOf(n)}@'
      '${n.postedAt.millisecondsSinceEpoch}';

  /// Text hash and time.
  final String key;

  /// App that posted it.
  final String packageName;

  /// When it was posted.
  final DateTime postedAt;

  /// Registered sender id ("AX-UNIONB-S"); never a person's name.
  final String? sender;

  /// The amount, if one was stated (a suggestion the user checks).
  final Money? amount;

  /// The wording sounds like money received.
  final bool moneyIn;

  /// Added or dismissed by the user. Kept until it expires, so a refresh
  /// that re-reads the same message does not ask again.
  final bool handled;

  /// Where it came from: "AX-UNIONB-S · Google Messages (bank SMS)".
  String get sourceLabel =>
      [?sender, CapturePackages.label(packageName)].join(' · ');

  /// A copy with [handled] set.
  UnreadAlert withHandled({required bool handled}) => UnreadAlert(
    key: key,
    packageName: packageName,
    postedAt: postedAt,
    sender: sender,
    amount: amount,
    moneyIn: moneyIn,
    handled: handled,
  );

  /// Storage form.
  Map<String, Object> toJson() => {
    'k': key,
    'p': packageName,
    't': postedAt.millisecondsSinceEpoch,
    's': ?sender,
    'a': ?amount?.paise,
    if (moneyIn) 'in': true,
    if (handled) 'h': true,
  };
}
