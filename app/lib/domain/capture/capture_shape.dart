/// The "kind" of an alert Kasho learns once (CEO 2026-12-21: "their payment
/// is Kasho's first food"): who sent it, which reader understood it, and
/// whether money went out or came in. Once the user confirms one alert of a
/// kind as Kasho read it, later alerts of that kind are added by themselves.
///
/// Pure and privacy-safe: built from the sender and the parser, never from
/// the message text.
library;

import '../ledger/ledger.dart';
import 'capture_packages.dart';
import 'parsed_transaction.dart';
import 'raw_notification.dart';

/// The kind of [n] as read into [p], or null when it can never be learned:
/// the catch-all reader guesses from any wording, so what it reads is
/// always reviewed (money safety).
String? captureShape(RawNotification n, ParsedTransaction p) {
  if (p.parserId == 'fallback') return null;
  final sms = CapturePackages.isSms(n.packageName);
  final source = sms ? 'sms:${smsSender(n.title)}' : n.packageName;
  final direction = p.direction == TxnDirection.debit ? 'out' : 'in';
  return '$source|${p.parserId}|${p.kind.name}|$direction';
}

/// The bank's sender id in an SMS title, without the operator prefix and
/// the type suffix: "AX-HDFCBK-S", "VM-HDFCBK" and "HDFCBK" are all
/// "HDFCBK".
String smsSender(String title) {
  final parts = title
      .toUpperCase()
      .split(RegExp(r'[^A-Z0-9]+'))
      .where((p) => p.isNotEmpty)
      .toList();
  final id = parts.where((p) => p.length >= 4).firstOrNull;
  return id ?? parts.join();
}
