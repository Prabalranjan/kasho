// SYNTHETIC CORPUS. Every sample below was written by the Capture Lead from
// publicly known alert wordings for these banks and apps. None is a real
// notification and none contains real personal data. Templates verified only
// against this file give Confidence.medium (always reviewed) until real
// samples confirm them (ADR-0012 §6).

import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/domain/capture/capture_packages.dart';
import 'package:kasho/domain/capture/notification_parser.dart';
import 'package:kasho/domain/capture/parsed_transaction.dart';
import 'package:kasho/domain/ledger/ledger.dart';

import 'corpus.dart';

const _sms = CapturePackages.samsungMessages;
const _m = Confidence.medium;
const _debit = TxnDirection.debit;
const _credit = TxnDirection.credit;

/// SYNTHETIC samples, by bank/app in parser priority order.
final List<Sample> synthetic = [
  // ---- HDFC Bank (savings), wordings without a real sample yet ----
  Sample(
    'S-HDFC-upi-in',
    _sms,
    'HDFCBK',
    'Received Rs.500.00 in your HDFC Bank A/c xx1234 from ravi@okicici on '
        '15-12-26 (UPI Ref No 600000000010)',
    ExpectTxn(
      kind: CaptureKind.income,
      paise: 50000,
      direction: _credit,
      confidence: _m,
      last4: '1234',
      payee: 'ravi@okicici',
      reference: '600000000010',
      date: CalendarDate(2026, 12, 15),
    ),
  ),
  const Sample(
    'S-HDFC-upi-in-old',
    _sms,
    'HDFCBK',
    'Rs.500.00 credited to HDFC Bank A/c XX1234 on 15-12-26 by a/c linked '
        'to VPA ravi@okicici (UPI Ref No 600000000011).',
    ExpectTxn(
      kind: CaptureKind.income,
      paise: 50000,
      direction: _credit,
      confidence: _m,
      payee: 'ravi@okicici',
      reference: '600000000011',
    ),
  ),
  const Sample(
    'S-HDFC-salary-word',
    _sms,
    'HDFCBK',
    'Update! INR 78,000.00 deposited in HDFC Bank A/c XX1234 on 05-DEC-26 '
        'for NEFT Cr-CITI0000001-ACME TECHNOLOGIES PVT LTD-SALARY DEC 2026-'
        'CITIN26000000.Avl bal INR 1,02,345.67.',
    ExpectTxn(
      kind: CaptureKind.income,
      paise: 7800000,
      direction: _credit,
      confidence: Confidence.high,
      payee: 'ACME TECHNOLOGIES PVT LTD',
      mentionsSalary: true,
      balancePaise: 10234567,
    ),
    note: 'Same wording as REAL R5; narration says SALARY.',
  ),
  const Sample(
    'S-HDFC-debit-generic',
    _sms,
    'HDFCBK',
    'Rs.250.00 debited from a/c **1234 on 15-12-26 to VPA swiggy@ybl (UPI '
        'Ref No 600000000012).',
    ExpectTxn(
      kind: CaptureKind.spend,
      paise: 25000,
      direction: _debit,
      confidence: _m,
      last4: '1234',
      payee: 'swiggy@ybl',
      reference: '600000000012',
    ),
  ),
  const Sample(
    'S-HDFC-ccbill-from-bank',
    _sms,
    'HDFCBK',
    'Sent Rs.5000.00 From HDFC Bank A/C *1234 To HDFC BANK CREDIT CARD '
        'XX9876 On 03/12/26 Ref 600000000013 Not You? Call 18002586161',
    ExpectTxn(
      kind: CaptureKind.cardBillPayment,
      paise: 500000,
      direction: _debit,
      confidence: Confidence.high,
      last4: '1234',
      counterLast4: '9876',
      reference: '600000000013',
    ),
    note: 'REAL "Sent" wording to a card payee (payee variant synthetic).',
  ),
  const Sample(
    'S-HDFC-debitcard-pos',
    _sms,
    'HDFCBK',
    'Thank you for using your HDFC Bank Debit Card ending 4321 for Rs '
        '500.00 at AMAZON on 2026-12-15:10:22:11',
    ExpectTxn(
      kind: CaptureKind.spend,
      paise: 50000,
      direction: _debit,
      confidence: _m,
      last4: '4321',
      isCard: true,
      payee: 'AMAZON',
    ),
  ),
  const Sample(
    'S-HDFC-debitcard-new',
    _sms,
    'HDFCBK',
    'Spent Rs.500 From HDFC Bank Card x4321 At AMAZON On 2026-12-15:10:22:11',
    ExpectTxn(
      kind: CaptureKind.spend,
      paise: 50000,
      direction: _debit,
      confidence: _m,
      last4: '4321',
      isCard: true,
      payee: 'AMAZON',
    ),
  ),
  const Sample(
    'S-HDFC-atm',
    _sms,
    'HDFCBK',
    'Thank you for using your HDFC Bank Debit Card ending 4321 for ATM '
        'withdrawal for Rs 2000.00 in CHENNAI at ATM S1AW0000 on 15-12-26',
    ExpectTxn(
      kind: CaptureKind.atmWithdrawal,
      paise: 200000,
      direction: _debit,
      confidence: _m,
      last4: '4321',
    ),
  ),
  const Sample(
    'S-HDFC-reversal',
    _sms,
    'HDFCBK',
    'Rs.250.00 credited to HDFC Bank A/c XX1234 on 15-12-26 towards '
        'reversal of UPI txn Ref 600000000012',
    ExpectTxn(
      kind: CaptureKind.reversal,
      paise: 25000,
      direction: _credit,
      confidence: _m,
      reference: '600000000012',
    ),
  ),
  const Sample(
    'S-HDFC-failed',
    _sms,
    'HDFCBK',
    'UPI txn of Rs 250.00 to swiggy@ybl from HDFC Bank A/c XX1234 has '
        'failed. Amount if debited will be credited back in 48 hrs.',
    ExpectIgnored(IgnoreReason.failed),
  ),
  const Sample(
    'S-HDFC-otp',
    _sms,
    'HDFCBK',
    'OTP is 123456 for txn of INR 1,999.00 at AMAZON on HDFC Bank card '
        'ending 9876. Valid till 10:22. Do not share OTP for security reasons.',
    ExpectIgnored(IgnoreReason.otp),
  ),
  const Sample(
    'S-HDFC-promo',
    _sms,
    'HDFCBK',
    'Congratulations! You are pre-approved for a Personal Loan of up to '
        'Rs.5,00,000 from HDFC Bank. Apply now.',
    ExpectIgnored(IgnoreReason.promotion),
  ),
  const Sample(
    'S-HDFC-balance',
    _sms,
    'HDFCBK',
    'Available balance in your HDFC Bank A/c XX1234 as on 15-12-26 is INR '
        '12,345.00.',
    ExpectIgnored(IgnoreReason.balanceOnly),
  ),
  // ---- HDFC Credit Card ----
  const Sample(
    'S-CC-youve-spent',
    _sms,
    'HDFCBK',
    "ALERT: You've spent Rs.1,234.00 on CREDIT Card xx9876 at AMAZON on "
        '2026-12-15:10:22:11.Avl bal - Rs.50,000.00',
    ExpectTxn(
      kind: CaptureKind.cardSpend,
      paise: 123400,
      direction: _debit,
      confidence: _m,
      last4: '9876',
      isCard: true,
      payee: 'AMAZON',
    ),
  ),
  const Sample(
    'S-CC-payment-received',
    _sms,
    'HDFCBK',
    'DEAR CARDMEMBER, PAYMENT OF RS. 5,000.00 RECEIVED TOWARDS YOUR CREDIT '
        'CARD ENDING WITH 9876 ON 03-DEC-26. THANK YOU. HDFC BANK',
    ExpectTxn(
      kind: CaptureKind.cardBillPayment,
      paise: 500000,
      direction: _credit,
      confidence: _m,
      last4: '9876',
      isCard: true,
    ),
  ),
  const Sample(
    'S-CC-refund',
    _sms,
    'HDFCBK',
    'Refund of Rs.500.00 from AMAZON credited to your HDFC Bank Credit Card '
        'xx9876 on 16-12-26',
    ExpectTxn(
      kind: CaptureKind.refund,
      paise: 50000,
      direction: _credit,
      confidence: _m,
      last4: '9876',
      payee: 'AMAZON',
    ),
  ),
  const Sample(
    'S-CC-due',
    _sms,
    'HDFCBK',
    'Your HDFC Bank Credit Card xx9876 statement is generated. Total amount '
        'due Rs.4,280.00, minimum amount due Rs.220.00, due on 03-JAN-27.',
    ExpectIgnored(IgnoreReason.notYetHappened),
  ),
  // ---- TMB ----
  Sample(
    'S-TMB-debit',
    _sms,
    'TMBANK',
    'Your A/c No XXXXXX5678 is debited for Rs.250.00 on 15-12-2026 by UPI '
        'Ref No 600000000020 to swiggy@ybl. Avl Bal Rs.10,000.00 - TMB',
    ExpectTxn(
      kind: CaptureKind.spend,
      paise: 25000,
      direction: _debit,
      confidence: _m,
      last4: '5678',
      institution: Institution.tmb,
      payee: 'swiggy@ybl',
      reference: '600000000020',
      date: CalendarDate(2026, 12, 15),
    ),
  ),
  const Sample(
    'S-TMB-credit',
    _sms,
    'TMBANK',
    'Your A/c No XXXXXX5678 is credited for Rs.500.00 on 15-12-2026 by UPI '
        'Ref No 600000000021 from ravi@okicici. - TMB',
    ExpectTxn(
      kind: CaptureKind.income,
      paise: 50000,
      direction: _credit,
      confidence: _m,
      last4: '5678',
      reference: '600000000021',
    ),
  ),
  const Sample(
    'S-TMB-atm',
    _sms,
    'TMBANK',
    'Rs.2,000.00 debited from A/c XXXXXX5678 on 15-DEC-26 for ATM '
        'withdrawal at CHENNAI. Avl Bal Rs.8,000.00 -Tamilnad Mercantile Bank',
    ExpectTxn(
      kind: CaptureKind.atmWithdrawal,
      paise: 200000,
      direction: _debit,
      confidence: _m,
      last4: '5678',
    ),
  ),
  const Sample(
    'S-TMB-app-credit',
    CapturePackages.tmbMbank,
    'TMB MBank',
    'Your A/c No XXXXXX5678 has been credited with Rs.78,000.00 on '
        '05/12/2026 towards NEFT-SALARY-ACME.',
    ExpectTxn(
      kind: CaptureKind.income,
      paise: 7800000,
      direction: _credit,
      confidence: _m,
      mentionsSalary: true,
    ),
  ),
  // ---- Google Pay ----
  const Sample(
    'S-GPAY-paid',
    CapturePackages.googlePay,
    'Google Pay',
    'You paid ₹250 to Swiggy',
    ExpectTxn(
      kind: CaptureKind.spend,
      paise: 25000,
      direction: _debit,
      confidence: _m,
      payee: 'Swiggy',
    ),
  ),
  const Sample(
    'S-GPAY-received',
    CapturePackages.googlePay,
    'Google Pay',
    'Ravi Kumar paid you ₹500.00',
    ExpectTxn(
      kind: CaptureKind.income,
      paise: 50000,
      direction: _credit,
      confidence: _m,
      payee: 'Ravi Kumar',
    ),
  ),
  const Sample(
    'S-GPAY-failed',
    CapturePackages.googlePay,
    'Google Pay',
    'Payment of ₹250 to Swiggy failed',
    ExpectIgnored(IgnoreReason.failed),
  ),
  const Sample(
    'S-GPAY-request',
    CapturePackages.googlePay,
    'Google Pay',
    'Ravi Kumar requested ₹500 from you',
    ExpectIgnored(IgnoreReason.notYetHappened),
  ),
  const Sample(
    'S-GPAY-reward',
    CapturePackages.googlePay,
    'Google Pay',
    'You won a scratch card! Tap to reveal your reward',
    ExpectIgnored(IgnoreReason.promotion),
  ),
  // ---- PhonePe (linked to TMB) ----
  const Sample(
    'S-PHONEPE-paid',
    CapturePackages.phonePe,
    'PhonePe',
    'Paid ₹1,250.50 to Ravi Stores from TMB a/c XX5678',
    ExpectTxn(
      kind: CaptureKind.spend,
      paise: 125050,
      direction: _debit,
      confidence: _m,
      payee: 'Ravi Stores',
      last4: '5678',
      institution: Institution.tmb,
    ),
  ),
  const Sample(
    'S-PHONEPE-received',
    CapturePackages.phonePe,
    'PhonePe',
    'Received ₹300 from Priya',
    ExpectTxn(
      kind: CaptureKind.income,
      paise: 30000,
      direction: _credit,
      confidence: _m,
      payee: 'Priya',
    ),
  ),
  const Sample(
    'S-PHONEPE-refund',
    CapturePackages.phonePe,
    'PhonePe',
    'Refund of ₹199 for your payment to Zomato has been credited',
    ExpectTxn(
      kind: CaptureKind.refund,
      paise: 19900,
      direction: _credit,
      confidence: _m,
    ),
  ),
  // ---- Paytm ----
  const Sample(
    'S-PAYTM-paid',
    CapturePackages.paytm,
    'Paytm',
    'Rs.120 paid to Chai Point',
    ExpectTxn(
      kind: CaptureKind.spend,
      paise: 12000,
      direction: _debit,
      confidence: _m,
      payee: 'Chai Point',
    ),
  ),
  const Sample(
    'S-PAYTM-cashback',
    CapturePackages.paytm,
    'Paytm',
    'Cashback of ₹15 has been credited to your Paytm wallet',
    ExpectTxn(
      kind: CaptureKind.income,
      paise: 1500,
      direction: _credit,
      confidence: _m,
    ),
  ),
  // ---- BHIM (linked to TMB) ----
  const Sample(
    'S-BHIM-debit',
    CapturePackages.bhim,
    'BHIM',
    'Rs.75.00 debited from your TMB A/c XX5678 on 15-12-26 to '
        'canteen@upi. UPI Ref No 600000000030',
    ExpectTxn(
      kind: CaptureKind.spend,
      paise: 7500,
      direction: _debit,
      confidence: _m,
      last4: '5678',
      reference: '600000000030',
    ),
  ),
  const Sample(
    'S-BHIM-sent',
    CapturePackages.bhim,
    'BHIM',
    'Sent ₹75 to canteen@upi',
    ExpectTxn(
      kind: CaptureKind.spend,
      paise: 7500,
      direction: _debit,
      confidence: _m,
      payee: 'canteen@upi',
    ),
  ),
  // ---- CRED ----
  const Sample(
    'S-CRED-bill',
    CapturePackages.cred,
    'CRED',
    'Payment of ₹5,000 for your HDFC Bank credit card xx9876 is successful',
    ExpectTxn(
      kind: CaptureKind.cardBillPayment,
      paise: 500000,
      direction: _debit,
      confidence: _m,
      counterLast4: '9876',
    ),
  ),
  const Sample(
    'S-CRED-upi',
    CapturePackages.cred,
    'CRED',
    'Paid ₹349 to Netflix',
    ExpectTxn(
      kind: CaptureKind.spend,
      paise: 34900,
      direction: _debit,
      confidence: _m,
      payee: 'Netflix',
    ),
  ),
  const Sample(
    'S-CRED-promo',
    CapturePackages.cred,
    'CRED',
    'Exclusive offer: win up to ₹1,000 cashback on your next bill',
    ExpectIgnored(IgnoreReason.promotion),
  ),
  // ---- Unknown wording (fallback, low confidence) ----
  const Sample(
    'S-UNKNOWN-debit',
    _sms,
    'XYZBNK',
    'Dear customer, INR 640 was debited towards ELECTRICITY BOARD.',
    ExpectTxn(
      kind: CaptureKind.spend,
      paise: 64000,
      direction: _debit,
      confidence: Confidence.low,
    ),
  ),
  const Sample(
    'S-NOT-MONEY',
    _sms,
    'Amma',
    'Reached home? Call me',
    ExpectNothing(),
  ),
];
