# Bank wording coverage (WP 1e-04)

Scored by `app/test/capture/bank_coverage_test.dart` over `corpus/common_banks.dart`, `more_banks.dart` and `bank_wordings.dart`. All samples are **synthetic** (made-up names, XX1234 accounts, fake references).

Result per sample: **correct** (right amount and direction, or correctly not a transaction), **WRONG** (wrong amount or direction, or a non-payment read as a payment: the dangerous case), **unread**.

## Score

| | samples | correct | WRONG | unread |
|---|---|---|---|---|
| Parser at `7c0207c` (before 1e-04), on the 153 samples that compile against it | 153 | 149 | 2 | 2 |
| After 1e-04 + this fix, all samples | 201 | 201 | 0 | 0 |

The before-run's four misses were: money-in "X has sent Rs N to your bank account" and "X sent you Rs N" read as spends (WRONG), and Axis "Debit INR 120.00 Axis Bank A/c XX1234..." / "Credit INR ..." unread. Fixed with four heads in `bank_grammar.dart`.

## Caveat on sources

Sentence shapes come from public open-source SMS-parser fixtures (S1-S6 in the header of `more_banks.dart`) and bank alert help pages. Rows marked `SH` (in `bank_wordings.dart`) were written from the bank's usual sentence shape and are **not verified against a real alert**. Real banks change wording; the "Today: why not added" log and "Help Kasho read this" share (1e-04) exist to catch these. Replace SH samples when a tester shares real anonymised wording.

## Coverage (all correct)

Kinds: UPI out, UPI in, card spend, ATM, NEFT/salary in, refund/reversal, "X sent you".

| Bank / app | UPI out | UPI in | Card | ATM | Salary / NEFT | Refund | Notes |
|---|---|---|---|---|---|---|---|
| HDFC | yes (real) | yes (real) | yes (real) | yes | yes | yes | own parser; IMPS, NEFT, a2a too |
| TMB | yes | yes | | | | | SH |
| SBI | yes | yes | yes | yes | yes | yes (UPI reversal) | cash deposit, balance-only ignored |
| ICICI | yes | yes | yes | yes | | yes | "credited" payee trap handled |
| Axis | yes | yes | yes | | yes | | Debit/Credit INR heads fixed |
| Kotak | yes | yes | yes | | | | |
| PNB, Bank of Baroda, Canara, Union | yes | yes | Canara POS | | | | Union real wording |
| IDFC First, Yes, IndusInd, Federal, IDBI | yes | yes | | | | | |
| Indian Bank, Central, BoI, IOB, UCO | yes | yes | | | | | |
| AU, RBL, South Indian, KBL, KVB, City Union, Equitas, Ujjivan, Jana | yes | yes (most) | RBL | | | | CUB sender id now resolves to City Union |
| Paytm Payments Bank | | yes | | | | | |
| GPay, PhonePe, Paytm, BHIM, CRED, Amazon Pay, Navi, Super, Jupiter, Fi, Slice, MobiKwik | sent/paid | received | | | | | app notifications |

## Must never become a transaction (all correct)

OTP (card and transfer), promos and pre-approved loans, cashback offers, balance-only, card statement due, UPI collect or "requested Rs N from you", failed or declined payments, and mandate/autopay/NACH notices ("will be debited", "mandate created"; these come back as upcoming, not as spends).

## Still unread or untested

See backlog B-120 to B-123.
