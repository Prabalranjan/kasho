/// The record of bank-like alerts Kasho saw and what happened to each
/// (WP 1e-04, backlog B-23, ADR-0012 §11), in the encrypted settings
/// table.
///
/// Holds no message text, only [SeenAlert]s (time, app, outcome, a hash),
/// except the anonymised wording of an alert Kasho couldn't read, kept for
/// a week so the user can choose to share it.
library;

import 'dart:convert';

import '../../domain/capture/seen_alert.dart';
import '../../domain/repositories.dart';

/// Typed store over the key/value settings.
final class CaptureSeenLog {
  /// Creates the log over [store].
  CaptureSeenLog(this.store, {DateTime Function()? now})
    : now = now ?? DateTime.now;

  /// Backing store.
  final SettingsRepository store;

  /// Clock.
  final DateTime Function() now;

  static const _seen = 'capture.seen';
  static const _samples = 'capture.unread_samples';

  /// Every key this class writes (for "erase all data").
  static const keys = [_seen, _samples];

  /// How long entries are kept.
  static const keepSeen = Duration(days: 3);

  /// How long an anonymised couldn't-read wording is kept.
  static const keepSamples = Duration(days: 7);

  /// Most entries kept (the newest win).
  static const maxSeen = 500;

  /// Most anonymised wordings kept.
  static const maxSamples = 20;

  /// Every entry, oldest first.
  Future<List<SeenAlert>> all() async {
    final decoded = _decode(await store.read(_seen));
    return [
      if (decoded is List)
        for (final v in decoded) ?SeenAlert.fromJson(v),
    ];
  }

  /// Adds [alerts]. An alert already recorded keeps its first outcome (a
  /// Refresh that re-reads it is not a second alert). [samples] maps a
  /// couldn't-read alert's key to its anonymised wording.
  Future<void> record(
    List<SeenAlert> alerts, {
    Map<String, String> samples = const {},
  }) async {
    if (alerts.isEmpty && samples.isEmpty) return;
    final cutoff = now().subtract(keepSeen);
    final stored = await all();
    final known = {for (final a in stored) a.key};
    final merged = [
      for (final a in [...stored, ...alerts.where((a) => known.add(a.key))])
        if (!a.at.isBefore(cutoff)) a,
    ]..sort((a, b) => a.at.compareTo(b.at));
    final kept = merged.length > maxSeen
        ? merged.sublist(merged.length - maxSeen)
        : merged;
    await store.write(_seen, jsonEncode([for (final a in kept) a.toJson()]));
    if (samples.isNotEmpty) await _addSamples(samples);
  }

  /// The anonymised wording of the couldn't-read alert [key], if kept.
  Future<String?> sample(String key) async => (await _readSamples())[key]?.$2;

  Future<Map<String, (int, String)>> _readSamples() async {
    final decoded = _decode(await store.read(_samples));
    final cutoff = now().subtract(keepSamples).millisecondsSinceEpoch;
    return {
      if (decoded is Map<Object?, Object?>)
        for (final MapEntry<Object?, Object?> e in decoded.entries)
          if (e.key case final String key)
            if (e.value case {'t': final int t, 's': final String s}
                when t >= cutoff)
              key: (t, s),
    };
  }

  Future<void> _addSamples(Map<String, String> fresh) async {
    final all = await _readSamples();
    final at = now().millisecondsSinceEpoch;
    for (final e in fresh.entries) {
      all.putIfAbsent(e.key, () => (at, e.value));
    }
    final newest = all.entries.toList()
      ..sort((a, b) => b.value.$1.compareTo(a.value.$1));
    await store.write(
      _samples,
      jsonEncode({
        for (final e in newest.take(maxSamples))
          e.key: {'t': e.value.$1, 's': e.value.$2},
      }),
    );
  }

  /// Forgets everything (the store has no delete, so values are blanked).
  Future<void> clear() async {
    for (final k in keys) {
      await store.write(k, '');
    }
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
