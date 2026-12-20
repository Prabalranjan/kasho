/// Developer-only Sample inbox (ADR-0012 §8): the raw text of allow-listed
/// notifications from the last 7 days, so the CEO can copy real alerts into
/// the parser corpus. Exists only in `KASHO_DEV` builds; the text lives only
/// in the listener's encrypted app-private file, never in the database.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/kasho_tokens.dart';
import '../../domain/capture/capture_packages.dart';
import '../../domain/capture/raw_notification.dart';
import '../../platform/notification_bridge.dart';
import '../common/components/pop_message.dart';

/// Lists captured raw notifications with copy and clear-all.
class SampleInboxScreen extends StatefulWidget {
  /// Creates the screen.
  const SampleInboxScreen({required this.bridge, super.key});

  /// Listener channel.
  final NotificationBridge bridge;

  @override
  State<SampleInboxScreen> createState() => _SampleInboxScreenState();
}

class _SampleInboxScreenState extends State<SampleInboxScreen> {
  List<RawNotification>? _items;
  List<String> _unlisted = const [];

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final items = await widget.bridge.sampleInbox();
    final unlisted = await widget.bridge.unlistedPackages();
    if (mounted) {
      setState(() {
        _items = items.reversed.toList();
        _unlisted = unlisted;
      });
    }
  }

  static String _asText(RawNotification n) =>
      '[${CapturePackages.label(n.packageName)} · '
      '${n.postedAt.toIso8601String()}]\n${n.fullText}';

  Future<void> _copy(String text, String done) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    showPopMessage(context, done);
  }

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final items = _items;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sample inbox'),
        actions: [
          IconButton(
            key: const Key('inbox-copy-all'),
            tooltip: 'Copy all',
            icon: const Icon(Icons.copy_all),
            onPressed: items == null || items.isEmpty
                ? null
                : () => _copy(
                    items.map(_asText).join('\n\n'),
                    'All samples copied',
                  ),
          ),
          IconButton(
            key: const Key('inbox-clear'),
            tooltip: 'Clear all',
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              await widget.bridge.clearSampleInbox();
              await _reload();
            },
          ),
        ],
      ),
      body: items == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(KashoTokens.gutter),
              children: [
                Text(
                  'Developer build only. Copy real alerts and send them for '
                  'the parser corpus; remove names and account numbers '
                  'first. Kept 7 days, on this phone only.',
                  style: KashoType.callout.copyWith(color: t.textSecondary),
                ),
                if (_unlisted.isNotEmpty) ...[
                  const SizedBox(height: KashoTokens.s4),
                  Text(
                    'Other apps that posted money alerts (not read):',
                    style: KashoType.headline.copyWith(color: t.textPrimary),
                  ),
                  for (final p in _unlisted)
                    SelectableText(
                      p,
                      style: KashoType.callout.copyWith(color: t.textSecondary),
                    ),
                ],
                const SizedBox(height: KashoTokens.s4),
                if (items.isEmpty)
                  Text(
                    'No alerts yet.',
                    style: KashoType.body.copyWith(color: t.textSecondary),
                  ),
                for (final n in items)
                  Card(
                    color: t.surface,
                    child: Padding(
                      padding: const EdgeInsets.all(KashoTokens.s3),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${CapturePackages.label(n.packageName)} · '
                                          '${n.postedAt.toLocal()}'
                                      .split('.')
                                      .first,
                                  style: KashoType.caption.copyWith(
                                    color: t.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: KashoTokens.s1),
                                SelectableText(
                                  n.fullText,
                                  style: KashoType.callout.copyWith(
                                    color: t.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Copy',
                            icon: const Icon(Icons.copy),
                            onPressed: () => _copy(_asText(n), 'Copied'),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
