/// What automatic tracking has learned and been told (ADR-0012 §7), stored
/// in the encrypted settings table.
library;

import 'dart:convert';

import '../../domain/capture/unread_alert.dart';
import '../../domain/repositories.dart';

/// Compile-time switch for developer-only tools (the Sample inbox). Build
/// with `--dart-define=KASHO_DEV=true`; release builds without it contain
/// no inbox screen and the listener keeps no raw text (ADR-0012 §8).
const bool kashoDev = bool.fromEnvironment('KASHO_DEV');

/// Typed capture settings over the key/value store.
final class CaptureSettings {
  /// Creates the settings over [store].
  const CaptureSettings(this.store);

  /// Backing store.
  final SettingsRepository store;

  static const _learned = 'capture.learned_accounts';
  static const _ownNames = 'capture.own_names';
  static const _remitters = 'capture.salary_remitters';
  static const _consent = 'capture.consent_on';
  static const _since = 'capture.since';
  static const _unread = 'capture.unread';
  static const _lastAlert = 'capture.last_alert';
  static const _unreadSeen = 'capture.unread_seen';
  static const _shapes = 'capture.learned_shapes';
  static const _pendingShapes = 'capture.pending_shapes';
  static const _guide = 'capture.first_payment';

  /// Most keys of handled alerts kept after they left the list.
  static const maxUnreadSeen = 500;

  /// Most unread alerts kept (the newest win).
  static const maxUnread = 50;

  /// Every key this class writes (for "erase all data").
  static const keys = [
    _learned,
    _ownNames,
    _remitters,
    _consent,
    _since,
    _unread,
    _lastAlert,
    _unreadSeen,
    _shapes,
    _pendingShapes,
    _guide,
  ];

  /// Alert kinds the user confirmed once (`captureShape`): added by
  /// themselves from then on (CEO 2026-12-21).
  Future<Set<String>> learnedShapes() => _readSet(_shapes);

  /// Remembers the kind [shape].
  Future<void> learnShape(String shape) => _add(_shapes, shape);

  /// The not-yet-learned kinds of the alerts behind the captured
  /// transaction [id], waiting for the user's answer.
  Future<Set<String>> pendingShapes(String id) async =>
      (await _pendingMap())[id] ?? const {};

  /// Adds [shape] to what [id] teaches once confirmed.
  Future<void> addPendingShape(String id, String shape) async {
    final map = await _pendingMap();
    (map[id] ??= <String>{}).add(shape);
    await _writePending(map);
  }

  /// Forgets what [id] would teach (answered).
  Future<void> clearPendingShapes(String id) async {
    final map = await _pendingMap();
    if (map.remove(id) != null) await _writePending(map);
  }

  Future<Map<String, Set<String>>> _pendingMap() async {
    final decoded = _decode(await store.read(_pendingShapes));
    return {
      if (decoded is Map)
        for (final e in decoded.entries)
          if (e.key is String && e.value is List)
            e.key as String: {
              for (final s in e.value as List)
                if (s is String) s,
            },
    };
  }

  Future<void> _writePending(Map<String, Set<String>> map) => store.write(
    _pendingShapes,
    jsonEncode({for (final e in map.entries) e.key: e.value.toList()}),
  );

  /// Where the first-payment guide stands; null for a phone set up before
  /// the guide existed.
  Future<FirstPaymentStep?> firstPaymentStep() async =>
      FirstPaymentStep.values.asNameMap()[await store.read(_guide)];

  /// Moves the first-payment guide to [step].
  Future<void> setFirstPaymentStep(FirstPaymentStep step) =>
      store.write(_guide, step.name);

  /// Hint key or app key → account id, learned from the review list.
  Future<Map<String, String>> learnedAccounts() async {
    final decoded = _decode(await store.read(_learned));
    return {
      if (decoded is Map)
        for (final e in decoded.entries)
          if (e.key is String && e.value is String)
            e.key as String: e.value as String,
    };
  }

  /// Remembers that [hintKey] is the account [accountId].
  Future<void> learnAccount(String hintKey, String accountId) async {
    final map = await learnedAccounts();
    map[hintKey] = accountId;
    await store.write(_learned, jsonEncode(map));
  }

  /// Payee names (comparable form) the user said are their own accounts.
  Future<Set<String>> ownNames() => _readSet(_ownNames);

  /// Adds an own-account payee name.
  Future<void> addOwnName(String comparable) => _add(_ownNames, comparable);

  /// Employers (merchant keys) whose credits are salary.
  Future<Set<String>> salaryRemitters() => _readSet(_remitters);

  /// Adds an employer.
  Future<void> addSalaryRemitter(String key) => _add(_remitters, key);

  /// Day the user accepted the disclosure, as ISO text; null if never.
  Future<String?> consentOn() async {
    final v = await store.read(_consent);
    return (v == null || v.isEmpty) ? null : v;
  }

  /// Records consent to the prominent disclosure (Play policy, §7.5).
  Future<void> recordConsent(String isoDay) => store.write(_consent, isoDay);

  /// Alerts posted before this moment are dropped: setup asked for the
  /// balances as they are right now, so earlier payments are already in
  /// them (and in setup's "spent today"). Null: no cut-off.
  Future<DateTime?> since() async =>
      DateTime.tryParse(await store.read(_since) ?? '');

  /// Records the cut-off, at the moment setup finishes.
  Future<void> setSince(DateTime at) =>
      store.write(_since, at.toUtc().toIso8601String());

  /// Alerts Kasho could not read, oldest first, handled ones included.
  Future<List<UnreadAlert>> unreadAlerts() async {
    final decoded = _decode(await store.read(_unread));
    return [
      if (decoded is List)
        for (final v in decoded) ?UnreadAlert.fromJson(v),
    ];
  }

  /// Replaces the stored unread alerts, oldest first. Past [maxUnread],
  /// handled alerts go first (oldest first), then the oldest waiting ones;
  /// a dropped handled alert's key is remembered ([seenUnreadKeys]) so a
  /// later Refresh does not bring a dismissed alert back.
  Future<void> saveUnreadAlerts(List<UnreadAlert> alerts) async {
    final sorted = [...alerts]
      ..sort((a, b) => a.postedAt.compareTo(b.postedAt));
    var excess = sorted.length - maxUnread;
    final dropped = <UnreadAlert>{};
    for (final a in sorted) {
      if (excess <= 0) break;
      if (a.handled) {
        dropped.add(a);
        excess--;
      }
    }
    for (final a in sorted) {
      if (excess <= 0) break;
      if (dropped.add(a)) excess--;
    }
    final gone = [
      for (final a in sorted)
        if (a.handled && dropped.contains(a)) a.key,
    ];
    if (gone.isNotEmpty) {
      final seen = [...await _readList(_unreadSeen), ...gone];
      await store.write(
        _unreadSeen,
        jsonEncode(
          seen
              .skip(
                seen.length > maxUnreadSeen ? seen.length - maxUnreadSeen : 0,
              )
              .toList(),
        ),
      );
    }
    await store.write(
      _unread,
      jsonEncode([
        for (final a in sorted)
          if (!dropped.contains(a)) a.toJson(),
      ]),
    );
  }

  /// Keys of handled alerts that left the list because it was full.
  Future<Set<String>> seenUnreadKeys() async =>
      (await _readList(_unreadSeen)).toSet();

  Future<List<String>> _readList(String key) async {
    final decoded = _decode(await store.read(key));
    return [
      if (decoded is List)
        for (final v in decoded)
          if (v is String && v.isNotEmpty) v,
    ];
  }

  /// Marks the unread alert [key] as added or dismissed (or, for Undo, as
  /// waiting again).
  Future<void> setUnreadHandled(String key, {bool handled = true}) async =>
      saveUnreadAlerts([
        for (final a in await unreadAlerts())
          a.key == key ? a.withHandled(handled: handled) : a,
      ]);

  /// When the newest alert Kasho received was posted, and by which app.
  Future<({DateTime at, String packageName})?> lastAlert() async {
    final v = _decode(await store.read(_lastAlert));
    if (v case {'t': final int at, 'p': final String package}) {
      return (
        at: DateTime.fromMillisecondsSinceEpoch(at),
        packageName: package,
      );
    }
    return null;
  }

  /// Records the newest alert received.
  Future<void> setLastAlert(DateTime at, String packageName) => store.write(
    _lastAlert,
    jsonEncode({'t': at.millisecondsSinceEpoch, 'p': packageName}),
  );

  /// Forgets everything capture learned (the store has no delete, so the
  /// values are blanked).
  Future<void> clear() async {
    for (final k in keys) {
      await store.write(k, '');
    }
  }

  Future<Set<String>> _readSet(String key) async {
    final decoded = _decode(await store.read(key));
    return {
      if (decoded is List)
        for (final v in decoded)
          if (v is String && v.isNotEmpty) v,
    };
  }

  Future<void> _add(String key, String value) async {
    if (value.isEmpty) return;
    final set = await _readSet(key)
      ..add(value);
    await store.write(key, jsonEncode(set.toList()..sort()));
  }

  static Object? _decode(String? s) {
    if (s == null || s.isEmpty) return null;
    try {
      return jsonDecode(s);
    } on FormatException {
      return null;
    }
  }
}

/// The first-payment guide (CEO 2026-12-21): turn on notification access,
/// make one small payment, confirm its alert in To review.
enum FirstPaymentStep {
  /// Setup finished; notification access not turned on yet.
  turnOn,

  /// The user chose Later for turning it on.
  turnOnLater,

  /// Access is on; waiting for the first alert. Every alert goes to To
  /// review until the user confirms one.
  firstPayment,

  /// The first alert was confirmed: home says Kasho learned it, once.
  learned,

  /// Finished.
  done,
}
