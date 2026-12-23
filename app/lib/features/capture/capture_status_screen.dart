/// "Automatic tracking" status (BLUEPRINT §7.4 risks: listener disabled,
/// Samsung battery optimisation; ADR-0002 follow-ups). Opened from
/// Settings; links to the disclosure, the review list and, in developer
/// builds only, the Sample inbox.
library;

import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/capture/capture_module.dart';
import '../../app/capture/capture_settings.dart';
import '../../app/theme/kasho_tokens.dart';
import '../../core/calendar_date.dart';
import '../../domain/capture/capture_packages.dart';
import '../../domain/capture/seen_alert.dart';
import '../../platform/notification_bridge.dart';
import '../../platform/phone_features.dart';
import '../common/components/components.dart';
import '../common/dates.dart';
import 'background_help.dart';
import 'capture_consent_screen.dart';
import 'capture_today_screen.dart';
import 'iphone_tracking_screen.dart';
import 'sample_inbox_screen.dart';

/// Opens the Automatic tracking screen for the app's [module].
Future<void> openAutomaticTracking(
  BuildContext context,
  CaptureModule module,
) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => hasAndroidFeatures
        ? CaptureStatusScreen(module: module)
        : IphoneTrackingScreen(module: module),
  ),
);

/// Access on/off, battery guidance, review count.
class CaptureStatusScreen extends StatefulWidget {
  /// Creates the screen.
  const CaptureStatusScreen({
    required this.module,
    this.devTools = kashoDev,
    super.key,
  });

  /// Capture services.
  final CaptureModule module;

  /// Show the Sample inbox link; only ever true in `KASHO_DEV` builds.
  final bool devTools;

  @override
  State<CaptureStatusScreen> createState() => _CaptureStatusScreenState();
}

class _CaptureStatusScreenState extends State<CaptureStatusScreen>
    with WidgetsBindingObserver {
  bool? _granted;
  bool _batteryOptimised = false;
  bool _consented = false;
  int _toReview = 0;
  TrackingInfo _info = const TrackingInfo();
  ({DateTime at, String packageName})? _last;
  SeenDay _today = SeenDay(const []);
  DateTime? _newestSeen;

  /// Access is on and running, yet nothing came for a day: the phone may
  /// have stopped Kasho without saying so.
  bool get _quiet {
    final newest = _newestSeen;
    return (_granted ?? false) &&
        _info.connected &&
        newest != null &&
        DateTime.now().difference(newest) > const Duration(hours: 24);
  }

  CaptureModule get _m => widget.module;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh(drain: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back from the system settings page: show the new state.
    if (state == AppLifecycleState.resumed) _refresh(drain: true);
  }

  /// Shows what is known at once, then reads waiting alerts ([drain]) and
  /// shows the result: the page never waits on the slow part (CEO
  /// 2026-12-20).
  Future<void> _refresh({bool drain = false}) async {
    final info = await _read();
    if (drain) {
      try {
        await _m.start();
      } on Object catch (e) {
        debugPrint('Capture start failed: ${e.runtimeType}');
      }
      await _read();
    }
    if (info != null && _granted == true && !info.connected) {
      // Android binds the listener a moment after access is granted.
      await Future<void>.delayed(const Duration(seconds: 2));
      if (mounted) await _read();
    }
  }

  /// One quick read of the status; null if it failed.
  Future<TrackingInfo?> _read() async {
    try {
      final granted = await _m.bridge.isAccessGranted();
      final info = await _m.bridge.trackingInfo();
      final last = await _m.settings.lastAlert();
      final unread = await _m.review().loadUnread();
      final battery = await _m.bridge.isBatteryOptimised();
      final consent = await _m.settings.consentOn();
      final review = await _m.review().load();
      final seen = [...await _m.seen.all(), ...await _m.bridge.listenerSeen()];
      DateTime? newest = last?.at;
      for (final a in seen) {
        if (newest == null || a.at.isAfter(newest)) newest = a.at;
      }
      if (!mounted) return info;
      setState(() {
        _today = SeenDay.of(DateTime.now(), seen);
        _newestSeen = newest;
        _granted = granted;
        _batteryOptimised = battery;
        _consented = consent != null;
        _toReview = review.length + unread.length;
        _info = info;
        _last = last;
      });
      return info;
    } on Object catch (e) {
      debugPrint('Capture status failed: ${e.runtimeType}');
      if (mounted) setState(() => _granted ??= false);
      return null;
    }
  }

  Future<void> _turnOn() async {
    if (_consented) {
      await _m.bridge.openAccessSettings();
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => CaptureConsentScreen(
          onAgree: () async {
            await _m.settings.recordConsent(
              CalendarDate.fromDateTime(DateTime.now()).toString(),
            );
            await _m.bridge.openAccessSettings();
          },
        ),
      ),
    );
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final granted = _granted;
    Widget note(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(
        KashoTokens.gutter,
        0,
        KashoTokens.gutter,
        KashoTokens.s3,
      ),
      child: Text(
        text,
        style: KashoType.callout.copyWith(color: t.textSecondary),
      ),
    );
    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The same header as every Settings page.
            Padding(
              padding: const EdgeInsets.fromLTRB(
                KashoTokens.s2,
                KashoTokens.s1,
                KashoTokens.gutter,
                0,
              ),
              child: Row(
                children: [
                  KashoIconButton(
                    key: const Key('capture-back'),
                    icon: LucideIcons300.chevronLeft,
                    tooltip: 'Back',
                    onPressed: () => Navigator.maybePop(context),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                KashoTokens.gutter,
                KashoTokens.s2,
                KashoTokens.gutter,
                KashoTokens.s4,
              ),
              child: Text(
                'Automatic tracking',
                style: KashoType.display.copyWith(color: t.textPrimary),
              ),
            ),
            Expanded(child: _body(context, granted, note)),
          ],
        ),
      ),
    );
  }

  Widget _body(
    BuildContext context,
    bool? granted,
    Widget Function(String) note,
  ) {
    final t = KashoTokens.of(context);
    // The first read takes a few milliseconds: show nothing, not a spinner.
    if (granted == null) return const SizedBox.shrink();
    return ListView(
      children: [
        ListTile(
          key: const Key('capture-access'),
          title: Text(
            !granted
                ? 'Off'
                : _info.connected
                ? 'On'
                : 'Paused by your phone',
            style: KashoType.headline.copyWith(color: t.textPrimary),
          ),
          subtitle: Text(
            granted
                ? _info.connected
                      ? 'Kasho reads your bank and UPI alerts.'
                      : 'Your phone stopped Kasho in the background. '
                            'Follow the steps below, then turn '
                            'notification access off and on again.'
                : 'Turn on to add spends from your bank and UPI '
                      'alerts automatically.',
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: KashoTokens.gutter),
          child: granted
              ? Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    key: const Key('capture-turn-off'),
                    onPressed: _m.bridge.openAccessSettings,
                    child: const Text('Turn off in Android settings'),
                  ),
                )
              : FilledButton(
                  key: const Key('capture-turn-on'),
                  onPressed: _turnOn,
                  child: const Text('Turn on'),
                ),
        ),
        // Android 13+ blocks this access for apps installed from a
        // file until the user allows it.
        if (!granted && _info.androidSdk >= 33)
          const ListTile(
            key: Key('capture-restricted'),
            title: Text('Is the switch greyed out?'),
            subtitle: Text(
              'Open Android Settings > Apps > Kasho, tap the three '
              'dots at the top and choose Allow restricted settings. '
              'Then come back and turn this on.',
            ),
          ),
        if (granted)
          ListTile(
            key: const Key('capture-last-alert'),
            title: const Text('Last alert received'),
            subtitle: Text(switch (_last) {
              final last? =>
                '${formatMoment(last.at)} · '
                    '${CapturePackages.label(last.packageName)}',
              null => 'None yet. Make a small payment and check here.',
            }),
          ),
        if (granted)
          ListTile(
            key: const Key('capture-today'),
            title: const Text('Today'),
            subtitle: Text(_today.summary),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => CaptureTodayScreen(
                  day: _today,
                  log: _m.seen,
                  bridge: _m.bridge,
                ),
              ),
            ),
          ),
        if (_quiet)
          ListTile(
            key: const Key('capture-quiet'),
            title: const Text('No alerts for a day'),
            subtitle: Text(
              'Kasho has not seen a bank or UPI alert since '
              '${formatMoment(_newestSeen!)}. If money moved since '
              'then, your phone may have stopped Kasho. '
              '${backgroundHelp(_info.maker)}',
            ),
          ),
        if (granted)
          if (_info.smsApp case final app?)
            ListTile(
              key: const Key('capture-sms-app'),
              title: const Text('Bank SMS read from'),
              subtitle: Text('$app (your SMS app)'),
            ),
        if (granted && (_batteryOptimised || !_info.connected || _quiet)) ...[
          ListTile(
            key: const Key('capture-battery'),
            title: const Text('Keep Kasho running'),
            subtitle: Text(backgroundHelp(_info.maker)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: KashoTokens.gutter),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                key: const Key('capture-battery-open'),
                onPressed: _m.bridge.openBatterySettings,
                child: const Text('Open app info'),
              ),
            ),
          ),
        ],
        ListTile(
          key: const Key('capture-review'),
          title: const Text('Review'),
          subtitle: Text(
            _toReview == 0
                ? 'Nothing waiting.'
                : '$_toReview waiting for you on the home screen.',
          ),
        ),
        ListTile(
          key: const Key('capture-privacy'),
          title: const Text('What Kasho reads'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<bool>(
              builder: (_) => CaptureConsentScreen(
                onAgree: () async {
                  await _m.settings.recordConsent(
                    CalendarDate.fromDateTime(DateTime.now()).toString(),
                  );
                  await _m.bridge.openAccessSettings();
                },
              ),
            ),
          ),
        ),
        // `kashoDev` is a compile-time constant: without KASHO_DEV the
        // inbox screen is tree-shaken out of the build.
        if (kashoDev && widget.devTools)
          ListTile(
            key: const Key('capture-sample-inbox'),
            title: const Text('Sample inbox (developer)'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SampleInboxScreen(bridge: _m.bridge),
              ),
            ),
          ),
        const SizedBox(height: KashoTokens.s4),
        note(
          'Alerts stay on this phone. Only the amount, date, account, '
          'payee and sender are saved; the message text is not.',
        ),
      ],
    );
  }
}
