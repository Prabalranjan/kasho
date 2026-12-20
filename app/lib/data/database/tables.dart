/// Drift table definitions for the Kasho database (BLUEPRINT §7.3, ADR-0003).
///
/// Conventions:
/// - money columns end in `_paise` and are INTEGER (ADR-0004);
/// - budget dates are ISO TEXT via [CalendarDateConverter];
/// - enums are stored **by name** (`textEnum`), never by index, so reordering
///   or inserting enum values can never re-interpret existing rows;
/// - row classes are suffixed `Row` so they never clash with domain types.
library;

import 'package:drift/drift.dart';

import '../../domain/capture/fingerprint.dart';
import '../../domain/capture/parsed_transaction.dart';
import '../../domain/goals/goal.dart';
import '../../domain/ledger/ledger.dart';
import 'converters.dart';

/// Real-world accounts (`Account`).
@DataClassName('AccountRow')
class Accounts extends Table {
  /// Stable identifier.
  TextColumn get id => text()();

  /// Display name.
  TextColumn get name => text()();

  /// [AccountKind] by name.
  TextColumn get kind => textEnum<AccountKind>()();

  /// Opening balance in paise (amount owed for a credit card, §4.2).
  IntColumn get openingBalancePaise => integer().map(const MoneyConverter())();

  /// Date tracking started.
  TextColumn get openedOn => text().map(const CalendarDateConverter())();

  /// Credit card statement day.
  IntColumn get billDay => integer().nullable()();

  /// Credit card due day.
  IntColumn get dueDay => integer().nullable()();

  /// Hidden from pickers.
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'CHECK (bill_day IS NULL OR bill_day BETWEEN 1 AND 31)',
    'CHECK (due_day IS NULL OR due_day BETWEEN 1 AND 31)',
  ];
}

/// Ledger transactions (`LedgerTransaction`, BLUEPRINT §4.1).
@DataClassName('TransactionRow')
class Transactions extends Table {
  /// Stable identifier.
  TextColumn get id => text()();

  /// Account the money moved in.
  TextColumn get accountId => text().references(Accounts, #id)();

  /// Always positive (contract invariant); sign comes from [direction].
  IntColumn get amountPaise => integer().map(const MoneyConverter())();

  /// [TxnDirection] by name.
  TextColumn get direction => textEnum<TxnDirection>()();

  /// [TxnType] by name.
  TextColumn get type => textEnum<TxnType>()();

  /// Budget day.
  TextColumn get date => text().map(const CalendarDateConverter())();

  /// Exact instant, microseconds since epoch UTC.
  IntColumn get timestampUs =>
      integer().named('timestamp_us').map(const UtcMicrosConverter())();

  /// [TxnSource] by name.
  TextColumn get source => textEnum<TxnSource>()();

  /// [TxnStatus] by name.
  TextColumn get status => textEnum<TxnStatus>()();

  /// Category (Phase 1C; no foreign key until categories are seeded).
  TextColumn get categoryId => text().nullable()();

  /// Merchant or payee.
  TextColumn get merchant => text().nullable()();

  /// Free-text note.
  TextColumn get note => text().nullable()();

  /// Goal for goal saving/spending.
  TextColumn get goalId => text().nullable().references(Goals, #id)();

  /// Fixed cost for a fixed-cost payment.
  TextColumn get fixedCostId => text().nullable().references(FixedCosts, #id)();

  /// Other leg of a transfer.
  TextColumn get transferPairId => text().nullable()();

  /// Original spend for a refund.
  TextColumn get refundOfId => text().nullable()();

  /// Person for lent/borrowed.
  TextColumn get counterpartyName => text().nullable()();

  /// Hash of the source notification text for dedup (§7.3, §7.4). The raw
  /// text itself is never stored. Not part of the domain model yet.
  TextColumn get rawTextHash => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['CHECK (amount_paise > 0)'];
}

/// Fixed costs (`FixedCost`, BLUEPRINT §4.2).
@DataClassName('FixedCostRow')
class FixedCosts extends Table {
  /// Stable identifier.
  TextColumn get id => text()();

  /// Display name.
  TextColumn get name => text()();

  /// Lowest expected amount in paise.
  IntColumn get minPaise => integer().map(const MoneyConverter())();

  /// Highest expected amount in paise (what gets reserved).
  IntColumn get maxPaise => integer().map(const MoneyConverter())();

  /// Day of month it normally debits.
  IntColumn get dueDayOfMonth => integer()();

  /// Account it normally debits from.
  TextColumn get accountId => text().nullable().references(Accounts, #id)();

  /// Inactive costs are ignored by the engine.
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  /// First day the cost applies (B-18). Schema v3.
  TextColumn get activeFrom =>
      text().nullable().map(const CalendarDateConverter())();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'CHECK (min_paise >= 0 AND min_paise <= max_paise)',
    'CHECK (due_day_of_month BETWEEN 1 AND 31)',
  ];
}

/// Goals (`Goal`, BLUEPRINT D6, D13).
@DataClassName('GoalRow')
class Goals extends Table {
  /// Stable identifier.
  TextColumn get id => text()();

  /// User's name (sensitive when surprise mode is on, D13).
  TextColumn get name => text()();

  /// [GoalKind] by name.
  TextColumn get kind => textEnum<GoalKind>()();

  /// 1 = highest.
  IntColumn get priority => integer()();

  /// Creation date.
  TextColumn get createdOn => text().map(const CalendarDateConverter())();

  /// Lower end of a range target, paise.
  IntColumn get targetMinPaise =>
      integer().nullable().map(const MoneyConverter())();

  /// Upper end of a range target, paise.
  IntColumn get targetMaxPaise =>
      integer().nullable().map(const MoneyConverter())();

  /// Per-cycle amount for a recurring goal, paise.
  IntColumn get recurringAmountPaise =>
      integer().nullable().map(const MoneyConverter())();

  /// Deadline for a by-date goal.
  TextColumn get deadline =>
      text().nullable().map(const CalendarDateConverter())();

  /// [SavingStyle] by name.
  TextColumn get savingStyle => textEnum<SavingStyle>()();

  /// Surprise mode (D13).
  BoolColumn get isSurprise => boolean().withDefault(const Constant(false))();

  /// [GoalStatus] by name.
  TextColumn get status => textEnum<GoalStatus>()();

  /// Optional emoji.
  TextColumn get emoji => text().nullable()();

  /// Shared goal id for v2 couple/group goals (§7.3). Unused in v1.
  TextColumn get sharedGoalId => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Stable start-of-day allowance (ADR-0005). Rows are write-once.
@DataClassName('DailySnapshotRow')
class DailySnapshots extends Table {
  /// Budget day, ISO text.
  TextColumn get date => text().map(const CalendarDateConverter())();

  /// Allowance computed at start of [date], paise.
  IntColumn get allowancePaise => integer().map(const MoneyConverter())();

  @override
  Set<Column<Object>> get primaryKey => {date};
}

/// Key/value settings.
@DataClassName('SettingRow')
class Settings extends Table {
  /// Setting key.
  TextColumn get key => text()();

  /// Setting value.
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// Spending categories (Phase 1C; schema only).
@DataClassName('CategoryRow')
class Categories extends Table {
  /// Stable identifier.
  TextColumn get id => text()();

  /// Display name.
  TextColumn get name => text()();

  /// Icon identifier.
  TextColumn get icon => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Learned merchant → category rules (Phase 1C; schema only, §7.3).
@DataClassName('MerchantRuleRow')
class MerchantRules extends Table {
  /// Row id.
  IntColumn get id => integer().autoIncrement()();

  /// Merchant pattern.
  TextColumn get pattern => text()();

  /// Category it maps to.
  TextColumn get categoryId => text().references(Categories, #id)();

  /// True if learned from a user correction rather than shipped as a default.
  BoolColumn get learnedFromUser =>
      boolean().withDefault(const Constant(false))();
}

/// Frozen summary of a finished cycle and its leftover decision (ADR-0010,
/// BLUEPRINT §7.3 `Cycle`). Schema v2.
@DataClassName('CycleCloseRow')
class CycleCloses extends Table {
  /// First day of the closed cycle.
  TextColumn get cycleStart => text().map(const CalendarDateConverter())();

  /// Last day of the closed cycle, inclusive.
  TextColumn get cycleEnd => text().map(const CalendarDateConverter())();

  /// Day the close ran.
  TextColumn get closedOn => text().map(const CalendarDateConverter())();

  /// Remaining free money at the end of the cycle, paise; negative when
  /// overspent.
  IntColumn get leftoverPaise => integer().map(const MoneyConverter())();

  /// Goal that received (part of) the leftover.
  TextColumn get leftoverGoalId => text().nullable().references(Goals, #id)();

  /// Leftover sent to [leftoverGoalId], paise. Null while pending.
  IntColumn get leftoverToGoalPaise =>
      integer().nullable().map(const MoneyConverter())();

  /// Leftover carried into the next cycle, paise. Null while pending.
  IntColumn get carriedOverPaise =>
      integer().nullable().map(const MoneyConverter())();

  /// Day the leftover was decided. Null while pending.
  TextColumn get decidedOn =>
      text().nullable().map(const CalendarDateConverter())();

  @override
  Set<Column<Object>> get primaryKey => {cycleStart};

  @override
  List<String> get customConstraints => [
    'CHECK (cycle_end >= cycle_start)',
    'CHECK ((decided_on IS NULL) = (carried_over_paise IS NULL) '
        'AND (decided_on IS NULL) = (leftover_to_goal_paise IS NULL))',
    'CHECK (leftover_to_goal_paise IS NULL OR leftover_to_goal_paise >= 0)',
  ];
}

/// One goal's movement over a closed cycle (ADR-0010, BLUEPRINT §7.3
/// `GoalEntry`). Schema v2.
@DataClassName('GoalCycleEntryRow')
class GoalCycleEntries extends Table {
  /// Closed cycle this entry belongs to.
  TextColumn get cycleStart => text()
      .references(CycleCloses, #cycleStart)
      .map(const CalendarDateConverter())();

  /// Goal.
  TextColumn get goalId => text().references(Goals, #id)();

  /// Balance carried into the cycle, paise.
  IntColumn get savedBeforePaise => integer().map(const MoneyConverter())();

  /// max(reserve, deposits) this cycle, paise.
  IntColumn get creditedPaise => integer().map(const MoneyConverter())();

  /// Net goal spending covered by the goal, paise.
  IntColumn get spentPaise => integer().map(const MoneyConverter())();

  /// Unused envelope released after the deadline, paise.
  IntColumn get releasedPaise => integer().map(const MoneyConverter())();

  @override
  Set<Column<Object>> get primaryKey => {cycleStart, goalId};

  @override
  List<String> get customConstraints => [
    'CHECK (credited_paise >= 0 AND released_paise >= 0)',
  ];
}

/// One processed notification, without its text (ADR-0012 §3–4). Lets a
/// second or third alert for the same payment be recognised. Schema v4.
@DataClassName('CaptureFingerprintRow')
class CaptureFingerprints extends Table {
  /// Row id.
  IntColumn get id => integer().autoIncrement()();

  /// SHA-256 of the normalised notification text.
  TextColumn get textHash => text()();

  /// SHA-256 of the UPI / bank reference number.
  TextColumn get refHash => text().nullable()();

  /// SHA-256 of the Android notification key.
  TextColumn get keyHash => text().nullable()();

  /// Package that posted the notification.
  TextColumn get packageName => text()();

  /// Posting instant, microseconds since epoch UTC.
  IntColumn get postedAtUs =>
      integer().named('posted_at_us').map(const UtcMicrosConverter())();

  /// Amount read, paise.
  IntColumn get amountPaise => integer().map(const MoneyConverter())();

  /// [TxnDirection] by name.
  TextColumn get direction => textEnum<TxnDirection>()();

  /// [CaptureKind] by name.
  TextColumn get kind => textEnum<CaptureKind>()();

  /// Encoded account hint (`encodeHint`): institution, card flag, last
  /// digits.
  TextColumn get accountHint => text()();

  /// Transaction created or merged into; no foreign key, so deleting a
  /// transaction never fails on its fingerprints.
  TextColumn get transactionId => text().nullable()();

  /// [ReviewReason] by name while the transaction waits for review.
  TextColumn get reviewReason => textEnum<ReviewReason>().nullable()();

  @override
  List<String> get customConstraints => ['CHECK (amount_paise > 0)'];
}
