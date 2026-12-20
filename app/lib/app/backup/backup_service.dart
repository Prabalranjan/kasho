/// "Back up now" and "Restore from backup" (ADR-0014; phase-1e WP 1e-02).
///
/// A backup is every table of the database as JSON, encrypted with a
/// passphrase by [BackupCrypto]. Raw SQL values are copied as they are
/// stored, so money stays integer paise and dates stay ISO text, and a new
/// table is backed up without any change here.
///
/// Never in a backup: the database key and the capture queue key (both in
/// the Android Keystore, never in the database) and the settings in
/// [BackupService.deviceOnlySettings], which belong to this phone.
library;

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import '../../data/database/kasho_database.dart';
import '../kasho_settings.dart';
import 'backup_crypto.dart';

/// One table in a backup: column names and rows in that column order.
typedef BackupTable = ({List<String> columns, List<List<Object?>> rows});

/// A backup's content once decrypted and checked (ADR-0014 §plaintext).
final class BackupContent {
  /// Creates the content.
  const BackupContent({
    required this.schemaVersion,
    required this.createdAt,
    required this.schema,
    required this.tables,
    required this.settings,
  });

  /// `PRAGMA user_version` of the database it was made from.
  final int schemaVersion;

  /// When it was made, UTC ISO-8601.
  final String createdAt;

  /// The `CREATE TABLE` / `CREATE INDEX` statements of that database, used
  /// to rebuild an older schema so the normal migrations can run.
  final List<String> schema;

  /// Every table except `settings`, by name.
  final Map<String, BackupTable> tables;

  /// The `settings` rows, key → value.
  final Map<String, String> settings;

  /// The JSON object written into the file.
  Map<String, Object?> toJson() => {
    'kasho': 'backup',
    'schemaVersion': schemaVersion,
    'createdAt': createdAt,
    'schema': schema,
    'tables': {
      for (final MapEntry(:key, :value) in tables.entries)
        key: {'columns': value.columns, 'rows': value.rows},
    },
    'settings': settings,
  };

  /// Parses [toJson]'s output. Throws [BackupException] with
  /// [BackupError.damaged] for anything malformed, or
  /// [BackupError.newerVersion] for a schema newer than this app's.
  static BackupContent parse(Object? json) {
    Never damaged() => throw const BackupException(BackupError.damaged);
    if (json is! Map || json['kasho'] != 'backup') damaged();
    final version = json['schemaVersion'];
    if (version is! int || version < 1) damaged();
    if (version > KashoDatabase.latestSchemaVersion) {
      throw const BackupException(BackupError.newerVersion);
    }
    final createdAt = json['createdAt'];
    final schema = json['schema'];
    final tables = json['tables'];
    final settings = json['settings'];
    if (createdAt is! String || schema is! List || tables is! Map) damaged();
    if (settings is! Map) damaged();
    final parsedTables = <String, BackupTable>{};
    for (final MapEntry(:key, :value) in tables.entries) {
      if (key is! String || !_isName(key) || key == _settingsTable) damaged();
      if (value is! Map) damaged();
      final columns = value['columns'];
      final rows = value['rows'];
      if (columns is! List || rows is! List || columns.isEmpty) damaged();
      if (columns.any((c) => c is! String || !_isName(c))) damaged();
      final parsedRows = <List<Object?>>[];
      for (final row in rows) {
        if (row is! List || row.length != columns.length) damaged();
        if (!row.every(_isSqlValue)) damaged();
        parsedRows.add(List<Object?>.of(row));
      }
      parsedTables[key] = (
        columns: List<String>.of(columns.cast()),
        rows: parsedRows,
      );
    }
    final parsedSettings = <String, String>{};
    for (final MapEntry(:key, :value) in settings.entries) {
      if (key is! String || value is! String) damaged();
      parsedSettings[key] = value;
    }
    if (schema.any((s) => s is! String || !_isSafeDdl(s))) damaged();
    return BackupContent(
      schemaVersion: version,
      createdAt: createdAt,
      schema: List<String>.of(schema.cast()),
      tables: parsedTables,
      settings: parsedSettings,
    );
  }

  /// Table and column names are plain lower-case identifiers (tables.dart).
  static bool _isName(String name) =>
      RegExp(r'^[a-z_][a-z0-9_]*$').hasMatch(name);

  static bool _isSqlValue(Object? v) => v == null || v is int || v is String;

  /// Only plain `CREATE TABLE` / `CREATE INDEX` statements, one each, are run
  /// (in a throw-away in-memory database) when an older backup is migrated.
  static bool _isSafeDdl(String sql) =>
      RegExp(r'^CREATE (TABLE|INDEX|UNIQUE INDEX) ').hasMatch(sql) &&
      !sql.contains(';');
}

const _settingsTable = 'settings';

/// Makes and restores backups of one open database (ADR-0014).
final class BackupService {
  /// Creates the service over [db]. [now] stamps `createdAt`.
  BackupService(this.db, {required this.now, BackupCrypto? crypto})
    : crypto = crypto ?? BackupCrypto();

  /// The live database.
  final KashoDatabase db;

  /// The clock.
  final DateTime Function() now;

  /// File encryption.
  final BackupCrypto crypto;

  /// Settings that describe this phone, not the user's money: never
  /// written into a backup and kept as they are by a restore. The app lock
  /// stays as this phone has it (a lock restored onto a phone without a
  /// screen lock could never be opened).
  static const deviceOnlySettings = {KashoSettings.lockKey};

  /// The file name "Back up now" suggests for [day]:
  /// `kasho-backup-YYYY-MM-DD.kasho`.
  static String fileName(DateTime day) => 'kasho-backup-${_isoDay(day)}.kasho';

  /// Everything in [db] as backup content.
  Future<BackupContent> read() => _dump(db, createdAt: now().toUtc());

  /// An encrypted backup of everything in [db]. [managedKey]: [passphrase]
  /// is the random Password Manager secret (file version 2, ADR-0015).
  Future<Uint8List> create(String passphrase, {bool managedKey = false}) async {
    if (passphrase.length < minPassphraseLength) {
      throw ArgumentError('passphrase too short');
    }
    final content = await read();
    return crypto.seal(
      utf8.encode(jsonEncode(content.toJson())),
      passphrase,
      managedKey: managedKey,
    );
  }

  /// Replaces everything in [db] with the backup [file].
  ///
  /// The file is decrypted, parsed and (if it is from an older schema)
  /// migrated in memory first; only then are all tables replaced, in one
  /// transaction. Throws [BackupException]; [db] is then unchanged.
  Future<void> restore(Uint8List file, String passphrase) async {
    final clear = await crypto.open(file, passphrase);
    final Object? json;
    try {
      json = jsonDecode(utf8.decode(clear));
    } on FormatException {
      throw const BackupException(BackupError.damaged);
    }
    var content = BackupContent.parse(json);
    if (content.schemaVersion < KashoDatabase.latestSchemaVersion) {
      content = await _migrate(content);
    }
    await _replace(content);
  }

  Future<void> _replace(BackupContent content) async {
    final live = await _columnsOf(db);
    for (final MapEntry(:key, :value) in content.tables.entries) {
      final columns = live[key];
      if (columns == null || !value.columns.every(columns.contains)) {
        throw const BackupException(BackupError.damaged);
      }
    }
    try {
      await db.transaction(() async {
        await db.customStatement('PRAGMA defer_foreign_keys = ON');
        final kept = <String, String>{};
        for (final key in deviceOnlySettings) {
          final row = await db
              .customSelect(
                'SELECT value FROM settings WHERE key = ?',
                variables: [Variable.withString(key)],
              )
              .getSingleOrNull();
          if (row != null) kept[key] = row.read<String>('value');
        }
        for (final table in db.allTables) {
          await db.delete(table).go();
        }
        for (final MapEntry(:key, :value) in content.tables.entries) {
          final sql = _insertSql(key, value.columns);
          for (final row in value.rows) {
            await db.customStatement(sql, row);
          }
        }
        final settings = {
          for (final MapEntry(:key, :value) in content.settings.entries)
            if (!deviceOnlySettings.contains(key)) key: value,
          ...kept,
        };
        for (final MapEntry(:key, :value) in settings.entries) {
          await db.customStatement(
            'INSERT INTO settings (key, value) VALUES (?, ?)',
            [key, value],
          );
        }
      });
    } on BackupException {
      rethrow;
    } on Object {
      // A row the schema refuses (constraint, foreign key): rolled back.
      throw const BackupException(BackupError.damaged);
    }
  }

  /// Rebuilds the backup's own (older) schema in a throw-away in-memory
  /// database, lets [KashoDatabase]'s normal migrations bring it to the
  /// current version, and reads it back (architect ruling, ADR-0014).
  static Future<BackupContent> _migrate(BackupContent old) async {
    final temp = KashoDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          for (final ddl in old.schema) {
            raw.execute(ddl);
          }
          for (final MapEntry(:key, :value) in old.tables.entries) {
            final insert = raw.prepare(_insertSql(key, value.columns));
            try {
              for (final row in value.rows) {
                insert.execute(row);
              }
            } finally {
              insert.close();
            }
          }
          final insert = raw.prepare(
            'INSERT INTO settings (key, value) VALUES (?, ?)',
          );
          try {
            for (final MapEntry(:key, :value) in old.settings.entries) {
              insert.execute([key, value]);
            }
          } finally {
            insert.close();
          }
          raw.execute('PRAGMA user_version = ${old.schemaVersion}');
        },
      ),
    );
    try {
      return await _dump(
        temp,
        createdAt: DateTime.parse(old.createdAt),
        includeDeviceOnly: true,
      );
    } on Object {
      throw const BackupException(BackupError.damaged);
    } finally {
      await temp.close();
    }
  }

  /// Every read in one transaction: the backup is a consistent snapshot
  /// even while capture writes.
  static Future<BackupContent> _dump(
    GeneratedDatabase db, {
    required DateTime createdAt,
    bool includeDeviceOnly = false,
  }) => db.transaction(
    () => _dumpRows(
      db,
      createdAt: createdAt,
      includeDeviceOnly: includeDeviceOnly,
    ),
  );

  static Future<BackupContent> _dumpRows(
    GeneratedDatabase db, {
    required DateTime createdAt,
    bool includeDeviceOnly = false,
  }) async {
    final version = (await db.customSelect('PRAGMA user_version').getSingle())
        .read<int>('user_version');
    final schema = [
      for (final row
          in await db
              .customSelect(
                "SELECT sql FROM sqlite_master WHERE type IN ('table', 'index') "
                "AND sql IS NOT NULL AND name NOT LIKE 'sqlite_%' "
                'ORDER BY type DESC, name',
              )
              .get())
        row.read<String>('sql'),
    ];
    final tables = <String, BackupTable>{};
    final settings = <String, String>{};
    for (final MapEntry(key: table, value: columns) in (await _columnsOf(
      db,
    )).entries) {
      final rows = await db.customSelect('SELECT * FROM "$table"').get();
      if (table == _settingsTable) {
        for (final row in rows) {
          final key = row.read<String>('key');
          if (includeDeviceOnly || !deviceOnlySettings.contains(key)) {
            settings[key] = row.read<String>('value');
          }
        }
        continue;
      }
      tables[table] = (
        columns: columns,
        rows: [
          for (final row in rows)
            [
              for (final c in columns)
                switch (row.data[c]) {
                  final Object? v when v == null || v is int || v is String =>
                    v,
                  // No column stores anything else (tables.dart); refuse
                  // rather than write a file restore would reject.
                  final other => throw StateError(
                    'unexpected ${other.runtimeType}',
                  ),
                },
            ],
        ],
      );
    }
    return BackupContent(
      schemaVersion: version,
      createdAt: createdAt.toUtc().toIso8601String(),
      schema: schema,
      tables: tables,
      settings: settings,
    );
  }

  /// Every user table of [db] with its columns in order.
  static Future<Map<String, List<String>>> _columnsOf(
    GeneratedDatabase db,
  ) async {
    final names = [
      for (final row
          in await db
              .customSelect(
                "SELECT name FROM sqlite_master WHERE type = 'table' "
                "AND name NOT LIKE 'sqlite_%' ORDER BY name",
              )
              .get())
        row.read<String>('name'),
    ];
    return {
      for (final name in names)
        name: [
          for (final row
              in await db.customSelect('PRAGMA table_info("$name")').get())
            row.read<String>('name'),
        ],
    };
  }

  /// Table and column names are checked against the schema first.
  static String _insertSql(String table, List<String> columns) =>
      'INSERT INTO "$table" (${columns.map((c) => '"$c"').join(', ')}) '
      'VALUES (${List.filled(columns.length, '?').join(', ')})';

  static String _isoDay(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}
