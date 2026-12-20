/// The daily reminders' choices (WP 1e-03): off until the user turns them
/// on; a morning and a night time, in minutes after midnight.
library;

/// Reminder choices.
final class ReminderSettings {
  /// Creates the choices.
  const ReminderSettings({
    this.enabled = false,
    this.morning = defaultMorning,
    this.night = defaultNight,
  });

  /// Reads what [toJson] wrote; anything unreadable is the default.
  factory ReminderSettings.fromJson(Object? json) {
    if (json is! Map) return const ReminderSettings();
    int minutes(Object? v, int fallback) =>
        v is int && v >= 0 && v < minutesPerDay ? v : fallback;
    return ReminderSettings(
      enabled: json['enabled'] == true,
      morning: minutes(json['morning'], defaultMorning),
      night: minutes(json['night'], defaultNight),
    );
  }

  /// 8:30.
  static const defaultMorning = 8 * 60 + 30;

  /// 21:30.
  static const defaultNight = 21 * 60 + 30;

  /// Minutes in a day.
  static const minutesPerDay = 24 * 60;

  /// Reminders are on.
  final bool enabled;

  /// Morning reminder, minutes after midnight.
  final int morning;

  /// Night reminder, minutes after midnight.
  final int night;

  /// A copy with the given fields replaced.
  ReminderSettings copyWith({bool? enabled, int? morning, int? night}) =>
      ReminderSettings(
        enabled: enabled ?? this.enabled,
        morning: morning ?? this.morning,
        night: night ?? this.night,
      );

  /// For storage.
  Map<String, Object> toJson() => {
    'enabled': enabled,
    'morning': morning,
    'night': night,
  };

  @override
  bool operator ==(Object other) =>
      other is ReminderSettings &&
      other.enabled == enabled &&
      other.morning == morning &&
      other.night == night;

  @override
  int get hashCode => Object.hash(enabled, morning, night);
}

/// [minutes] after midnight as "8:30 AM".
String formatClock(int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return '$h12:${m.toString().padLeft(2, '0')} ${h < 12 ? 'AM' : 'PM'}';
}
