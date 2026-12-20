/// Turns an alert Kasho couldn't read into wording that is safe to share
/// (WP 1e-04, ADR-0012 §11): the user may send it to us so a parser can
/// learn it. It is shown to the user first and only leaves the phone
/// through the share sheet they choose.
///
/// Kept: the bank's own words, punctuation and the payment amount.
/// Masked: every other digit (account and card numbers, references,
/// balances, dates, phone numbers) as `#`, UPI ids and e-mail addresses,
/// links, and names (any capitalised word that is not a usual alert word,
/// and whatever follows "to", "from", "by", "at"...). Pure Dart.
library;

import 'capture_text.dart';
import 'parsers/fallback_parser.dart';
import 'raw_notification.dart';

/// Words bank and UPI alerts use; anything capitalised outside this list
/// is taken for a name and masked. Bank and app names that are also
/// people's names (Jana, Navi) are left out on purpose: masking a bank's
/// name costs nothing, keeping a payee's name would leak it.
const _vocabulary = {
  // Verbs and nouns of money moving.
  'debited', 'credited', 'debit', 'credit', 'dr', 'cr', 'spent', 'paid',
  'sent', 'received', 'receive', 'deposited', 'deposit', 'withdrawn',
  'withdrawal', 'transferred', 'transfer', 'trf', 'refund', 'refunded',
  'reversal', 'reversed', 'payment', 'purchase', 'txn', 'transaction',
  'transactions', 'amount', 'amt', 'money', 'cash', 'pos', 'atm', 'ecom',
  'emi', 'mandate', 'autopay', 'nach', 'ach', 'ecs', 'si', 'bill',
  'successful', 'successfully', 'success', 'done', 'alert', 'update',
  'info', 'charges', 'charge', 'fee', 'interest', 'salary', 'sal',
  // Accounts and cards.
  'a/c', 'ac', 'acct', 'account', 'acc', 'card', 'cards',
  'savings', 'sb', 'ca', 'wallet', 'vpa', 'upi', 'imps', 'neft', 'rtgs',
  'utr', 'rrn', 'ref', 'refno', 'reference', 'no', 'no.', 'number', 'id',
  'bal', 'balance', 'avl', 'avbl', 'aval', 'available', 'avail', 'clr',
  'clrbal', 'acbal', 'limit', 'lmt', 'total', 'outstanding', 'due', 'min',
  'ending', 'linked', 'mobile', 'mob', 'bk', 'mb', 'net', 'banking',
  'netbanking', 'branch', 'self', 'beneficiary', 'merchant', 'customer',
  'user', 'dear', 'valued', 'hi', 'hello', 'sir', 'madam',
  // Small words.
  'a', 'an', 'the', 'is', 'was', 'has', 'have', 'been', 'be', 'will', 'by',
  'for', 'to', 'from', 'on', 'at', 'in', 'into', 'of', 'via', 'thru',
  'through', 'with', 'your', 'ur', 'you', 'u', 'yours', 'our', 'we', 'us',
  'and', 'or', 'not', 'if', 'this', 'that', 'it', 'as', 'towards', 'date',
  'dt', 'time', 'today', 'now', 'new', 'call', 'sms', 'block', 'report',
  'never', 'share', 'otp', 'pin', 'cvv', 'do', "don't", 'did', 'please',
  'pls', 'kindly', 'contact', 'helpline', 'care', 'immediately', 'more',
  'details', 'click', 'here', 'visit', 'app', 'thank', 'thanks', 'regards',
  'team', 'ist', 'hrs', 'am', 'pm', 'inr', 'rs', 'rs.', 'india', 'bank',
  'ltd', 'limited', 'p2a', 'p2m', 'p2p', 'fwd', 'forward', 'dispute',
  'raise', 'fraud', 'suspect',
  // Months and days.
  'jan', 'feb', 'mar', 'apr', 'may', 'jun', 'jul', 'aug', 'sep', 'sept',
  'oct', 'nov', 'dec', 'january', 'february', 'march', 'april', 'june',
  'july', 'august', 'september', 'october', 'november', 'december',
  // Banks and apps (who sent it, not who was paid).
  'sbi', 'hdfc', 'icici', 'axis', 'kotak', 'pnb', 'bob', 'baroda',
  'canara', 'union', 'indian', 'overseas', 'iob', 'uco', 'central', 'idbi',
  'idfc', 'first', 'federal', 'indusind', 'yes', 'au', 'small', 'finance',
  'rbl', 'south', 'karnataka', 'kvb', 'karur', 'vysya', 'city', 'cub',
  'equitas', 'ujjivan', 'tmb', 'tamilnad', 'mercantile', 'state',
  'punjab', 'national', 'mahindra', 'paytm', 'phonepe', 'gpay', 'google',
  'pay', 'bhim', 'cred', 'amazon', 'jupiter', 'fi', 'slice',
  'mobikwik', 'super', 'payments', 'sfb',
};

/// Words after which a name usually follows.
final _namePrefix = pattern(
  r'^(?:to|from|by|at|towards|fv\.?|fvg|trf|info:?|frm|sender|'
  r'beneficiary|merchant|payee)$',
);

final _handle = RegExp(r'[\w.\-+]+@[\w.\-]+');
final _link = RegExp(r'\b(?:https?://|www\.)\S+', caseSensitive: false);
final _word = RegExp(r"[A-Za-z]+(?:['’.&/-][A-Za-z]+)*");
final _upper = RegExp('[A-Z]');

/// Anonymises [n]'s title and text for sharing.
///
/// The returned text never holds a digit run longer than 3 outside the
/// payment amount, no UPI id or e-mail, no link and no word Kasho takes
/// for a name.
String anonymiseAlert(RawNotification n) {
  final text = foldStyledLetters(n.fullText);
  final keep = _amountSpan(n, text);
  final masked = StringBuffer();
  for (var i = 0; i < text.length; i++) {
    final c = text[i];
    final inAmount = keep != null && i >= keep.$1 && i < keep.$2;
    masked.write(!inAmount && _isDigit(c) ? '#' : c);
  }
  var out = masked.toString().replaceAllMapped(_link, (_) => '[link]');
  out = out.replaceAllMapped(_handle, (m) {
    final at = m[0]!.indexOf('@');
    return '[upi-id]${m[0]!.substring(at)}';
  });
  return _maskNames(out);
}

bool _isDigit(String c) => c.codeUnitAt(0) >= 48 && c.codeUnitAt(0) <= 57;

/// Start and end of the payment amount's digits in [text].
(int, int)? _amountSpan(RawNotification n, String text) {
  final amount = statedAmount(n);
  if (amount == null) return null;
  for (final m in pattern(amountSource).allMatches(text)) {
    if (parseAmount(m[1]) == amount) {
      final start = m.end - m[1]!.length;
      return (start, m.end);
    }
  }
  return null;
}

String _maskNames(String text) {
  final out = StringBuffer();
  var last = 0;
  var afterPrefix = false;
  var inName = false;
  for (final m in _word.allMatches(text)) {
    final sep = text.substring(last, m.start);
    final word = m[0]!;
    final lower = word.toLowerCase();
    final next = m.end < text.length ? text[m.end] : '';
    // "Fv.ravik", "info:NAME": the prefix still applies after . or :.
    final joined = RegExp(r'^\s*[.:]?\s*$').hasMatch(sep);
    if (sep.trim().isNotEmpty) inName = false;
    if (!joined) afterPrefix = false;
    final known =
        _vocabulary.contains(lower) ||
        lower.split(RegExp(r"['’.&/-]")).every(_vocabulary.contains) ||
        sep.endsWith('[') ||
        sep.endsWith('#') ||
        next == '#' ||
        RegExp(r'^[x*]+$', caseSensitive: false).hasMatch(word);
    // "UPI/P2A/####/ravi kumar": a word after a slash is a payee field.
    final afterSlash = sep.endsWith('/');
    final name =
        !known &&
        (_upper.hasMatch(word) || afterPrefix || inName || afterSlash);
    out
      ..write(sep)
      ..write(name ? '[name]' : word);
    inName = name;
    afterPrefix = _namePrefix.hasMatch(lower);
    last = m.end;
  }
  out.write(text.substring(last));
  return out.toString().replaceAll(
    RegExp(r'\[name\](?:\s+\[name\])+'),
    '[name]',
  );
}
