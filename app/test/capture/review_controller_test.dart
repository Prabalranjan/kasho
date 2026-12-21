import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/capture/capture_review_controller.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/capture/capture_packages.dart';
import 'package:kasho/domain/capture/fingerprint.dart';
import 'package:kasho/domain/ledger/ledger.dart';

import 'support.dart';

const _gm = CapturePackages.googleMessages;

void main() {
  late CaptureHarness h;
  late CaptureReviewController review;
  var changed = 0;

  setUp(() async {
    h = await CaptureHarness.create();
    changed = 0;
    review = CaptureReviewController(
      transactions: h.services.transactions,
      capture: DriftCaptureRepository(h.db),
      accounts: h.services.accounts,
      settings: h.settings,
      onChanged: () => changed++,
    );
  });

  tearDown(() => h.close());

  Future<ReviewItem> only() async => (await review.load()).single;

  test('confirming learns the account behind the hint', () async {
    h.post(
      _gm,
      'Sent Rs.480.00\nFrom HDFC Bank A/C *1234\nTo SAMPLE RESTAURANT\n'
      'On 15/12/26\nRef 600000000003\nNot You?',
    );
    await h.service.run();
    final item = await only();
    expect(item.reason, ReviewReason.unknownAccount);
    expect(item.question, 'Which account was this?');
    expect(item.suggested, ReviewChoice.spend);
    expect(item.sourceLabel, 'HDFC ··1234 · Google Messages (bank SMS)');

    await review.confirm(item, accountId: 'hdfc');
    expect(await review.load(), isEmpty);
    expect((await h.all()).single.status, TxnStatus.confirmed);
    expect(await h.settings.learnedAccounts(), {'hdfc:acct:1234': 'hdfc'});
    expect(changed, 1);
  });

  test('a UPI app with no account is learned per app', () async {
    h.post(CapturePackages.phonePe, 'Paid ₹120 to Chai Point');
    await h.service.run();
    await review.resolve(await only(), ReviewChoice.spend, accountId: 'tmb');
    expect(
      (await h.settings.learnedAccounts())['app:${CapturePackages.phonePe}'],
      'tmb',
    );
    expect((await h.all()).single.accountId, 'tmb');
  });

  test('salary answer remembers the employer (R5)', () async {
    h.post(
      _gm,
      'Update! INR 78,000.00 deposited in HDFC Bank A/c XX1234 on 05-DEC-26 '
      'for NEFT Cr-ICIC0000001-SAMPLE EMPLOYER LIMITED-ArunKumarS-'
      'INXXXXXXXXXX0000.Avl bal INR 90,000.00.',
      at: DateTime(2026, 12, 5, 9),
    );
    await h.service.run();
    final item = await only();
    expect(item.question, 'Is this your salary?');
    await review.resolve(item, ReviewChoice.salary);
    expect(await h.settings.salaryRemitters(), {'sample employer'});
    expect((await h.all()).single.type, TxnType.salary);
  });

  test('"transfer between my accounts" remembers the payee as me', () async {
    h.post(
      _gm,
      'Sent Rs.50.00 From HDFC Bank A/C *1234 To RAVI K On 15/12/26 '
      'Ref 600000000001',
    );
    await h.service.run();
    await review.resolve(await only(), ReviewChoice.transfer);
    expect(await h.settings.ownNames(), {'ravi k'});
    expect((await h.all()).single.type, TxnType.transfer);
  });

  test('money in offers repayment and refund (R6)', () async {
    h.post(
      _gm,
      'Credit Alert!\nRs.150.00 credited to HDFC Bank A/c XX1234 on 13-12-26 '
      'from VPA *x100@axl (UPI 600000000004)',
      at: DateTime(2026, 12, 13, 9),
    );
    await h.service.run();
    final item = await only();
    expect(item.reason, ReviewReason.moneyIn);
    expect(
      ReviewChoice.forDirection(item.transaction.direction),
      containsAll([
        ReviewChoice.income,
        ReviewChoice.lentRepaid,
        ReviewChoice.refund,
      ]),
    );
    await review.resolve(item, ReviewChoice.lentRepaid);
    expect((await h.all()).single.type, TxnType.lentRepaid);
  });

  test('ignore stops it counting; both legs of a pair', () async {
    h.post(
      _gm,
      'Thank you for using your HDFC Bank Debit Card ending 4321 for ATM '
      'withdrawal for Rs 2000.00 in CHENNAI on 15-12-26',
    );
    await h.service.run();
    final item = await only();
    expect(item.partner, isNotNull, reason: 'shown once for the pair');
    await review.resolve(item, ReviewChoice.ignore);
    expect((await h.all()).every((t) => t.status == TxnStatus.ignored), isTrue);
  });

  // Both alerts wait together: once one is confirmed as read, its kind is
  // learned and a later one of that kind is added by itself (CEO
  // 2026-12-21, first_payment_test.dart).
  test('confirming a pair keeps it a transfer; changing it drops the '
      'other leg', () async {
    h
      ..post(
        _gm,
        'Thank you for using your HDFC Bank Debit Card ending 4321 for ATM '
        'withdrawal for Rs 2000.00 in CHENNAI on 15-12-26',
      )
      ..post(
        _gm,
        'Thank you for using your HDFC Bank Debit Card ending 4321 for ATM '
        'withdrawal for Rs 3000.00 in CHENNAI on 15-12-26',
        at: DateTime(2026, 12, 15, 11),
      );
    await h.service.run();
    final items = await review.load();
    ReviewItem of(int rupees) =>
        items.singleWhere((i) => i.transaction.amount.rupees == rupees);
    await review.confirm(of(2000));
    final first = (await h.all()).where((t) => t.amount.rupees == 2000);
    expect(first.every((t) => t.status == TxnStatus.confirmed), isTrue);
    expect(first.every((t) => t.transferPairId != null), isTrue);

    await review.resolve(of(3000), ReviewChoice.spend);
    final second = (await h.all()).where((t) => t.amount.rupees == 3000);
    expect(
      second.map((t) => (t.type, t.status)),
      containsAll([
        (TxnType.spend, TxnStatus.confirmed),
        (TxnType.transfer, TxnStatus.ignored),
      ]),
    );
  });

  test('bill choice links the chosen bill', () async {
    await h.services.fixedCosts.upsert(emi());
    h.post(_gm, 'Dear customer, INR 9,000 was debited towards HOME LOAN.');
    await h.service.run();
    await review.resolve(await only(), ReviewChoice.bill, fixedCostId: 'emi');
    final t = (await h.all()).single;
    expect((t.type, t.fixedCostId), (TxnType.fixedCostPayment, 'emi'));
  });

  test('every reason has a question; choice labels and types', () {
    for (final r in [...ReviewReason.values, null]) {
      final item = ReviewItem(
        transaction: LedgerTransaction(
          id: 'x',
          accountId: 'hdfc',
          amount: emi().maxAmount,
          direction: TxnDirection.debit,
          type: TxnType.goalSaving,
          date: emi().activeFrom ?? captureProfile().trackingStart,
          timestamp: DateTime(2026),
          source: TxnSource.notification,
        ),
        reason: r,
      );
      expect(item.question, isNotEmpty);
      // Held items (B-26) suggest the answer that counts nothing twice.
      expect(item.suggested, switch (r) {
        ReviewReason.looksLikeTyped => ReviewChoice.samePayment,
        ReviewReason.beforeSetup => ReviewChoice.ignore,
        _ => isNull,
      });
      expect(item.sourceLabel, isEmpty);
    }
    for (final c in ReviewChoice.values) {
      expect(c.label, isNotEmpty);
      // "Different payment" saves a spend; the type maps back to Spend.
      if (c.type != null && c != ReviewChoice.differentPayment) {
        expect(ReviewChoice.ofType(c.type!), c);
      }
    }
  });
}
