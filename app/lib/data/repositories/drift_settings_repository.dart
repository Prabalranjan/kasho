import '../../domain/repositories.dart';
import '../database/kasho_database.dart';

/// Drift implementation of [SettingsRepository].
final class DriftSettingsRepository implements SettingsRepository {
  /// Creates the repository on [db].
  DriftSettingsRepository(this._db);

  final KashoDatabase _db;

  @override
  Future<String?> read(String key) async {
    final row = await (_db.select(
      _db.settings,
    )..where((s) => s.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  /// Writes [value] under [key], replacing any previous value.
  @override
  Future<void> write(String key, String value) => _db
      .into(_db.settings)
      .insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));
}
