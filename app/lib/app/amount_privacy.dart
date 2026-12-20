/// Hiding amounts on screen (docs/design/ui-direction.md v2 §5, CEO
/// request 2026-12-15: "it's personal, no one needs to see except me").
library;

import 'package:flutter/foundation.dart';

/// Whether amounts are shown or masked as `₹ ••••`.
///
/// Hidden by default; the choice is remembered through [save] (backed by
/// `KashoSettings.setHideAmounts`). [peek] shows amounts only while the
/// user presses and holds, without changing the remembered choice.
final class AmountPrivacy extends ChangeNotifier {
  /// Creates the state, starting [hidden], persisting changes with [save].
  AmountPrivacy({this._hidden = true, this._save});

  final Future<void> Function(bool)? _save;
  bool _hidden;
  bool _peeking = false;
  bool _disposed = false;

  /// The remembered choice.
  bool get hiddenByChoice => _hidden;

  /// What screens should do right now (hidden unless peeking).
  bool get hidden => _hidden && !_peeking;

  /// Sets and remembers the choice. If it can't be saved, the screen goes
  /// back to the previous choice, so it never shows one that wasn't kept;
  /// the error is logged by type only and never thrown to callers.
  Future<void> setHidden(bool hidden) async {
    if (hidden == _hidden) return;
    final before = _hidden;
    _hidden = hidden;
    _peeking = false;
    notifyListeners();
    try {
      await _save?.call(hidden);
    } on Object catch (e) {
      debugPrint('Saving the hide-amounts choice failed: ${e.runtimeType}');
      // Only undo if nothing changed it meanwhile.
      if (!_disposed && _hidden == hidden) {
        _hidden = before;
        notifyListeners();
      }
    }
  }

  /// Flips the remembered choice.
  Future<void> toggle() => setHidden(!_hidden);

  /// Shows amounts while [on] (press-and-hold), leaving the choice as is.
  void peek(bool on) {
    if (on == _peeking) return;
    _peeking = on;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
