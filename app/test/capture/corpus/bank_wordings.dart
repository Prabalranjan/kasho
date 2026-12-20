// Wordings from many banks (WP 1e-04 part 2). All names, accounts,
// references and amounts are made up. Sources: the sentence shapes in public
// open-source SMS-parser fixtures (see docs/capture/bank-coverage.md) and
// bank alert help pages; `SH` marks a shape written from the bank's usual
// sentence without a public sample. Scored by bank_coverage_test.dart.
// dart format off
import 'package:kasho/domain/capture/capture_packages.dart';
import 'package:kasho/domain/capture/parsed_transaction.dart';
import 'package:kasho/domain/ledger/ledger.dart';

import 'corpus.dart';

const _m = Confidence.medium;
const _g = CapturePackages.googleMessages;

Sample _out(String id, String title, String text, int paise, {CaptureKind kind = CaptureKind.spend}) =>
    Sample(id, _g, title, text, ExpectTxn(kind: kind, paise: paise, direction: TxnDirection.debit, confidence: _m), note: 'SH');
Sample _in(String id, String title, String text, int paise, {CaptureKind kind = CaptureKind.income}) =>
    Sample(id, _g, title, text, ExpectTxn(kind: kind, paise: paise, direction: TxnDirection.credit, confidence: _m), note: 'SH');
// Must never become a transaction or a sure debit/credit.
Sample _no(String id, String title, String text) =>
    Sample(id, _g, title, text, const ExpectNothing(), note: 'SH');

final List<Sample> bankWordings = [
  // SBI
  _out('x-SBI-upi-out', 'VM-SBIUPI-S', 'Dear UPI user A/C X1234 debited by 350.0 on date 05Dec26 trf to SAMPLE STORE Refno 600000000401. If not u? call 1800111109. -SBI', 35000),
  _in('x-SBI-upi-in', 'VM-SBIUPI-S', 'Dear UPI user A/C X1234 credited by Rs450 on 05Dec26 by (Ref no 600000000402)', 45000),
  _out('x-SBI-atm', 'VM-SBIINB-S', 'Dear Customer, Rs.2000.00 withdrawn from A/c XX1234 at ATM on 05Dec26. Avl Bal Rs.9,000.00 -SBI', 200000),
  _out('x-SBI-card', 'VM-SBICRD-S', 'Rs.1,299.00 spent on your SBI Credit Card ending 1234 at SAMPLE MART on 05/12/26. Avl Lmt Rs.50,000.00', 129900),
  _in('x-SBI-neft-in', 'VM-SBIINB-S', 'Dear Customer, your A/c XX1234 is credited by Rs.52,000.00 on 28Dec26 by NEFT from SAMPLE TECH PVT LTD. Ref 600000000403 -SBI', 5200000),
  // ICICI
  _out('x-ICICI-upi-out', 'AX-ICICIB-S', 'ICICI Bank Acct XX234 debited for Rs 75.00 on 05-Dec-26; SAMPLE CAFE credited. UPI:600000000404. Call 18002662 for dispute.', 7500),
  _in('x-ICICI-credit', 'AX-ICICIB-S', 'Dear Customer, Acct XX234 is credited with Rs 3,000.00 on 05-Dec-26 from A SAMPLE. UPI:600000000405 -ICICI Bank', 300000),
  _out('x-ICICI-card', 'AX-ICICIB-S', 'INR 2,450.00 spent using ICICI Bank Card XX1234 on 05-Dec-26 on SAMPLE STORE. Avl Limit: INR 80,000.00. If not you, call 18002662', 245000),
  _out('x-ICICI-atm', 'AX-ICICIB-S', 'ICICI Bank Acct XX234 debited with Rs 1,000.00 on 05-Dec-26 Info: ATM-CASH WDL.Avl Bal Rs 5,000.00', 100000),
  // Axis
  _out('x-AXIS-upi-out', 'VM-AXISBK-S', 'Debit INR 120.00 Axis Bank A/c XX1234 05-12-26 10:15:00 UPI/P2M/600000000406/SAMPLE STORE Not you? SMS BLOCK UPI to 9000000001', 12000),
  _in('x-AXIS-credit', 'VM-AXISBK-S', 'Credit INR 800.00 Axis Bank A/c XX1234 05-12-26 10:15:00 UPI/P2A/600000000407/A SAMPLE', 80000),
  _out('x-AXIS-card', 'VM-AXISBK-S', 'Spent Card no. XX1234 INR 560.00 05-12-26 10:15:00 SAMPLE MART Avl Lmt INR 90,000.00 SMS BLOCK 1234 to 9000000001 if not you', 56000),
  _in('x-AXIS-salary', 'VM-AXISBK-S', 'INR 60000.00 credited to A/c no. XX1234 on 01-12-26 at 09:00:00 IST. Info- NEFT/SAMPLE TECH/SALARY DEC. Avl Bal- INR 61000.00', 6000000),
  // Kotak
  _out('x-KOTAK-upi-out', 'VM-KOTAKB-S', 'Sent Rs.150.00 from Kotak Bank AC X1234 to sample@okbank on 05-12-26.UPI Ref 600000000408. Not you, https://kotak.com/KBANKT/Fraud', 15000),
  _in('x-KOTAK-in', 'VM-KOTAKB-S', 'Received Rs.600.00 in your Kotak Bank AC X1234 from sample@okbank on 05-12-26.UPI Ref:600000000409.', 60000),
  _out('x-KOTAK-card', 'VM-KOTAKB-S', 'Rs. 899.00 spent on Kotak Credit Card XX1234 at SAMPLE STORE on 05-DEC-26. Avl Cr Limit Rs. 70,000.00', 89900),
  // BoB
  _out('x-BOB-out', 'VM-BOBSMS-S', 'Rs.500.00 Dr. from A/C XXXXXX1234 and Cr. to sample@upi. Ref:600000000410. AvlBal:Rs5000.00(2026:12:05 10:15:00) -Bank of Baroda', 50000),
  _in('x-BOB-in', 'VM-BOBSMS-S', 'Rs.700.00 Credited to A/c ...1234 on 05-12-2026 by UPI Ref 600000000411. Avl Bal Rs.7,700.00 -Bank of Baroda', 70000),
  // Canara
  _out('x-CANARA-out', 'VM-CANBNK-S', 'An amount of INR 250.00 has been DEBITED to your account XXX1234 on 05/12/2026 Total Avail.bal INR 5,000.00 - Canara Bank', 25000),
  _in('x-CANARA-in', 'VM-CANBNK-S', 'An amount of INR 1,250.00 has been CREDITED to your account XXX1234 on 05/12/2026. Total Avail.bal INR 6,250.00 - Canara Bank', 125000),
  // Union
  _out('x-UNION-out', 'VM-UNIONB-S', 'A/c *1234 Debited for Rs:300.00 on 05-12-2026 10:15:00 by Mob Bk ref no 600000000412 Avl Bal Rs:5,000.00.Never Share OTP/PIN/CVV-Union Bank of India', 30000),
  // IDFC First
  _out('x-IDFC-out', 'VM-IDFCFB-S', 'Your a/c XX1234 is debited by INR 450.00 on 05-DEC-26 UPI/600000000413/SAMPLE STORE. Bal INR 8,000.00', 45000),
  _in('x-IDFC-in', 'VM-IDFCFB-S', 'Your a/c XX1234 is credited by INR 900.00 on 05-DEC-26 UPI/600000000414/A SAMPLE. Bal INR 8,900.00', 90000),
  // Yes
  _out('x-YES-out', 'VM-YESBNK-S', 'Rs.200.00 debited from your Yes Bank A/c XX1234 on 05-12-26 UPI Ref 600000000415 to SAMPLE STORE', 20000),
  // IndusInd
  _out('x-INDUSIND-out', 'VM-INDBNK-S', 'Rs 350.00 debited from A/c XX1234 on 05-12-26 UPI Ref 600000000416. Avl bal Rs 3,000.00 -IndusInd Bank', 35000),
  // Federal
  _in('x-FEDERAL-in', 'VM-FEDBNK-S', 'Rs 500.00 credited to your A/c XX1234 on 05-12-2026 by UPI Ref 600000000417 -Federal Bank', 50000),
  // IDBI
  _out('x-IDBI-out', 'VM-IDBIBK-S', 'Your A/c XX1234 is debited by Rs.125.00 on 05-DEC-26 UPI Ref No 600000000418. -IDBI Bank', 12500),
  // Indian Bank
  _out('x-INDIAN-out', 'VM-INDBNK-S', 'A/c *1234 debited Rs. 85.00 on 05-12-2026 & credited to SAMPLE STORE via UPI Ref No 600000000419. Call 1800 425 00000 if not done by you - Indian Bank', 8500),
  _in('x-INDIAN-in', 'VM-INDBNK-S', 'A/c *1234 credited Rs. 1,000.00 on 05-12-2026 & debited from A SAMPLE via UPI Ref No 600000000420 - Indian Bank', 100000),
  // Central, BOI, AU, RBL, SIB, KVB, CUB, Equitas, TMB
  _out('x-BOI-out', 'VM-BOIIND-S', 'Rs.100.00 debited A/c XX1234 on 05-12-26 and credited to SAMPLE STORE via UPI Ref No 600000000421.Call 1800220229 for dispute -BOI', 10000),
  _in('x-BOI-in', 'VM-BOIIND-S', 'Rs.2000.00 credited to A/c XX1234 on 05-12-26 by UPI Ref No 600000000422 -BOI', 200000),
  _out('x-AU-out', 'VM-AUBANK-S', 'Rs 75.00 debited from your AU Bank A/c XX1234 on 05-12-26 UPI Ref 600000000423. Bal Rs 2,000.00', 7500),
  _out('x-RBL-card', 'VM-RBLBNK-S', 'Rs 1,500.00 spent on RBL Bank Card XX1234 at SAMPLE STORE on 05-12-26. Available limit Rs 40,000.00', 150000),
  _out('x-TMB-out', 'VM-TMBANK-S', 'Rs.60.00 debited from your A/c XX1234 on 05-12-26 UPI Ref 600000000424 -TMB', 6000),
  _in('x-TMB-in', 'VM-TMBANK-S', 'Rs.400.00 credited to your A/c XX1234 on 05-12-26 UPI Ref 600000000425 -TMB', 40000),
  _out('x-EQUITAS-out', 'VM-EQUTAS-S', 'Rs 95.00 debited from A/c XX1234 on 05-12-26 UPI Ref 600000000426 -Equitas Small Finance Bank', 9500),
  // Paytm Payments Bank, apps
  _in('x-PAYTM-bank-in', 'VM-PAYTMB-S', 'Rs 300 received in your Paytm Payments Bank a/c XX1234 from SAMPLE on 05-12-26. UPI Ref 600000000427', 30000),
  // Refund / reversal
  _in('x-refund-card', 'VM-HDFCBK-S', 'Refund of Rs 799.00 for your SAMPLE STORE order is credited to HDFC Bank Card XX1234 on 05-12-26', 79900, kind: CaptureKind.reversal),
  _in('x-refund-upi', 'VM-ICICIB-S', 'Dear Customer, Acct XX234 is credited with Rs 120.00 on 05-Dec-26 from SAMPLE STORE. UPI:600000000428 (refund)', 12000, kind: CaptureKind.reversal),
  // "X has sent Rs N to your account"
  _in('x-sent-to-acct', 'VM-SBIUPI-S', 'ASHA SAMPLE has sent Rs.250.00 to your bank account XX1234 via UPI Ref 600000000429', 25000),
  _in('x-sent-you', 'VM-KOTAKB-S', 'RAVI SAMPLE sent you Rs.1,000.00 using UPI. Ref 600000000430', 100000),
  // Failed
  _no('x-failed-1', 'VM-HDFCBK-S', 'Your UPI transaction of Rs 500.00 to SAMPLE STORE failed. Amount, if debited, will be refunded in 3-5 days.'),
  _no('x-failed-2', 'VM-SBIUPI-S', 'Transaction of Rs.350.00 declined due to insufficient funds in A/c XX1234. -SBI'),
  _no('x-failed-3', 'VM-AXISBK-S', 'UPI payment of INR 90.00 could not be completed. Reason: bank server down. No amount has been debited.'),
  // Mandates and autopay
  _no('x-mandate-1', 'VM-HDFCBK-S', 'Rs 199.00 will be debited from your A/c XX1234 on 10-12-26 towards SAMPLE STREAMING for e-mandate. Ref 600000000431'),
  _no('x-mandate-2', 'VM-ICICIB-S', 'Your AutoPay mandate for SAMPLE MUSIC of Rs 119.00 has been created successfully.'),
  _no('x-mandate-3', 'VM-AXISBK-S', 'Alert: upcoming NACH debit of INR 5,000.00 on 07-12-26 for loan EMI from A/c XX1234. Maintain sufficient balance.'),
  // Collect requests and money requests
  _no('x-collect-1', 'VM-PYTMPG-S', 'SAMPLE STORE has requested Rs 500.00 from you on UPI. Approve in your UPI app. Ref 600000000432'),
  _no('x-collect-2', 'VM-ICICIB-S', 'You have a collect request of Rs 250.00 from sample@upi. Do not approve if you do not know the sender.'),
  // OTPs, promos, balance only
  _no('x-otp-1', 'VM-HDFCBK-S', '123456 is the OTP for your transaction of Rs 1,500.00 at SAMPLE STORE. Do not share it with anyone.'),
  _no('x-otp-2', 'VM-SBIINB-S', 'Dear Customer, OTP for Rs 2,000.00 transfer to SAMPLE is 654321. Never share. -SBI'),
  _no('x-promo-1', 'VM-ICICIB-S', 'Pre-approved personal loan of Rs 5,00,000 for you! Get it in 10 minutes. Apply now: https://sample.example/loan'),
  _no('x-promo-2', 'VM-AXISBK-S', 'Get Rs 500 cashback on your first UPI payment of Rs 100 or more. T&C apply.'),
  _no('x-bal-1', 'VM-HDFCBK-S', 'Avl bal in your A/c XX1234 is Rs 12,345.67 as on 05-12-26. -HDFC Bank'),
  _no('x-bal-2', 'VM-KOTAKB-S', 'Your Kotak Bank AC X1234 has a balance of Rs. 3,456.00 as on 05-DEC-26.'),
  _no('x-due-1', 'VM-SBICRD-S', 'Your SBI Card ending 1234 statement is generated. Total amount due Rs 4,500.00, minimum due Rs 225.00 by 25-12-26.'),
];
