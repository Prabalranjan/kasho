// More banks and UPI apps (WP 1e-04). Every name, account, reference,
// phone number and amount here is a sample value. `note` names the source,
// listed in docs/capture-sources.md:
//   S1 harshsingh-io/indian-bank-sms-parser fixtures (MIT)
//   S2 gkrish088-blip/upi_sms_parser tests (MIT)
//   S3 bank_upi_sms_parser 0.1.0 tests on pub.dev (MIT)
//   S4 consumercomplaints.in, IOB alerts quoted by customers
//   S5 consumercomplaints.in, Canara alerts quoted by customers
//   S6 UCO Bank alert quoted in a public complaint (search snippet)
//   SH no public sample found: the bank's usual sentence shape, written
//      from the sender ids in public lists. Replace with real anonymised
//      wording when a tester shares one ("Help Kasho read this").
// A "shape" suffix means the sibling wording was public, this one is the
// matching opposite direction.
//
// Read with Confidence.medium: always reviewed (ADR-0012 section 6).

// The table is generated; keep one sample per line.
// dart format off
import 'package:kasho/domain/capture/capture_packages.dart';
import 'package:kasho/domain/capture/notification_parser.dart';
import 'package:kasho/domain/capture/parsed_transaction.dart';
import 'package:kasho/domain/ledger/ledger.dart';

import 'corpus.dart';

const _m = Confidence.medium;
const _debit = TxnDirection.debit;
const _credit = TxnDirection.credit;

/// Bank SMS, shown by the common SMS apps.
const List<Sample> moreBanks = [
  Sample('SBI-upi-reversal', CapturePackages.googleMessages, 'VM-SBIUPI-S', 'Your A/C XXXXX101234 has credit for UPI/REVERSAL/600000000201/0112 of Rs 2.00 on 03/12/26. Avl Bal Rs 2,407.29.-SBI', ExpectTxn(kind: CaptureKind.reversal, paise: 200, direction: _credit, confidence: _m), note: 'S1'),
  Sample('SBI-cash-deposit', CapturePackages.samsungMessages, 'CBSSBI', 'Your A/C XXXXX101234 Credited INR 31,700.00 on 28/01/26 -Deposited by Cash by SELF. Avl Bal INR 34,302.79-SBI', ExpectTxn(kind: CaptureKind.income, paise: 3170000, direction: _credit, confidence: _m), note: 'S1'),
  Sample('SBI-balance', CapturePackages.truecaller, 'SBIBNK', 'Your A/C XXXXX101234 has Avl Bal Rs 20,407.29 as on 03/12/26.-SBI', ExpectIgnored(IgnoreReason.balanceOnly), note: 'S1'),
  Sample('HDFC-imps-in', CapturePackages.aospMms, 'VM-HDFCBK-S', 'Received!\nINR 5,000.00 in HDFC Bank A/c xx1234\nOn 17-10-26\nFor IMPS -SAMPLE PAYMENTS LTD- 600000000202\nAvl bal INR 45,549.08', ExpectTxn(kind: CaptureKind.income, paise: 500000, direction: _credit, confidence: _m), note: 'S1'),
  Sample('HDFC-imps-out', CapturePackages.onePlusMessages, 'VM-HDFCBK-S', 'IMPS INR 10,000.00\nsent from HDFC Bank A/c XX1234 on 10-09-26\nTo A/c xxxxxxxxxx5678\nRef-600000000203\nNot you?Call 9000000001/SMS BLOCK OB to 9000000001', ExpectTxn(kind: CaptureKind.spend, paise: 1000000, direction: _debit, confidence: _m), note: 'S1'),
  Sample('HDFC-neft-in', CapturePackages.smsOrganizer, 'VM-HDFCBK-S', 'Update! INR 50,000.00 deposited in HDFC Bank A/c XX1234 on 02-SEP-26 for NEFT Cr-SMPL0001234-SAMPLE PAYROLL SERVICES-A KUMAR-SMPL0000000000001.Avl bal INR 99,999.99. Cheque deposits in A/C are subject to clearing', ExpectTxn(kind: CaptureKind.income, paise: 5000000, direction: _credit, confidence: Confidence.high), note: 'S1'),
  Sample('HDFC-a2a', CapturePackages.googleMessages, 'VM-HDFCBK-S', 'HDFC Bank:Rs. 14000.00 debited from a/c *1234 on 01/02/26 to a/c **5678 (UPI Ref No. 600000000204). Not you? Call on 9000000001', ExpectTxn(kind: CaptureKind.spend, paise: 1400000, direction: _debit, confidence: _m), note: 'S1'),
  Sample('ICICI-credited-trap', CapturePackages.samsungMessages, 'AX-ICICIB-S', 'ICICI Bank Acct XX234 debited for Rs 598.10 on 02-Jun-26; SAMPLE PIZZA credited. UPI:600000000205. Call 18002662 for dispute. SMS BLOCK 234 to 9000000001.', ExpectTxn(kind: CaptureKind.spend, paise: 59810, direction: _debit, confidence: _m, payee: 'SAMPLE PIZZA'), note: 'S3'),
  Sample('ICICI-upi-in', CapturePackages.truecaller, 'AX-ICICIB-S', 'Dear Customer, Acct XX234 is credited with Rs 21000.00 on 04-May-26 from A KUMAR. UPI:600000000206-ICICI Bank.', ExpectTxn(kind: CaptureKind.income, paise: 2100000, direction: _credit, confidence: _m, payee: 'A KUMAR'), note: 'S3'),
  Sample('ICICI-card-refund', CapturePackages.aospMms, 'AX-ICICIT-S', 'SAMPLE STORE GROCERY refund of Rs 202.00 credited to ICICI Bank Card XX1234 on 17-MAY-26.', ExpectTxn(kind: CaptureKind.refund, paise: 20200, direction: _credit, confidence: _m, payee: 'SAMPLE STORE GROCERY'), note: 'S1'),
  Sample('ICICI-card-usd', CapturePackages.onePlusMessages, 'AX-ICICIT-S', 'USD 5.90 spent using ICICI Bank Card XX1234 on 28-Apr-26 on SAMPLE SAAS. Avl Limit: INR 86,950.10. If not you, call 1800 2662/SMS BLOCK 1234 to 9000000001.', ExpectIgnored(IgnoreReason.foreignCurrency), note: 'S1'),
  Sample('PNB-upi-out', CapturePackages.smsOrganizer, 'JD-PNBSMS-S', 'A/c X1234 debited INR 80.00 Dt 20-05-26 21:25:48 to A KUMAR thru UPI:600000000207.Bal INR 165.00 Not u?Fwd this SMS to 9000000001 to block UPI.-PNB', ExpectTxn(kind: CaptureKind.spend, paise: 8000, direction: _debit, confidence: _m, payee: 'A KUMAR'), note: 'S3'),
  Sample('PNB-upi-in', CapturePackages.googleMessages, 'JD-PNBSMS-S', 'A/c X1234 credited for INR 593.00 on 30-05-26 19:01:10 by A KUMAR thru UPI.AvlBal INR 856.50(UPI:600000000208).-PNB', ExpectTxn(kind: CaptureKind.income, paise: 59300, direction: _credit, confidence: _m, payee: 'A KUMAR'), note: 'S3'),
  Sample('INDIAN-vpa-out', CapturePackages.samsungMessages, 'AD-INDBNK-S', 'Your VPA 9000000001@ybl linked to Indian Bank a/c no. XXXXXX1234 is debited for Rs.499.00 and credited to sample@apl  (UPI Ref no  600000000209).', ExpectTxn(kind: CaptureKind.spend, paise: 49900, direction: _debit, confidence: _m, payee: 'sample@apl'), note: 'S2'),
  Sample('CANARA-pos', CapturePackages.truecaller, 'AD-CANBNK-S', 'A/C XXXX1234 linked to card XXXX5678 debited Rs INR 5,000.00 on 26/06/26 POS txn.Avl Bal is Rs INR 9,717.36. To report fraud & stop further debit SMS SUSPECT to 56161- Canara Bank', ExpectTxn(kind: CaptureKind.spend, paise: 500000, direction: _debit, confidence: _m), note: 'S5'),
  Sample('IOB-upi-out', CapturePackages.aospMms, 'AD-IOBCHN-S', 'Rs.10000.00 Debited to SB-xxx1234 AcBal:42274.60 CLRBal: 42274.60 [UPI/600000 ] SAMPLE TOWN on 12-11-26 14:21:57.IOB.', ExpectTxn(kind: CaptureKind.spend, paise: 1000000, direction: _debit, confidence: _m), note: 'S4'),
  Sample('IOB-in', CapturePackages.onePlusMessages, 'AD-IOBCHN-S', 'Rs.500.00 Credited to SB-xxx1234 AcBal:1500.00 CLRBal: 1500.00 [UPI/600000 ] on 12-11-26 10:00:00.IOB.', ExpectTxn(kind: CaptureKind.income, paise: 50000, direction: _credit, confidence: _m), note: 'S4 shape'),
  Sample('UCO-upi-out', CapturePackages.smsOrganizer, 'VM-UCOBNK-S', 'A/c XX1234 Debited with Rs. 239.00 on 12-11-2026 by UCO-UPI. Avl Bal Rs. 1000.00. Report Dispute https://example.invalid/x -UCO Bank', ExpectTxn(kind: CaptureKind.spend, paise: 23900, direction: _debit, confidence: _m), note: 'S6'),
  Sample('UCO-upi-in', CapturePackages.googleMessages, 'VM-UCOBNK-S', 'A/c XX1234 Credited with Rs. 500.00 on 12-11-2026 by UCO-UPI. Avl Bal Rs. 1500.00 -UCO Bank', ExpectTxn(kind: CaptureKind.income, paise: 50000, direction: _credit, confidence: _m), note: 'S6 shape'),
  Sample('FEDERAL-upi-out', CapturePackages.samsungMessages, 'AD-FEDBNK-S', 'Rs 150.00 debited via UPI on 15-12-2026 14:00:00 to VPA sample@okaxis.Ref No 600000000210.Small txns?Use UPI Lite!-Federal Bank', ExpectTxn(kind: CaptureKind.spend, paise: 15000, direction: _debit, confidence: _m, payee: 'sample@okaxis'), note: 'SH'),
  Sample('FEDERAL-upi-in', CapturePackages.truecaller, 'AD-FEDBNK-S', 'Rs 500.00 credited to your A/c XX1234 via UPI from VPA sample@okicici on 15-12-2026. Ref No 600000000211 -Federal Bank', ExpectTxn(kind: CaptureKind.income, paise: 50000, direction: _credit, confidence: _m, payee: 'sample@okicici'), note: 'SH'),
  Sample('INDUSIND-out', CapturePackages.aospMms, 'JM-INDUSB-S', 'Your IndusInd Bank A/C XXXXXX1234 is debited for INR 250.00 towards UPI/600000000212/SAMPLE SHOP. Avl Bal INR 1,000.00 -IndusInd Bank', ExpectTxn(kind: CaptureKind.spend, paise: 25000, direction: _debit, confidence: _m), note: 'SH'),
  Sample('INDUSIND-in', CapturePackages.onePlusMessages, 'JM-INDUSB-S', 'INR 1,000.00 credited to your A/C XXXXXX1234 on 15-12-26 by UPI ref 600000000213 from A KUMAR. Avl Bal INR 2,000.00 -IndusInd Bank', ExpectTxn(kind: CaptureKind.income, paise: 100000, direction: _credit, confidence: _m), note: 'SH'),
  Sample('YES-out', CapturePackages.smsOrganizer, 'VK-YESBNK-S', 'INR 300.00 debited from A/c XX1234 on 15-12-2026 to VPA sample@ybl UPI Ref No 600000000214. Not you? SMS BLKUPI to 9000000001 -YES BANK', ExpectTxn(kind: CaptureKind.spend, paise: 30000, direction: _debit, confidence: _m, payee: 'sample@ybl'), note: 'SH'),
  Sample('YES-in', CapturePackages.googleMessages, 'VK-YESBNK-S', 'INR 700.00 credited to A/c XX1234 on 15-12-2026 from VPA sample@okhdfcbank UPI Ref No 600000000215 -YES BANK', ExpectTxn(kind: CaptureKind.income, paise: 70000, direction: _credit, confidence: _m, payee: 'sample@okhdfcbank'), note: 'SH'),
  Sample('IDFC-out', CapturePackages.samsungMessages, 'AD-IDFCFB-S', 'Your A/C XXXXXXX1234 has been debited by INR 120.00 on 15/12/2026 for UPI txn to SAMPLE SHOP. New Bal: INR 5,000.00. Not you? Call 9000000001 - IDFC FIRST Bank', ExpectTxn(kind: CaptureKind.spend, paise: 12000, direction: _debit, confidence: _m, payee: 'SAMPLE SHOP'), note: 'SH'),
  Sample('IDFC-in', CapturePackages.truecaller, 'AD-IDFCFB-S', 'Your A/C XXXXXXX1234 has been credited with INR 2,500.00 on 15/12/2026 from A KUMAR via IMPS. New Bal: INR 7,500.00 - IDFC FIRST Bank', ExpectTxn(kind: CaptureKind.income, paise: 250000, direction: _credit, confidence: _m, payee: 'A KUMAR'), note: 'SH'),
  Sample('AU-out', CapturePackages.aospMms, 'AX-AUBANK-S', 'Debited INR 450.00 from AU Bank A/c X1234 on 15-DEC-26 to SAMPLE SHOP UPI Ref 600000000216. Not you? Call 9000000001', ExpectTxn(kind: CaptureKind.spend, paise: 45000, direction: _debit, confidence: _m, payee: 'SAMPLE SHOP'), note: 'SH'),
  Sample('AU-in', CapturePackages.onePlusMessages, 'AX-AUBANK-S', 'Credited INR 900.00 to AU Bank A/c X1234 on 15-DEC-26 from A KUMAR UPI Ref 600000000217 -AU Small Finance Bank', ExpectTxn(kind: CaptureKind.income, paise: 90000, direction: _credit, confidence: _m, payee: 'A KUMAR'), note: 'SH'),
  Sample('IDBI-out', CapturePackages.smsOrganizer, 'VM-IDBIBK-S', 'Your IDBI Bank A/c XX1234 debited for INR 99.00 towards UPI on 15-DEC-26 RRN 600000000218. Bal INR 1,000.00', ExpectTxn(kind: CaptureKind.spend, paise: 9900, direction: _debit, confidence: _m), note: 'SH'),
  Sample('IDBI-in', CapturePackages.googleMessages, 'VM-IDBIBK-S', 'Your IDBI Bank A/c XX1234 credited for INR 1,500.00 on 15-DEC-26 by NEFT from A KUMAR. Bal INR 2,500.00', ExpectTxn(kind: CaptureKind.income, paise: 150000, direction: _credit, confidence: _m, payee: 'A KUMAR'), note: 'SH'),
  Sample('CENTRAL-out', CapturePackages.samsungMessages, 'BZ-CENTBK-S', 'Your A/c XX1234 is debited for Rs.200.00 on 15-12-2026 by UPI ref 600000000219 to SAMPLE SHOP. Avl Bal Rs.1000.00 -Central Bank of India', ExpectTxn(kind: CaptureKind.spend, paise: 20000, direction: _debit, confidence: _m, payee: 'SAMPLE SHOP'), note: 'SH'),
  Sample('CENTRAL-in', CapturePackages.truecaller, 'BZ-CENTBK-S', 'Your A/c XX1234 is credited by Rs.1,000.00 on 15-12-2026 by UPI ref 600000000220 from A KUMAR. Avl Bal Rs.2000.00 -Central Bank of India', ExpectTxn(kind: CaptureKind.income, paise: 100000, direction: _credit, confidence: _m, payee: 'A KUMAR'), note: 'SH'),
  Sample('RBL-out', CapturePackages.aospMms, 'AD-RBLBNK-S', 'Rs 350.00 debited from RBL Bank A/c XX1234 on 15-12-26 via UPI to SAMPLE SHOP. Ref 600000000221. Avl Bal Rs 1,000.00', ExpectTxn(kind: CaptureKind.spend, paise: 35000, direction: _debit, confidence: _m, payee: 'SAMPLE SHOP'), note: 'SH'),
  Sample('RBL-card', CapturePackages.onePlusMessages, 'AD-RBLCRD-S', 'Rs 1,200.00 spent on your RBL Bank Credit Card XX5678 at SAMPLE STORES on 15-12-26. Avl Lmt Rs 50,000.00', ExpectTxn(kind: CaptureKind.cardSpend, paise: 120000, direction: _debit, confidence: _m, payee: 'SAMPLE STORES'), note: 'SH'),
  Sample('SIB-out', CapturePackages.smsOrganizer, 'VM-SIBSMS-S', 'A/c X1234 debited for Rs.80.00 on 15-12-26 by UPI to SAMPLE SHOP. Ref 600000000222. Bal Rs.500.00 -South Indian Bank', ExpectTxn(kind: CaptureKind.spend, paise: 8000, direction: _debit, confidence: _m, payee: 'SAMPLE SHOP'), note: 'SH'),
  Sample('SIB-in', CapturePackages.googleMessages, 'VM-SIBSMS-S', 'A/c X1234 credited with Rs.300.00 on 15-12-26 by UPI from A KUMAR. Ref 600000000223 -South Indian Bank', ExpectTxn(kind: CaptureKind.income, paise: 30000, direction: _credit, confidence: _m, payee: 'A KUMAR'), note: 'SH'),
  Sample('KBL-out', CapturePackages.samsungMessages, 'AX-KBLBNK-S', 'Your A/c XX1234 is debited by Rs.60.00 on 15-12-2026 towards UPI/600000000224/SAMPLE SHOP. Avl Bal Rs.900.00 - Karnataka Bank', ExpectTxn(kind: CaptureKind.spend, paise: 6000, direction: _debit, confidence: _m), note: 'SH'),
  Sample('KBL-in', CapturePackages.truecaller, 'AX-KBLBNK-S', 'Your A/c XX1234 is credited by Rs.400.00 on 15-12-2026 from A KUMAR. Avl Bal Rs.1,300.00 - Karnataka Bank', ExpectTxn(kind: CaptureKind.income, paise: 40000, direction: _credit, confidence: _m, payee: 'A KUMAR'), note: 'SH'),
  Sample('KVB-out', CapturePackages.aospMms, 'AD-KVBANK-S', 'Your a/c XX1234 is debited for Rs.150.00 on 15-12-2026 for UPI-600000000225-SAMPLE SHOP. Bal Rs.2,000.00 -KVB', ExpectTxn(kind: CaptureKind.spend, paise: 15000, direction: _debit, confidence: _m), note: 'SH'),
  Sample('KVB-in', CapturePackages.onePlusMessages, 'AD-KVBANK-S', 'Your a/c XX1234 is credited for Rs.250.00 on 15-12-2026 from A KUMAR. Bal Rs.2,250.00 -KVB', ExpectTxn(kind: CaptureKind.income, paise: 25000, direction: _credit, confidence: _m, payee: 'A KUMAR'), note: 'SH'),
  Sample('CUB-out-trap', CapturePackages.smsOrganizer, 'VM-CUBANK-S', 'Your a/c no. XX1234 is debited for Rs.75.00 on 15-12-2026 and credited to a/c no. XX5678 (UPI Ref no 600000000226) - City Union Bank', ExpectTxn(kind: CaptureKind.spend, paise: 7500, direction: _debit, confidence: _m), note: 'SH'),
  Sample('EQUITAS-out', CapturePackages.googleMessages, 'AX-EQUTAS-S', 'INR 220.00 debited from your Equitas A/c XX1234 on 15-12-2026 for UPI txn to SAMPLE SHOP. Ref 600000000227', ExpectTxn(kind: CaptureKind.spend, paise: 22000, direction: _debit, confidence: _m, payee: 'SAMPLE SHOP'), note: 'SH'),
  Sample('UJJIVAN-out', CapturePackages.samsungMessages, 'VM-UJJIVN-S', 'Rs.410.00 debited from A/c XX1234 on 15-12-2026 via UPI to SAMPLE SHOP. UPI Ref 600000000228 - Ujjivan SFB', ExpectTxn(kind: CaptureKind.spend, paise: 41000, direction: _debit, confidence: _m, payee: 'SAMPLE SHOP'), note: 'SH'),
  Sample('JANA-out', CapturePackages.truecaller, 'AD-JANABK-S', 'Rs.95.00 debited from your Jana Bank A/c XX1234 on 15-12-2026 to VPA sample@ybl. Ref 600000000229', ExpectTxn(kind: CaptureKind.spend, paise: 9500, direction: _debit, confidence: _m, payee: 'sample@ybl'), note: 'SH'),
  Sample('UNION-dr-otp-warning', CapturePackages.aospMms, 'VA-UNIONB-S', 'A/c XX1234 Dr Rs.100.00 on 15-12-26 to SAMPLE SHOP UPI Ref 600000000231. Never share OTP/PIN -Union Bank of India', ExpectTxn(kind: CaptureKind.spend, paise: 10000, direction: _debit, confidence: _m, payee: 'SAMPLE SHOP'), note: 'SH'),
  Sample('OTP-card-code', CapturePackages.onePlusMessages, 'AD-HDFCBK-S', 'OTP for txn of INR 500.00 at SAMPLE SHOP on HDFC Bank card ending 1234 is 123456. Valid till 10:05. Do not share OTP for security reasons', ExpectIgnored(IgnoreReason.otp), note: 'SH'),
  Sample('OTP-pay-code', CapturePackages.smsOrganizer, 'AD-SBIOTP-S', '123456 is your OTP to pay Rs 500 to SAMPLE SHOP. Never share it.-SBI', ExpectIgnored(IgnoreReason.otp), note: 'S1'),
  // Review of WP 1e-04: "sent" is a money verb, but an OTP notice is no
  // payment, with or without the code in it.
  Sample('OTP-sent-notice', CapturePackages.googleMessages, 'AD-HDFCBK-S', 'An OTP has been sent to your mobile for a txn of INR 500.00 on HDFC Bank card XX1234 at SAMPLE SHOP', ExpectIgnored(IgnoreReason.otp), note: 'SH'),
];

/// UPI apps' own notifications, paid and received.
const List<Sample> moreUpiApps = [
  Sample('GPAY-received-from', CapturePackages.googlePay, 'Google Pay', '₹250 received from A KUMAR', ExpectTxn(kind: CaptureKind.income, paise: 25000, direction: _credit, confidence: _m, payee: 'A KUMAR'), note: 'SH'),
  Sample('GPAY-sent-you', CapturePackages.googlePay, 'Google Pay', 'A KUMAR sent you ₹250', ExpectTxn(kind: CaptureKind.income, paise: 25000, direction: _credit, confidence: _m, payee: 'A KUMAR'), note: 'SH'),
  Sample('PHONEPE-in-bank', CapturePackages.phonePe, 'PhonePe', 'Received ₹300 from A KUMAR in your bank account', ExpectTxn(kind: CaptureKind.income, paise: 30000, direction: _credit, confidence: _m, payee: 'A KUMAR'), note: 'SH'),
  Sample('PHONEPE-paid', CapturePackages.phonePe, 'Payment successful', '₹120 paid to SAMPLE SHOP', ExpectTxn(kind: CaptureKind.spend, paise: 12000, direction: _debit, confidence: _m, payee: 'SAMPLE SHOP'), note: 'SH'),
  Sample('PHONEPE-giftcard', CapturePackages.phonePe, 'PhonePe', 'You\'ve paid Rs.3 via PhonePe gift card to SAMPLE HOSIERY on May 9, 2026 at 7:06:36 PM.', ExpectTxn(kind: CaptureKind.spend, paise: 300, direction: _debit, confidence: _m, payee: 'SAMPLE HOSIERY'), note: 'S1'),
  Sample('PAYTM-received', CapturePackages.paytm, 'Received ₹500', 'from A KUMAR in your Paytm UPI linked bank a/c', ExpectTxn(kind: CaptureKind.income, paise: 50000, direction: _credit, confidence: _m, payee: 'A KUMAR'), note: 'SH'),
  Sample('PAYTM-sent', CapturePackages.paytm, 'Paytm', 'Money sent: ₹80 to SAMPLE SHOP', ExpectTxn(kind: CaptureKind.spend, paise: 8000, direction: _debit, confidence: _m, payee: 'SAMPLE SHOP'), note: 'SH'),
  Sample('BHIM-received', CapturePackages.bhim, 'BHIM', 'You have received ₹200 from A KUMAR', ExpectTxn(kind: CaptureKind.income, paise: 20000, direction: _credit, confidence: _m, payee: 'A KUMAR'), note: 'SH'),
  Sample('CRED-received', CapturePackages.cred, 'CRED', '₹150 received from A KUMAR', ExpectTxn(kind: CaptureKind.income, paise: 15000, direction: _credit, confidence: _m, payee: 'A KUMAR'), note: 'SH'),
  Sample('AMAZON-paid', CapturePackages.amazonPay, 'Amazon Pay', 'Payment of ₹499 to SAMPLE SHOP was successful', ExpectTxn(kind: CaptureKind.spend, paise: 49900, direction: _debit, confidence: _m, payee: 'SAMPLE SHOP'), note: 'SH'),
  Sample('AMAZON-received', CapturePackages.amazonPay, 'Amazon Pay', 'You received ₹100 from A KUMAR', ExpectTxn(kind: CaptureKind.income, paise: 10000, direction: _credit, confidence: _m, payee: 'A KUMAR'), note: 'SH'),
  Sample('NAVI-sent', CapturePackages.navi, 'Navi', '₹60 sent to A KUMAR successfully', ExpectTxn(kind: CaptureKind.spend, paise: 6000, direction: _debit, confidence: _m, payee: 'A KUMAR'), note: 'SH'),
  Sample('NAVI-received', CapturePackages.navi, 'Navi', 'Received ₹40 from A KUMAR', ExpectTxn(kind: CaptureKind.income, paise: 4000, direction: _credit, confidence: _m, payee: 'A KUMAR'), note: 'SH'),
  Sample('SUPER-paid', CapturePackages.superMoney, 'super.money', 'Paid ₹35 to SAMPLE SHOP', ExpectTxn(kind: CaptureKind.spend, paise: 3500, direction: _debit, confidence: _m, payee: 'SAMPLE SHOP'), note: 'SH'),
  Sample('SUPER-received', CapturePackages.superMoney, 'super.money', '₹500 received from A KUMAR', ExpectTxn(kind: CaptureKind.income, paise: 50000, direction: _credit, confidence: _m, payee: 'A KUMAR'), note: 'SH'),
  Sample('JUPITER-paid', CapturePackages.jupiter, 'Jupiter', 'You paid ₹100 to SAMPLE SHOP via UPI', ExpectTxn(kind: CaptureKind.spend, paise: 10000, direction: _debit, confidence: _m, payee: 'SAMPLE SHOP'), note: 'SH'),
  Sample('JUPITER-credited', CapturePackages.jupiter, 'Jupiter', '₹1,000 credited to your Jupiter account from A KUMAR', ExpectTxn(kind: CaptureKind.income, paise: 100000, direction: _credit, confidence: _m, payee: 'A KUMAR'), note: 'SH'),
  Sample('FI-paid', CapturePackages.fi, 'Fi', '₹250 paid to SAMPLE SHOP from your Federal Bank account', ExpectTxn(kind: CaptureKind.spend, paise: 25000, direction: _debit, confidence: _m, payee: 'SAMPLE SHOP'), note: 'SH'),
  Sample('FI-received', CapturePackages.fi, 'Fi', '₹700 received from A KUMAR', ExpectTxn(kind: CaptureKind.income, paise: 70000, direction: _credit, confidence: _m, payee: 'A KUMAR'), note: 'SH'),
  Sample('SLICE-paid', CapturePackages.slice, 'slice', '₹99 paid to SAMPLE SHOP', ExpectTxn(kind: CaptureKind.spend, paise: 9900, direction: _debit, confidence: _m, payee: 'SAMPLE SHOP'), note: 'SH'),
  Sample('SLICE-received', CapturePackages.slice, 'slice', 'You received ₹500 from A KUMAR', ExpectTxn(kind: CaptureKind.income, paise: 50000, direction: _credit, confidence: _m, payee: 'A KUMAR'), note: 'SH'),
  Sample('MOBIKWIK-paid', CapturePackages.mobikwik, 'MobiKwik', 'Payment of ₹150 to SAMPLE SHOP successful', ExpectTxn(kind: CaptureKind.spend, paise: 15000, direction: _debit, confidence: _m, payee: 'SAMPLE SHOP'), note: 'SH'),
  Sample('MOBIKWIK-received', CapturePackages.mobikwik, 'MobiKwik', '₹200 received from A KUMAR', ExpectTxn(kind: CaptureKind.income, paise: 20000, direction: _credit, confidence: _m, payee: 'A KUMAR'), note: 'SH'),
];
