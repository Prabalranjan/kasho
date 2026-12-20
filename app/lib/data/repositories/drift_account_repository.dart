import 'package:drift/drift.dart';

import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../../domain/ledger/ledger.dart';
import '../../domain/repositories.dart';
import '../database/converters.dart';
import '../database/kasho_database.dart';
import '../mappers.dart';

/// Drift implementation of [AccountRepository].
final class DriftAccountRepository implements AccountRepository {
  /// Creates the repository on [db].
  DriftAccountRepository(this._db);

  final KashoDatabase _db;

  SimpleSelectStatement<$AccountsTable, AccountRow> _query() =>
      _db.select(_db.accounts)..orderBy([
        (a) => OrderingTerm.asc(a.openedOn),
        (a) => OrderingTerm.asc(a.id),
      ]);

  @override
  Future<List<Account>> all() async => [
    for (final row in await _query().get()) row.toDomain(),
  ];

  @override
  Stream<List<Account>> watchAll() =>
      _query().watch().map((rows) => [for (final row in rows) row.toDomain()]);

  /// Inserts [account], or updates every column of the existing row with the
  /// same id. Uses `ON CONFLICT DO UPDATE` (never `INSERT OR REPLACE`, which
  /// would delete the row and break transactions that reference it).
  @override
  Future<void> upsert(Account account) =>
      _db.into(_db.accounts).insertOnConflictUpdate(account.toCompanion());

  /// Sums in SQL, so the cost does not grow with history held in Dart.
  /// Ignored transactions never count; transactions dated before an
  /// account's `openedOn` are history already inside its opening balance.
  @override
  Future<Map<String, Money>> balancesAt(CalendarDate day) async {
    final iso = const CalendarDateConverter().toSql(day);
    final rows = await _db
        .customSelect(
          'SELECT t.account_id AS id, SUM(CASE WHEN t.direction = ? '
          'THEN t.amount_paise ELSE -t.amount_paise END) AS net '
          'FROM transactions t JOIN accounts a ON a.id = t.account_id '
          'WHERE t.status <> ? AND t.date < ? AND t.date >= a.opened_on '
          'GROUP BY t.account_id',
          variables: [
            Variable.withString(TxnDirection.credit.name),
            Variable.withString(TxnStatus.ignored.name),
            Variable.withString(iso),
          ],
          readsFrom: {_db.transactions, _db.accounts},
        )
        .get();
    final net = {
      for (final r in rows)
        r.read<String>('id'): Money.paise(r.read<int>('net')),
    };
    return {
      for (final a in await all())
        if (a.openedOn.isBefore(day))
          a.id: a.kind == AccountKind.creditCard
              ? a.openingBalance - (net[a.id] ?? Money.zero)
              : a.openingBalance + (net[a.id] ?? Money.zero),
    };
  }
}
