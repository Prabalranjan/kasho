/// Automatic tracking → Today (WP 1e-04, backlog B-23): every bank-like
/// alert Kasho saw today and what happened to it, in plain words, so "I got
/// the SMS but it isn't in the app" always has an answer.
///
/// For an alert Kasho couldn't read, "Help Kasho read this" shows the
/// anonymised wording and opens the Android share sheet; that is the only
/// way it leaves the phone (ADR-0012 §11).
library;

import 'package:material_ui/material_ui.dart';

import '../../app/capture/seen_log.dart';
import '../../app/theme/kasho_tokens.dart';
import '../../domain/capture/capture_packages.dart';
import '../../domain/capture/seen_alert.dart';
import '../../platform/notification_bridge.dart';
import '../common/dates.dart';

/// The list behind the Today summary.
class CaptureTodayScreen extends StatelessWidget {
  /// Creates the screen for [day].
  const CaptureTodayScreen({
    required this.day,
    required this.log,
    required this.bridge,
    super.key,
  });

  /// Today's alerts.
  final SeenDay day;

  /// Where couldn't-read wordings are kept.
  final CaptureSeenLog log;

  /// Share sheet.
  final NotificationBridge bridge;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Today')),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              KashoTokens.gutter,
              KashoTokens.s3,
              KashoTokens.gutter,
              KashoTokens.s3,
            ),
            child: Text(
              day.summary,
              key: const Key('today-summary'),
              style: KashoType.callout.copyWith(color: t.textSecondary),
            ),
          ),
          for (final a in day.alerts)
            ListTile(
              key: Key('today-${a.key}'),
              title: Text(a.reason),
              subtitle: Text(
                '${formatMoment(a.at)} · '
                '${CapturePackages.label(a.packageName)}',
              ),
              trailing: a.outcome == SeenOutcome.unread
                  ? TextButton(
                      key: Key('today-help-${a.key}'),
                      onPressed: () => _help(context, a),
                      child: const Text('Help Kasho read this'),
                    )
                  : null,
            ),
        ],
      ),
    );
  }

  Future<void> _help(BuildContext context, SeenAlert alert) async {
    final text = await log.sample(alert.key);
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Help Kasho read this'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                text == null
                    ? 'Kasho no longer has this wording (it keeps it for a '
                          'week). Next time, tap here on the day it arrives.'
                    : 'Names, UPI ids, account numbers and every number '
                          'except the amount are hidden. You choose the app '
                          'to send it with; Kasho sends nothing by itself.',
              ),
              if (text != null) ...[
                const SizedBox(height: KashoTokens.s3),
                SelectableText(text, key: const Key('today-anonymised')),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(),
            child: const Text('Cancel'),
          ),
          if (text != null)
            FilledButton(
              key: const Key('today-share'),
              onPressed: () async {
                Navigator.of(dialog).pop();
                await bridge.share(text);
              },
              child: const Text('Share'),
            ),
        ],
      ),
    );
  }
}
