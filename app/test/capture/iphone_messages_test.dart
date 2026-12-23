// Bank SMS handed over by an iPhone Shortcuts automation (ADR-0018), read by
// the same pipeline as Android's alerts. All messages are invented.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/capture/capture_packages.dart';
import 'package:kasho/domain/capture/raw_notification.dart';
import 'package:kasho/domain/ledger/ledger.dart';

import 'support.dart';

/// The package `CaptureQueue` in AppDelegate.swift writes.
const _messages = 'sms:com.apple.MobileSMS';

RawNotification _sms(
  String id,
  String text, {
  String sender = 'AD-HDFCBK-S',
  int second = 0,
}) => RawNotification(
  id: id,
  packageName: _messages,
  title: sender,
  text: text,
  postedAt: DateTime(2026, 12, 15, 10, 0, second),
  key: id,
);

const _debit =
    'Sent Rs.150.00 From HDFC Bank A/C *1234 To CORNER STORE '
    'On 15/12/26 Ref 123456789012';

void main() {
  test('Messages counts as an SMS app', () {
    expect(CapturePackages.isAllowed(_messages), isTrue);
    expect(CapturePackages.isSms(_messages), isTrue);
  });

  test('a debit is saved as a spend and leaves the queue', () async {
    final h = await CaptureHarness.create();
    addTearDown(h.db.close);
    h.bridge.queue.add(_sms('a', _debit));
    final result = await h.service.run();
    expect(result.savedTransactions, hasLength(1));
    expect(result.savedTransactions.single.amount, const Money.rupees(150));
    expect(result.savedTransactions.single.type, TxnType.spend);
    expect(h.bridge.queue, isEmpty);
  });

  test('without a sender the debit is still read', () async {
    final h = await CaptureHarness.create();
    addTearDown(h.db.close);
    h.bridge.queue.add(_sms('a', _debit, sender: ''));
    expect((await h.service.run()).saved, 1);
  });

  test('two automations passing the same SMS save it once', () async {
    final h = await CaptureHarness.create();
    addTearDown(h.db.close);
    h.bridge.queue.addAll([_sms('a', _debit), _sms('b', _debit, second: 2)]);
    expect((await h.service.run()).saved, 1);
    expect(h.bridge.queue, isEmpty);
  });
}
