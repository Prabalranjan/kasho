// B-26: a spend typed by hand and its bank alert are counted once; a
// captured spend is never dropped silently (Architect ruling 2026-12-18:
// ±3 h, same amount, same day; held in To review with "Same payment" /
// "Different payment"). Plus the setup lump: alerts timed before setup
// finished wait in To review.
//
// Every amount is exact. "Spent today" is the sum of today's counted
// spends, worked out by hand next to each check.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/capture/capture_review_controller.dart';
import 'package:kasho/app/home_controller.dart';
import 'package:kasho/app/kasho_settings.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/capture/capture_packages.dart';
import 'package:kasho/domain/capture/fingerprint.dart';
import 'package:kasho/domain/ledger/ledger.dart';

import '../fixtures/persona_a.dart' show rs;
import 'support.dart';

const _gm = CapturePackages.googleMessages;

/// A verified HDFC bank SMS for ₹[rupees] on Dec 15 (no time in the text:
/// the alert's own time is the payment's time).
String _sent(int rupees, {String ref = '600000000101'}) =>
    'Sent Rs.$rupees.00\nFrom HDFC Bank A/C *1234\nTo CHAI POINT\n'
    'On 15/12/26\nRef $ref\nNot You?\n'
    'Call 18002586161/SMS BLOCK UPI to 7308080808';

void main() {
  late CaptureHarness h;
  late HomeController home;
  final day = CalendarDate(2026, 12, 15);
  var clock = DateTime(2026, 12, 15, 13);

  DateTime at(int hour, [int minute = 0]) =>
      DateTime(2026, 12, 15, hour, minute);

  HomeSnapshot ready() => switch (home.state) {
    HomeReady(:final snapshot) => snapshot,
    final other => fail('expected ready, got $other'),
  };

  Future<Money> spentToday() async {
    await home.refresh();
    return ready().day.spentToday;
  }

  Future<LedgerTransaction> captured() async =>
      (await h.all()).singleWhere((t) => t.source == TxnSource.notification);

  List<ReviewItem> held() => [
    for (final i in ready().review)
      if (i.reason == ReviewReason.looksLikeTyped ||
          i.reason == ReviewReason.beforeSetup)
        i,
  ];

  setUp(() async {
    clock = at(13);
    h = await CaptureHarness.create(now: DateTime(2026, 12, 15, 17));
    await h.settings.learnAccount('hdfc:acct:1234', 'hdfc');
    home = h.services.home(
      captureProfile(),
      today: () => day,
      now: () => clock,
    );
  });
  tearDown(() => h.close());

  group('captured after typed', () {
    setUp(() async {
      // Typed at 13:00: ₹250, no payee.
      await home.addSpend(amount: rs(250), accountId: 'hdfc');
    });

    test('alert at 15:30 (2 h 30 min later): held, not counted', () async {
      h.post(_gm, _sent(250), at: at(15, 30));
      await h.service.run();
      final c = await captured();
      expect(c.status, TxnStatus.ignored, reason: 'held: never counted yet');
      // Only the typed ₹250.
      expect(await spentToday(), rs(250));
      final item = held().single;
      expect(item.reason, ReviewReason.looksLikeTyped);
      expect(item.question, 'Looks like one you added by hand');
      expect(item.choices, [
        ReviewChoice.samePayment,
        ReviewChoice.differentPayment,
      ]);
      expect(item.suggested, ReviewChoice.samePayment);
      // Not in the "ignored" list: it waits in To review.
      expect(await home.ignoredEntries(), isEmpty);
    });

    test('"Same payment": still ₹250, the typed one takes the payee, and '
        'the same alert again never asks', () async {
      h.post(_gm, _sent(250), at: at(15, 30));
      await h.service.run();
      await home.refresh();
      expect(
        await home.resolve(held().single, ReviewChoice.samePayment),
        isTrue,
      );
      // ₹250 typed; the alert stays out.
      expect(await spentToday(), rs(250));
      expect(held(), isEmpty);
      final typed = (await h.all()).singleWhere(
        (t) => t.source == TxnSource.manual,
      );
      expect(typed.merchant, (await captured()).merchant);
      expect(typed.merchant, isNotNull);
      expect(
        (await h.services.settings.captureHold((await captured()).id))?.answer,
        HoldAnswer.same,
      );

      // The same alert again (another SMS app): merged, nothing asked.
      h.post(CapturePackages.samsungMessages, _sent(250), at: at(15, 31));
      await h.service.run();
      expect(await spentToday(), rs(250));
      expect(ready().review, isEmpty);
    });

    test('"Different payment": ₹250 + ₹250 = ₹500, asked once', () async {
      h.post(_gm, _sent(250), at: at(15, 30));
      await h.service.run();
      await home.refresh();
      await home.resolve(held().single, ReviewChoice.differentPayment);
      expect((await captured()).status, TxnStatus.confirmed);
      expect((await captured()).type, TxnType.spend);
      expect(await spentToday(), rs(500));
      h.post(CapturePackages.samsungMessages, _sent(250), at: at(15, 31));
      await h.service.run();
      expect(await spentToday(), rs(500));
      expect(ready().review, isEmpty);
    });

    test('alert at 16:30 (3 h 30 min later): counts at once, ₹500', () async {
      h.post(_gm, _sent(250), at: at(16, 30));
      await h.service.run();
      expect((await captured()).status, TxnStatus.confirmed);
      expect(await spentToday(), rs(500));
      expect(held(), isEmpty);
    });

    test('exactly 3 h later is still one payment', () async {
      h.post(_gm, _sent(250), at: at(16));
      await h.service.run();
      expect(await spentToday(), rs(250));
      expect(held(), hasLength(1));
    });

    test('₹251: no match, ₹250 + ₹251 = ₹501', () async {
      h.post(_gm, _sent(251), at: at(14));
      await h.service.run();
      expect(await spentToday(), rs(501));
      expect(held(), isEmpty);
    });

    test('a typed spend already matched is not matched again', () async {
      h.post(_gm, _sent(250), at: at(14));
      await h.service.run();
      await home.refresh();
      await home.resolve(held().single, ReviewChoice.samePayment);
      // A second, different ₹250 alert (its own reference) the same hour.
      h.post(_gm, _sent(250, ref: '600000000102'), at: at(14, 30));
      await h.service.run();
      // 250 typed (= first alert) + 250 second alert.
      expect(await spentToday(), rs(500));
      expect(held(), isEmpty);
    });
  });

  test('another day: no match', () async {
    await home.addSpend(
      amount: rs(250),
      accountId: 'hdfc',
      paidAt: DateTime(2026, 12, 14, 23),
    );
    h.post(_gm, _sent(250), at: at(0, 30));
    await h.service.run();
    expect((await captured()).status, TxnStatus.confirmed);
    // Only the Dec 15 alert is today's.
    expect(await spentToday(), rs(250));
    expect(held(), isEmpty);
  });

  group('typed after captured', () {
    setUp(() async {
      h.post(_gm, _sent(250), at: at(13));
      await h.service.run();
      expect((await captured()).status, TxnStatus.confirmed);
    });

    test('a counted alert within 3 h is found before saving', () async {
      clock = at(15);
      final match = await home.capturedLike(amount: rs(250));
      expect(match?.id, (await captured()).id);
      expect(await home.capturedLike(amount: rs(251)), isNull);
      clock = at(16, 1);
      expect(
        await home.capturedLike(amount: rs(250)),
        isNull,
        reason: '3 h 1 min later',
      );
    });

    test('"Don\'t add" leaves ₹250; "Add anyway" makes ₹500', () async {
      clock = at(15);
      expect(await home.capturedLike(amount: rs(250)), isNotNull);
      // Don't add: nothing is saved.
      expect(await spentToday(), rs(250));
      // Add anyway.
      await home.addSpend(amount: rs(250), accountId: 'hdfc');
      expect(await spentToday(), rs(500));
    });
  });

  group('setup lump (spent before setup finished)', () {
    // Setup on Dec 12 finished at 14:00; the card alert carries its own
    // time.
    String card(String time, int rupees) =>
        'Rs.$rupees spent on HDFC Bank Card x9876 at Swiggy on '
        '2026-12-12:$time.Not U? To Block & Reissue Call 18002586161';

    setUp(() async {
      await h.close();
      final profile = KashoProfile(
        salaryDay: 5,
        expectedSalary: rs(78000),
        trackingStart: CalendarDate(2026, 12, 12),
        firstCycleAlreadyPaid: true,
      );
      h = await CaptureHarness.create(
        profile: profile,
        now: DateTime(2026, 12, 12, 15),
      );
      await h.services.settings.setSetupFinishedAt(DateTime(2026, 12, 12, 14));
      home = h.services.home(
        profile,
        today: () => CalendarDate(2026, 12, 12),
        now: () => clock,
      );
    });

    test('paid 13:40, alert after setup: held "Before you set up Kasho"; '
        'paid 14:30: counts', () async {
      h
        ..post(_gm, card('13:40:38', 300), at: DateTime(2026, 12, 12, 14, 5))
        ..post(_gm, card('14:30:00', 120), at: DateTime(2026, 12, 12, 14, 31));
      await h.service.run();
      // Only the ₹120 paid after setup.
      expect(await spentToday(), rs(120));
      final item = held().single;
      expect(item.reason, ReviewReason.beforeSetup);
      expect(item.transaction.amount, rs(300));
      expect(item.question, startsWith('Before you set up Kasho'));
      expect(item.suggested, ReviewChoice.ignore);
      // Ignoring it keeps ₹120; nothing is asked again.
      await home.resolve(item, ReviewChoice.ignore);
      expect(await spentToday(), rs(120));
      expect(held(), isEmpty);
    });

    test('counting it anyway is the user\'s choice: ₹300', () async {
      h.post(_gm, card('13:40:38', 300), at: DateTime(2026, 12, 12, 14, 5));
      await h.service.run();
      await home.refresh();
      await home.resolve(held().single, ReviewChoice.spend);
      expect(await spentToday(), rs(300));
    });
    test(
      'money in before setup waits too (B-67); after setup it counts',
      () async {
        h
          ..post(
            _gm,
            'Money Received! Rs.2000.00 in your a/c XX1234 from VPA '
            'kiran@okaxis on 12-12-26 (UPI Ref 600000000201)',
            title: 'HDFCBK',
            at: DateTime(2026, 12, 12, 13, 50),
          )
          ..post(
            _gm,
            'Money Received! Rs.500.00 in your a/c XX1234 from VPA '
            'kiran@okaxis on 12-12-26 (UPI Ref 600000000202)',
            title: 'HDFCBK',
            at: DateTime(2026, 12, 12, 14, 20),
          );
        await h.service.run();
        final counted = [
          for (final t in await h.all())
            if (t.status != TxnStatus.ignored) t.amount,
        ];
        // Only the ₹500 after setup; the ₹2,000 is in the balance entered.
        expect(counted, [rs(500)]);
        await home.refresh();
        final item = held().single;
        expect(item.reason, ReviewReason.beforeSetup);
        expect(item.transaction.amount, rs(2000));
        expect(item.suggested, ReviewChoice.ignore);
      },
    );
  });

  group('review of WP 1e-01', () {
    String phonePe(int rupees) => 'Paid ₹$rupees to Chai Point';

    test('1: deleting the typed spend puts its held alert back: ₹450 '
        '(second review)', () async {
      await home.addSpend(amount: rs(450), accountId: 'hdfc');
      final typedId = (await h.all()).single.id;
      h.post(_gm, _sent(450), at: at(14));
      await h.service.run();
      expect(await spentToday(), rs(450), reason: 'typed only');
      await home.deleteEntry(typedId);
      // The alert is the real payment now and had no question of its own.
      expect(await spentToday(), rs(450));
      expect((await captured()).status, TxnStatus.confirmed);
      expect(held(), isEmpty);
    });

    test('5: one ₹20 typed, two ₹20 alerts: one held, one counted', () async {
      await home.addSpend(amount: rs(20), accountId: 'hdfc');
      h
        ..post(_gm, _sent(20), at: at(13, 30))
        ..post(_gm, _sent(20, ref: '600000000102'), at: at(13, 40));
      await h.service.run();
      // ₹20 typed (= first alert, held) + ₹20 second alert = ₹40.
      expect(await spentToday(), rs(40));
      expect(held(), hasLength(1));
    });

    test('7: a ₹600 alert waiting in To review and a ₹600 typed spend count '
        'once', () async {
      h.post(CapturePackages.phonePe, phonePe(600), at: at(12, 30));
      await h.service.run();
      final alert = await captured();
      expect(alert.status, TxnStatus.needsReview, reason: 'no account yet');
      // Counted provisionally (BLUEPRINT D3): ₹600.
      expect(await spentToday(), rs(600));
      expect((await home.capturedLike(amount: rs(600)))?.id, alert.id);
      // Typed anyway (no question answered): the waiting alert is held.
      await home.addSpend(amount: rs(600), accountId: 'hdfc');
      expect(await spentToday(), rs(600));
      final item = held().single;
      expect(item.reason, ReviewReason.looksLikeTyped);
      // "Different payment": back to its own question (which account?),
      // counted provisionally again: 600 + 600 = ₹1,200.
      await home.resolve(item, ReviewChoice.differentPayment);
      expect(await spentToday(), rs(1200));
      expect(ready().review.single.reason, ReviewReason.unknownAccount);
    });

    test('7: "Add anyway" keeps the waiting alert apart: ₹1,200', () async {
      h.post(CapturePackages.phonePe, phonePe(600), at: at(12, 30));
      await h.service.run();
      final alert = await captured();
      await home.addSpend(
        amount: rs(600),
        accountId: 'hdfc',
        separateFrom: alert.id,
      );
      // 600 alert (in review) + 600 typed.
      expect(await spentToday(), rs(1200));
      expect(held(), isEmpty);
    });

    test('8: a held alert keeps its own question; "Different payment" asks '
        'it instead of counting on a guessed account', () async {
      await home.addSpend(amount: rs(250), accountId: 'hdfc');
      h.post(CapturePackages.phonePe, phonePe(250), at: at(13, 5));
      await h.service.run();
      await home.refresh();
      expect(await spentToday(), rs(250), reason: 'typed only');
      await home.resolve(held().single, ReviewChoice.differentPayment);
      final back = ready().review.single;
      expect(back.reason, ReviewReason.unknownAccount);
      expect(back.transaction.status, TxnStatus.needsReview);
      // 250 typed + 250 alert in review (counted provisionally).
      expect(await spentToday(), rs(500));
    });

    test("8: the bank's follow-up SMS completes a held alert", () async {
      await home.addSpend(amount: rs(250), accountId: 'hdfc');
      h.post(CapturePackages.phonePe, phonePe(250), at: at(13, 5));
      await h.service.run();
      // The bank SMS for the same payment a minute later names the account.
      h.post(_gm, _sent(250), at: at(13, 6));
      await h.service.run();
      final alert = await captured();
      expect(alert.status, TxnStatus.ignored, reason: 'still held');
      expect(alert.accountId, 'hdfc');
      expect(
        (await h.services.settings.captureHold(alert.id))?.origin,
        isNull,
        reason: 'its account question is answered',
      );
      expect(await spentToday(), rs(250));
      await home.refresh();
      await home.resolve(held().single, ReviewChoice.differentPayment);
      // Different payment, nothing left to ask: 250 + 250 = ₹500.
      expect((await captured()).status, TxnStatus.confirmed);
      expect(await spentToday(), rs(500));
    });
  });

  group('second review of WP 1e-01', () {
    String phonePe(int rupees) => 'Paid ₹$rupees to Chai Point';

    Future<String> typed500() async {
      await home.addSpend(amount: rs(500), accountId: 'hdfc');
      return (await h.all()).single.id;
    }

    test('2: typed ₹500 deleted while its alert waits: still ₹500', () async {
      final typedId = await typed500();
      h.post(_gm, _sent(500), at: at(13, 30));
      await h.service.run();
      expect(await spentToday(), rs(500), reason: 'typed; alert held');
      expect(await home.deleteEntry(typedId), isTrue);
      // The ₹500 alert counts in its place.
      expect(await spentToday(), rs(500));
      final alert = await captured();
      expect(alert.status, TxnStatus.confirmed);
      expect(
        (await h.services.settings.captureHold(alert.id))?.answer,
        HoldAnswer.other,
      );
      expect(held(), isEmpty);
    });

    test('2: typed ₹500 deleted after "Same payment": still ₹500', () async {
      final typedId = await typed500();
      h.post(_gm, _sent(500), at: at(13, 30));
      await h.service.run();
      await home.refresh();
      await home.resolve(held().single, ReviewChoice.samePayment);
      expect(await spentToday(), rs(500));
      await home.removeEntry(
        (await home.entriesOn(day)).singleWhere((e) => e.id == typedId),
      );
      expect(await spentToday(), rs(500));
      final alert = await captured();
      expect(alert.status, TxnStatus.confirmed);
      expect(
        (await h.services.settings.captureHold(alert.id))?.answer,
        HoldAnswer.other,
      );
    });

    test('2: a put-back alert asks its own question again (which account?), '
        'counted provisionally: ₹500', () async {
      final typedId = await typed500();
      h.post(CapturePackages.phonePe, phonePe(500), at: at(13, 5));
      await h.service.run();
      expect(await spentToday(), rs(500), reason: 'typed; alert held');
      await home.deleteEntry(typedId);
      expect(await spentToday(), rs(500));
      final back = ready().review.single;
      expect(back.reason, ReviewReason.unknownAccount);
      expect(back.transaction.status, TxnStatus.needsReview);
    });

    test('3: a later alert naming no account keeps "new wording" as the '
        "held alert's question", () async {
      await home.addSpend(amount: rs(250), accountId: 'hdfc');
      h.post(_gm, _sent(250), at: at(13, 5));
      await h.service.run();
      final alert = await captured();
      final hold = (await h.services.settings.captureHold(alert.id))!;
      await h.services.settings.setCaptureHold(
        alert.id,
        hold.withOrigin(ReviewReason.unverifiedFormat),
      );
      // PhonePe for the same payment a minute later: no account named.
      h.post(CapturePackages.phonePe, phonePe(250), at: at(13, 6));
      await h.service.run();
      expect(
        (await h.services.settings.captureHold(alert.id))?.origin,
        ReviewReason.unverifiedFormat,
      );
      expect((await captured()).status, TxnStatus.ignored, reason: 'held');
      expect(await spentToday(), rs(250));
    });
  });
}
