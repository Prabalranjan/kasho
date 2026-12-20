// ADR-0013 §3: alerts by threshold and big payment, never per payment.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/alerts/alert_policy.dart';
import 'package:kasho/domain/persona/persona.dart';

const _on = AlertSettings(enabled: true);
const _limit = Money.rupees(800);

AlertDecision _pay(int before, int payment, {Set<int> fired = const {}}) =>
    decideAlert(
      settings: _on,
      limit: _limit,
      spentBefore: Money.rupees(before),
      payment: Money.rupees(payment),
      fired: fired,
    );

void main() {
  test('off until turned on', () {
    final d = decideAlert(
      settings: const AlertSettings(),
      limit: _limit,
      spentBefore: Money.zero,
      payment: const Money.rupees(700),
      fired: const {},
    );
    expect(d.alert, isNull);
  });

  test('small payments that cross nothing stay quiet', () {
    expect(_pay(0, 40).alert, isNull);
    expect(_pay(100, 60).alert, isNull);
  });

  test('crossing 50% alerts once a day', () {
    final first = _pay(350, 80);
    expect(first.alert!.kind, AlertKind.threshold);
    expect(first.alert!.percentUsed, 53);
    expect(first.fired, {50});
    expect(_pay(430, 20, fired: first.fired).alert, isNull, reason: 'once');
  });

  test('the highest newly crossed threshold, one alert', () {
    final d = _pay(450, 120);
    expect(d.alert!.kind, AlertKind.threshold);
    expect(d.fired, {50, 70});
  });

  test('a big payment wins and marks what it crossed', () {
    final d = _pay(300, 260);
    expect(d.alert!.kind, AlertKind.bigPayment);
    expect(d.fired, {50, 70});
    expect(_pay(560, 10, fired: d.fired).alert, isNull);
  });

  test('an absolute amount can make a payment big', () {
    final d = decideAlert(
      settings: const AlertSettings(
        enabled: true,
        bigShare: 0,
        bigAmount: Money.rupees(100),
      ),
      limit: _limit,
      spentBefore: Money.zero,
      payment: const Money.rupees(120),
      fired: const {},
    );
    expect(d.alert!.kind, AlertKind.bigPayment);
  });

  test('messages: amounts in the text, none on the lock screen', () {
    final d = _pay(700, 150, fired: {50, 70, 90});
    final m = alertMessage(d.alert!, PurseLanguage.english);
    expect(m.title, 'Over today’s limit');
    expect(m.text, '₹150 spent. ₹50 over today’s ₹800. Tomorrow starts fresh.');
    expect(m.publicText, isNot(contains('₹')));
    final hi = alertMessage(_pay(350, 80).alert!, PurseLanguage.hinglish);
    expect(hi.title, 'Aaj ki limit ka 53% use hua');
    expect(
      alertMessage(_pay(0, 300).alert!, PurseLanguage.tamlish).title,
      'Big payment',
    );
  });

  test('settings survive storage and junk', () {
    const s = AlertSettings(
      enabled: true,
      thresholds: [70, 100],
      bigShare: 30,
      bigAmount: Money.rupees(500),
    );
    final back = AlertSettings.fromJson(s.toJson());
    expect(back.enabled, isTrue);
    expect(back.thresholds, [70, 100]);
    expect(back.bigShare, 30);
    expect(back.bigAmount, const Money.rupees(500));
    final junk = AlertSettings.fromJson({
      't': ['x', 400, 50],
      'b': -3,
    });
    expect(junk.enabled, isFalse);
    expect(junk.thresholds, [50]);
    expect(junk.bigShare, 20);
    expect(AlertSettings.fromJson('nope').thresholds, [50, 70, 90, 100]);
  });
}
