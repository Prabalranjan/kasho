/// "Automatic tracking" on an iPhone or iPad (ADR-0018). iOS lets no app read
/// Messages, so the user makes a Shortcuts automation that hands each bank
/// SMS to Kasho. This screen explains how, and shows whether one arrived.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/capture/capture_module.dart';
import '../../app/theme/kasho_tokens.dart';
import '../../domain/capture/seen_alert.dart';
import '../common/dates.dart';
import 'capture_today_screen.dart';

/// The steps, and what Kasho has received.
class IphoneTrackingScreen extends StatefulWidget {
  /// Creates the screen.
  const IphoneTrackingScreen({required this.module, super.key});

  /// Capture services.
  final CaptureModule module;

  /// What to do in Shortcuts, in order.
  static const steps = [
    'Tap Open Shortcuts below, then Automation, then +.',
    'Choose Message. In Message Contains, type Rs',
    'Choose Run Immediately, then tap Next.',
    'Choose New Blank Automation, search for Kasho and tap Add bank message.',
    'Tap Message and choose Shortcut Input.',
    'Tap Sender and choose Shortcut Input. Tap it again and pick Sender.',
    'Tap Done. Make a second one with INR if your bank writes INR.',
  ];

  @override
  State<IphoneTrackingScreen> createState() => _IphoneTrackingScreenState();
}

class _IphoneTrackingScreenState extends State<IphoneTrackingScreen>
    with WidgetsBindingObserver {
  bool _received = false;
  DateTime? _last;
  int _toReview = 0;
  SeenDay _today = SeenDay(const []);

  CaptureModule get _m => widget.module;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    try {
      await _m.start();
      final received = await _m.bridge.isAccessGranted();
      final last = await _m.settings.lastAlert();
      final review = await _m.review().load();
      final unread = await _m.review().loadUnread();
      final seen = await _m.seen.all();
      if (!mounted) return;
      setState(() {
        _received = received;
        _last = last?.at;
        _toReview = review.length + unread.length;
        _today = SeenDay.of(DateTime.now(), seen);
      });
    } on Object catch (e) {
      debugPrint('Tracking status failed: ${e.runtimeType}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final quiet = KashoType.callout.copyWith(color: t.textSecondary);
    return Scaffold(
      backgroundColor: t.bg,
      appBar: AppBar(title: const Text('Automatic tracking')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(KashoTokens.gutter),
          children: [
            Text(
              _received ? 'Messages are arriving' : 'Not set up yet',
              key: const Key('iphone-tracking-status'),
              style: KashoType.headline.copyWith(color: t.textPrimary),
            ),
            const SizedBox(height: KashoTokens.s1),
            Text(switch (_last) {
              final last? => 'Last bank message: ${formatMoment(last)}',
              null => 'No bank message yet.',
            }, style: quiet),
            const SizedBox(height: KashoTokens.s4),
            Text(
              'Your iPhone can pass each bank SMS to Kasho. Set it up once:',
              style: KashoType.callout.copyWith(color: t.textPrimary),
            ),
            const SizedBox(height: KashoTokens.s2),
            for (final (i, step) in IphoneTrackingScreen.steps.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: KashoTokens.s2),
                child: Text('${i + 1}. $step', style: quiet),
              ),
            const SizedBox(height: KashoTokens.s2),
            FilledButton(
              key: const Key('iphone-open-shortcuts'),
              onPressed: _m.bridge.openAccessSettings,
              child: const Text('Open Shortcuts'),
            ),
            const SizedBox(height: KashoTokens.s4),
            ListTile(
              key: const Key('iphone-tracking-today'),
              contentPadding: EdgeInsets.zero,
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
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Review'),
              subtitle: Text(
                _toReview == 0
                    ? 'Nothing waiting.'
                    : '$_toReview waiting for you on the home screen.',
              ),
            ),
            const SizedBox(height: KashoTokens.s2),
            Text(
              'Messages stay on this device, and OTPs are never kept. After '
              'Kasho reads a message, only the amount, date, account, payee '
              'and sender are saved. To stop, delete the automation in '
              'Shortcuts.',
              style: quiet,
            ),
          ],
        ),
      ),
    );
  }
}
