// REAL-SHAPE CORPUS. The wording of real HDFC Bank alerts with every
// personal detail replaced (2026-12-15, again 2026-12-20 for the public
// repo): payee names, UPI ids, account and card digits, references,
// UMRN/UMN, employer, IFSC, balances, amounts and dates are made up; only
// layout, line breaks, spacing, case and punctuation are as received.
// The repository is public: never add unanonymised text (CLAUDE.md).
//
// Line breaks are as the SMS showed them; the notification may join them,
// so tests run every sample both ways.

import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/domain/capture/capture_packages.dart';
import 'package:kasho/domain/capture/notification_parser.dart';
import 'package:kasho/domain/capture/parsed_transaction.dart';
import 'package:kasho/domain/ledger/ledger.dart';

import 'corpus.dart';

const _sms = CapturePackages.googleMessages;

/// The REAL-ANONYMISED HDFC samples R1–R10.
final List<Sample> hdfcReal = [
  Sample(
    'R1',
    _sms,
    'HDFCBK',
    'Sent Rs.50.00\n'
        'From HDFC Bank A/C *1234\n'
        'To ARUN KUMAR  S\n'
        'On 15/12/26\n'
        'Ref 600000000001\n'
        'Not You?\n'
        'Call 18002586161/SMS BLOCK UPI to 7308080808',
    ExpectTxn(
      kind: CaptureKind.spend,
      paise: 5000,
      direction: TxnDirection.debit,
      confidence: Confidence.high,
      last4: '1234',
      institution: Institution.hdfc,
      payee: 'ARUN KUMAR S',
      reference: '600000000001',
      date: CalendarDate(2026, 12, 15),
    ),
    note: 'Payee is the owner: own-transfer candidate in the mapper.',
  ),
  Sample(
    'R2',
    _sms,
    'HDFCBK',
    'Sent Rs.4000.00\n'
        'From HDFC Bank A/C *1234\n'
        'To payee77-1@okaxis\n'
        'On 05/12/26\n'
        'Ref 600000000002\n'
        'Not You?\n'
        'Call 18002586161/SMS BLOCK UPI to 7308080808',
    ExpectTxn(
      kind: CaptureKind.spend,
      paise: 400000,
      direction: TxnDirection.debit,
      confidence: Confidence.high,
      last4: '1234',
      payee: 'payee77-1@okaxis',
      reference: '600000000002',
      date: CalendarDate(2026, 12, 5),
    ),
  ),
  Sample(
    'R3',
    _sms,
    'HDFCBK',
    'Sent Rs.480.00\n'
        'From HDFC Bank A/C *1234\n'
        'To SAMPLE RESTAURANT\n'
        'On 24/11/26\n'
        'Ref 600000000003\n'
        'Not You?\n'
        'Call 18002586161/SMS BLOCK UPI to 7308080808',
    ExpectTxn(
      kind: CaptureKind.spend,
      paise: 48000,
      direction: TxnDirection.debit,
      confidence: Confidence.high,
      last4: '1234',
      payee: 'SAMPLE RESTAURANT',
      reference: '600000000003',
      date: CalendarDate(2026, 11, 24),
    ),
  ),
  const Sample(
    'R4',
    _sms,
    'HDFCBK',
    'Hoam Loan PAYMENT ALERT!\n'
        'INR 9420.00 deducted from HDFC Bank A/C No 1234 towards HDFC LTD '
        'UMRN: HDFC7000000000000000 , if sent to someone',
    ExpectTxn(
      kind: CaptureKind.autoDebit,
      paise: 942000,
      direction: TxnDirection.debit,
      confidence: Confidence.high,
      last4: '1234',
      payee: 'HDFC LTD',
    ),
  ),
  const Sample(
    'R4-cut',
    _sms,
    'HDFCBK',
    'Hoam Loan PAYMENT ALERT!\n'
        'INR 9420.00 deducted from HDFC Bank A/C No 1234 towards HDFC LTD',
    ExpectTxn(
      kind: CaptureKind.autoDebit,
      paise: 942000,
      direction: TxnDirection.debit,
      confidence: Confidence.high,
      last4: '1234',
      payee: 'HDFC LTD',
    ),
    note: 'R4 truncated after the biller: parsed on the prefix.',
  ),
  Sample(
    'R5',
    _sms,
    'HDFCBK',
    'Update! INR 78,000.00 deposited in HDFC Bank A/c XX1234 on 05-DEC-26 '
        'for NEFT Cr-ICIC0000001-SAMPLE EMPLOYER LIMITED-ArunKumarS-'
        'INXXXXXXXXXX0000.Avl bal INR 90,000.00. Cheque deposits in A/C are '
        'subject to clearing',
    ExpectTxn(
      kind: CaptureKind.income,
      paise: 7800000,
      direction: TxnDirection.credit,
      confidence: Confidence.high,
      last4: '1234',
      payee: 'SAMPLE EMPLOYER LIMITED',
      date: CalendarDate(2026, 12, 5),
      balancePaise: 9000000,
    ),
    note: 'Salary candidate in the mapper (near salary day, large).',
  ),
  Sample(
    'R6',
    _sms,
    'HDFCBK',
    'Credit Alert!\n'
        'Rs.150.00 credited to HDFC Bank A/c XX1234 on 13-12-26 from VPA '
        '*x100@axl (UPI 600000000004)',
    ExpectTxn(
      kind: CaptureKind.income,
      paise: 15000,
      direction: TxnDirection.credit,
      confidence: Confidence.high,
      last4: '1234',
      payee: '*x100@axl',
      reference: '600000000004',
      date: CalendarDate(2026, 12, 13),
    ),
  ),
  Sample(
    'R7',
    _sms,
    'HDFCBK',
    'Rs.275 spent on HDFC Bank Card x9876 at Swiggy on '
        '2026-12-12:13:40:38.Not U? To Block & Reissue Call 18002586161/SMS '
        'BLOCK CC 9876 to 7308080808',
    ExpectTxn(
      kind: CaptureKind.cardSpend,
      paise: 27500,
      direction: TxnDirection.debit,
      confidence: Confidence.high,
      last4: '9876',
      isCard: true,
      payee: 'Swiggy',
      date: CalendarDate(2026, 12, 12),
      occurredAt: DateTime(2026, 12, 12, 13, 40, 38),
    ),
  ),
  Sample(
    'R8',
    _sms,
    'HDFCBK',
    'Spent Rs.760 On HDFC Bank Card 9876 At SWIGGY PVT LTD FOOD1 On '
        '2026-11-23:15:58:59.Not You? To Block+Reissue Call 18002586161/SMS '
        'BLOCK CC 9876 to 7308080808',
    ExpectTxn(
      kind: CaptureKind.cardSpend,
      paise: 76000,
      direction: TxnDirection.debit,
      confidence: Confidence.high,
      last4: '9876',
      isCard: true,
      payee: 'SWIGGY PVT LTD FOOD1',
      date: CalendarDate(2026, 11, 23),
      occurredAt: DateTime(2026, 11, 23, 15, 58, 59),
    ),
  ),
  Sample(
    'R9',
    _sms,
    'HDFCBK',
    'AutoPay Alert!\n'
        'Your HDFC Bank Credit Card 9876 bill\n'
        'Total Amt: Rs.5410\n'
        'will be deducted from your A/C 1234 on 03/DEC/2026. Ignore if paid',
    ExpectUpcoming(
      paise: 541000,
      last4: '1234',
      cardLast4: '9876',
      date: CalendarDate(2026, 12, 3),
    ),
  ),
  Sample(
    'R10',
    _sms,
    'HDFCBK',
    'E-Mandate!\n'
        'Rs.199.00 will be deducted on 25/11/26, 00:00:00\n'
        'For NETFLIX COM mandate\n'
        'UMN 0123456789abcdef0123456789abcdef@okhdfcbank\n'
        'Maintain Balance\n'
        '-HDFC Bank',
    ExpectUpcoming(
      paise: 19900,
      payee: 'NETFLIX COM',
      date: CalendarDate(2026, 11, 25),
    ),
  ),
];

/// Kept for symmetry with the synthetic corpus: nothing here is ignored.
const realIgnored = <IgnoreReason>[];
