/// Reads "will be deducted" notices: card-bill AutoPay and UPI e-mandates
/// (REAL samples R9, R10). They describe a future debit and never become a
/// ledger entry (BLUEPRINT §7.4; backlog B-25 uses them later).
library;

import '../capture_text.dart';
import '../parsed_transaction.dart';
import '../raw_notification.dart';

final _notice = pattern(
  r'(?:credit\s*card\s*[x*]*(?<card>\d{4})\b.*?)?'
  '$amt will be (?:debited|deducted)'
  r'(?:\s+from\s+(?:your\s+)?a/c\.?\s*(?:no\.?\s*)?(?<acct>[*x]*\d{3,}))?'
  '(?: on $dt)?'
  r'(?:.*?\bfor\s+(?<payee>.+?)\s+mandate\b)?',
);

/// The notice in [n], or null if it is not a "will be deducted" notice.
UpcomingDebit? parseUpcomingDebit(RawNotification n) {
  final flat = flatText(n);
  final m = _notice.firstMatch(flat);
  if (m == null) return null;
  final amount = parseAmount(groupOf(m, 'amt'));
  if (amount == null) return null;
  final institution = institutionIn(flat);
  final card = groupOf(m, 'card');
  return UpcomingDebit(
    amount: amount,
    parserId: 'upcoming-debit',
    account: AccountHint(
      institution: institution,
      last4: lastDigits(groupOf(m, 'acct')),
    ),
    card: card == null
        ? null
        : AccountHint(institution: institution, last4: card, isCard: true),
    payee: cleanPayee(groupOf(m, 'payee')),
    date: parseDate(groupOf(m, 'date')),
  );
}
