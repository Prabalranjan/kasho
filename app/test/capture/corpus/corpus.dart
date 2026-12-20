/// Shared shape of a parser corpus sample (BLUEPRINT §7.6 "parser test
/// corpus"). See `hdfc_real_anonymised.dart` (REAL, anonymised) and
/// `synthetic.dart` (SYNTHETIC).
library;

import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/domain/capture/notification_parser.dart';
import 'package:kasho/domain/capture/parsed_transaction.dart';
import 'package:kasho/domain/capture/raw_notification.dart';
import 'package:kasho/domain/ledger/ledger.dart';

/// What a sample must parse to.
sealed class Expect {
  const Expect();
}

/// A transaction with these fields (null = not checked).
final class ExpectTxn extends Expect {
  const ExpectTxn({
    required this.kind,
    required this.paise,
    required this.direction,
    required this.confidence,
    this.last4,
    this.institution,
    this.isCard,
    this.payee,
    this.reference,
    this.date,
    this.balancePaise,
    this.occurredAt,
    this.mentionsSalary,
    this.counterLast4,
  });

  final CaptureKind kind;
  final int paise;
  final TxnDirection direction;
  final Confidence confidence;
  final String? last4;
  final Institution? institution;
  final bool? isCard;
  final String? payee;
  final String? reference;
  final CalendarDate? date;
  final int? balancePaise;
  final DateTime? occurredAt;
  final bool? mentionsSalary;
  final String? counterLast4;
}

/// Not a transaction.
final class ExpectIgnored extends Expect {
  const ExpectIgnored(this.reason);
  final IgnoreReason reason;
}

/// A "will be deducted" notice.
final class ExpectUpcoming extends Expect {
  const ExpectUpcoming({
    required this.paise,
    this.last4,
    this.cardLast4,
    this.payee,
    this.date,
  });
  final int paise;
  final String? last4;
  final String? cardLast4;
  final String? payee;
  final CalendarDate? date;
}

/// Nothing readable.
final class ExpectNothing extends Expect {
  const ExpectNothing();
}

/// One corpus entry.
final class Sample {
  const Sample(
    this.id,
    this.package,
    this.title,
    this.text,
    this.expect, {
    this.note,
  });

  final String id;
  final String package;
  final String title;
  final String text;
  final Expect expect;
  final String? note;

  /// As a notification posted at [postedAt].
  RawNotification notification({DateTime? postedAt, String? title}) =>
      RawNotification(
        id: id,
        packageName: package,
        title: title ?? this.title,
        text: text,
        postedAt: postedAt ?? DateTime(2026, 12, 15, 10),
      );
}
