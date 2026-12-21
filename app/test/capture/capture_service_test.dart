import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/capture/capture_packages.dart';
import 'package:kasho/domain/capture/fingerprint.dart';
import 'package:kasho/domain/ledger/ledger.dart';

import 'support.dart';

const _gm = CapturePackages.googleMessages;
const _sm = CapturePackages.samsungMessages;

const _r2 =
    'Sent Rs.4000.00\nFrom HDFC Bank A/C *1234\nTo payee77-1@okaxis\n'
    'On 05/12/26\nRef 600000000002\nNot You?\n'
    'Call 18002586161/SMS BLOCK UPI to 7308080808';

final _dec5 = DateTime(2026, 12, 5, 13);

void main() {
  late CaptureHarness h;

  tearDown(() => h.close());

  Future<List<LedgerTransaction>> run() async {
    await h.service.run();
    return h.all();
  }

  group('setup cut-off and halt (WP 1c-02)', () {
    test(
      'alerts posted before setup finished are dropped, not counted',
      () async {
        h = await CaptureHarness.create();
        await h.settings.learnAccount('hdfc:acct:1234', 'hdfc');
        await h.settings.setSince(_dec5);
        h
          ..post(_gm, _r2, at: _dec5.subtract(const Duration(minutes: 5)))
          ..post(
            _gm,
            _r2.replaceAll('600000000002', '600000000077'),
            at: _dec5.add(const Duration(minutes: 5)),
          );
        final saved = await run();
        expect(saved, hasLength(1), reason: 'only the alert after setup');
        expect(
          h.bridge.queue,
          isEmpty,
          reason: 'the old alert is acknowledged',
        );
      },
    );

    test('a halted service runs nothing until resumed', () async {
      h = await CaptureHarness.create();
      await h.service.halt();
      h.post(_gm, _r2, at: _dec5);
      expect(await run(), isEmpty);
      expect(h.bridge.queue, hasLength(1), reason: 'still queued');
      h.service.resume();
      expect(await run(), hasLength(1));
    });
  });

  group('accounts', () {
    test('an unknown account goes to review; a learned one confirms', () async {
      h = await CaptureHarness.create();
      h.post(_gm, _r2, title: 'HDFCBK', at: _dec5);
      final first = (await run()).single;
      expect(first.type, TxnType.spend);
      expect(first.amount, const Money.rupees(4000));
      expect(first.accountId, 'hdfc', reason: 'best guess: the HDFC account');
      expect(first.status, TxnStatus.needsReview);
      expect(first.source, TxnSource.notification);
      expect(first.date, CalendarDate(2026, 12, 5));

      await h.settings.learnAccount('hdfc:acct:1234', 'hdfc');
      h.post(
        _gm,
        _r2.replaceAll('600000000002', '600000000099'),
        at: _dec5.add(const Duration(hours: 1)),
      );
      final second = (await run()).last;
      expect(second.status, TxnStatus.confirmed);
    });

    test('digits in the account name resolve it without learning', () async {
      h = await CaptureHarness.create();
      h.post(
        _gm,
        'Rs.275 spent on HDFC Bank Card x9876 at Swiggy on '
        '2026-12-12:13:40:38.Not U? To Block & Reissue Call 18002586161',
        at: DateTime(2026, 12, 12, 13, 41),
      );
      final t = (await run()).single;
      expect(t.accountId, 'card');
      expect(t.status, TxnStatus.confirmed);
      expect(
        t.timestamp.isAtSameMomentAs(DateTime(2026, 12, 12, 13, 40, 38)),
        isTrue,
      );
    });
  });

  group('dedup: one payment, one transaction', () {
    test('UPI app + bank SMS + bank app', () async {
      h = await CaptureHarness.create();
      await h.settings.learnAccount('hdfc:acct:1234', 'hdfc');
      h
        ..post(
          CapturePackages.googlePay,
          'You paid ₹4,000 to payee77-1@okaxis',
          title: 'Google Pay',
          at: _dec5,
        )
        ..post(
          _gm,
          _r2,
          title: 'HDFCBK',
          at: _dec5.add(const Duration(seconds: 20)),
        )
        ..post(
          CapturePackages.hdfcBank,
          'Rs.4000.00 debited from a/c **1234 on 05-12-26 to VPA '
          'payee77-1@okaxis (UPI Ref No 600000000002).',
          title: 'HDFC Bank',
          at: _dec5.add(const Duration(seconds: 40)),
        );
      final result = await h.service.run();
      final txns = await h.all();
      expect(txns, hasLength(1));
      expect(result.saved, 1);
      expect(result.merged, 2);
      // The SMS (verified wording, known account) completed the UPI app's
      // uncertain entry.
      expect(txns.single.accountId, 'hdfc');
      expect(txns.single.status, TxnStatus.confirmed);
      expect(h.bridge.queue, isEmpty, reason: 'all acknowledged');
    });

    test('money received: Google Pay + bank SMS = one money in', () async {
      // CEO device, 2026-12-21: "Paid you ₹25" was read as −₹25 next to the
      // SMS's +₹25, so the two never merged.
      h = await CaptureHarness.create();
      await h.settings.learnAccount('hdfc:acct:1234', 'hdfc');
      h
        ..post(
          CapturePackages.googlePay,
          'Paid you ₹25',
          title: 'KIRAN SAMPLE',
          at: _dec5,
        )
        ..post(
          _gm,
          'Money Received! Rs.25.00 in your a/c XX1234 from VPA '
          'kiran@okaxis on 05-12-26 (UPI Ref 600000000077)',
          title: 'HDFCBK',
          at: _dec5.add(const Duration(seconds: 30)),
        );
      await h.service.run();
      final txns = await h.all();
      expect(txns, hasLength(1));
      expect(txns.single.type, TxnType.income);
      expect(txns.single.amount, const Money.rupees(25));
    });

    test('the same SMS shown by two messaging apps', () async {
      h = await CaptureHarness.create();
      h
        ..post(_gm, _r2, at: _dec5)
        ..post(_sm, _r2, at: _dec5.add(const Duration(seconds: 2)));
      expect(await run(), hasLength(1));
    });

    test('a re-delivered queue item in a later run', () async {
      h = await CaptureHarness.create();
      h.post(_gm, _r2, at: _dec5);
      await run();
      h.post(_gm, _r2, at: _dec5);
      expect(await run(), hasLength(1));
    });

    test('two real payments of the same amount stay two', () async {
      h = await CaptureHarness.create();
      h
        ..post(
          CapturePackages.googlePay,
          'You paid ₹20 to Chai Point',
          at: _dec5,
        )
        ..post(
          CapturePackages.googlePay,
          'You paid ₹20 to Tea Stall',
          at: _dec5.add(const Duration(minutes: 1)),
        );
      expect(await run(), hasLength(2));
    });

    test('different references are different payments', () async {
      h = await CaptureHarness.create();
      h
        ..post(_gm, _r2, at: _dec5)
        ..post(
          _sm,
          _r2.replaceAll('600000000002', '600000000003'),
          at: _dec5.add(const Duration(minutes: 1)),
        );
      expect(await run(), hasLength(2));
    });
  });

  group('kinds', () {
    test('failed UPI is not a spend; a reversal undoes one', () async {
      h = await CaptureHarness.create();
      h
        ..post(
          _gm,
          'UPI txn of Rs 250.00 to swiggy@ybl from HDFC Bank A/c XX1234 has '
          'failed. Amount if debited will be credited back in 48 hrs.',
        )
        ..post(
          _gm,
          'Rs.250.00 credited to HDFC Bank A/c XX1234 on 15-12-26 towards '
          'reversal of UPI txn Ref 600000000012',
          at: DateTime(2026, 12, 15, 11),
        );
      final result = await h.service.run();
      expect(result.ignored, 1);
      final t = (await h.all()).single;
      expect(t.type, TxnType.refund);
      expect(t.direction, TxnDirection.credit);
    });

    test('card bill: bank debit + card credit = one transfer pair', () async {
      h = await CaptureHarness.create();
      await h.settings.learnAccount('hdfc:acct:1234', 'hdfc');
      h
        ..post(
          _gm,
          'Sent Rs.5000.00 From HDFC Bank A/C *1234 To HDFC BANK CREDIT CARD '
          'XX9876 On 03/12/26 Ref 600000000013 Not You? Call 18002586161',
          at: DateTime(2026, 12, 3, 9),
        )
        ..post(
          _sm,
          'DEAR CARDMEMBER, PAYMENT OF RS. 5,000.00 RECEIVED TOWARDS YOUR '
          'CREDIT CARD ENDING WITH 9876 ON 03-DEC-26. THANK YOU. HDFC BANK',
          at: DateTime(2026, 12, 3, 15),
        );
      final txns = await run();
      expect(txns, hasLength(2));
      expect(txns.every((t) => t.type == TxnType.transfer), isTrue);
      final debit = txns.firstWhere((t) => t.direction == TxnDirection.debit);
      final credit = txns.firstWhere((t) => t.direction == TxnDirection.credit);
      expect(debit.accountId, 'hdfc');
      expect(credit.accountId, 'card');
      expect(debit.transferPairId, credit.id);
      expect(credit.transferPairId, debit.id);
    });

    test('card side first, bank side completes the pair', () async {
      h = await CaptureHarness.create();
      await h.settings.learnAccount('hdfc:acct:1234', 'hdfc');
      h
        ..post(
          _sm,
          'DEAR CARDMEMBER, PAYMENT OF RS. 5,000.00 RECEIVED TOWARDS YOUR '
          'CREDIT CARD ENDING WITH 9876 ON 03-DEC-26. THANK YOU. HDFC BANK',
          at: DateTime(2026, 12, 3, 9),
        )
        ..post(
          _gm,
          'Sent Rs.5000.00 From HDFC Bank A/C *1234 To HDFC BANK CREDIT CARD '
          'XX9876 On 03/12/26 Ref 600000000013 Not You? Call 18002586161',
          at: DateTime(2026, 12, 3, 10),
        );
      final txns = await run();
      expect(txns, hasLength(2));
      final debit = txns.firstWhere((t) => t.direction == TxnDirection.debit);
      expect(debit.accountId, 'hdfc');
      expect(debit.transferPairId, isNotNull);
    });

    test('salary: asked once, then remembered (B-19, R5)', () async {
      h = await CaptureHarness.create();
      await h.settings.learnAccount('hdfc:acct:1234', 'hdfc');
      String r5(String month, String day) =>
          'Update! INR 78,000.00 deposited in HDFC Bank A/c XX1234 on '
          '$day-$month-26 for NEFT Cr-ICIC0000001-SAMPLE EMPLOYER LIMITED-'
          'ArunKumarS-INXXXXXXXXXX0000.Avl bal INR 90,000.00. Cheque '
          'deposits in A/C are subject to clearing';
      h.post(_gm, r5('DEC', '05'), at: _dec5);
      final first = (await run()).single;
      expect(first.type, TxnType.salary);
      expect(first.status, TxnStatus.needsReview);
      final fp = await DriftCaptureRepository(h.db).forTransactions([first.id]);
      expect(fp[first.id]!.reviewReason, ReviewReason.salaryCandidate);

      await h.settings.addSalaryRemitter('sample employer');
      h.post(
        _gm,
        r5('DEC', '06').replaceAll('78,000.00', '1,000.00'),
        at: DateTime(2026, 12, 6, 9),
      );
      final second = (await run()).last;
      expect(second.type, TxnType.salary);
      expect(second.status, TxnStatus.confirmed);
    });

    test('paid to my own name: transfer candidate (R1)', () async {
      h = await CaptureHarness.create();
      h.post(
        _gm,
        'Sent Rs.50.00\nFrom HDFC Bank A/C *1234\nTo ARUN KUMAR  S\n'
        'On 15/12/26\nRef 600000000001\nNot You?\nCall 18002586161',
      );
      final t = (await run()).single;
      expect(t.type, TxnType.transfer);
      expect(t.status, TxnStatus.needsReview);
    });

    test('NACH EMI settles the matching bill (R4)', () async {
      h = await CaptureHarness.create(bills: [emi()]);
      await h.settings.learnAccount('hdfc:acct:1234', 'hdfc');
      h.post(
        _gm,
        'Hoam Loan PAYMENT ALERT!\nINR 9420.00 deducted from HDFC Bank A/C '
        'No 1234 towards HDFC LTD UMRN: HDFC7000000000000000 , if sent to '
        'someone',
        at: DateTime(2026, 12, 5, 6),
      );
      final t = (await run()).single;
      expect(t.type, TxnType.fixedCostPayment);
      expect(t.fixedCostId, 'emi');
      expect(t.status, TxnStatus.confirmed);
    });

    test('NACH debit with no matching bill waits for review', () async {
      h = await CaptureHarness.create();
      h.post(
        _gm,
        'Hoam Loan PAYMENT ALERT!\nINR 9420.00 deducted from HDFC Bank A/C '
        'No 1234 towards HDFC LTD',
        at: DateTime(2026, 12, 5, 6),
      );
      final t = (await run()).single;
      expect(t.type, TxnType.fixedCostPayment);
      expect(t.fixedCostId, isNull);
      expect(t.status, TxnStatus.needsReview);
    });

    test('AutoPay / e-mandate notices create nothing (R9, R10)', () async {
      h = await CaptureHarness.create();
      h
        ..post(
          _gm,
          'AutoPay Alert!\nYour HDFC Bank Credit Card 9876 bill\n'
          'Total Amt: Rs.5410\nwill be deducted from your A/C 1234 on '
          '03/DEC/2026. Ignore if paid',
        )
        ..post(
          _gm,
          'E-Mandate!\nRs.199.00 will be deducted on 25/11/26, 00:00:00\n'
          'For NETFLIX COM mandate\nUMN 0123@okhdfcbank\nMaintain Balance\n'
          '-HDFC Bank',
        );
      final result = await h.service.run();
      expect(result.notices, 2);
      expect(await h.all(), isEmpty);
      expect(h.bridge.queue, isEmpty);
    });

    test('unknown wording: low confidence, reviewed', () async {
      h = await CaptureHarness.create();
      h.post(_sm, 'Dear customer, INR 640 was debited towards ELECTRICITY.');
      final t = (await run()).single;
      expect(t.status, TxnStatus.needsReview);
    });

    test('older than tracking start: skipped (R3, Nov 24)', () async {
      h = await CaptureHarness.create();
      h.post(
        _gm,
        'Sent Rs.480.00\nFrom HDFC Bank A/C *1234\nTo SAMPLE RESTAURANT\n'
        'On 24/11/26\nRef 600000000003\nNot You?',
        at: DateTime(2026, 11, 24, 20),
      );
      final result = await h.service.run();
      expect(result.skipped, 1);
      expect(await h.all(), isEmpty);
    });

    test('ATM withdrawal: bank → cash transfer pair', () async {
      h = await CaptureHarness.create();
      h.post(
        _sm,
        'Thank you for using your HDFC Bank Debit Card ending 4321 for ATM '
        'withdrawal for Rs 2000.00 in CHENNAI at ATM S1AW0000 on 15-12-26',
      );
      final txns = await run();
      expect(txns, hasLength(2));
      expect(
        txns.firstWhere((t) => t.direction == TxnDirection.credit).accountId,
        'cash',
      );
    });
  });

  group('lifecycle and privacy', () {
    test('nothing is processed (or acknowledged) before setup', () async {
      h = await CaptureHarness.create();
      await h.db.delete(h.db.settings).go();
      h.post(_gm, _r2, at: _dec5);
      await h.service.run();
      expect(h.bridge.queue, hasLength(1));
      expect(await h.all(), isEmpty);
    });

    test('the raw text is never stored; only its hash', () async {
      h = await CaptureHarness.create();
      h.post(_gm, _r2, title: 'HDFCBK', at: _dec5);
      await run();
      final tables = await h.db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table' "
            "AND name NOT LIKE 'sqlite_%'",
          )
          .get();
      for (final t in tables) {
        final rows = await h.db
            .customSelect('SELECT * FROM ${t.read<String>('name')}')
            .get();
        for (final row in rows) {
          for (final v in row.data.values) {
            final s = '$v'.toLowerCase();
            expect(s.contains('not you'), isFalse, reason: 'boilerplate');
            expect(s.contains('600000000002'), isFalse, reason: 'ref no.');
            expect(s.contains('18002586161'), isFalse);
          }
        }
      }
      final hash = await h.db
          .customSelect('SELECT raw_text_hash FROM transactions')
          .getSingle();
      expect(hash.read<String>('raw_text_hash'), hasLength(64));
    });

    test('changes fires after a run that saved something', () async {
      h = await CaptureHarness.create();
      final events = <Object>[];
      final sub = h.service.changes.listen(events.add);
      h.post(_gm, _r2, at: _dec5);
      await h.service.run();
      await Future<void>.delayed(Duration.zero);
      expect(events, hasLength(1));
      await sub.cancel();
    });

    test('listen() drains when the listener signals', () async {
      h = await CaptureHarness.create();
      final sub = h.service.listen();
      h.post(_gm, _r2, at: _dec5);
      h.bridge.arrivalsController.add(null);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await h.service.run();
      expect(await h.all(), hasLength(1));
      await sub.cancel();
    });

    test(
      'clearAll erases queue, inbox, key, fingerprints and learning',
      () async {
        h = await CaptureHarness.create();
        await h.settings.learnAccount('hdfc:acct:1234', 'hdfc');
        await h.settings.addSalaryRemitter('sample employer');
        await h.settings.addOwnName('arun kumar s');
        await h.settings.recordConsent('2026-12-15');
        h.post(_gm, _r2, at: _dec5);
        await h.service.run();
        h.post(_gm, 'pending item Rs.10 debited');
        await h.service.clearAll();
        expect(h.bridge.erased, 1);
        expect(h.bridge.queue, isEmpty);
        expect(
          await DriftCaptureRepository(h.db).since(DateTime(2000)),
          isEmpty,
        );
        expect(await h.settings.learnedAccounts(), isEmpty);
        expect(await h.settings.salaryRemitters(), isEmpty);
        expect(await h.settings.ownNames(), isEmpty);
        expect(await h.settings.consentOn(), isNull);
      },
    );

    test('a failing bridge never throws out of run()', () async {
      h = await CaptureHarness.create();
      await h.db.close();
      h.post(_gm, _r2, at: _dec5);
      final result = await h.service.run();
      expect(result.changedLedger, isFalse);
      h = await CaptureHarness.create();
    });
  });
}
