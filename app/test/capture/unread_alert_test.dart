import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/capture/capture_packages.dart';
import 'package:kasho/domain/capture/raw_notification.dart';
import 'package:kasho/domain/capture/unread_alert.dart';
import 'package:kasho/domain/ledger/ledger.dart';
import 'package:kasho/features/capture/background_help.dart';

import 'support.dart';

const _gm = CapturePackages.googleMessages;

/// A made-up wording no parser knows: "Amt" and no money verb.
const _odd = 'A/c XX1234 txn Amt 450.00 at TEA STALL Ref 600000000901';

final _at = DateTime(2026, 12, 15, 10);

RawNotification _n(String text, {String title = '', String package = _gm}) =>
    RawNotification(
      id: 'x',
      packageName: package,
      title: title,
      text: text,
      postedAt: _at,
    );

void main() {
  group('what is kept (B-60)', () {
    test('a bank alert: sender, time and hash, never the text', () {
      final a = UnreadAlert.of(_n(_odd, title: 'AX-NEWBNK-S'))!;
      expect(a.sender, 'AX-NEWBNK-S');
      expect(a.postedAt, _at);
      expect(a.sourceLabel, 'AX-NEWBNK-S · Google Messages (bank SMS)');
      final stored = jsonEncode(a.toJson());
      expect(stored, isNot(contains('TEA')));
      expect(stored, isNot(contains('1234 ')));
      expect(stored, isNot(contains('600000000901')));
    });

    test('a person’s name is never stored', () {
      final a = UnreadAlert.of(_n(_odd, title: 'Ravi Kumar'))!;
      expect(a.sender, isNull);
    });

    test('chats, offers and OTPs stay dropped', () {
      for (final (title, text) in [
        ('Ravi', 'did the upi go through? 450.00 for lunch'),
        ('Ravi', 'send it to my a/c please'),
        ('+919000000000', 'paid the rent 12000.00 by neft'),
        ('AX-NEWBNK-S', 'Offer: upi 500.00 voucher, apply now'),
        ('AX-NEWBNK-S', '123456 is your OTP for txn of 500.00 on a/c XX1234'),
        ('AX-NEWBNK-S', 'Your a/c XX1234 KYC is updated'),
      ]) {
        expect(UnreadAlert.of(_n(text, title: title)), isNull, reason: text);
      }
      expect(UnreadAlert.of(_n(_odd, package: 'com.whatsapp')), isNull);
    });

    test('suggests the amount, never the balance, and the direction', () {
      final a = UnreadAlert.of(
        _n('A/c XX1234 Cr txn Rs.450.00 Bal Rs.9000.00', title: 'NEWBNK'),
      )!;
      expect(a.amount, const Money.rupees(450));
      expect(a.moneyIn, isTrue);
      final b = UnreadAlert.of(
        _n('A/c XX1234 txn 450.00, Bal Rs.9000.00', title: 'NEWBNK'),
      )!;
      expect(b.amount, isNull);
    });

    test('round-trips; junk is skipped', () {
      final a = UnreadAlert(
        key: 'k',
        packageName: _gm,
        postedAt: _at,
        sender: 'NEWBNK',
        amount: const Money.paise(45050),
        moneyIn: true,
        handled: true,
      );
      final b = UnreadAlert.fromJson(jsonDecode(jsonEncode(a.toJson())))!;
      expect(
        (b.key, b.packageName, b.postedAt, b.sender, b.amount),
        (a.key, a.packageName, a.postedAt, a.sender, a.amount),
      );
      expect((b.moneyIn, b.handled), (true, true));
      expect(UnreadAlert.fromJson('x'), isNull);
      expect(UnreadAlert.fromJson({'k': 1}), isNull);
    });
  });

  group('service', () {
    late CaptureHarness h;
    setUp(() async => h = await CaptureHarness.create());
    tearDown(() => h.close());

    test('keeps it once, tells home, and a dismissed one stays gone', () async {
      h.post(_gm, _odd, title: 'AX-NEWBNK-S');
      final first = await h.service.run();
      expect((first.unrecognised, first.unread), (1, 1));
      expect(first.changedLedger, isTrue, reason: 'Review must refresh');
      expect(h.bridge.queue, isEmpty);
      final alert = (await h.settings.unreadAlerts()).single;

      await h.settings.setUnreadHandled(alert.key);
      h.post(_gm, _odd, title: 'AX-NEWBNK-S');
      expect((await h.service.run()).unread, 0, reason: 'Refresh re-read it');
      expect((await h.settings.unreadAlerts()).single.handled, isTrue);
    });

    test('remembers the newest alert, and expires old unread ones', () async {
      expect(await h.settings.lastAlert(), isNull);
      h
        ..post(_gm, 'a/c chat', at: _at.add(const Duration(hours: 1)))
        ..post(_gm, _odd, title: 'AX-NEWBNK-S', at: DateTime(2026, 11, 2));
      await h.service.run();
      final last = (await h.settings.lastAlert())!;
      expect(last.at, _at.add(const Duration(hours: 1)));
      expect(last.packageName, _gm);
      expect(await h.settings.unreadAlerts(), isEmpty, reason: '35 days');
    });

    test('erase all data forgets them', () async {
      h.post(_gm, _odd, title: 'AX-NEWBNK-S');
      await h.service.run();
      await h.service.clearAll();
      expect(await h.settings.unreadAlerts(), isEmpty);
      expect(await h.settings.lastAlert(), isNull);
    });

    test('only the newest alerts are kept', () async {
      for (var i = 0; i < 60; i++) {
        h.post(
          _gm,
          _odd.replaceAll('901', '${900 + i}'),
          title: 'AX-NEWBNK-S',
          at: _at.add(Duration(minutes: i)),
        );
      }
      await h.service.run();
      final kept = await h.settings.unreadAlerts();
      expect(kept, hasLength(50));
      expect(kept.last.postedAt, _at.add(const Duration(minutes: 59)));
    });

    test('the phone’s own SMS app works like the known ones', () async {
      const other = '${CapturePackages.smsPrefix}com.truecaller';
      expect(CapturePackages.isAllowed(other), isTrue);
      expect(CapturePackages.isSms(other), isTrue);
      expect(CapturePackages.label(other), 'SMS app (bank SMS)');
      h.post(
        other,
        'Union Bank of India A/c*1234 Dr Rs20.00 on 15-12-26 10:00 by MB '
        '600000000042 Fv.samplep, Bal Rs845.52 Not U?Call 1800',
      );
      expect((await h.service.run()).saved, 1);
      final t = (await h.all()).single;
      expect((t.amount, t.type), (const Money.rupees(20), TxnType.spend));
    });
  });

  test('battery steps name the brand’s own setting', () {
    expect(backgroundHelp('samsung'), contains('Unrestricted'));
    expect(backgroundHelp('OnePlus'), contains('auto launch'));
    expect(backgroundHelp('Xiaomi'), contains('Autostart'));
    expect(backgroundHelp('vivo'), contains('Autostart'));
    expect(backgroundHelp('Google'), contains('Battery'));
  });
}
