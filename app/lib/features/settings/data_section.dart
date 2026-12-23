/// Settings → Security: "Back up now" and "Restore from backup"; Settings →
/// Data: "Export payments (CSV)" (phase-1e WP 1e-02, 1e-05; ADR-0014/0015).
///
/// Passphrases and file contents are never logged; failures log only their
/// type.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/backup/backup_crypto.dart';
import '../../app/backup/backup_key.dart';
import '../../app/backup/backup_service.dart';
import '../../app/backup/csv_export.dart';
import '../../app/kasho_services.dart';
import '../../app/theme/kasho_tokens.dart';
import '../../platform/document_bridge.dart';
import '../../platform/phone_features.dart';
import '../common/components/components.dart';
import '../common/components/pop_message.dart';

/// A titled group of rows with a note under it.
Widget _section(
  BuildContext context,
  String title,
  List<Widget> rows,
  String note,
) {
  final t = KashoTokens.of(context);
  return Padding(
    padding: const EdgeInsets.only(top: KashoTokens.s8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(title),
        const SizedBox(height: KashoTokens.s3),
        GroupedList(children: rows),
        const SizedBox(height: KashoTokens.s2),
        Text(note, style: KashoType.caption.copyWith(color: t.textTertiary)),
      ],
    ),
  );
}

/// The backup and restore rows (Settings → Security).
class BackupSection extends StatelessWidget {
  /// Creates the rows.
  const BackupSection({
    required this.services,
    required this.documents,
    required this.keys,
    required this.now,
    this.onRestored,
    super.key,
  });

  /// The open database.
  final KashoServices services;

  /// The phone's file picker.
  final DocumentBridge documents;

  /// The backup secret and the phone's unlock (ADR-0015).
  final BackupKeyManager keys;

  /// The clock (backup date, file names).
  final DateTime Function() now;

  /// Everything was replaced by a backup: the app must reopen; no restore
  /// row when null.
  final VoidCallback? onRestored;

  Future<void> _backUp(BuildContext context) async {
    final saved = await showKashoSheet<bool>(
      context: context,
      builder: (_) => _BackupSheet(
        service: BackupService(services.db, now: now),
        documents: documents,
        keys: keys,
        fileName: BackupService.fileName(now()),
      ),
    );
    if ((saved ?? false) && context.mounted) {
      showPopMessage(context, 'Backup saved');
    }
  }

  /// Shows the backup key behind the phone's unlock (backlog B-160), so the
  /// typed recovery path of ADR-0015 works without Password Manager.
  Future<void> _showRecovery(BuildContext context) async {
    if (!await keys.confirmOwner(
      'Confirm it’s you to see your recovery '
      'password',
    )) {
      if (context.mounted) showPopMessage(context, 'Not confirmed');
      return;
    }
    String? secret;
    try {
      secret =
          await keys.cachedSecret() ?? await keys.secretFromPasswordManager();
    } on BackupKeyCancelled {
      return; // The user closed the picker: nothing to show.
    }
    if (!context.mounted) return;
    await showKashoSheet<void>(
      context: context,
      builder: (_) => _RecoverySheet(secret: secret),
    );
  }

  Future<void> _restore(BuildContext context, VoidCallback done) async {
    final replace = await showKashoSheet<bool>(
      context: context,
      builder: (_) => const _ReplaceSheet(),
    );
    if (!(replace ?? false) || !context.mounted) return;
    if (await restoreFromBackup(
      context,
      services,
      documents,
      keys: keys,
      now: now,
    )) {
      done();
    }
  }

  @override
  Widget build(BuildContext context) {
    final restored = onRestored;
    return _section(
      context,
      'Backup and restore',
      [
        DetailRow(
          key: const Key('backup-now'),
          leading: LucideIcons300.hardDriveDownload,
          label: 'Back up now',
          caption: 'One encrypted file, saved where you choose',
          onTap: () => _backUp(context),
        ),
        if (hasAndroidFeatures)
          DetailRow(
            key: const Key('backup-recovery'),
            leading: LucideIcons300.keyRound,
            label: 'Recovery password',
            caption: 'To open a backup without Password Manager',
            onTap: () => _showRecovery(context),
          ),
        if (restored != null)
          DetailRow(
            key: const Key('backup-restore'),
            leading: LucideIcons300.hardDriveUpload,
            label: 'Restore from backup',
            caption: 'Replaces everything on this phone',
            onTap: () => _restore(context, restored),
          ),
      ],
      hasAndroidFeatures
          ? 'No password to remember: the key lives in your Google Password '
                'Manager, behind your phone’s unlock.'
          : 'You choose a password for each backup. Kasho can’t recover it, '
                'so keep it somewhere safe.',
    );
  }
}

/// The export row (Settings → Data).
class DataSection extends StatelessWidget {
  /// Creates the rows.
  const DataSection({
    required this.services,
    required this.documents,
    required this.now,
    super.key,
  });

  /// The open database.
  final KashoServices services;

  /// The phone's file picker.
  final DocumentBridge documents;

  /// The clock (file names).
  final DateTime Function() now;

  Future<void> _export(BuildContext context) async {
    final saved = await showKashoSheet<bool>(
      context: context,
      builder: (_) => _CsvSheet(
        services: services,
        documents: documents,
        fileName: paymentsCsvFileName(now()),
      ),
    );
    if ((saved ?? false) && context.mounted) {
      showPopMessage(context, 'Payments exported');
    }
  }

  @override
  Widget build(BuildContext context) => _section(context, 'Export', [
    DetailRow(
      key: const Key('export-csv'),
      leading: LucideIcons300.sheet,
      label: 'Export payments (CSV)',
      caption: 'For a spreadsheet; not encrypted',
      onTap: () => _export(context),
    ),
  ], 'Every entry with its date, amount, account, payee and category.');
}

/// Picks a backup file, finds its key (Password Manager secret for a
/// version 2 file, typed password for version 1; ADR-0015) and replaces
/// everything in [services]' database with it (ADR-0014). True once restored; false if
/// the user stopped or it failed (then nothing was changed and the user
/// was told why). Used by Settings → Data and the first setup screen.
Future<bool> restoreFromBackup(
  BuildContext context,
  KashoServices services,
  DocumentBridge documents, {
  required BackupKeyManager keys,
  required DateTime Function() now,
}) async {
  final Uint8List? file;
  try {
    file = await documents.openDocument();
  } on Object catch (e) {
    debugPrint('Opening a backup failed: ${e.runtimeType}');
    if (context.mounted) showPopMessage(context, 'Couldn’t read that file');
    return false;
  }
  if (file == null || !context.mounted) return false;
  // Set the moment the data was replaced, even if the sheet is gone by then.
  var replaced = false;
  final done = await showKashoSheet<bool>(
    context: context,
    enableDrag: false,
    builder: (_) => _RestoreSheet(
      service: BackupService(services.db, now: now),
      file: file!,
      keys: keys,
      onReplaced: () => replaced = true,
    ),
  );
  if (!(done ?? false) && !replaced) return false;
  if (context.mounted) showPopMessage(context, 'Backup restored');
  return true;
}

/// What to tell the user for [error]; nothing was changed in every case.
@visibleForTesting
String backupErrorText(BackupError error) => switch (error) {
  BackupError.wrongPassphrase =>
    'That key or password doesn’t open this backup. Nothing was changed.',
  BackupError.damaged =>
    'This backup file is damaged or incomplete. Nothing was changed.',
  BackupError.notABackup =>
    'That isn’t a Kasho backup file. Nothing was changed.',
  BackupError.newerVersion =>
    'This backup is from a newer Kasho. Update Kasho, then try again. '
        'Nothing was changed.',
};

const _notYou = 'Your phone didn’t confirm it’s you.';

class _BackupSheet extends StatefulWidget {
  const _BackupSheet({
    required this.service,
    required this.documents,
    required this.keys,
    required this.fileName,
  });

  final BackupService service;
  final DocumentBridge documents;
  final BackupKeyManager keys;
  final String fileName;

  @override
  State<_BackupSheet> createState() => _BackupSheetState();
}

class _BackupSheetState extends State<_BackupSheet> {
  final _first = TextEditingController();
  final _second = TextEditingController();
  bool _busy = false;

  /// The phone can't keep the backup key: a typed password instead.
  bool _typed = !hasAndroidFeatures;
  String? _error;

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  String? get _problem {
    if (_first.text.length < minPassphraseLength) {
      return 'Use at least $minPassphraseLength characters.';
    }
    if (_first.text != _second.text) return 'The two don’t match.';
    return null;
  }

  Future<void> _write(Uint8List bytes) async {
    final saved = await widget.documents.createDocument(
      widget.fileName,
      'application/octet-stream',
      bytes,
    );
    if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
      Navigator.pop(context, saved);
    }
  }

  Future<void> _save() async {
    if (_typed) {
      final problem = _problem;
      if (problem != null) {
        setState(() => _error = problem);
        return;
      }
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_typed) {
        await _write(await widget.service.create(_first.text));
        return;
      }
      if (!await widget.keys.confirmOwner(
        'Confirm it’s you to back up Kasho',
      )) {
        if (mounted) {
          setState(() {
            _busy = false;
            _error = '$_notYou Nothing was saved.';
          });
        }
        return;
      }
      final secret = await widget.keys.secretForBackup();
      if (secret == null) {
        if (mounted) setState(() => _busy = false);
        if (mounted) setState(() => _typed = true);
        return;
      }
      await _write(await widget.service.create(secret, managedKey: true));
    } on BackupKeyCancelled {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = BackupKeyCancelled.message;
        });
      }
    } on Object catch (e) {
      debugPrint('Backup failed: ${e.runtimeType}');
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Couldn’t save the backup. Try another place.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final error = _error;
    return KashoSheet(
      title: 'Back up now',
      action: PrimaryButton(
        key: const Key('backup-save'),
        label: 'Choose where to save',
        busy: _busy,
        onPressed: _busy ? null : _save,
      ),
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!_typed) ...[
              Text(
                'Kasho makes a secret key and keeps it in your Google '
                'Password Manager. Your phone’s unlock protects it, so '
                'there’s no password to remember.',
                style: KashoType.body.copyWith(color: t.textSecondary),
              ),
              if (error != null) ...[
                const SizedBox(height: KashoTokens.s3),
                Text(
                  error,
                  key: const Key('backup-error'),
                  style: KashoType.caption.copyWith(color: t.attention),
                ),
              ],
            ] else ...[
              Text(
                hasAndroidFeatures
                    ? 'Your phone can’t save the backup key. Choose a password '
                          'instead.'
                    : 'Choose a password for this backup. You need it to '
                          'restore, and Kasho can’t recover it.',
                key: const Key('backup-typed-note'),
                style: KashoType.body.copyWith(color: t.textSecondary),
              ),
              const SizedBox(height: KashoTokens.s4),
              KashoTextField(
                key: const Key('backup-pass-1'),
                controller: _first,
                label: 'Password',
                obscureText: true,
                autofocus: true,
              ),
              const SizedBox(height: KashoTokens.s3),
              KashoTextField(
                key: const Key('backup-pass-2'),
                controller: _second,
                label: 'Type it again',
                obscureText: true,
                error: error,
                onSubmitted: (_) => _save(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RestoreSheet extends StatefulWidget {
  const _RestoreSheet({
    required this.service,
    required this.file,
    required this.keys,
    required this.onReplaced,
  });

  final VoidCallback onReplaced;
  final BackupService service;
  final BackupKeyManager keys;
  final Uint8List file;

  @override
  State<_RestoreSheet> createState() => _RestoreSheetState();
}

class _RestoreSheetState extends State<_RestoreSheet> {
  final _pass = TextEditingController();
  bool _busy = false;

  /// Typing a password: a version 1 file, or the recovery password.
  late bool _typed =
      !hasAndroidFeatures ||
      BackupCrypto.versionOf(widget.file) != backupFormatManagedKey;

  /// A version 2 file's key isn't in Password Manager on this phone.
  bool _missing = false;
  String? _error;

  @override
  void dispose() {
    _pass.dispose();
    super.dispose();
  }

  /// Restores a version 2 file; false when no key could be found.
  Future<bool> _restoreManaged() async {
    final cached = await widget.keys.cachedSecret();
    if (cached != null) {
      try {
        await widget.service.restore(widget.file, cached);
        return true;
      } on BackupException catch (e) {
        if (e.error != BackupError.wrongPassphrase) rethrow;
      }
    }
    final secret = await widget.keys.secretFromPasswordManager();
    if (secret == null) return false;
    await widget.service.restore(widget.file, secret);
    await widget.keys.remember(secret);
    return true;
  }

  Future<void> _restore() async {
    if (_typed && _pass.text.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
      _missing = false;
    });
    String? error;
    var found = true;
    try {
      if (!await widget.keys.confirmOwner(
        'Confirm it’s you to restore a backup',
      )) {
        error = '$_notYou Nothing was changed.';
      } else if (_typed) {
        final managed =
            BackupCrypto.versionOf(widget.file) == backupFormatManagedKey;
        // The recovery password is shown in groups of four (B-160); the key
        // itself never holds a space.
        final pass = managed ? recoveryKeyFrom(_pass.text) : _pass.text;
        await widget.service.restore(widget.file, pass);
        // A version 2 file opened with its recovery password: keep that key,
        // so the next backup reuses it instead of making a new one.
        if (managed) await widget.keys.remember(pass);
        widget.onReplaced();
      } else if (await _restoreManaged()) {
        widget.onReplaced();
      } else {
        found = false;
      }
    } on BackupKeyCancelled {
      error = BackupKeyCancelled.message;
    } on BackupException catch (e) {
      error = backupErrorText(e.error);
    } on Object catch (e) {
      debugPrint('Restore failed: ${e.runtimeType}');
      error = 'Couldn’t restore this backup. Nothing was changed.';
    }
    if (!mounted) return;
    if (error == null && found) {
      if (ModalRoute.of(context)?.isCurrent ?? false) {
        Navigator.pop(context, true);
      }
    } else {
      setState(() {
        _busy = false;
        _error = error;
        _missing = !found;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final error = _error;
    return PopScope(
      canPop: !_busy,
      child: KashoSheet(
        title: 'Restore from backup',
        action: PrimaryButton(
          key: const Key('restore-go'),
          label: 'Restore',
          busy: _busy,
          onPressed: _busy ? null : _restore,
        ),
        secondary: _missing
            ? QuietButton(
                key: const Key('restore-recovery'),
                label: 'Enter recovery password',
                onPressed: () => setState(() {
                  _typed = true;
                  _missing = false;
                }),
              )
            : null,
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_typed) ...[
                Text(
                  _missing || BackupCrypto.versionOf(widget.file) == 2
                      ? 'Type the recovery password for this backup.'
                      : 'Type the password you chose when you made this backup.',
                  style: KashoType.body.copyWith(color: t.textSecondary),
                ),
                const SizedBox(height: KashoTokens.s4),
                KashoTextField(
                  key: const Key('restore-pass'),
                  controller: _pass,
                  label: 'Password',
                  obscureText: true,
                  autofocus: true,
                  error: error,
                  onSubmitted: (_) => _restore(),
                ),
              ] else ...[
                Text(
                  _missing
                      ? 'This backup is protected by the Google account that '
                            'made it. Sign in to that Google account on this '
                            'phone (Settings → Passwords), then try again.'
                      : 'This backup’s key is in your Google Password Manager. '
                            'Kasho will ask your phone to confirm it’s you, '
                            'then you pick “Kasho backup”.',
                  key: const Key('restore-note'),
                  style: KashoType.body.copyWith(
                    color: _missing ? t.attention : t.textSecondary,
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: KashoTokens.s3),
                  Text(
                    error,
                    key: const Key('restore-error'),
                    style: KashoType.caption.copyWith(color: t.attention),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// [secret] in groups of four, for writing down (B-160).
String groupedRecoveryKey(String secret) => [
  for (var i = 0; i < secret.length; i += 4)
    secret.substring(i, i + 4 > secret.length ? secret.length : i + 4),
].join(' ');

/// What the user typed for a recovery password, without the spaces and
/// line breaks it was shown or written with.
String recoveryKeyFrom(String typed) => typed.replaceAll(RegExp(r'\s'), '');

class _RecoverySheet extends StatelessWidget {
  const _RecoverySheet({required this.secret});

  final String? secret;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final shown = secret;
    return KashoSheet(
      title: 'Recovery password',
      action: PrimaryButton(
        key: const Key('recovery-done'),
        label: 'Done',
        onPressed: () => Navigator.of(context).pop(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (shown == null)
            Text(
              'No backup key yet. It appears here after your first backup.',
              key: const Key('recovery-none'),
              style: KashoType.body.copyWith(color: t.textSecondary),
            )
          else ...[
            Text(
              'Write this down and keep it somewhere safe. With it, a '
              'backup opens on any phone, even without Password Manager. '
              'Anyone who has it and your backup file can read your data.',
              style: KashoType.body.copyWith(color: t.textSecondary),
            ),
            const SizedBox(height: KashoTokens.s4),
            Text(
              groupedRecoveryKey(shown),
              key: const Key('recovery-key'),
              // Tabular figures and Inter's disambiguation set, so l/I/1
              // and O/0 are told apart when written down.
              style: KashoType.amount.copyWith(
                color: t.textPrimary,
                height: 1.6,
                letterSpacing: 1,
                fontFeatures: const [
                  FontFeature.tabularFigures(),
                  FontFeature.enable('ss02'),
                ],
              ),
            ),
            const SizedBox(height: KashoTokens.s3),
            Text(
              'Spaces don’t matter when you type it. Capitals do.',
              style: KashoType.caption.copyWith(color: t.textTertiary),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReplaceSheet extends StatelessWidget {
  const _ReplaceSheet();

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return KashoSheet(
      title: 'Replace everything?',
      action: HoldToConfirm(
        key: const Key('restore-hold'),
        label: 'Hold to choose a backup',
        holdingLabel: 'Keep holding',
        onConfirmed: () => Navigator.pop(context, true),
      ),
      secondary: QuietButton(
        key: const Key('restore-cancel'),
        label: 'Keep my data',
        onPressed: () => Navigator.pop(context, false),
      ),
      child: Text(
        'Every account, bill, goal, entry and setting on this phone is '
        'replaced by the backup. If the passphrase is wrong or the file is '
        'damaged, nothing changes.',
        style: KashoType.body.copyWith(color: t.textSecondary),
      ),
    );
  }
}

class _CsvSheet extends StatefulWidget {
  const _CsvSheet({
    required this.services,
    required this.documents,
    required this.fileName,
  });

  final KashoServices services;
  final DocumentBridge documents;
  final String fileName;

  @override
  State<_CsvSheet> createState() => _CsvSheetState();
}

class _CsvSheetState extends State<_CsvSheet> {
  bool _busy = false;
  String? _error;

  Future<void> _export() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final s = widget.services;
      final csv = await exportPaymentsCsv(
        transactions: s.transactions,
        accounts: s.accounts,
        payeeCategories: await s.settings.payeeCategories(),
      );
      final saved = await widget.documents.createDocument(
        widget.fileName,
        'text/csv',
        Uint8List.fromList(utf8.encode(csv)),
      );
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
        Navigator.pop(context, saved);
      }
    } on Object catch (e) {
      debugPrint('Export failed: ${e.runtimeType}');
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Couldn’t save the file. Try another place.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final error = _error;
    return KashoSheet(
      title: 'Export payments',
      action: PrimaryButton(
        key: const Key('export-go'),
        label: 'Choose where to save',
        busy: _busy,
        onPressed: _busy ? null : _export,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'This file is not encrypted.',
            key: const Key('export-warning'),
            style: KashoType.headline.copyWith(color: t.attention),
          ),
          const SizedBox(height: KashoTokens.s2),
          Text(
            'Anyone who opens it can read your payments. Keep it somewhere '
            'private, or use “Back up now” for a copy only you can open.',
            style: KashoType.body.copyWith(color: t.textSecondary),
          ),
          if (error != null) ...[
            const SizedBox(height: KashoTokens.s3),
            Text(error, style: KashoType.caption.copyWith(color: t.attention)),
          ],
        ],
      ),
    );
  }
}
