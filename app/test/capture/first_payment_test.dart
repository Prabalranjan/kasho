// CEO 2026-12-21: "their payment is Kasho's first food". After setup the
// guide turns on notification access, asks for one small payment, and that
// first alert always waits in To review. Confirming an alert as Kasho read
// it teaches its kind: later alerts of that kind are added by themselves.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/capture/capture_review_controller.dart';
import 'package:kasho/app/capture/capture_settings.dart';
import 'package:kasho/app/capture/first_payment_guide.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/capture/capture_packages.dart';
import 'package:kasho/domain/capture/capture_shape.dart';
import 'package:kasho/domain/capture/fingerprint.dart';
import 'package:kasho/domain/ledger/ledger.dart';

import 'support.dart';

const _gm = CapturePackages.googleMessages;

/// A verified HDFC bank SMS (high confidence, known account).
String _hdfc(int rupees, String ref) =>
    'Sent Rs.$rupees.00\nFrom HDFC Bank A/C *1234\nTo CHAI POINT\n'
    'On 15/12/26\nRef $ref\nNot You?\n'
    'Call 18002586161/SMS BLOCK UPI to 7308080808';

void main() {
  late CaptureHarness h;
  late CaptureReviewController review;
  late FirstPaymentGuide guide;

  setUp(() async {
    h = await CaptureHarness.create();
    await h.settings.learnAccount('hdfc:acct:1234', 'hdfc');
    review = CaptureReviewController(
      transactions: h.services.transactions,
      capture: DriftCaptureRepository(h.db),
      accounts: h.services.accounts,
      settings: h.settings,
    );
    guide = FirstPaymentGuide(
      settings: h.settings,
      bridge: h.bridge,
      today: () => CalendarDate(2026, 12, 15),
    );
  });

  tearDown(() => h.close());

  Future<List<LedgerTransaction>> counted() async => [
    for (final t in await h.all())
      if (t.status == TxnStatus.confirmed) t,
  ];

  group('the guide', () {
    test(
      'new user: turn on, then the payment, then learned, once each',
      () async {
        await h.settings.setFirstPaymentStep(FirstPaymentStep.turnOn);
        h.bridge.granted = false;
        expect(await guide.next(), GuidePrompt.turnOn);
        expect(await guide.next(), GuidePrompt.turnOn, reason: 'until done');
        h.bridge.granted = true;
        expect(await guide.next(), GuidePrompt.makePayment);
        expect(await guide.waitingForFirstAlert(), isTrue);
        expect(await guide.next(), isNull, reason: 'asked once');

        h.post(_gm, _hdfc(10, '600000000301'));
        await h.service.run();
        final item = (await review.load()).single;
        await review.confirm(item);
        expect(await guide.waitingForFirstAlert(), isFalse);
        expect(await guide.next(), GuidePrompt.learned);
        expect(await guide.next(), isNull);
        expect(await h.settings.firstPaymentStep(), FirstPaymentStep.done);
      },
    );

    test('Later: not asked again on open; turning it on in Settings still '
        'leads to the payment step', () async {
      await h.settings.setFirstPaymentStep(FirstPaymentStep.turnOn);
      h.bridge.granted = false;
      expect(await guide.next(), GuidePrompt.turnOn);
      await guide.later();
      expect(await guide.next(), isNull);
      h.bridge.granted = true;
      expect(await guide.next(), GuidePrompt.makePayment);
    });

    test('a phone set up before the guide: reading alerts already = done; '
        'not reading = shown the steps once', () async {
      h.bridge.granted = true;
      expect(await guide.next(), isNull);
      expect(await h.settings.firstPaymentStep(), FirstPaymentStep.done);
      await h.settings.store.write('capture.first_payment', '');
      h.bridge.granted = false;
      expect(await guide.next(), GuidePrompt.turnOn);
    });

    test('agreeing records consent and opens Android access', () async {
      expect(await guide.consented(), isFalse);
      await guide.agreeAndOpen();
      expect(await guide.consented(), isTrue);
    });
  });

  group('the first alert waits in To review', () {
    test('even a verified bank SMS; ignoring it keeps waiting', () async {
      await h.settings.setFirstPaymentStep(FirstPaymentStep.firstPayment);
      h.post(_gm, _hdfc(10, '600000000302'));
      await h.service.run();
      final item = (await review.load()).single;
      expect(item.reason, ReviewReason.unverifiedFormat);
      expect(await counted(), isEmpty);
      await review.resolve(item, ReviewChoice.ignore);
      expect(await guide.waitingForFirstAlert(), isTrue);
      // Once one is confirmed, verified alerts count by themselves again.
      h.post(_gm, _hdfc(20, '600000000303'));
      await h.service.run();
      await review.confirm((await review.load()).single);
      h.post(_gm, _hdfc(30, '600000000304'));
      await h.service.run();
      expect(await review.load(), isEmpty);
      expect({for (final t in await counted()) t.amount.paise}, {2000, 3000});
    });
  });

  group('each new kind of alert is reviewed once', () {
    test('PhonePe: the first spend is checked, the next is added', () async {
      h.post(CapturePackages.phonePe, 'Paid ₹120 to Chai Point');
      await h.service.run();
      final first = (await review.load()).single;
      expect(first.reason, ReviewReason.unknownAccount);
      await review.resolve(first, ReviewChoice.spend, accountId: 'tmb');
      h.post(
        CapturePackages.phonePe,
        'Paid ₹80 to Juice Shop',
        at: DateTime(2026, 12, 15, 18),
      );
      await h.service.run();
      expect(await review.load(), isEmpty, reason: 'learned');
      expect({for (final t in await counted()) t.amount.paise}, {12000, 8000});
    });

    test('a different kind (money in) is still checked once', () async {
      h.post(CapturePackages.phonePe, 'Paid ₹120 to Chai Point');
      await h.service.run();
      await review.resolve(
        (await review.load()).single,
        ReviewChoice.spend,
        accountId: 'tmb',
      );
      h.post(
        CapturePackages.phonePe,
        'Received ₹500 from KIRAN SAMPLE',
        at: DateTime(2026, 12, 15, 19),
      );
      await h.service.run();
      expect((await review.load()).single.transaction.amount.paise, 50000);
    });

    test('changed or ignored answers teach nothing', () async {
      h.post(CapturePackages.phonePe, 'Paid ₹120 to Chai Point');
      await h.service.run();
      await review.resolve(
        (await review.load()).single,
        ReviewChoice.transfer,
        accountId: 'tmb',
      );
      expect(await h.settings.learnedShapes(), isEmpty);
      h.post(
        CapturePackages.phonePe,
        'Paid ₹80 to Juice Shop',
        at: DateTime(2026, 12, 15, 18),
      );
      await h.service.run();
      final second = (await review.load()).single;
      await review.resolve(second, ReviewChoice.ignore);
      expect(await h.settings.learnedShapes(), isEmpty);
      expect(await h.settings.pendingShapes(second.transaction.id), isEmpty);
    });
  });

  group('captureShape', () {
    test('one SMS sender whatever the prefix; the catch-all never', () {
      expect(smsSender('AX-HDFCBK-S'), 'HDFCBK');
      expect(smsSender('VM-HDFCBK'), 'HDFCBK');
      expect(smsSender('HDFCBK'), 'HDFCBK');
      expect(smsSender('JD-TMB'), 'JDTMB');
    });
  });
}
