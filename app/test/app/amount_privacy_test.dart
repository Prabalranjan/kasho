// WP 1b-UI-06 item 4: the hide-amounts choice is never shown unsaved.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/amount_privacy.dart';

void main() {
  test('a choice that cannot be saved is undone, without throwing', () async {
    final privacy = AmountPrivacy(
      save: (_) async => throw StateError('database closed'),
    );
    var notified = 0;
    privacy.addListener(() => notified++);

    await privacy.toggle();

    expect(privacy.hiddenByChoice, isTrue, reason: 'back to the saved one');
    expect(privacy.hidden, isTrue);
    expect(notified, 2, reason: 'shown, then undone');
    privacy.dispose();
  });

  test('a saved choice sticks', () async {
    final saved = <bool>[];
    final privacy = AmountPrivacy(save: (v) async => saved.add(v));
    await privacy.toggle();
    expect(privacy.hiddenByChoice, isFalse);
    expect(saved, [false]);
    privacy.dispose();
  });

  test('a save failing after dispose does not throw', () async {
    final privacy = AmountPrivacy(
      save: (_) => Future<void>.delayed(
        Duration.zero,
        () => throw StateError('database closed'),
      ),
    );
    final pending = privacy.toggle();
    privacy.dispose();
    await pending;
  });
}
