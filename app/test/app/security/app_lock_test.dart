// WP 1e-02: "Lock Kasho" state.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/security/app_lock.dart';
import 'package:kasho/platform/device_auth.dart';

/// A stopwatch the test moves by hand; the phone's clock is not involved.
final class FakeStopwatch implements Stopwatch {
  Duration spent = Duration.zero;
  bool _running = false;

  @override
  Duration get elapsed => spent;
  @override
  int get elapsedTicks => spent.inMicroseconds;
  @override
  int get elapsedMicroseconds => spent.inMicroseconds;
  @override
  int get elapsedMilliseconds => spent.inMilliseconds;
  @override
  int get frequency => 1000000;
  @override
  bool get isRunning => _running;
  @override
  void start() => _running = true;
  @override
  void stop() => _running = false;
  @override
  void reset() => spent = Duration.zero;
}

final class FakeAuth implements DeviceAuth {
  bool answer = true;
  bool available = true;
  int asked = 0;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<bool> authenticate(String reason) async {
    asked++;
    return answer;
  }
}

void main() {
  late FakeAuth auth;
  late FakeStopwatch watch;
  late List<bool> secure;
  late List<bool> saved;
  late AppLock lock;

  setUp(() {
    auth = FakeAuth();
    watch = FakeStopwatch();
    secure = [];
    saved = [];
    lock = AppLock(
      auth: auth,
      setSecure: (on) async => secure.add(on),
      newStopwatch: () => watch,
      timeout: const Duration(seconds: 60),
    );
  });
  tearDown(() => lock.dispose());

  Future<void> start({required bool enabled}) =>
      lock.start(enabled: enabled, save: (on) async => saved.add(on));

  void away(Duration d) {
    lock.paused();
    watch.spent = d;
    lock.resumed();
  }

  test('off by default: never locks, the screen is not hidden', () async {
    expect(lock.enabled, isFalse);
    await start(enabled: false);
    expect(lock.locked, isFalse);
    expect(secure, [false]);
    away(const Duration(hours: 3));
    expect(lock.locked, isFalse);
    expect(auth.asked, 0);
  });

  test('start always tells the window, even when off (stale flag)', () async {
    await start(enabled: false);
    expect(secure, [false]);
  });

  test('on: locked at cold start and hidden from recents', () async {
    await start(enabled: true);
    expect(lock.locked, isTrue);
    expect(secure, [true]);
  });

  test(
    'default: every return from the background locks (CEO 2026-12-20)',
    () async {
      final quick = AppLock(
        auth: auth,
        setSecure: (on) async {},
        newStopwatch: () => watch,
      );
      addTearDown(quick.dispose);
      await quick.start(enabled: true, save: (on) async {});
      expect(await quick.unlock(), isTrue);
      quick.paused();
      watch.spent = const Duration(seconds: 1);
      expect(quick.resumed(), isTrue);
      expect(quick.locked, isTrue);
    },
  );

  test('with a 60 s grace: 59 s away no lock; 61 s locked', () async {
    await start(enabled: true);
    expect(await lock.unlock(), isTrue);
    away(const Duration(seconds: 59));
    expect(lock.locked, isFalse);
    away(const Duration(seconds: 61));
    expect(lock.locked, isTrue);
  });

  test('exactly 60 s away locks', () async {
    await start(enabled: true);
    await lock.unlock();
    lock.paused();
    watch.spent = const Duration(seconds: 60);
    expect(lock.resumed(), isTrue);
  });

  test('the time away counts from the first pause', () async {
    await start(enabled: true);
    await lock.unlock();
    lock.paused();
    watch.spent = const Duration(seconds: 40);
    lock.paused();
    watch.spent = const Duration(seconds: 70);
    expect(lock.resumed(), isTrue);
  });

  test('a failed or cancelled unlock stays locked', () async {
    await start(enabled: true);
    auth.answer = false;
    expect(await lock.unlock(), isFalse);
    expect(lock.locked, isTrue);
    auth.answer = true;
    expect(await lock.unlock(), isTrue);
    expect(lock.locked, isFalse);
  });

  test('turning on asks the phone first; a refusal keeps it off', () async {
    await start(enabled: false);
    auth.answer = false;
    expect(await lock.turnOn(), isFalse);
    expect(lock.enabled, isFalse);
    expect(saved, isEmpty);
    auth.answer = true;
    expect(await lock.turnOn(), isTrue);
    expect(lock.enabled, isTrue);
    expect(lock.locked, isFalse, reason: 'just proved it is the owner');
    expect(saved, [true]);
    expect(secure, [false, true]);
  });

  test('turning off saves, unhides and never locks again', () async {
    await start(enabled: true);
    await lock.unlock();
    await lock.turnOff();
    expect(saved, [false]);
    expect(secure, [true, false]);
    away(const Duration(minutes: 5));
    expect(lock.locked, isFalse);
  });

  test('reset (erase) turns everything off', () async {
    await start(enabled: true);
    await lock.reset();
    expect(lock.enabled, isFalse);
    expect(lock.locked, isFalse);
    expect(secure.last, isFalse);
  });

  test('a picker Kasho opened is not time away', () async {
    await start(enabled: true);
    await lock.unlock();
    lock.pickerOpen(true);
    lock.paused();
    watch.spent = const Duration(minutes: 5);
    expect(lock.resumed(), isFalse);
    lock.pickerOpen(false);
    expect(lock.locked, isFalse);
  });

  test(
    'covered from paused, so the first frame on return is not home',
    () async {
      await start(enabled: true);
      await lock.unlock();
      lock.paused();
      expect(lock.covered, isTrue);
      watch.spent = const Duration(seconds: 5);
      expect(lock.resumed(), isFalse);
      expect(lock.covered, isFalse);
      lock.paused();
      watch.spent = const Duration(seconds: 90);
      expect(lock.resumed(), isTrue);
      expect(lock.locked, isTrue, reason: 'locked in the same step as uncover');
    },
  );

  test(
    'no screen lock: the user is let in, the lock turns off, told why',
    () async {
      await start(enabled: true);
      auth.available = false;
      expect(await lock.unlock(), isTrue);
      expect(lock.locked, isFalse);
      expect(lock.enabled, isFalse);
      expect(saved, [false]);
      expect(secure.last, isFalse);
      expect(lock.takeNotice(), contains('screen lock'));
      expect(lock.takeNotice(), isNull);
    },
  );

  test('a failing save still updates FLAG_SECURE', () async {
    await lock.start(
      enabled: false,
      save: (on) async => throw StateError('disk'),
    );
    await expectLater(lock.turnOn(), throwsStateError);
    expect(secure.last, isTrue);
    await expectLater(lock.turnOff(), throwsStateError);
    expect(secure.last, isFalse);
  });
}
