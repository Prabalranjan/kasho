/// Light, dark or follow the system (WP 1b-UI-07 B, ui-direction v3 §11).
library;

import 'package:flutter/foundation.dart';

import '../domain/budget/budget_engine.dart';
import 'amount_privacy.dart';
import 'home_controller.dart';
import 'kasho_settings.dart';

/// Share of [day]'s limit used, 0…1 (1 once anything is spent on a day
/// with no limit left).
double usedOfDay(DayStatus day) => day.allowance.isPositive
    ? (day.spentToday.paise / day.allowance.paise).clamp(0.0, 1.0)
    : (day.spentToday.isPositive ? 1.0 : 0.0);

/// The chosen [AppearanceMode], remembered through a save function (backed
/// by `KashoSettings.setAppearance`). The app's theme listens to it and
/// cross-fades every colour token when it changes.
final class Appearance extends ChangeNotifier {
  /// Creates the state, following the system until [attach] loads the
  /// saved choice.
  Appearance({this._mode = AppearanceMode.system});

  AppearanceMode _mode;
  Future<void> Function(AppearanceMode)? _save;
  bool _disposed = false;

  /// The current choice.
  AppearanceMode get mode => _mode;

  bool _lively = false;
  Future<void> Function(bool)? _saveLively;

  /// Lively (CEO 2026-12-18): the whole app takes a light tint of the
  /// day's colour, green → yellow → orange → soft red as today's limit is
  /// used, like home's fuel tank.
  bool get lively => _lively;

  /// Share of today's limit used, while home knows it and amounts are
  /// shown; null otherwise (the tint then stays neutral, so it never hints
  /// at a masked amount, v3 §9). Read by the app-wide wash.
  final ValueNotifier<double?> used = ValueNotifier(null);

  HomeController? _home;
  AmountPrivacy? _privacy;

  /// Follows today's use from [home], hidden while [privacy] masks
  /// amounts. Null for both stops following (database closed, erase).
  void follow(HomeController? home, AmountPrivacy? privacy) {
    _home?.removeListener(_sync);
    _privacy?.removeListener(_sync);
    _home = home;
    _privacy = privacy;
    home?.addListener(_sync);
    privacy?.addListener(_sync);
    _sync();
  }

  void _sync() {
    if (_disposed) return;
    final home = _home, privacy = _privacy;
    used.value = switch (home?.state) {
      HomeReady(:final snapshot) when privacy?.hidden != true => usedOfDay(
        snapshot.limitDay,
      ),
      _ => null,
    };
  }

  /// Loads the saved Lively choice and where to save changes.
  void attachLively(bool on, Future<void> Function(bool)? save) {
    _saveLively = save;
    if (on == _lively) return;
    _lively = on;
    notifyListeners();
  }

  /// Turns Lively on or off and remembers it; goes back if saving fails.
  Future<void> setLively(bool on) async {
    if (on == _lively) return;
    _lively = on;
    notifyListeners();
    try {
      await _saveLively?.call(on);
    } on Object catch (e) {
      debugPrint('Saving Lively failed: ${e.runtimeType}');
      if (!_disposed && _lively == on) {
        _lively = !on;
        notifyListeners();
      }
    }
  }

  /// Loads the saved [mode] and where to save changes (when the database
  /// opens; again after "Erase all data").
  void attach(
    AppearanceMode mode,
    Future<void> Function(AppearanceMode)? save,
  ) {
    _save = save;
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners();
  }

  /// Sets and remembers [mode]. If it can't be saved the app goes back to
  /// the previous choice; the error is logged by type only.
  Future<void> set(AppearanceMode mode) async {
    if (mode == _mode) return;
    final before = _mode;
    _mode = mode;
    notifyListeners();
    try {
      await _save?.call(mode);
    } on Object catch (e) {
      debugPrint('Saving the appearance failed: ${e.runtimeType}');
      if (!_disposed && _mode == mode) {
        _mode = before;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    follow(null, null);
    _disposed = true;
    used.dispose();
    super.dispose();
  }
}
