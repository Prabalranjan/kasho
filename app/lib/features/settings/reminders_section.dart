/// Settings → Reminders (WP 1e-03): a morning line with today's limit and a
/// night line with how the day went. Off until the user turns them on;
/// turning on asks Android for notification permission, like Spend alerts.
/// The times are changed on wheels.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/kasho_settings.dart';
import '../../app/reminders/reminder_settings.dart';
import '../../app/theme/kasho_tokens.dart';
import '../../platform/notification_bridge.dart';
import '../../platform/reminder_bridge.dart';
import '../common/components/components.dart';
import '../inputs/moment_wheels.dart';

/// The Reminders rows.
class RemindersSection extends StatefulWidget {
  /// Creates the rows.
  const RemindersSection({
    required this.settings,
    required this.permission,
    this.reminders = const MethodChannelReminderBridge(),
    super.key,
  });

  /// Where the choices are kept.
  final KashoSettings settings;

  /// Asks Android for permission to post.
  final NotificationBridge permission;

  /// Arms and cancels the alarms.
  final ReminderBridge reminders;

  @override
  State<RemindersSection> createState() => _RemindersSectionState();
}

class _RemindersSectionState extends State<RemindersSection> {
  ReminderSettings? _s;
  String? _note;

  /// "Hide amounts" is on: reminders carry no amounts at all.
  bool _hidden = false;

  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    final s = await widget.settings.reminderSettings();
    final hidden = await widget.settings.hideAmounts();
    if (!mounted) return;
    setState(() {
      _s = s;
      _hidden = hidden;
    });
  }

  Future<void> _save(ReminderSettings s) async {
    setState(() => _s = s);
    await widget.settings.setReminderSettings(s);
    await widget.reminders.schedule(
      enabled: s.enabled,
      morning: s.morning,
      night: s.night,
    );
  }

  Future<void> _switch(bool on) async {
    final s = _s;
    if (s == null) return;
    if (on && !await widget.permission.requestNotifyPermission()) {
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

  Future<void> _pickTime({required bool morning}) async {
    final s = _s;
    if (s == null) return;
    var picked = morning ? s.morning : s.night;
    final ok = await showKashoSheet<bool>(
      context: context,
      builder: (context) => KashoSheet(
        title: morning ? 'Morning reminder' : 'Night reminder',
        action: PrimaryButton(
          key: const Key('reminder-time-save'),
          label: 'Save',
          onPressed: () => Navigator.of(context).pop(true),
        ),
        child: MomentWheels(
          minutes: picked,
          minuteStep: 5,
          onChanged: (_, m) => picked = m,
        ),
      ),
    );
    if (ok != true || !mounted) return;
    await _save(
      morning ? s.copyWith(morning: picked) : s.copyWith(night: picked),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final s = _s;
    if (s == null) return const SizedBox(height: 120);
    return Padding(
      padding: const EdgeInsets.only(top: KashoTokens.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionLabel('Reminders'),
          const SizedBox(height: KashoTokens.s3),
          GroupedList(
            children: [
              DetailRow(
                key: const Key('reminders-on'),
                label: 'A gentle word, morning and night',
                caption:
                    'In the morning, what you can spend today. At night, '
                    'how the day went',
                trailing: Switch(value: s.enabled, onChanged: _switch),
              ),
              if (s.enabled) ...[
                DetailRow(
                  key: const Key('reminder-morning'),
                  label: 'Morning',
                  value: formatClock(s.morning),
                  onTap: () => _pickTime(morning: true),
                ),
                DetailRow(
                  key: const Key('reminder-night'),
                  label: 'Night',
                  value: formatClock(s.night),
                  onTap: () => _pickTime(morning: false),
                ),
              ],
            ],
          ),
          if (_note case final note?) ...[
            const SizedBox(height: KashoTokens.s2),
            Text(
              note,
              key: const Key('reminders-note'),
              style: KashoType.caption.copyWith(color: t.attention),
            ),
          ],
          if (s.enabled) ...[
            const SizedBox(height: KashoTokens.s2),
            Text(
              _hidden
                  ? 'Amounts are hidden (Appearance & privacy), so reminders '
                        'say no amounts. They may come a few minutes late to '
                        'save battery.'
                  : 'On the lock screen reminders show no amounts. They may '
                        'come a few minutes late to save battery.',
              key: const Key('reminders-caption'),
              style: KashoType.caption.copyWith(color: t.textTertiary),
            ),
          ],
        ],
      ),
    );
  }
}
