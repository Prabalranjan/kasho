/// Settings → Spend alerts (ADR-0013 §3; CEO 2026-12-15): off until turned
/// on; when on, which shares of the day's limit alert, how big a single
/// payment must be to alert on its own, and an optional "over ₹N" rule.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/kasho_settings.dart';
import '../../app/theme/kasho_motion.dart';
import '../../app/theme/kasho_tokens.dart';
import '../../domain/alerts/alert_policy.dart';
import '../../domain/persona/rupee_format.dart';
import '../../platform/notification_bridge.dart';
import '../common/components/components.dart';
import '../common/rupee_input.dart';

/// The Spend alerts rows.
class SpendAlertsSection extends StatefulWidget {
  /// Creates the rows.
  const SpendAlertsSection({
    required this.settings,
    required this.bridge,
    this.hidden = false,
    super.key,
  });

  /// Amounts are hidden ("Hide amounts"): the ₹ rule is masked, not editable.
  final bool hidden;

  /// Where the choices are kept.
  final KashoSettings settings;

  /// Asks Android for permission to post.
  final NotificationBridge bridge;

  @override
  State<SpendAlertsSection> createState() => _SpendAlertsSectionState();
}

class _SpendAlertsSectionState extends State<SpendAlertsSection> {
  AlertSettings? _s;
  String? _note;
  late final _amount = TextEditingController();

  static const _shares = [50, 70, 90, 100];
  static const _big = {0: 'Off', 10: '10%', 20: '20%', 30: '30%', 50: '50%'};

  @override
  void initState() {
    super.initState();
    widget.settings.alertSettings().then((s) {
      if (!mounted) return;
      _amount.text = s.bigAmount == null ? '' : '${s.bigAmount!.rupees}';
      setState(() => _s = s);
    });
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save(AlertSettings s) async {
    setState(() => _s = s);
    await widget.settings.setAlertSettings(s);
  }

  Future<void> _switch(bool on) async {
    final s = _s;
    if (s == null) return;
    if (on && !await widget.bridge.requestNotifyPermission()) {
      setState(
        () => _note =
            'Android didn’t allow notifications. Turn them on for Kasho in '
            'the phone’s settings, then try again.',
      );
      return;
    }
    setState(() => _note = null);
    await _save(s.copyWith(enabled: on));
  }

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final s = _s;
    if (s == null) return const SizedBox(height: 120);
    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(bottom: KashoTokens.s2),
      child: Text(
        text,
        style: KashoType.callout.copyWith(color: t.textSecondary),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: KashoTokens.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionLabel('Spend alerts'),
          const SizedBox(height: KashoTokens.s3),
          GroupedList(
            children: [
              DetailRow(
                key: const Key('alerts-on'),
                label: 'Tell me when it matters',
                caption:
                    'Not every payment: only big ones, and when you '
                    'reach a share of today’s limit',
                trailing: Switch(value: s.enabled, onChanged: _switch),
              ),
            ],
          ),
          if (_note case final note?) ...[
            const SizedBox(height: KashoTokens.s2),
            Text(
              note,
              key: const Key('alerts-note'),
              style: KashoType.caption.copyWith(color: t.attention),
            ),
          ],
          if (s.enabled) ...[
            const SizedBox(height: KashoTokens.s5),
            label('When this much of today’s limit is used'),
            Wrap(
              spacing: KashoTokens.s2,
              runSpacing: KashoTokens.s2,
              children: [
                for (final p in _shares)
                  KashoChip(
                    key: Key('alert-at-$p'),
                    label: '$p%',
                    selected: s.thresholds.contains(p),
                    onTap: () {
                      KashoHaptics.play(KashoHaptic.selection);
                      final next = {...s.thresholds};
                      if (!next.remove(p)) next.add(p);
                      _save(s.copyWith(thresholds: next.toList()..sort()));
                    },
                  ),
              ],
            ),
            const SizedBox(height: KashoTokens.s5),
            label('One payment bigger than this share of the limit'),
            KashoChoiceChips<int>(
              key: const Key('alert-big'),
              options: _big,
              selected: s.bigShare,
              onChanged: (v) => _save(s.copyWith(bigShare: v)),
            ),
            const SizedBox(height: KashoTokens.s5),
            label('Or any payment over (optional)'),
            if (widget.hidden)
              GroupedList(
                children: [
                  DetailRow(
                    key: const Key('alert-amount-hidden'),
                    label: 'Any payment over',
                    value: s.bigAmount == null
                        ? 'Not set'
                        : maskRupees(formatRupees(s.bigAmount!)),
                    caption: 'Show amounts to change this',
                    trailing: const SizedBox(),
                  ),
                ],
              )
            else
              KashoTextField(
                key: const Key('alert-amount'),
                controller: _amount,
                hint: 'e.g. 2000',
                prefix: '₹',
                keyboardType: TextInputType.number,
                onChanged: (text) {
                  final m = parseRupees(text);
                  _save(
                    m == null || !m.isPositive
                        ? s.copyWith(clearBigAmount: true)
                        : s.copyWith(bigAmount: m),
                  );
                },
              ),
            const SizedBox(height: KashoTokens.s2),
            Text(
              'On the lock screen alerts show no amounts.',
              style: KashoType.caption.copyWith(color: t.textTertiary),
            ),
          ],
        ],
      ),
    );
  }
}
