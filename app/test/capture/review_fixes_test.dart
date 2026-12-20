// Regression tests for the WP 1c-01 code review (2026-12-15). Each group
// names the finding it pins down.
import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/capture/capture_review_controller.dart';
import 'package:kasho/app/capture/capture_service.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/capture/account_resolver.dart';
import 'package:kasho/domain/capture/capture_packages.dart';
import 'package:kasho/domain/capture/capture_text.dart';
import 'package:kasho/domain/capture/deduplicator.dart';
import 'package:kasho/domain/capture/fingerprint.dart';
import 'package:kasho/domain/capture/notification_parser.dart';
import 'package:kasho/domain/capture/parsed_transaction.dart';
import 'package:kasho/domain/capture/raw_notification.dart';
import 'package:kasho/domain/ledger/ledger.dart';

import 'support.dart';

const _gm = CapturePackages.googleMessages;
const _sm = CapturePackages.samsungMessages;

final _dec3 = DateTime(2026, 12, 3, 9);

/// Bank debit to an HDFC card ending [card], ref [ref].
String _cardBillDebit({String card = '5678', String ref = '600000000013'}) =>
    'Sent Rs.5000.00 From HDFC Bank A/C *1234 To HDFC BANK CREDIT CARD '
    'XX$card On 03/12/26 Ref $ref Not You? Call 18002586161';

/// The card's "payment received" for a card ending [card].
String _cardBillCredit({String card = '5678'}) =>
    'DEAR CARDMEMBER, PAYMENT OF RS. 5,000.00 RECEIVED TOWARDS YOUR '
    'CREDIT CARD ENDING WITH $card ON 03-DEC-26. THANK YOU. HDFC BANK';

/// Throws on any notification containing "BOOM" (a parser bug).
final class _ThrowingParser implements NotificationParser {
  const _ThrowingParser();

  @override
  String get id => 'boom';

  @override
  bool handles(RawNotification n) => n.text.contains('BOOM');

  @override
  ParsedTransaction? parse(RawNotification n) => throw StateError('parser bug');
}

RawNotification _raw(String text, {String package = _gm}) => RawNotification(
  id: 'n',
  packageName: package,
  title: '',
  text: text,
  postedAt: DateTime(2026, 12, 15, 10),
);

CaptureFingerprint _fp({
  String text = 'a',
  String package = 'p1',
  int seconds = 0,
  TxnDirection direction = TxnDirection.debit,
  CaptureKind kind = CaptureKind.cardBillPayment,
  String? ref,
  String? key,
  AccountHint hint = const AccountHint(),
  AccountHint counter = const AccountHint(),
  String? txn,
}) => CaptureFingerprint(
  textHash: text,
  refHash: ref,
  keyHash: key,
  packageName: package,
  postedAt: DateTime(2026, 12, 3, 9).add(Duration(seconds: seconds)),
  amount: const Money.rupees(5000),
  direction: direction,
  kind: kind,
  hint: hint,
  counterHint: counter,
  transactionId: txn,
);

const _card5678 = AccountHint(
  institution: Institution.hdfc,
  isCard: true,
  last4: '5678',
);
const _card1111 = AccountHint(isCard: true, last4: '1111');

void main() {
  late CaptureHarness h;

  Future<List<ReviewItem>> reviewList() => _review(h).load();

  group('#1 one unreadable item never blocks the queue', () {
    test('zero amounts are rejected by the templates, not thrown', () {
      final registry = ParserRegistry.standard();
      for (final (package, text) in [
        (_gm, 'Sent Rs.0.00 From HDFC Bank A/C *1234 To x@ybl On 05/12/26'),
        (_gm, 'Rs.0 spent on HDFC Bank Card x9876 at Swiggy on 2026-12-12'),
        (CapturePackages.googlePay, 'You paid ₹0 to Chai Point'),
        (CapturePackages.cred, 'Payment of ₹0 to HDFC Credit Card successful'),
      ]) {
        expect(
          () => registry.parse(_raw(text, package: package)),
          returnsNormally,
          reason: text,
        );
        expect(
          registry.parse(_raw(text, package: package)),
          isNot(isA<Parsed>()),
        );
      }
    });

    test('a zero-amount alert between two spends: both spends saved, '
        'all acknowledged', () async {
      h = await CaptureHarness.create();
      await h.settings.learnAccount('hdfc:acct:1234', 'hdfc');
      h
        ..post(
          CapturePackages.googlePay,
          'You paid ₹120 to Chai Point',
          at: DateTime(2026, 12, 15, 9),
        )
        ..post(
          _gm,
          'Sent Rs.0.00 From HDFC Bank A/C *1234 To x@ybl On 15/12/26',
          at: DateTime(2026, 12, 15, 10),
        )
        ..post(
          _sm,
          'Sent Rs.500.00 From HDFC Bank A/C *1234 To shop@ybl On 15/12/26 '
          'Ref 600000000030',
          at: DateTime(2026, 12, 15, 11),
        );
      await h.service.run();
      final amounts = [for (final t in await h.all()) t.amount];
      expect(
        amounts,
        unorderedEquals([const Money.rupees(120), const Money.rupees(500)]),
      );
      expect(h.bridge.queue, isEmpty);
      await h.close();
    });

    test(
      'a parser bug on one item counts it unrecognised and moves on',
      () async {
        h = await CaptureHarness.create();
        await h.settings.learnAccount('hdfc:acct:1234', 'hdfc');
        final service = CaptureService(
          bridge: h.bridge,
          capture: DriftCaptureRepository(h.db),
          transactions: h.services.transactions,
          accounts: h.services.accounts,
          fixedCosts: h.services.fixedCosts,
          closes: h.services.closes,
          profile: h.services.settings,
          settings: h.settings,
          registry: ParserRegistry([
            const _ThrowingParser(),
            ...ParserRegistry.standard().parsers,
          ]),
          now: () => DateTime(2026, 12, 15, 12),
        );
        h
          ..post(
            _gm,
            'BOOM Rs.10 debited from a/c **1234',
            at: DateTime(2026, 12, 15, 9),
          )
          ..post(
            _gm,
            'Sent Rs.500.00 From HDFC Bank A/C *1234 To shop@ybl On 15/12/26 '
            'Ref 600000000031',
            at: DateTime(2026, 12, 15, 10),
          );
        final result = await service.run();
        expect(result.unrecognised, 1);
        expect(result.saved, 1);
        expect(h.bridge.queue, isEmpty, reason: 'the bad item is acknowledged');
        await service.dispose();
        await h.close();
      },
    );
  });

  group('#2 "rs"/"inr" must start a word', () {
    test('words ending in rs are not amounts', () {
      final amount = pattern(amountSource);
      for (final text in [
        'reach in 2 hours 30 min',
        'that was years 2 ago',
        'others 5 are coming',
        'chairs 4 and a table',
      ]) {
        expect(amount.hasMatch(text), isFalse, reason: text);
        expect(CaptureFilter.looksFinancial(text), isFalse, reason: text);
      }
      for (final text in [
        'Rs.30',
        'paid INR 5',
        '₹5',
        'debited:Rs.5',
        'rs 30',
      ]) {
        expect(amount.hasMatch(text), isTrue, reason: text);
        expect(CaptureFilter.looksFinancial(text), isTrue, reason: text);
      }
      expect(
        availableBalanceIn('Avl bal INR 90,000.00'),
        const Money.rupees(90000),
      );
    });

    test("a friend's chat with 'hours 30' is not a spend", () async {
      h = await CaptureHarness.create();
      h.post(_gm, 'I paid the cab, reach in 2 hours 30 min', title: 'Ravi');
      await h.service.run();
      expect(await h.all(), isEmpty);
      await h.close();
    });
  });

  group('#3 two SMS in one conversation are two messages', () {
    test('dedup ignores the shared key of an SMS app', () {
      const d = Deduplicator();
      final a = _fp(kind: CaptureKind.cardSpend, package: _gm, key: 'conv');
      final b = _fp(
        kind: CaptureKind.cardSpend,
        package: _gm,
        key: 'conv',
        text: 'b',
        seconds: 52,
      );
      expect(d.find(b, [a]), isNull);
      // A UPI app updating one notification in place is still one payment.
      final c = _fp(kind: CaptureKind.spend, package: 'app', key: 'k');
      final e = _fp(
        kind: CaptureKind.spend,
        package: 'app',
        key: 'k',
        text: 'e',
      );
      expect(d.find(e, [c])!.rule, DuplicateRule.amountAndTime);
    });

    test('two card SMS of the same amount a minute apart', () async {
      h = await CaptureHarness.create();
      h
        ..post(
          _gm,
          'Rs.275 spent on HDFC Bank Card x9876 at Swiggy on '
          '2026-12-12:13:40:38.Not U? Call 18002586161',
          at: DateTime(2026, 12, 12, 13, 40, 40),
          key: 'conversation',
        )
        ..post(
          _gm,
          'Rs.275 spent on HDFC Bank Card x9876 at Swiggy on '
          '2026-12-12:13:41:30.Not U? Call 18002586161',
          at: DateTime(2026, 12, 12, 13, 41, 32),
          key: 'conversation',
        );
      await h.service.run();
      expect(await h.all(), hasLength(2));
      await h.close();
    });
  });

  group('#4 card-bill pairing', () {
    const d = Deduplicator();

    test('needs opposite directions', () {
      expect(d.find(_fp(text: 'b', ref: 'r2'), [_fp(ref: 'r1')]), isNull);
    });

    test('references must not conflict', () {
      expect(
        d.find(_fp(text: 'b', direction: TxnDirection.credit, ref: 'r2'), [
          _fp(ref: 'r1'),
        ]),
        isNull,
      );
    });

    test('the card the debit names must be the card paid', () {
      final debit = _fp(counter: _card5678);
      expect(
        d.find(
          _fp(text: 'b', direction: TxnDirection.credit, hint: _card1111),
          [debit],
        ),
        isNull,
      );
      expect(
        d.find(
          _fp(text: 'b', direction: TxnDirection.credit, hint: _card5678),
          [debit],
        )!.rule,
        DuplicateRule.cardBillPair,
      );
      // Debit second: same check the other way round.
      expect(
        d.find(_fp(text: 'b', counter: _card1111), [
          _fp(direction: TxnDirection.credit, hint: _card5678),
        ]),
        isNull,
      );
    });

    test('a transaction with both legs takes no third alert', () {
      final debit = _fp(txn: 't1');
      final credit = _fp(text: 'c', direction: TxnDirection.credit, txn: 't1');
      final second = _fp(
        text: 'x',
        direction: TxnDirection.credit,
        seconds: 60,
      );
      expect(d.find(second, [debit, credit]), isNull);
    });

    test('₹5,000 to two cards the same day: both debits saved', () async {
      h = await CaptureHarness.create();
      await h.settings.learnAccount('hdfc:acct:1234', 'hdfc');
      h
        ..post(_gm, _cardBillDebit(card: '9876'), at: _dec3)
        ..post(
          _sm,
          _cardBillDebit(card: '1111', ref: '600000000014'),
          at: _dec3.add(const Duration(hours: 2)),
        );
      await h.service.run();
      final debits = [
        for (final t in await h.all())
          if (t.direction == TxnDirection.debit) t,
      ];
      expect(debits, hasLength(2));
      expect(debits.every((t) => t.accountId == 'hdfc'), isTrue);
      await h.close();
    });
  });

  group('#5 learning uses the item\'s own alert', () {
    test('a merged card alert does not teach the bank account', () async {
      h = await CaptureHarness.create();
      h
        ..post(_gm, _cardBillDebit(), at: _dec3)
        ..post(_sm, _cardBillCredit(), at: _dec3.add(const Duration(hours: 1)));
      await h.service.run();
      final item = (await reviewList()).single;
      expect(item.hint.key, 'hdfc:acct:1234');
      await _review(h).confirm(item);
      final learned = await h.settings.learnedAccounts();
      expect(learned['hdfc:card:5678'], isNull);
      expect(learned['hdfc:acct:1234'], 'hdfc');
      await h.close();
    });

    test('card alert first: the debit leg learns nothing from it', () async {
      h = await CaptureHarness.create();
      h
        ..post(_sm, _cardBillCredit(), at: _dec3)
        ..post(_gm, _cardBillDebit(), at: _dec3.add(const Duration(hours: 1)));
      await h.service.run();
      final item = (await reviewList()).single;
      expect(item.transaction.direction, TxnDirection.debit);
      expect(item.hintIsOwn, isFalse);
      await _review(h).confirm(item);
      final learned = await h.settings.learnedAccounts();
      expect(learned['hdfc:card:5678'], isNull);
      await h.close();
    });
  });

  group('#6 a verified alert sets the account', () {
    test("bank SMS beats a UPI app's learned link", () async {
      h = await CaptureHarness.create();
      await h.settings.learnAccount('hdfc:acct:1234', 'hdfc');
      await h.settings.learnAccount(appKey(CapturePackages.googlePay), 'tmb');
      h
        ..post(
          CapturePackages.googlePay,
          'You paid ₹300 to Swiggy',
          at: DateTime(2026, 12, 15, 10),
        )
        ..post(
          _gm,
          'Sent Rs.300.00 From HDFC Bank A/C *1234 To swiggy@ybl On 15/12/26 '
          'Ref 600000000020',
          at: DateTime(2026, 12, 15, 10, 0, 30),
        );
      await h.service.run();
      final t = (await h.all()).single;
      expect(t.accountId, 'hdfc');
      expect(t.status, TxnStatus.confirmed);
      await h.close();
    });

    test('an unverified second alert leaves the item in review', () async {
      h = await CaptureHarness.create();
      await h.settings.learnAccount(appKey(CapturePackages.googlePay), 'tmb');
      await h.settings.learnAccount(appKey(CapturePackages.phonePe), 'hdfc');
      h
        ..post(
          CapturePackages.googlePay,
          'You paid ₹300 to Swiggy',
          at: DateTime(2026, 12, 15, 10),
        )
        ..post(
          CapturePackages.phonePe,
          'Paid ₹300 to Swiggy',
          at: DateTime(2026, 12, 15, 10, 0, 30),
        );
      await h.service.run();
      for (final t in await h.all()) {
        expect(t.status, TxnStatus.needsReview);
      }
      await h.close();
    });
  });

  group('#7 card-bill legs joined in a merge', () {
    test(
      'bank first, card unresolved: the pair keeps only real questions',
      () async {
        h = await CaptureHarness.create();
        // Two HDFC cards: a debit naming no card can't be resolved.
        await h.services.accounts.upsert(
          Account(
            id: 'regalia',
            name: 'HDFC Regalia',
            kind: AccountKind.creditCard,
            openingBalance: Money.zero,
            openedOn: CalendarDate(2026, 12, 1),
          ),
        );
        await h.settings.learnAccount('hdfc:acct:1234', 'hdfc');
        await h.settings.learnAccount('hdfc:card:5678', 'regalia');
        h
          ..post(
            _gm,
            'Sent Rs.5000.00 From HDFC Bank A/C *1234 To HDFC BANK CREDIT CARD '
            'On 03/12/26 Ref 600000000013 Not You? Call 18002586161',
            at: _dec3,
          )
          ..post(
            _sm,
            _cardBillCredit(),
            at: _dec3.add(const Duration(hours: 1)),
          );
        await h.service.run();
        final txns = await h.all();
        expect(txns, hasLength(2));
        final credit = txns.firstWhere(
          (t) => t.direction == TxnDirection.credit,
        );
        expect(credit.accountId, 'regalia');
        final item = (await reviewList()).single;
        expect(item.partner, isNotNull);
        // The card's "payment received" wording is still synthetic, so that
        // question stays; "check the accounts" does not.
        expect(item.reason, ReviewReason.unverifiedFormat);
        await h.close();
      },
    );

    test('bank first, both legs verified and known: confirmed', () async {
      h = await CaptureHarness.create();
      await h.services.accounts.upsert(
        Account(
          id: 'regalia',
          name: 'HDFC Regalia',
          kind: AccountKind.creditCard,
          openingBalance: Money.zero,
          openedOn: CalendarDate(2026, 12, 1),
        ),
      );
      await h.settings.learnAccount('hdfc:acct:1234', 'hdfc');
      await h.settings.learnAccount('hdfc:card:5678', 'regalia');
      final service = CaptureService(
        bridge: h.bridge,
        capture: DriftCaptureRepository(h.db),
        transactions: h.services.transactions,
        accounts: h.services.accounts,
        fixedCosts: h.services.fixedCosts,
        closes: h.services.closes,
        profile: h.services.settings,
        settings: h.settings,
        registry: ParserRegistry([
          const _VerifiedCardCredit(),
          ...ParserRegistry.standard().parsers,
        ]),
        now: () => DateTime(2026, 12, 15, 12),
      );
      h
        ..post(
          _gm,
          'Sent Rs.5000.00 From HDFC Bank A/C *1234 To HDFC BANK CREDIT CARD '
          'On 03/12/26 Ref 600000000013 Not You? Call 18002586161',
          at: _dec3,
        )
        ..post(_sm, _cardBillCredit(), at: _dec3.add(const Duration(hours: 1)));
      await service.run();
      final txns = await h.all();
      expect(txns, hasLength(2));
      expect(txns.every((t) => t.status == TxnStatus.confirmed), isTrue);
      expect(await reviewList(), isEmpty);
      await service.dispose();
      await h.close();
    });
  });

  group('#9 OTPs are never queued', () {
    test('an OTP is dropped; an alert that mentions OTPs is not', () {
      expect(
        CaptureFilter.isOtpOnly(
          'Your OTP for transaction of Rs 2,000 at AMAZON is 482913',
        ),
        isTrue,
      );
      expect(
        CaptureFilter.isOtpOnly(
          'Rs.500 debited from a/c **1234. Never share your OTP with anyone.',
        ),
        isFalse,
      );
      expect(CaptureFilter.isOtpOnly('Sent Rs.50 From HDFC Bank'), isFalse);
    });
  });
}

/// The HDFC card "payment received" alert read as a verified (high
/// confidence) template, as it will be once a real sample confirms it.
final class _VerifiedCardCredit implements NotificationParser {
  const _VerifiedCardCredit();

  @override
  String get id => 'verified-card-credit';

  @override
  bool handles(RawNotification n) => n.text.startsWith('DEAR CARDMEMBER');

  @override
  ParsedTransaction? parse(RawNotification n) => const ParsedTransaction(
    kind: CaptureKind.cardBillPayment,
    amount: Money.rupees(5000),
    direction: TxnDirection.credit,
    confidence: Confidence.high,
    parserId: 'verified-card-credit',
    account: _card5678,
    date: null,
  );
}

CaptureReviewController _review(CaptureHarness h) => CaptureReviewController(
  transactions: h.services.transactions,
  capture: DriftCaptureRepository(h.db),
  accounts: h.services.accounts,
  settings: h.settings,
);
