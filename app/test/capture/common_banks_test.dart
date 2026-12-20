import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/capture/account_resolver.dart';
import 'package:kasho/domain/capture/capture_packages.dart';
import 'package:kasho/domain/capture/notification_parser.dart';
import 'package:kasho/domain/capture/parsed_transaction.dart';
import 'package:kasho/domain/capture/parsers/common_banks_parser.dart';
import 'package:kasho/domain/capture/raw_notification.dart';
import 'package:kasho/domain/ledger/ledger.dart';

import 'corpus/common_banks.dart';
import 'support.dart';

RawNotification _sms(String text, {String title = ''}) => RawNotification(
  id: 'x',
  packageName: CapturePackages.googleMessages,
  title: title,
  text: text,
  postedAt: DateTime(2026, 12, 17, 14, 10),
);

void main() {
  final registry = ParserRegistry.standard();

  group('never mistaken for a payment (WP 1c-03)', () {
    for (final text in [
      'Appointment confirmed. Consultation fee Rs.500.00 Dr. Mehta from '
          'Apollo Clinic, 10:30 on 12-12-26. Token 14',
      'Luxury 3 BHK homes from Rs 1.2 Cr. Site visit this weekend!',
      'Flats from Rs 1.2 Cr to 2.4 Cr. Book now, limited period offer',
      'Get Cr INR 500.00 cashback on your first UPI payment. Offer valid '
          'till 31/12/26. T&C apply.-Canara Bank',
      'Reminder: scheduled IMPS Cr INR 500.00 to A/c XX123 is due on '
          '30/12/26-Canara Bank',
      'Your card ending 4321: you have done 02 out of 06 free transactions '
          'at Canara ATMs in this month.-Canara Bank',
    ]) {
      test(text.substring(0, 32), () {
        expect(registry.parse(_sms(text)), isNot(isA<Parsed>()));
      });
    }

    test('a balance or card limit is never taken as the amount', () {
      final outcome = registry.parse(
        _sms(
          'Card payment received at SHOP. Avl Limit: INR 3,85,664.53',
          title: 'XYZBNK',
        ),
      );
      expect(outcome, isNot(isA<Parsed>()));
    });
  });

  group('issuerOf', () {
    test('the sender id wins over names in the text', () {
      expect(
        issuerOf(
          _sms('Rs.500 debited from A/c X1 to HDFC ERGO', title: 'VM-SBIINB-S'),
        ),
        Institution.sbi,
      );
      expect(
        issuerOf(_sms('... to ICICI Bank Card XX1', title: 'AD-HDFCBK-S')),
        isNull,
        reason: 'HDFC has its own parser',
      );
      expect(issuerOf(_sms('hi', title: 'VM-CUBANK-S')), Institution.cityUnion);
    });

    test('an SBI alert paying HDFC ERGO stays an SBI alert', () {
      final p = (registry.parse(
        _sms(
          'Dear UPI user A/C X1234 debited by 900.0 on date '
          '05Dec26 trf to HDFC ERGO Refno 600000000301 -SBI',
          title: 'AX-SBIUPI-S',
        ),
      ) as Parsed).transaction;
      expect(p.account.institution, Institution.sbi);
      expect(p.payee, 'HDFC ERGO');
    });
  });

  test('bank names that contain each other pick the right account', () {
    Account bank(String name) => Account(
      id: name,
      name: name,
      kind: AccountKind.bank,
      openingBalance: Money.zero,
      openedOn: CalendarDate(2026, 12, 1),
    );
    final resolver = AccountResolver([
      bank('State Bank of India'),
      bank('Union Bank of India'),
      bank('Bank of India'),
      bank('Indian Bank'),
      bank('Bank of Baroda'),
      bank('City Union Bank'),
    ], const {});
    String? pick(Institution i) =>
        resolver.guess(AccountHint(institution: i))?.account.name;
    expect(pick(Institution.sbi), 'State Bank of India');
    expect(pick(Institution.unionBank), 'Union Bank of India');
    expect(pick(Institution.bankOfIndia), 'Bank of India');
    expect(pick(Institution.indianBank), 'Indian Bank');
    expect(pick(Institution.bankOfBaroda), 'Bank of Baroda');
  });

  test('a long message is read quickly (no runaway pattern)', () {
    final watch = Stopwatch()..start();
    for (final filler in ['a/c x1 card Rs. ', 'to from by ', 'X1234 ; ']) {
      registry.parse(_sms(filler * 400, title: 'VM-SBIINB-S'));
    }
    expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
  });

  test("the tester's Union Bank alerts reach the ledger", () async {
    final h = await CaptureHarness.create(now: DateTime(2026, 12, 17, 15));
    addTearDown(h.close);
    await h.services.accounts.upsert(
      Account(
        id: 'union',
        name: 'Union Bank',
        kind: AccountKind.bank,
        openingBalance: const Money.rupees(100),
        openedOn: CalendarDate(2026, 12, 1),
      ),
    );
    for (final s in unionReal) {
      h.post(
        s.package,
        s.text,
        title: s.title,
        at: DateTime(2026, 12, 17, 14, 9),
      );
    }
    final run = await h.service.run();
    expect(run.saved, 2);
    expect(run.unrecognised, 0);
    final saved = await h.all();
    final spend = saved.singleWhere((t) => t.direction == TxnDirection.debit);
    expect(spend.accountId, 'union');
    expect(spend.amount, const Money.rupees(35));
    expect(spend.type, TxnType.spend);
    expect(spend.date, CalendarDate(2026, 12, 16));
    expect(spend.status, TxnStatus.needsReview, reason: 'new account: ask');
    final credit = saved.singleWhere((t) => t.direction == TxnDirection.credit);
    expect(credit.accountId, 'union');
    expect(credit.type, TxnType.income);
  });

  test('once the account is learned, a Union Bank debit confirms itself '
      'and other banks still ask', () async {
    final h = await CaptureHarness.create(now: DateTime(2026, 12, 17, 15));
    addTearDown(h.close);
    await h.settings.learnAccount('unionBank:acct:1234', 'tmb');
    await h.settings.learnAccount('canara:acct:123', 'tmb');
    final canara = commonBanks.firstWhere((s) => s.id == 'CANARA-upi-out');
    h
      ..post(
        unionReal.last.package,
        unionReal.last.text,
        title: unionReal.last.title,
        at: DateTime(2026, 12, 17, 14, 9),
      )
      ..post(
        canara.package,
        canara.text,
        title: canara.title,
        at: DateTime(2026, 12, 17, 14, 20),
      );
    await h.service.run();
    final byAmount = {for (final t in await h.all()) t.amount.paise: t.status};
    expect(byAmount[3500], TxnStatus.confirmed);
    expect(byAmount[26000], TxnStatus.needsReview);
  });
}
