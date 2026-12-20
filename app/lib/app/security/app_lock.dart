/// "Lock Kasho" (phase-1e WP 1e-02): the phone's fingerprint, face or PIN
/// before anything of Kasho shows.
///
/// Off by default. When on, Kasho is locked on every cold start and every
/// time it comes back from the background (CEO 2026-12-20: "a normal close
/// and open must ask again"); [AppLock.timeout] is a grace period, zero by
/// default. Time away is measured with a monotonic
/// stopwatch, so the phone's clock can't be set back past it), and
/// `FLAG_SECURE` keeps it out of screenshots and blank in recents. Pure
/// state over an injected stopwatch; the widget tree is gated on [AppLock.locked] by `KashoApp`.
library;

import 'package:flutter/foundation.dart';

import '../../platform/device_auth.dart';

/// The app lock's state.
final class AppLock extends ChangeNotifier {
  /// Creates the lock, off. [setSecure] turns `FLAG_SECURE` on or off.
  AppLock({
    required this.auth,
    required this.setSecure,
    this.newStopwatch = Stopwatch.new,
    this.timeout = Duration.zero,
  });

  /// The phone's own unlock.
  final DeviceAuth auth;

  /// Hides or shows Kasho in recents and screenshots.
  final Future<void> Function(bool on) setSecure;

  /// Makes the monotonic stopwatch that times the time away (a fake in tests).
  final Stopwatch Function() newStopwatch;

  /// Time in the background after which Kasho locks again; zero: every
  /// return locks (CEO 2026-12-20). Pickers Kasho opens itself never count.
  final Duration timeout;

  bool _enabled = false;
  bool _locked = false;
  bool _asking = false;
  Stopwatch? _away;
  int _pickers = 0;
  bool _covered = false;
  String? _notice;
  Future<void> Function(bool on)? _save;

  /// Whether "Lock Kasho" is on.
  bool get enabled => _enabled;

  /// Whether the lock screen must show instead of the app.
  bool get locked => _locked;

  /// Whether the app is in the background with the lock on: the UI is
  /// covered so the first frame on return is never the unlocked app.
  bool get covered => _covered;

  /// A one-time message for the user (no screen lock on the phone), or null.
  String? takeNotice() {
    final n = _notice;
    _notice = null;
    return n;
  }

  /// A file picker opened by Kasho itself is showing (or closed again):
  /// that is not time away, so the lock timer stands still meanwhile.
  void pickerOpen(bool open) {
    _pickers = (_pickers + (open ? 1 : -1)).clamp(0, 1 << 20);
  }

  /// Cold start with the stored choice: locked at once when [enabled].
  /// [save] remembers later changes.
  Future<void> start({
    required bool enabled,
    required Future<void> Function(bool on) save,
  }) async {
    _enabled = enabled;
    _locked = enabled;
    _away = null;
    _covered = false;
    _save = save;
    notifyListeners();
    // Always say it: Auto Backup could have restored a stale stored flag.
    await setSecure(enabled);
  }

  /// Everything was erased: the lock is off and the screen not hidden.
  Future<void> reset() async {
    _enabled = false;
    _locked = false;
    _away = null;
    _covered = false;
    _save = null;
    notifyListeners();
    await setSecure(false);
  }

  /// Kasho went to the background (`AppLifecycleState.paused`).
  void paused() {
    if (!_enabled || _locked || _pickers > 0) return;
    _away ??= newStopwatch()..start();
    if (!_covered) {
      _covered = true;
      notifyListeners();
    }
  }

  /// Kasho came back (`AppLifecycleState.resumed`); true if it locked
  /// because it was away for [timeout] or more.
  bool resumed() {
    final away = _away;
    _away = null;
    final wasCovered = _covered;
    _covered = false;
    final lock =
        _enabled && !_locked && away != null && away.elapsed >= timeout;
    if (lock) _locked = true;
    if (lock || wasCovered) notifyListeners();
    return lock;
  }

  /// Asks the phone to unlock; a failed or cancelled prompt stays locked.
  Future<bool> unlock() async {
    if (!_locked) return true;
    if (_asking) return false;
    _asking = true;
    try {
      if (!await auth.isAvailable()) {
        // No screen lock on this phone: never lock the user out.
        _notice =
            'Lock Kasho needs a screen lock on your phone. '
            'It’s now off; set a screen lock to use it.';
        _locked = false;
        _enabled = false;
        notifyListeners();
        try {
          await _save?.call(false);
        } finally {
          await setSecure(false);
        }
        return true;
      }
      if (!await auth.authenticate('Unlock Kasho')) return false;
      _locked = false;
      notifyListeners();
      return true;
    } finally {
      _asking = false;
    }
  }

  /// Turns the lock on after the phone's unlock succeeds once (proves this
  /// phone can open it again); false if it did not.
  Future<bool> turnOn() async {
    if (_enabled) return true;
    if (!await auth.authenticate('Confirm it’s you to lock Kasho')) {
      return false;
    }
    _enabled = true;
    notifyListeners();
    try {
      await _save?.call(true);
    } finally {
      await setSecure(true);
    }
    return true;
  }

  /// Turns the lock off.
  Future<void> turnOff() async {
    _enabled = false;
    _locked = false;
    _away = null;
    _covered = false;
    notifyListeners();
    try {
      await _save?.call(false);
    } finally {
      await setSecure(false);
    }
  }
}
