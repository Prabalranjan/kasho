/// App root: opens the encrypted database, then shows setup or home.
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/calendar_date.dart';
import '../core/money.dart';
import '../data/data.dart';
import '../domain/ledger/ledger.dart';
import '../features/common/components/components.dart';
import '../features/common/components/pop_message.dart';
import '../features/home/home_screen.dart';
import '../features/home/lively_wash.dart';
import '../features/lock/lock_screen.dart';
import '../features/onboarding/companion/companion_setup.dart';
import '../features/plan/plan_sheet.dart';
import '../features/settings/data_section.dart';
import '../features/settings/settings_screen.dart';
import '../platform/backup_key_bridge.dart';
import '../platform/device_auth.dart';
import '../platform/document_bridge.dart';
import '../platform/phone_features.dart';
import '../platform/widget_bridge.dart';
import 'amount_privacy.dart';
import 'appearance.dart';
import 'backup/backup_key.dart';
import 'capture/capture_module.dart';
import 'capture/capture_settings.dart';
import 'capture/first_payment_guide.dart';
import 'demo/demo_seed.dart';
import 'home_controller.dart';
import 'kasho_services.dart';
import 'kasho_settings.dart';
import 'onboarding.dart';
import 'security/app_lock.dart';
import 'settings_controller.dart';
import 'theme/kasho_motion.dart';
import 'theme/kasho_theme.dart';
import 'theme/kasho_tokens.dart';
import 'widgets/home_widget_publisher.dart';

/// Root widget of the Kasho app: opens the encrypted database (ADR-0003)
/// and routes to setup or home (BLUEPRINT §6).
class KashoApp extends StatefulWidget {
  /// Creates the app. [openDatabase] and [today] are injectable for tests.
  const KashoApp({
    this.openDatabase = openKashoDatabase,
    this.deleteDatabase = deleteKashoDatabase,
    this.today,
    this.deviceAuth,
    this.documents = const MethodChannelDocumentBridge(),
    this.backupKeyBridge = const MethodChannelBackupKeyBridge(),
    this.now = DateTime.now,
    this.lockStopwatch = Stopwatch.new,
    this.seedWhenEmpty,
    this.firstPaymentGuide = true,
    super.key,
  });

  /// Shows the first-payment guide on home (CEO 2026-12-21). Off in the
  /// demo build and in tests of other flows that open home.
  final bool firstPaymentGuide;

  /// Fills an empty install before setup would show: the Kasho Demo build
  /// passes `seedDemo` (WP 1f-01). Null in the real app.
  final Future<void> Function(KashoServices services)? seedWhenEmpty;

  /// The phone's unlock for "Lock Kasho"; `local_auth` when null.
  final DeviceAuth? deviceAuth;

  /// Backup files and `FLAG_SECURE` (WP 1e-02).
  final DocumentBridge documents;

  /// Where the passwordless backup secret is kept (WP 1e-05).
  final BackupKeyBridge backupKeyBridge;

  /// The clock for backups and file names.
  final DateTime Function() now;

  /// The monotonic stopwatch that times the app lock's time away.
  final Stopwatch Function() lockStopwatch;

  /// Opens the (encrypted, on-device) database.
  final KashoDatabase Function() openDatabase;

  /// Deletes the closed database's file ("Erase all data", WP 1b-UI-06).
  final Future<void> Function() deleteDatabase;

  /// Today's date; defaults to the device clock.
  final CalendarDate Function()? today;

  @override
  State<KashoApp> createState() => _KashoAppState();
}

class _KashoAppState extends State<KashoApp> {
  final _appearance = Appearance();

  @override
  void dispose() {
    _appearance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _appearance,
    builder: (context, _) => MaterialApp(
      title: 'Kasho',
      debugShowCheckedModeBanner: false,
      // Dark-first design; System, Light or Dark from Settings
      // (ui-direction v3 §11). A switch lerps every token (backgrounds,
      // glass, hairlines, text, accent) together; instant when animations
      // are removed.
      theme: KashoTheme.light,
      darkTheme: KashoTheme.dark,
      themeMode: switch (_appearance.mode) {
        AppearanceMode.system => ThemeMode.system,
        AppearanceMode.light => ThemeMode.light,
        AppearanceMode.dark => ThemeMode.dark,
      },
      themeAnimationDuration: KashoMotion.platform().theme,
      themeAnimationCurve: Curves.easeInOut,
      // Inside the animated theme: the bars follow the mode the app shows
      // (Light on a dark phone gets dark icons), the navigation bar's
      // colour cross-fading with the background.
      // Lively lays the day's tint over every screen (CEO 2026-12-18).
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        key: const Key('system-bars'),
        value: KashoTheme.systemBars(Theme.of(context)),
        child: LivelyWash(
          appearance: _appearance,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
      home: _Root(
        openDatabase: widget.openDatabase,
        deleteDatabase: widget.deleteDatabase,
        today: widget.today,
        appearance: _appearance,
        deviceAuth: widget.deviceAuth,
        documents: widget.documents,
        backupKeyBridge: widget.backupKeyBridge,
        now: widget.now,
        lockStopwatch: widget.lockStopwatch,
        seedWhenEmpty: widget.seedWhenEmpty,
        firstPaymentGuide: widget.firstPaymentGuide,
      ),
    ),
  );
}

class _Root extends StatefulWidget {
  const _Root({
    required this.openDatabase,
    required this.deleteDatabase,
    required this.appearance,
    required this.documents,
    required this.backupKeyBridge,
    required this.now,
    required this.lockStopwatch,
    this.deviceAuth,
    this.today,
    this.seedWhenEmpty,
    this.firstPaymentGuide = true,
  });

  final bool firstPaymentGuide;
  final Future<void> Function(KashoServices services)? seedWhenEmpty;
  final Appearance appearance;
  final DeviceAuth? deviceAuth;
  final DocumentBridge documents;
  final BackupKeyBridge backupKeyBridge;
  final DateTime Function() now;
  final Stopwatch Function() lockStopwatch;

  final KashoDatabase Function() openDatabase;
  final Future<void> Function() deleteDatabase;
  final CalendarDate Function()? today;

  @override
  State<_Root> createState() => _RootState();
}

sealed class _Stage {
  const _Stage();
}

final class _Starting extends _Stage {
  const _Starting();
}

final class _NeedsSetup extends _Stage {
  const _NeedsSetup();
}

final class _Ready extends _Stage {
  const _Ready(this.home, this.accounts, this.privacy);
  final HomeController home;
  final List<Account> accounts;
  final AmountPrivacy privacy;
}

final class _Broken extends _Stage {
  const _Broken();
}

/// "Erase all data" could neither wipe the tables nor delete the file: the
/// data is still there, and the user must be told so.
final class _ResetFailed extends _Stage {
  const _ResetFailed();
}

class _RootState extends State<_Root> with WidgetsBindingObserver {
  KashoServices? _servicesOrNull;
  _Stage _stage = const _Starting();

  /// Automatic tracking over the open database (ADR-0012), started once
  /// home is ready; `null` before that and after "Erase all data".
  CaptureModule? _capture;
  StreamSubscription<void>? _captureChanges;
  StreamSubscription<void>? _captureElsewhere;

  /// The home-screen widgets (CEO 2026-12-21), following home.
  static const _widgetBridge = MethodChannelHomeWidgetBridge();
  HomeWidgetPublisher? _widgets;

  /// Bumped when a widget's "+ Add spend" opened Kasho: home opens the add
  /// sheet.
  final _addSpendRequests = ValueNotifier<int>(0);

  /// Asks the widgets what opened the app, if anything.
  Future<void> _takeWidgetAction() async {
    final action = await _widgetBridge.takeLaunchAction();
    if (action == 'add_spend' && mounted) _addSpendRequests.value++;
  }

  /// "Lock Kasho" (WP 1e-02): while locked only the lock screen is built.
  late final AppLock _lock = AppLock(
    auth: widget.deviceAuth ?? LocalDeviceAuth(),
    setSecure: widget.documents.setSecure,
    newStopwatch: widget.lockStopwatch,
  );

  /// Passwordless backups (ADR-0015), behind the same phone unlock.
  late final BackupKeyManager _backupKeys = BackupKeyManager(
    auth: widget.deviceAuth ?? LocalDeviceAuth(),
    bridge: widget.backupKeyBridge,
  );

  /// Pickers Kasho opens itself are not time away from the app.
  late final DocumentBridge _documents = _PickerAwareDocuments(
    widget.documents,
    _lock,
  );

  /// The lock read its stored choice (cold start, or after an erase).
  bool _lockStarted = false;

  KashoServices get _services =>
      _servicesOrNull ??= KashoServices(widget.openDatabase());

  CalendarDate _today() =>
      (widget.today ?? () => CalendarDate.fromDateTime(DateTime.now()))();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _lock.paused();
    }
    if (state != AppLifecycleState.resumed) return;
    // Away 60 s or more with the lock on: close every sheet and page, so
    // nothing of them is kept behind the lock screen.
    if (_lock.resumed() && mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
    // Alerts queued while Kasho was in the background (ADR-0012 §2).
    _runCapture();
    unawaited(_takeWidgetAction());
  }

  /// Starts automatic tracking once per database: drains the queue now,
  /// keeps listening while the app is open, and refreshes home whenever a
  /// capture changes the ledger. Capture problems never block home.
  void _startCapture() {
    if (_capture != null) return;
    final capture = _capture = CaptureModule.of(_services);
    void refresh() {
      if (_stage case _Ready(:final home)) unawaited(home.refresh());
    }

    _captureChanges = capture.service.changes.listen((_) => refresh());
    _captureElsewhere = capture.service.elsewhere.listen((_) => refresh());
    _runCapture();
  }

  /// (Re)starts capture: `start` is safe to repeat, so a start that failed
  /// (no live signal yet) is retried on the next resume.
  void _runCapture() {
    final capture = _capture;
    if (capture == null) return;
    unawaited(
      capture.start().catchError((Object e) {
        debugPrint('Capture start failed: ${e.runtimeType}');
      }),
    );
  }

  /// Home's Refresh button: re-reads alerts still in the shade and saves
  /// the missed ones (the `changes` stream then refreshes home).
  Future<int?> _refreshPayments() async {
    // An iPhone has no alerts to read: only today's numbers refresh.
    if (!hasAndroidFeatures) return 0;
    final capture = _capture;
    if (capture == null) return null;
    final result = await capture.service.refresh();
    return result?.saved;
  }

  /// "Your plan" (ADR-0013): home shows the new limit at once.
  Future<void> _editPlan(HomeController home, AmountPrivacy privacy) async {
    final change = await openPlanSheet(
      context,
      _services,
      today: widget.today,
      maskAmounts: privacy.hidden,
    );
    if (change != null) await home.refresh();
  }

  /// Stops listening; the module goes away with its database.
  Future<void> _stopCapture() async {
    final capture = _capture;
    _capture = null;
    await _captureChanges?.cancel();
    _captureChanges = null;
    await _captureElsewhere?.cancel();
    _captureElsewhere = null;
    await capture?.stop();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _lock.dispose();
    _widgets?.stop();
    _addSpendRequests.dispose();
    unawaited(_stopCapture());
    widget.appearance.follow(null, null);
    if (_stage case _Ready(:final home, :final privacy)) {
      home.dispose();
      privacy.dispose();
    }
    _servicesOrNull?.db.close();
    super.dispose();
  }

  Future<void> _start() async {
    try {
      final settings = _services.settings;
      widget.appearance.attach(
        await settings.appearance(),
        settings.setAppearance,
      );
      widget.appearance.attachLively(
        await settings.lively(),
        settings.setLively,
      );
      if (!_lockStarted) {
        _lockStarted = true;
        await _lock.start(
          enabled: await settings.lockEnabled(),
          save: settings.setLockEnabled,
        );
      }
      var profile = await settings.load();
      final seed = widget.seedWhenEmpty;
      if (profile == null && seed != null) {
        await seed(_services);
        profile = await settings.load();
      }
      if (!mounted) return;
      if (profile == null) {
        setState(() => _stage = const _NeedsSetup());
      } else {
        await _open(profile);
      }
    } on Object catch (e) {
      debugPrint('Kasho start failed: ${e.runtimeType}');
      if (mounted) setState(() => _stage = const _Broken());
    }
  }

  Future<void> _open(KashoProfile profile) async {
    try {
      final accounts = [
        for (final a in await _services.accounts.all())
          if (!a.isArchived) a,
      ];
      final settings = _services.settings;
      final privacy = AmountPrivacy(
        hidden: await settings.hideAmounts(),
        save: settings.setHideAmounts,
      );
      final home = _services.home(profile, today: widget.today);
      if (!mounted) {
        home.dispose();
        return;
      }
      setState(() => _stage = _Ready(home, accounts, privacy));
      widget.appearance.follow(home, privacy);
      (_widgets ??= HomeWidgetPublisher(
        bridge: _widgetBridge,
        settings: _services.settings,
      )).follow(home);
      unawaited(_takeWidgetAction());
      _startCapture();
    } on Object catch (e) {
      debugPrint('Kasho open failed: ${e.runtimeType}');
      if (mounted) setState(() => _stage = const _Broken());
    }
  }

  /// After the companion setup: open home, then record the rough amount
  /// already spent today (CEO decision: ask, then auto-track).
  Future<void> _setupDone(KashoProfile profile, Money spentToday) async {
    final finished = DateTime.now();
    try {
      // Setup asked for balances as they are now (and for today's rough
      // spend), so alerts posted before this moment are already counted.
      await CaptureModule.of(_services).settings.setSince(finished);
      // B-26: a captured spend timed before this is in setup's numbers.
      await _services.settings.setSetupFinishedAt(finished);
      // CEO 2026-12-21: guide the new user to turn on tracking, then to a
      // first payment Kasho learns from.
      await CaptureModule.of(_services).settings
          .setFirstPaymentStep(FirstPaymentStep.turnOn);
    } on Object catch (e) {
      debugPrint('Capture cut-off failed: ${e.runtimeType}');
    }
    await _open(profile);
    if (!spentToday.isPositive) return;
    if (_stage case _Ready(:final home)) {
      try {
        // The balance entered at setup is "right now", already after
        // today's spending: lift the opening balance by the same amount so
        // recording the spend lowers only today's allowance, never the
        // real balance (truth check) or the month's free money.
        final bank = (await _services.accounts.all()).firstWhere(
          (a) => a.id == OnboardingIds.bank,
        );
        await _services.accounts.upsert(
          Account(
            id: bank.id,
            name: bank.name,
            kind: bank.kind,
            openingBalance: bank.openingBalance + spentToday,
            openedOn: bank.openedOn,
            billDay: bank.billDay,
            dueDay: bank.dueDay,
          ),
        );
        await home.addSpend(
          amount: spentToday,
          accountId: OnboardingIds.bank,
          merchant: 'Earlier today',
        );
      } on Object catch (e) {
        debugPrint('Recording today so far failed: ${e.runtimeType}');
      }
    }
  }

  Future<void> _openSettings() async {
    final controller = SettingsController(
      services: _services,
      today: _today,
      now: widget.now,
      home: switch (_stage) {
        _Ready(:final home) => home,
        _ => null,
      },
    );
    var restored = false;
    final reset = await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (context) => SettingsScreen(
          controller: controller,
          privacy: switch (_stage) {
            _Ready(:final privacy) => privacy,
            _ => null,
          },
          appearance: widget.appearance,
          onReset: () => Navigator.pop(context, true),
          lock: _lock,
          documents: _documents,
          backupKeys: _backupKeys,
          onRestored: () {
            restored = true;
            Navigator.pop(context, false);
          },
        ),
      ),
    );
    if (reset ?? false) return _reset();
    if (restored) return _reopenAfterRestore();
    // Bills, accounts or the salary may have changed: rebuild home.
    try {
      final profile = await _services.settings.load();
      if (profile == null || !mounted) return;
      final old = _stage;
      await _open(profile);
      // Dispose after the frame that unmounts the old home screen.
      if (old case _Ready(:final home, :final privacy)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          home.dispose();
          privacy.dispose();
        });
      }
    } on Object catch (e) {
      debugPrint('Reload after settings failed: ${e.runtimeType}');
    }
  }

  /// "Restore from backup" on the first setup screen (WP 1e-02).
  Future<void> _restoreAtSetup() async {
    final done = await restoreFromBackup(
      context,
      _services,
      _documents,
      keys: _backupKeys,
      now: widget.now,
    );
    if (done) await _reopenAfterRestore();
  }

  /// A backup replaced every table (ADR-0014): start again from the
  /// restored settings, profile and ledger, as on a cold start but without
  /// locking again (the lock choice stays this phone's own).
  Future<void> _reopenAfterRestore() async {
    final old = _stage;
    setState(() => _stage = const _Starting());
    await _stopCapture();
    if (old case _Ready(:final home, :final privacy)) {
      widget.appearance.follow(null, null);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        home.dispose();
        privacy.dispose();
      });
    }
    if (mounted) await _start();
  }

  /// "Erase all data and start again" (WP 1b-UI-06): wipes every table,
  /// closes and deletes the database file, then starts setup from the first
  /// step on a fresh, empty database, without restarting the app.
  ///
  /// Also deletes the backup key cached on this phone (`backup_key.enc`,
  /// ADR-0015). The "Kasho backup" credential in Google Password Manager is
  /// left alone: it is the user's key to their old backup files.
  Future<void> _reset() async {
    // Erased: the widgets stop showing anything of the old data.
    _widgets?.stop();
    _widgets = null;
    unawaited(_widgetBridge.update(const {'day': ''}));
    final old = _stage;
    setState(() => _stage = const _Starting());
    final services = _servicesOrNull;
    _servicesOrNull = null;
    // The data is gone if either the wipe or the file delete worked.
    var erased = services == null;
    if (services != null) {
      final capture = _capture ?? CaptureModule.of(services);
      // No capture run may write while the data is erased.
      await _stopCapture();
      try {
        // Wipe first, so nothing survives even if the file delete fails.
        await services.eraseAll();
        erased = true;
      } on Object catch (e) {
        debugPrint('Erase failed: ${e.runtimeType}');
      }
      try {
        await services.db.close();
        await widget.deleteDatabase();
        erased = true;
      } on Object catch (e) {
        debugPrint('Deleting the database failed: ${e.runtimeType}');
      }
      if (erased) {
        // What capture learned was in the database. Pending alerts live
        // outside it, in the listener's encrypted queue (ADR-0012): clear
        // that only once the erase worked, so a failed erase keeps all.
        // Should this fail, the cut-off set when setup finishes again
        // still drops every alert posted before it.
        try {
          await widget.backupKeyBridge.clearCache();
        } on Object catch (e) {
          debugPrint('Clearing the backup key cache failed: ${e.runtimeType}');
        }
        try {
          await capture.bridge.eraseAll();
        } on Object catch (e) {
          debugPrint('Clearing the capture queue failed: ${e.runtimeType}');
        }
      }
    }
    if (old case _Ready(:final home, :final privacy)) {
      // Stop following the old home unless a new one already took over.
      final replaced = switch (_stage) {
        _Ready(home: final now) => now != home,
        _ => false,
      };
      if (!replaced) widget.appearance.follow(null, null);
      // After the frame that unmounted the old home screen.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        home.dispose();
        privacy.dispose();
      });
    }
    if (!mounted) return;
    if (!erased) {
      // Never pretend: the user was promised everything is erased.
      setState(() => _stage = const _ResetFailed());
      return;
    }
    // The lock choice was erased with the settings (WP 1e-02).
    _lockStarted = false;
    await _lock.reset();
    await _start();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _lock,
    // Gated, not covered: nothing of Kasho is built while it is locked.
    builder: (context, _) {
      if (_lock.locked) return LockScreen(lock: _lock);
      final notice = _lock.takeNotice();
      if (notice != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) showPopMessage(context, notice);
        });
      }
      // Covered, not gated, while away: the first frame on return is never
      // the open app, and nothing the user had open is lost.
      return Stack(
        fit: StackFit.passthrough,
        children: [
          _content(),
          if (_lock.covered)
            Positioned.fill(
              child: ColoredBox(
                color: Theme.of(context).scaffoldBackgroundColor,
              ),
            ),
        ],
      );
    },
  );

  Widget _content() => switch (_stage) {
    _Starting() => const Scaffold(
      body: Center(child: SizedBox(width: 96, child: QuietProgress())),
    ),
    _NeedsSetup() => CompanionSetup(
      key: ObjectKey(_services),
      services: _services,
      today: _today,
      onDone: _setupDone,
      onRestore: _restoreAtSetup,
    ),
    _Ready(:final home, :final accounts, :final privacy) => HomeScreen(
      key: ObjectKey(home),
      controller: home,
      accounts: accounts,
      privacy: privacy,
      onOpenSettings: _openSettings,
      onRefreshPayments: _refreshPayments,
      onEditPlan: () => _editPlan(home, privacy),
      addSpendRequests: _addSpendRequests,
      guide: kashoDemo || !widget.firstPaymentGuide || !hasAndroidFeatures
          ? null
          : FirstPaymentGuide(
              settings: CaptureModule.of(_services).settings,
              bridge: CaptureModule.of(_services).bridge,
              today: _today,
            ),
    ),
    _ResetFailed() => _ResetFailedView(onBack: _start),
    _Broken() => const Scaffold(
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            "Kasho couldn't open its secure storage on this phone. "
            'Restart the phone and try again; your data has not been '
            'touched.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    ),
  };
}

class _ResetFailedView extends StatelessWidget {
  const _ResetFailedView({required this.onBack});

  final Future<void> Function() onBack;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(KashoTokens.gutter),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                "Couldn't erase your data",
                textAlign: TextAlign.center,
                style: KashoType.title.copyWith(color: t.textPrimary),
              ),
              const SizedBox(height: KashoTokens.s3),
              Text(
                'Nothing was erased: your accounts, entries and settings are '
                'all still here. Restart the phone and try again from '
                'Settings.',
                textAlign: TextAlign.center,
                style: KashoType.body.copyWith(color: t.textSecondary),
              ),
              const SizedBox(height: KashoTokens.s5),
              PrimaryButton(
                key: const Key('reset-failed-back'),
                label: 'Back to Kasho',
                onPressed: onBack,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// [DocumentBridge] that tells the app lock while a picker is open, so the
/// time in Android's file picker doesn't count as time away.
final class _PickerAwareDocuments implements DocumentBridge {
  const _PickerAwareDocuments(this._inner, this._lock);

  final DocumentBridge _inner;
  final AppLock _lock;

  Future<T> _during<T>(Future<T> Function() open) async {
    _lock.pickerOpen(true);
    try {
      return await open();
    } finally {
      _lock.pickerOpen(false);
    }
  }

  @override
  Future<bool> createDocument(String name, String mime, Uint8List bytes) =>
      _during(() => _inner.createDocument(name, mime, bytes));

  @override
  Future<Uint8List?> openDocument() => _during(_inner.openDocument);

  @override
  Future<void> setSecure(bool on) => _inner.setSecure(on);
}
