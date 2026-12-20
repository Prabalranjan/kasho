import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/budget/cycle.dart';
import 'package:kasho/domain/capture/account_resolver.dart';
import 'package:kasho/domain/capture/capture_mapper.dart';
import 'package:kasho/domain/capture/capture_packages.dart';
import 'package:kasho/domain/capture/capture_text.dart';
import 'package:kasho/domain/capture/deduplicator.dart';
import 'package:kasho/domain/capture/fingerprint.dart';
import 'package:kasho/domain/capture/merchant.dart';
import 'package:kasho/domain/capture/notification_parser.dart';
import 'package:kasho/domain/capture/parsed_transaction.dart';
import 'package:kasho/domain/capture/raw_notification.dart';
import 'package:kasho/domain/ledger/ledger.dart';

import 'support.dart';

RawNotification _n({
  String package = CapturePackages.googleMessages,
  String text = 'x',
  DateTime? at,
  String? key,
}) => RawNotification(
  id: 'n',
  packageName: package,
  title: '',
  text: text,
  postedAt: at ?? DateTime(2026, 12, 15, 10),
  key: key,
);

ParsedTransaction _p({
  CaptureKind kind = CaptureKind.spend,
  int rupees = 100,
  TxnDirection direction = TxnDirection.debit,
  Confidence confidence = Confidence.high,
  AccountHint account = const AccountHint(),
  AccountHint? counter,
  String? payee,
  String? reference,
  CalendarDate? date,
  bool mentionsSalary = false,
}) => ParsedTransaction(
  kind: kind,
  amount: Money.rupees(rupees),
  direction: direction,
  confidence: confidence,
  parserId: 'test',
  account: account,
  counterAccount: counter,
  payee: payee,
  reference: reference,
  date: date,
  mentionsSalary: mentionsSalary,
);

const _hdfc1234 = AccountHint(institution: Institution.hdfc, last4: '1234');

CaptureContext _ctx({
  Map<String, String> learned = const {'hdfc:acct:1234': 'hdfc'},
  List<FixedCost> bills = const [],
  CalendarDate? closedThrough,
  bool withCash = true,
  bool withCard = true,
}) => CaptureContext(
  resolver: AccountResolver([
    for (final a in captureAccounts())
      if ((withCash || a.kind != AccountKind.cash) &&
          (withCard || a.kind != AccountKind.creditCard))
        a,
  ], learned),
  salaryDay: 5,
  expectedSalary: const Money.rupees(78000),
  trackingStart: CalendarDate(2026, 12, 1),
  fixedCosts: bills,
  ownNames: {comparableName('Arun Kumar S')},
  closedThrough: closedThrough,
);

TransactionDraft _map(ParsedTransaction p, {CaptureContext? c, DateTime? at}) =>
    const CaptureMapper().map(_n(at: at), p, c ?? _ctx()) as TransactionDraft;

void main() {
  group('text helpers', () {
    test('amounts become paise without doubles', () {
      expect(parseAmount('1,02,345.67'), const Money.paise(10234567));
      expect(parseAmount('251'), const Money.rupees(251));
      expect(parseAmount('10.5'), const Money.paise(1050));
      expect(parseAmount('0.00'), isNull);
      expect(parseAmount('abc'), isNull);
      expect(parseAmount(null), isNull);
    });

    test('dates in every known shape; impossible ones rejected', () {
      expect(parseDate('15/12/26'), CalendarDate(2026, 12, 15));
      expect(parseDate('05-DEC-26'), CalendarDate(2026, 12, 5));
      expect(parseDate('03/DEC/2026'), CalendarDate(2026, 12, 3));
      expect(parseDate('2026-11-23'), CalendarDate(2026, 11, 23));
      expect(parseDate('5 Jan 2027'), CalendarDate(2027, 1, 5));
      expect(parseDate('31/02/26'), isNull);
      expect(parseDate('01-XYZ-26'), isNull);
      expect(parseDate('15/13/26'), isNull);
      expect(parseDate('nonsense'), isNull);
      expect(parseDate(null), isNull);
    });

    test('time after an ISO date', () {
      final d = CalendarDate(2026, 12, 12);
      expect(
        timeAfterDate('on 2026-12-12:13:40:38.', d),
        DateTime(2026, 12, 12, 13, 40, 38),
      );
      expect(timeAfterDate('on 2026-12-12:25:40:38', d), isNull);
      expect(timeAfterDate('no time', d), isNull);
      expect(timeAfterDate('2026-12-12:13:40', null), isNull);
    });

    test('masked digits, institutions, references, names', () {
      expect(lastDigits('XXXXXX1234'), '1234');
      expect(lastDigits('*12'), '12');
      expect(lastDigits('xx'), isNull);
      expect(lastDigits(null), isNull);
      expect(institutionIn('HDFC Bank and TMB'), isNull);
      expect(institutionIn('Tamilnad Mercantile Bank'), Institution.tmb);
      expect(institutionIn('your Paytm wallet'), Institution.paytm);
      expect(referenceIn('(UPI 600000000004)'), '600000000004');
      expect(referenceIn('UTR: 123456789'), '123456789');
      expect(referenceIn('no ref'), isNull);
      expect(cleanPayee('  SWIGGY. '), 'SWIGGY');
      expect(cleanPayee(' .'), isNull);
      expect(comparableName('ARUN KUMAR  S.'), 'arun kumar s');
      expect(sha256Hex('a'), hasLength(64));
    });

    test('merchant keys unify spellings (R7, R8)', () {
      expect(merchantKey('Swiggy'), 'swiggy');
      expect(merchantKey('SWIGGY PVT LTD FOOD1'), 'swiggy');
      expect(merchantKey('payee77-1@okaxis'), 'payee');
      expect(const NoCategorySuggester().categoryFor('swiggy'), isNull);
    });

    test('raw notification normalisation joins lines', () {
      final a = _n(text: 'Sent Rs.5\nTo  X');
      final b = _n(text: 'sent rs.5 to x');
      expect(a.normalisedText, b.normalisedText);
      expect(
        RawNotification(
          id: 'i',
          packageName: 'p',
          title: 'T',
          text: 'b',
          postedAt: _epoch,
        ).fullText,
        'T\nb',
      );
    });
  });

  group('account hints', () {
    test('keys, labels, compatibility, encoding', () {
      const card = AccountHint(
        institution: Institution.hdfc,
        last4: '9876',
        isCard: true,
      );
      expect(card.key, 'hdfc:card:9876');
      expect(card.label, 'HDFC card ··9876');
      expect(const AccountHint().key, isNull);
      expect(const AccountHint().label, 'Account');
      expect(const AccountHint(isCard: true).label, 'Card');
      expect(const AccountHint(institution: Institution.tmb).label, 'TMB');
      expect(
        const AccountHint(institution: Institution.paytm, last4: '1').label,
        'Paytm ··1',
      );
      expect(_hdfc1234.isCompatibleWith(const AccountHint()), isTrue);
      expect(
        _hdfc1234.isCompatibleWith(
          const AccountHint(institution: Institution.tmb),
        ),
        isFalse,
      );
      expect(
        _hdfc1234.isCompatibleWith(const AccountHint(last4: '9999')),
        isFalse,
      );
      expect(decodeHint(encodeHint(card)).key, card.key);
      expect(decodeHint('junk').isEmpty, isTrue);
      expect(decodeHint(null).isEmpty, isTrue);
    });

    test('resolver: learned, digits in name, app key, guesses', () {
      final r = AccountResolver(captureAccounts(), {
        appKey(CapturePackages.phonePe): 'tmb',
      });
      ResolvedAccount? res(AccountHint h, {String pkg = 'x', AccountKind? k}) =>
          r.resolve(h, package: pkg, prefer: k);
      expect(res(const AccountHint(last4: '9876'))!.account.id, 'card');
      expect(res(const AccountHint(last4: '9876'))!.strong, isTrue);
      final app = res(const AccountHint(), pkg: CapturePackages.phonePe)!;
      expect((app.account.id, app.strong), ('tmb', true));
      final tmb = res(const AccountHint(institution: Institution.tmb))!;
      expect((tmb.account.id, tmb.strong), ('tmb', false));
      expect(
        res(const AccountHint(), k: AccountKind.creditCard)!.account.id,
        'card',
      );
      expect(res(const AccountHint())!.account.kind, AccountKind.bank);
      expect(r.onlyOf(AccountKind.cash)!.id, 'cash');
      expect(r.onlyOf(AccountKind.wallet), isNull);
      expect(
        AccountResolver(
          const [],
          const {},
        ).resolve(const AccountHint(), package: 'x'),
        isNull,
      );
      final cashOnly = AccountResolver([captureAccounts().last], const {});
      expect(cashOnly.guess(const AccountHint())!.account.id, 'cash');
    });
  });

  group('mapper', () {
    test('verified spend on a learned account is confirmed', () {
      final d = _map(_p(account: _hdfc1234, payee: 'SAMPLE RESTAURANT'));
      expect(d.reason, isNull);
      expect(d.primary.status, TxnStatus.confirmed);
      expect(d.primary.type, TxnType.spend);
      expect(d.primary.merchant, 'SAMPLE RESTAURANT');
      expect(d.primary.source, TxnSource.notification);
    });

    test('unverified wording is reviewed even on a known account', () {
      final d = _map(_p(account: _hdfc1234, confidence: Confidence.medium));
      expect(d.reason, ReviewReason.unverifiedFormat);
    });

    test('a closed cycle sends it to review (B-16)', () {
      final d = _map(
        _p(account: _hdfc1234, date: CalendarDate(2026, 12, 3)),
        c: _ctx(closedThrough: CalendarDate(2026, 12, 4)),
      );
      expect(d.reason, ReviewReason.closedCycle);
    });

    test('a future text date falls back to the posting day', () {
      final d = _map(_p(account: _hdfc1234, date: CalendarDate(2027, 1, 30)));
      expect(d.primary.date, CalendarDate(2026, 12, 15));
    });

    test('before tracking start is skipped; no accounts is skipped', () {
      const mapper = CaptureMapper();
      expect(
        mapper.map(_n(), _p(date: CalendarDate(2026, 11, 1)), _ctx()),
        isA<SkippedDraft>(),
      );
      final empty = CaptureContext(
        resolver: AccountResolver(const [], const {}),
        salaryDay: 5,
        expectedSalary: const Money.rupees(1),
        trackingStart: CalendarDate(2026, 1, 1),
      );
      for (final kind in CaptureKind.values) {
        expect(
          mapper.map(_n(), _p(kind: kind), empty),
          isA<SkippedDraft>(),
          reason: kind.name,
        );
      }
    });

    test('a spend named like a bill is suggested as that bill', () {
      const netflix = FixedCost(
        id: 'netflix',
        name: 'Netflix',
        minAmount: Money.rupees(199),
        maxAmount: Money.rupees(199),
        dueDayOfMonth: 25,
      );
      final d = _map(
        _p(rupees: 199, payee: 'NETFLIX COM', date: CalendarDate(2026, 12, 25)),
        c: _ctx(bills: [netflix]),
        at: DateTime(2026, 12, 25, 9),
      );
      expect(d.primary.type, TxnType.fixedCostPayment);
      expect(d.primary.fixedCostId, 'netflix');
      expect(d.reason, ReviewReason.billSuggested);
    });

    test('money in: salary candidate, other money in, own name', () {
      final salary = _map(
        _p(
          kind: CaptureKind.income,
          rupees: 78000,
          direction: TxnDirection.credit,
          account: _hdfc1234,
          payee: 'ACME',
          date: CalendarDate(2026, 12, 6),
        ),
      );
      expect(salary.primary.type, TxnType.salary);
      expect(salary.reason, ReviewReason.salaryCandidate);

      final words = _map(
        _p(
          kind: CaptureKind.income,
          rupees: 10,
          direction: TxnDirection.credit,
          account: _hdfc1234,
          mentionsSalary: true,
        ),
      );
      expect(words.primary.type, TxnType.salary);

      final friend = _map(
        _p(
          kind: CaptureKind.income,
          rupees: 78000,
          direction: TxnDirection.credit,
          account: _hdfc1234,
          payee: 'ravi@okicici',
          date: CalendarDate(2026, 12, 5),
        ),
      );
      expect(friend.primary.type, TxnType.income);
      expect(friend.reason, ReviewReason.moneyIn);

      final farFromPayday = _map(
        _p(
          kind: CaptureKind.income,
          rupees: 78000,
          direction: TxnDirection.credit,
          account: _hdfc1234,
          date: CalendarDate(2026, 12, 20),
        ),
      );
      expect(farFromPayday.primary.type, TxnType.income);

      final own = _map(
        _p(
          kind: CaptureKind.income,
          direction: TxnDirection.credit,
          payee: 'ARUN KUMAR S',
        ),
      );
      expect(own.primary.type, TxnType.transfer);
      expect(own.reason, ReviewReason.ownTransferCandidate);
    });

    test('refunds, own transfers, auto-debits', () {
      final refund = _map(
        _p(
          kind: CaptureKind.refund,
          direction: TxnDirection.credit,
          account: const AccountHint(last4: '9876', isCard: true),
        ),
      );
      expect(refund.primary.type, TxnType.refund);
      expect(refund.primary.accountId, 'card');

      final own = _map(_p(kind: CaptureKind.ownTransfer));
      expect(own.primary.type, TxnType.transfer);

      final ambiguous = _map(
        _p(kind: CaptureKind.autoDebit, rupees: 10000, account: _hdfc1234),
        c: _ctx(
          bills: [
            emi(),
            const FixedCost(
              id: 'sip',
              name: 'SIP',
              minAmount: Money.rupees(10000),
              maxAmount: Money.rupees(10000),
              dueDayOfMonth: 5,
              accountId: 'hdfc',
            ),
          ],
        ),
      );
      expect(ambiguous.reason, ReviewReason.billUnmatched);
    });

    test('card bill: pair, unknown card, card side', () {
      final pair = _map(
        _p(
          kind: CaptureKind.cardBillPayment,
          account: _hdfc1234,
          counter: const AccountHint(
            institution: Institution.hdfc,
            last4: '9876',
            isCard: true,
          ),
        ),
      );
      expect(pair.partner!.accountId, 'card');
      expect(pair.partner!.direction, TxnDirection.credit);
      expect(pair.reason, isNull);

      final noCard = _map(
        _p(kind: CaptureKind.cardBillPayment, account: _hdfc1234),
        c: _ctx(withCard: false),
      );
      expect(noCard.partner, isNull);
      expect(noCard.reason, ReviewReason.transferIncomplete);

      final guessedCard = _map(
        _p(kind: CaptureKind.cardBillPayment, account: _hdfc1234),
      );
      expect(guessedCard.partner!.accountId, 'card');
      expect(guessedCard.reason, ReviewReason.unknownAccount);

      final cardSide = _map(
        _p(
          kind: CaptureKind.cardBillPayment,
          direction: TxnDirection.credit,
          account: const AccountHint(last4: '9876', isCard: true),
        ),
      );
      expect(cardSide.primary.accountId, 'card');
      expect(cardSide.reason, ReviewReason.transferIncomplete);
    });

    test('ATM without a cash account is one reviewed leg', () {
      final d = _map(
        _p(kind: CaptureKind.atmWithdrawal, account: _hdfc1234),
        c: _ctx(withCash: false),
      );
      expect(d.partner, isNull);
      expect(d.reason, ReviewReason.transferIncomplete);
    });

    test('days from a monthly day wrap across months', () {
      expect(CaptureMapper.daysFromMonthlyDay(CalendarDate(2027, 1, 2), 31), 2);
      expect(
        CaptureMapper.daysFromMonthlyDay(CalendarDate(2027, 2, 28), 31),
        0,
      );
    });
  });

  group('deduplicator', () {
    CaptureFingerprint fp({
      String text = 'a',
      String package = 'p1',
      int seconds = 0,
      int rupees = 100,
      TxnDirection direction = TxnDirection.debit,
      String? ref,
      String? key,
      AccountHint hint = const AccountHint(),
      CaptureKind kind = CaptureKind.spend,
    }) => CaptureFingerprint(
      textHash: text,
      refHash: ref,
      keyHash: key,
      packageName: package,
      postedAt: DateTime(2026, 12, 15, 10).add(Duration(seconds: seconds)),
      amount: Money.rupees(rupees),
      direction: direction,
      kind: kind,
      hint: hint,
    );

    const d = Deduplicator();

    test('rules', () {
      expect(d.find(fp(), [fp(seconds: 60)])!.rule, DuplicateRule.sameText);
      expect(d.find(fp(), [fp(seconds: 600, package: 'p2')]), isNull);
      expect(
        d.find(fp(ref: 'r'), [fp(text: 'b', ref: 'r', seconds: 3600)])!.rule,
        DuplicateRule.sameReference,
      );
      expect(
        d.find(fp(ref: 'r'), [
          fp(text: 'b', ref: 'r', direction: TxnDirection.credit),
        ]),
        isNull,
        reason: 'a reversal shares the ref but not the direction',
      );
      expect(
        d.find(fp(package: 'p2', text: 'b'), [fp()])!.rule,
        DuplicateRule.amountAndTime,
      );
      expect(
        d.find(fp(text: 'b', key: 'k'), [fp(key: 'k')])!.rule,
        DuplicateRule.amountAndTime,
        reason: 'same app, same notification updated in place',
      );
      expect(d.find(fp(text: 'b'), [fp()]), isNull, reason: 'same app');
      expect(
        d.find(fp(package: 'p2', text: 'b', ref: 'x'), [fp(ref: 'y')]),
        isNull,
      );
      expect(
        d.find(fp(package: 'p2', text: 'b', hint: _hdfc1234), [
          fp(hint: const AccountHint(last4: '9999')),
        ]),
        isNull,
      );
      expect(d.find(fp(package: 'p2', text: 'b', rupees: 5), [fp()]), isNull);
      expect(
        d.find(fp(package: 'p2', text: 'b', seconds: 600), [fp()]),
        isNull,
      );
      expect(
        d.find(
          fp(kind: CaptureKind.cardBillPayment, text: 'b', seconds: 7200),
          [
            fp(
              kind: CaptureKind.cardBillPayment,
              direction: TxnDirection.credit,
            ),
          ],
        )!.rule,
        DuplicateRule.cardBillPair,
      );
      expect(d.lookBack, const Duration(days: 3));
    });

    test('nearest match wins', () {
      final near = fp(seconds: 10, package: 'p2', text: 'n');
      final far = fp(seconds: 100, package: 'p3', text: 'f');
      expect(d.find(fp(package: 'p4', text: 'c'), [far, near])!.earlier, near);
    });

    test('fingerprint of a notification hashes, never copies, the text', () {
      final n = _n(text: 'Sent Rs.5 Ref 123456', key: 'k');
      final f = CaptureFingerprint.of(
        n,
        _p(reference: '123456', account: _hdfc1234),
      );
      expect(f.textHash, isNot(contains('Sent')));
      expect(f.refHash, isNot('123456'));
      expect(f.keyHash, isNotNull);
      final linked = f.linkedTo('t', ReviewReason.moneyIn);
      expect(
        (linked.transactionId, linked.reviewReason),
        ('t', ReviewReason.moneyIn),
      );
    });
  });

  group('registry', () {
    test('package labels and allow-list', () {
      for (final p in CapturePackages.all) {
        expect(CapturePackages.label(p), isNot(p));
      }
      expect(CapturePackages.label('x.y'), 'x.y');
      expect(CapturePackages.isAllowed('com.whatsapp'), isFalse);
    });

    test('a registry without a fallback reports unknown text', () {
      const r = ParserRegistry([]);
      expect(r.parse(_n(text: 'Rs.5 debited somewhere')), isA<NotRecognised>());
      expect(
        r.parse(_n(text: 'Rs.5 debited, special offer for you')),
        isA<Ignored>(),
      );
      expect(hasAmount('₹5'), isTrue);
    });

    test('parser ids are stable', () {
      expect(
        ParserRegistry.standard().parsers.map((p) => p.id),
        containsAll(<String>[
          'cred',
          'google-pay',
          'phonepe',
          'paytm',
          'bhim',
          'hdfc-card',
          'hdfc-bank',
          'tmb',
        ]),
      );
      expect(ParserRegistry.standard().fallback!.id, 'fallback');
    });

    test('copyWith keeps every field', () {
      final p = _p(
        payee: 'x',
        reference: 'r',
      ).copyWith(kind: CaptureKind.refund, confidence: Confidence.low);
      expect(
        (p.kind, p.confidence, p.payee, p.reference),
        (CaptureKind.refund, Confidence.low, 'x', 'r'),
      );
    });
  });
}

final _epoch = DateTime(2026);
