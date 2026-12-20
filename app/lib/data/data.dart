/// Data layer: Drift on encrypted SQLite (ADR-0003).
///
/// Implements every interface in `domain/repositories.dart`.
library;

export 'database/kasho_database.dart'
    show KashoDatabase, UnsupportedSchemaVersion;
export 'database/open_database.dart';
export 'repositories/drift_account_repository.dart';
export 'repositories/drift_capture_repository.dart';
export 'repositories/drift_cycle_close_repository.dart';
export 'repositories/drift_daily_snapshot_repository.dart';
export 'repositories/drift_fixed_cost_repository.dart';
export 'repositories/drift_goal_repository.dart';
export 'repositories/drift_settings_repository.dart';
export 'repositories/drift_transaction_repository.dart';
export 'security/database_key.dart';
export 'security/secure_storage_key_store.dart';
