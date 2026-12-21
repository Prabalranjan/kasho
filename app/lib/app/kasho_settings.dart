/// Typed app settings over the key/value [SettingsRepository].
///
/// Everything onboarding asks once (BLUEPRINT §6 onboarding): salary day,
/// expected salary, tracking start, whether the first cycle's salary already
/// arrived (B-02), and the purse's voice (D8, D9).
library;

import 'dart:convert';

import '../core/calendar_date.dart';
import '../core/money.dart';
import '../data/database/converters.dart';
import '../domain/alerts/alert_policy.dart';
import '../domain/capture/fingerprint.dart' show ReviewReason;
import '../domain/ledger/ledger.dart';
import '../domain/persona/persona.dart';
import '../domain/repositories.dart';
import 'reminders/reminder_settings.dart';

/// A complete, valid set of onboarding answers.
final class KashoProfile {
  /// Creates a profile.
  const KashoProfile({
    required this.salaryDay,
    required this.expectedSalary,
    required this.trackingStart,
    required this.firstCycleAlreadyPaid,
    this.persona = const PersonaSettings(),
    this.displayName,
    this.birthday,
  });

  /// Day of month the salary is credited (1–31).
  final int salaryDay;

  /// Salary expected each cycle.
  final Money expectedSalary;

  /// First tracked day (install day).
  final CalendarDate trackingStart;

  /// Onboarding answer to "Has this month's salary already arrived?".
  final bool firstCycleAlreadyPaid;

  /// Purse voice and language.
  final PersonaSettings persona;

  /// What the purse calls the user (greetings only); null = no name.
  final String? displayName;

  /// Birthday for a greeting only, never used in money maths
  /// (ui-direction §4.2 S2).
  final Birthday? birthday;
}

/// A birthday where the day may be unknown ("just month & year").
final class Birthday {
  /// Creates a birthday. Throws [ArgumentError] for an impossible date.
  Birthday({required this.month, required this.year, this.day}) {
    if (month < 1 || month > 12) throw ArgumentError.value(month, 'month');
    if (year < 1900 || year > 2100) throw ArgumentError.value(year, 'year');
    final d = day;
    if (d != null && (d < 1 || d > CalendarDate.daysInMonth(year, month))) {
      throw ArgumentError.value(d, 'day');
    }
  }

  /// Day of month, if given.
  final int? day;

  /// Month 1–12.
  final int month;

  /// Year.
  final int year;

  /// Storage form: `YYYY-MM` or `YYYY-MM-DD`.
  String encode() =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}'
      '${day == null ? '' : '-${day.toString().padLeft(2, '0')}'}';

  /// Parses [encode]'s output; null for anything else.
  static Birthday? tryParse(String? text) {
    final m = RegExp(r'^(\d{4})-(\d{2})(?:-(\d{2}))?$').firstMatch(text ?? '');
    if (m == null) return null;
    try {
      return Birthday(
        year: int.parse(m[1]!),
        month: int.parse(m[2]!),
        day: m[3] == null ? null : int.parse(m[3]!),
      );
    } on ArgumentError {
      return null;
    }
  }
}

/// Light, dark or follow the phone (ui-direction v3 §11).
enum AppearanceMode {
  /// Follow the system setting (the default).
  system,

  /// Always light.
  light,

  /// Always dark.
  dark,
}

/// Reads and writes [KashoProfile] (keys are an internal storage detail).
final class KashoSettings {
  /// Creates the settings over [store].
  const KashoSettings(this.store);

  /// Backing key/value store.
  final SettingsRepository store;

  static const _salaryDay = 'salary_day';
  static const _expectedSalary = 'expected_salary_paise';
  static const _trackingStart = 'tracking_start';
  static const _firstPaid = 'first_cycle_already_paid';
  static const _personality = 'persona_personality';
  static const _language = 'persona_language';
  static const _name = 'display_name';
  static const _birthday = 'birthday';
  static const _hideAmounts = 'hide_amounts';
  static const _appearance = 'appearance';
  static const _lively = 'appearance_lively';
  static const _activityList = 'activity_every_payment';
  static const _opens = 'companion_opens';
  static const _alerts = 'alerts.settings';
  static const _alertsFired = 'alerts.fired';
  static const _spending = 'spending_accounts';
  static const _balanceAccount = 'home_balance_account';
  static const _payeeCategories = 'payee_categories';

  /// The saved profile, or null before onboarding is finished (or if any
  /// stored value is unreadable: onboarding then runs again rather than the
  /// budget running on a guess).
  Future<KashoProfile?> load() async {
    final day = int.tryParse(await store.read(_salaryDay) ?? '');
    final paise = int.tryParse(await store.read(_expectedSalary) ?? '');
    final start = await store.read(_trackingStart);
    final paid = await store.read(_firstPaid);
    if (day == null || day < 1 || day > 31) return null;
    if (paise == null || paise <= 0 || start == null || paid == null) {
      return null;
    }
    final CalendarDate trackingStart;
    try {
      trackingStart = parseIsoCalendarDate(start);
    } on FormatException {
      return null;
    }
    return KashoProfile(
      salaryDay: day,
      expectedSalary: Money.paise(paise),
      trackingStart: trackingStart,
      firstCycleAlreadyPaid: paid == 'true',
      displayName: _nonEmpty(await store.read(_name)),
      birthday: Birthday.tryParse(await store.read(_birthday)),
      persona: PersonaSettings(
        personality: _byName(
          Personality.values,
          await store.read(_personality),
          Personality.sassy,
        ),
        language: _byName(
          PurseLanguage.values,
          await store.read(_language),
          PurseLanguage.english,
        ),
      ),
    );
  }

  /// Saves [profile]. Throws [ArgumentError] for an out-of-range salary day
  /// or a non-positive salary.
  Future<void> save(KashoProfile profile) async {
    if (profile.salaryDay < 1 || profile.salaryDay > 31) {
      throw ArgumentError.value(profile.salaryDay, 'salaryDay', 'must be 1–31');
    }
    if (!profile.expectedSalary.isPositive) {
      throw ArgumentError.value(
        profile.expectedSalary,
        'expectedSalary',
        'must be positive',
      );
    }
    await store.write(_salaryDay, '${profile.salaryDay}');
    await store.write(_expectedSalary, '${profile.expectedSalary.paise}');
    await store.write(_trackingStart, profile.trackingStart.toString());
    await store.write(_firstPaid, '${profile.firstCycleAlreadyPaid}');
    await store.write(_personality, profile.persona.personality.name);
    await store.write(_language, profile.persona.language.name);
    await store.write(_name, profile.displayName?.trim() ?? '');
    await store.write(_birthday, profile.birthday?.encode() ?? '');
  }

  /// Whether amounts start hidden on home (UI-06 privacy mask). Hidden
  /// unless the user chose to show them: true when never set.
  Future<bool> hideAmounts() async =>
      (await store.read(_hideAmounts)) != 'false';

  /// Remembers [hide] for [hideAmounts].
  Future<void> setHideAmounts(bool hide) => store.write(_hideAmounts, '$hide');

  static const _goalCapNote = 'goal_cap_note_shown';

  /// The last spending-floor note home showed (B-07), as
  /// `cycleStart|goalId`; null when never.
  Future<String?> goalCapNoteShown() => store.read(_goalCapNote);

  /// Remembers [key] for [goalCapNoteShown].
  Future<void> setGoalCapNoteShown(String key) =>
      store.write(_goalCapNote, key);

  static const _widgetAmounts = 'widget_show_amounts';
  static const _widgetLine = 'widget_line';

  /// The purse line the widgets show and what it was picked for (a day and
  /// today's spend): the widgets keep one line until either changes, so
  /// their text doesn't change on every open (CEO 2026-12-21).
  Future<({String key, String text})?> widgetLine() async {
    final raw = await store.read(_widgetLine);
    if (raw == null) return null;
    final at = raw.indexOf('\n');
    if (at < 0) return null;
    return (key: raw.substring(0, at), text: raw.substring(at + 1));
  }

  /// Remembers [text] as the widgets' line for [key].
  Future<void> setWidgetLine(String key, String text) =>
      store.write(_widgetLine, '$key\n$text');

  /// Whether the home-screen widgets show amounts (CEO 2026-12-21: off by
  /// default; anyone can see a home screen).
  Future<bool> widgetShowAmounts() async =>
      (await store.read(_widgetAmounts)) == 'true';

  /// Remembers [show] for [widgetShowAmounts].
  Future<void> setWidgetShowAmounts(bool show) =>
      store.write(_widgetAmounts, '$show');

  /// Light, dark or system (system when never set or unreadable).
  Future<AppearanceMode> appearance() async => _byName(
    AppearanceMode.values,
    await store.read(_appearance),
    AppearanceMode.system,
  );

  /// Remembers [mode] for [appearance].
  Future<void> setAppearance(AppearanceMode mode) =>
      store.write(_appearance, mode.name);

  /// Whether the whole app takes the day's colour (Lively, CEO
  /// 2026-12-18); off when never set.
  Future<bool> lively() async => await store.read(_lively) == 'true';

  /// Remembers [on] for [lively].
  Future<void> setLively(bool on) => store.write(_lively, '$on');

  /// Whether All activity lists every payment instead of totals by
  /// category (CEO 2026-12-18); by category when never set.
  Future<bool> activityEveryPayment() async =>
      await store.read(_activityList) == 'true';

  /// Remembers [on] for [activityEveryPayment].
  Future<void> setActivityEveryPayment(bool on) =>
      store.write(_activityList, '$on');

  /// Spend alert choices (ADR-0013 §3); off when never set.
  Future<AlertSettings> alertSettings() async {
    final raw = await store.read(_alerts);
    if (raw == null || raw.isEmpty) return const AlertSettings();
    try {
      return AlertSettings.fromJson(jsonDecode(raw));
    } on FormatException {
      return const AlertSettings();
    }
  }

  /// Remembers [settings] for [alertSettings].
  Future<void> setAlertSettings(AlertSettings settings) =>
      store.write(_alerts, jsonEncode(settings.toJson()));

  /// Thresholds already alerted on [day] (empty for any other day).
  Future<Set<int>> alertsFired(CalendarDate day) async {
    final raw = await store.read(_alertsFired) ?? '';
    final parts = raw.split('|');
    if (parts.length != 2 || parts.first != day.toString()) return {};
    return {for (final p in parts.last.split(',')) ?int.tryParse(p)};
  }

  /// Remembers [fired] as the thresholds alerted on [day].
  Future<void> setAlertsFired(CalendarDate day, Set<int> fired) =>
      store.write(_alertsFired, '$day|${(fired.toList()..sort()).join(',')}');

  /// Counts one more opening of the app and returns the count, so home's
  /// companion line moves on each time (CEO 2026-12-18).
  Future<int> countOpen() async {
    final n = (int.tryParse(await store.read(_opens) ?? '') ?? 0) + 1;
    await store.write(_opens, '$n');
    return n;
  }

  /// Accounts the user switched on or off for daily spending, by id (CEO
  /// 2026-12-18). One that is missing follows its default
  /// (`usedForSpending` in onboarding.dart).
  Future<Map<String, bool>> spendingAccounts() async {
    final text = await store.read(_spending);
    if (text == null || text.isEmpty) return const {};
    try {
      final decoded = jsonDecode(text);
      return {
        if (decoded is Map)
          for (final MapEntry(:key, :value) in decoded.entries)
            if (key is String && value is bool) key: value,
      };
    } on FormatException {
      return const {};
    }
  }

  /// Switches the account [id] on or off for daily spending.
  Future<void> setSpendingAccount(String id, {required bool on}) async =>
      store.write(_spending, jsonEncode({...await spendingAccounts(), id: on}));

  /// The user's category for each payee, by `payeeKeyOf` (CEO 2026-12-18).
  Future<Map<String, String>> payeeCategories() async {
    final text = await store.read(_payeeCategories);
    if (text == null || text.isEmpty) return const {};
    try {
      final decoded = jsonDecode(text);
      return {
        if (decoded is Map)
          for (final MapEntry(:key, :value) in decoded.entries)
            if (key is String && value is String && value.isNotEmpty)
              key: value,
      };
    } on FormatException {
      return const {};
    }
  }

  /// Remembers [category] for the payee [key]; null forgets it.
  Future<void> setPayeeCategory(String key, String? category) async {
    final all = {...await payeeCategories()}..remove(key);
    await store.write(_payeeCategories, jsonEncode({...all, key: ?category}));
  }

  /// The effective limit recorded for [day] when it was first fixed
  /// (plan or allowance); null when none was recorded.
  Future<Money?> dayLimit(CalendarDate day) async {
    final paise = int.tryParse(await store.read('day_limit:$day') ?? '');
    return paise == null ? null : Money.paise(paise);
  }

  /// Records [limit] as [day]'s effective limit.
  Future<void> setDayLimit(CalendarDate day, Money limit) =>
      store.write('day_limit:$day', '${limit.paise}');

  /// The one account whose balance home shows; null: all spending accounts.
  Future<String?> balanceAccount() async =>
      _nonEmpty(await store.read(_balanceAccount));

  /// Remembers [id] for [balanceAccount].
  Future<void> setBalanceAccount(String? id) =>
      store.write(_balanceAccount, id ?? '');

  // WP 1e-02
  /// Settings key of [lockEnabled]; it belongs to this phone and is never
  /// in a backup (ADR-0014).
  static const lockKey = 'lock_enabled';

  /// Whether "Lock Kasho" is on (phase-1e WP 1e-02); off when never set.
  Future<bool> lockEnabled() async => await store.read(lockKey) == 'true';

  /// Remembers [on] for [lockEnabled].
  Future<void> setLockEnabled(bool on) => store.write(lockKey, '$on');

  static String? _nonEmpty(String? s) =>
      (s == null || s.trim().isEmpty) ? null : s.trim();

  static T _byName<T extends Enum>(List<T> values, String? name, T fallback) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return fallback;
  }

  // WP 1e-01: money correctness (B-26, B-63).

  static const _movedIn = 'first_month_moved_in';
  static const _moneyInUse = 'money_in_use';

  /// The user's answer for each extra money in, by transaction id (B-90):
  /// the part kept for spending (zero = goals first). An id missing here
  /// was never answered, so goals come first and Kasho may still ask.
  Future<Map<String, Money>> moneyInUse() async {
    final decoded = _json(await store.read(_moneyInUse));
    return {
      if (decoded is Map)
        for (final MapEntry(:key, :value) in decoded.entries)
          if (key is String && value is int && value >= 0)
            key: Money.paise(value),
    };
  }

  /// Records that [forSpending] of the money in [id] is kept for spending
  /// (zero: goals first). Throws [ArgumentError] for a negative amount.
  Future<void> setMoneyInUse(String id, Money forSpending) async {
    if (forSpending.isNegative) {
      throw ArgumentError.value(forSpending, 'forSpending');
    }
    final all = {
      for (final MapEntry(:key, :value) in (await moneyInUse()).entries)
        if (key != id) key: value.paise,
      id: forSpending.paise,
    };
    await store.write(_moneyInUse, jsonEncode(all));
  }

  static const _typedLinks = 'typed_links';
  static const _holdPrefix = 'typed_link:';
  static const _setupFinished = 'setup_finished_at';

  /// Money already in another account Kasho knows that was moved into
  /// each account during the first month, by account id (B-63). The
  /// first month's opening funds count only the rest of the account's
  /// opening balance (`BudgetInputAssembler.load`).
  Future<Map<String, Money>> firstMonthMovedIn() async {
    final decoded = _json(await store.read(_movedIn));
    return {
      if (decoded is Map)
        for (final MapEntry(:key, :value) in decoded.entries)
          if (key is String && value is int && value > 0)
            key: Money.paise(value),
    };
  }

  /// Remembers [amount] moved into the account [id] (zero forgets it).
  /// Throws [ArgumentError] for a negative amount.
  Future<void> setFirstMonthMovedIn(String id, Money amount) async {
    if (amount.isNegative) throw ArgumentError.value(amount, 'amount');
    final all = {
      for (final MapEntry(:key, :value) in (await firstMonthMovedIn()).entries)
        if (key != id) key: value.paise,
      if (amount.isPositive) id: amount.paise,
    };
    await store.write(_movedIn, jsonEncode(all));
  }

  /// The hold on the captured transaction [capturedId] and the answer
  /// given, if it was ever held back from counting (B-26).
  Future<CaptureHold?> captureHold(String capturedId) async {
    await _migrateHolds();
    return CaptureHold.fromJson(_json(await store.read(_holdKey(capturedId))));
  }

  /// [captureHold] for each of [capturedIds] that has one.
  Future<Map<String, CaptureHold>> captureHoldsFor(
    Iterable<String> capturedIds,
  ) async {
    await _migrateHolds();
    return {
      for (final id in capturedIds)
        id: ?CaptureHold.fromJson(_json(await store.read(_holdKey(id)))),
    };
  }

  /// Remembers [hold] for the captured transaction [capturedId]. Each hold
  /// has its own key, so the background capture run and the screen can
  /// never overwrite each other's holds (review of WP 1e-01).
  Future<void> setCaptureHold(String capturedId, CaptureHold hold) =>
      store.write(_holdKey(capturedId), jsonEncode(hold.toJson()));

  /// Typed spends that already have their alert among [txns] (answered
  /// "Same payment"), or one waiting in To review: never matched to a
  /// second alert (B-26, review of WP 1e-01).
  Future<Set<String>> typedWithAlert(Iterable<LedgerTransaction> txns) async {
    final holds = await captureHoldsFor([
      for (final t in txns)
        if (t.source == TxnSource.notification) t.id,
    ]);
    return {
      for (final h in holds.values)
        if (h.waiting || h.answer == HoldAnswer.same) ?h.typedId,
    };
  }

  static String _holdKey(String capturedId) => '$_holdPrefix$capturedId';

  /// Moves holds from the single `typed_links` map (first WP 1e-01 build)
  /// to one key each, once.
  Future<void> _migrateHolds() async {
    final decoded = _json(await store.read(_typedLinks));
    if (decoded is! Map) return;
    for (final MapEntry(:key, :value) in decoded.entries) {
      if (key is! String) continue;
      if (await store.read(_holdKey(key)) case final s? when s.isNotEmpty) {
        continue;
      }
      if (CaptureHold.fromJson(value) case final hold?) {
        await setCaptureHold(key, hold);
      }
    }
    await store.write(_typedLinks, '');
  }

  /// When setup finished; null for installs older than WP 1e-01. A
  /// captured spend on the first day timed before it is already in setup's
  /// "spent today" (B-26 setup lump).
  Future<DateTime?> setupFinishedAt() async =>
      DateTime.tryParse(await store.read(_setupFinished) ?? '');

  /// Records the moment setup finished.
  Future<void> setSetupFinishedAt(DateTime at) =>
      store.write(_setupFinished, at.toUtc().toIso8601String());

  static Object? _json(String? text) {
    if (text == null || text.isEmpty) return null;
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }

  // WP 1e-03: daily reminders.

  static const _reminders = 'reminders.settings';

  /// Daily reminder choices; off when never set.
  Future<ReminderSettings> reminderSettings() async {
    final raw = await store.read(_reminders);
    if (raw == null || raw.isEmpty) return const ReminderSettings();
    try {
      return ReminderSettings.fromJson(jsonDecode(raw));
    } on FormatException {
      return const ReminderSettings();
    }
  }

  /// Remembers [settings] for [reminderSettings].
  Future<void> setReminderSettings(ReminderSettings settings) =>
      store.write(_reminders, jsonEncode(settings.toJson()));
}

/// Why a captured spend was held back instead of counting (B-26).
enum HoldReason {
  /// It looks like a spend the user typed by hand.
  typed,

  /// It was paid before setup finished, so setup's numbers have it.
  beforeSetup,
}

/// The user's answer about a held captured spend (B-26).
enum HoldAnswer {
  /// The same payment as the typed one: the captured one never counts.
  same,

  /// A different payment: the captured one counts.
  different,

  /// Answered some other way (counted as chosen, or ignored).
  other,
}

/// A captured spend held in To review, and its link to the typed spend it
/// looks like (B-26). Stored as JSON in `KashoSettings`, no schema change.
final class CaptureHold {
  /// Creates a hold.
  const CaptureHold({
    required this.reason,
    this.typedId,
    this.answer,
    this.origin,
  });

  /// Reads [json]; null when it isn't a hold.
  static CaptureHold? fromJson(Object? json) {
    if (json is! Map) return null;
    final reason = HoldReason.values.where((r) => r.name == json['reason']);
    if (reason.isEmpty) return null;
    final typed = json['typed'];
    final answer = HoldAnswer.values.where((a) => a.name == json['answer']);
    final origin = ReviewReason.values.where((r) => r.name == json['origin']);
    return CaptureHold(
      reason: reason.first,
      typedId: typed is String ? typed : null,
      answer: answer.isEmpty ? null : answer.first,
      origin: origin.isEmpty ? null : origin.first,
    );
  }

  /// Why it was held.
  final HoldReason reason;

  /// The typed spend it looks like ([HoldReason.typed]).
  final String? typedId;

  /// The answer; null while it waits in To review.
  final HoldAnswer? answer;

  /// The review question the alert had before it was held (an unknown
  /// account, a new wording…); null: it would have counted at once. Asked
  /// again after "Different payment" (review of WP 1e-01).
  final ReviewReason? origin;

  /// Still waiting for the user.
  bool get waiting => answer == null;

  /// This hold, answered.
  CaptureHold answered(HoldAnswer answer) => CaptureHold(
    reason: reason,
    typedId: typedId,
    answer: answer,
    origin: origin,
  );

  /// This hold with [origin] (a later alert answered a question).
  CaptureHold withOrigin(ReviewReason? origin) => CaptureHold(
    reason: reason,
    typedId: typedId,
    answer: answer,
    origin: origin,
  );

  /// The storage form.
  Map<String, Object> toJson() => {
    'reason': reason.name,
    'typed': ?typedId,
    'answer': ?answer?.name,
    'origin': ?origin?.name,
  };
}
