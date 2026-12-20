/// Ignored payments (CEO 2026-12-16): everything swiped away or answered
/// "ignore", newest first, each with "Count it again". The way back for a
/// mistaken swipe that the Undo toast no longer offers.
library;

import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/amount_privacy.dart';
import '../../app/home_controller.dart';
import '../../app/home_view.dart';
import '../../app/theme/kasho_tokens.dart';
import '../../domain/persona/rupee_format.dart';
import '../common/components/components.dart';
import '../common/components/pop_message.dart';
import '../common/dates.dart';

/// Opens the ignored list.
Future<void> openIgnored(
  BuildContext context, {
  required HomeController controller,
  required AmountPrivacy privacy,
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => IgnoredScreen(controller: controller, privacy: privacy),
  ),
);

/// The list.
class IgnoredScreen extends StatefulWidget {
  /// Creates the screen.
  const IgnoredScreen({
    required this.controller,
    required this.privacy,
    super.key,
  });

  /// Loads and restores entries.
  final HomeController controller;

  /// The amount mask.
  final AmountPrivacy privacy;

  @override
  State<IgnoredScreen> createState() => _IgnoredScreenState();
}

class _IgnoredScreenState extends State<IgnoredScreen> {
  List<DayEntry>? _entries;
  final _busy = <String>{};

  @override
  void initState() {
    super.initState();
    widget.privacy.addListener(_changed);
    _load();
  }

  @override
  void dispose() {
    widget.privacy.removeListener(_changed);
    super.dispose();
  }

  void _changed() => setState(() {});

  Future<void> _load() async {
    List<DayEntry> entries;
    try {
      entries = await widget.controller.ignoredEntries();
    } on Object catch (e) {
      debugPrint('Ignored load failed: ${e.runtimeType}');
      entries = const [];
    }
    if (mounted) setState(() => _entries = entries);
  }

  Future<void> _countAgain(DayEntry e) async {
    setState(() => _busy.add(e.id));
    final ok = await widget.controller.restoreEntry(e);
    if (!mounted) return;
    _busy.remove(e.id);
    showPopMessage(
      context,
      ok ? '${e.title} counts again' : 'Couldn’t bring it back. Try again.',
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final hidden = widget.privacy.hidden;
    final entries = _entries;
    return Scaffold(
      backgroundColor: t.bg,
      body: GlassBackdrop(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  KashoTokens.s2,
                  KashoTokens.s2,
                  KashoTokens.gutter,
                  0,
                ),
                child: Row(
                  children: [
                    KashoIconButton(
                      icon: LucideIcons300.arrowLeft,
                      tooltip: 'Back',
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: KashoTokens.s2),
                    Expanded(
                      child: Text(
                        'Ignored payments',
                        style: KashoType.title.copyWith(color: t.textPrimary),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: entries == null
                    ? const Center(
                        child: SizedBox(width: 96, child: QuietProgress()),
                      )
                    : ListView(
                        key: const Key('ignored-list'),
                        padding: const EdgeInsets.fromLTRB(
                          KashoTokens.gutter,
                          KashoTokens.s4,
                          KashoTokens.gutter,
                          KashoTokens.s8,
                        ),
                        children: [
                          Text(
                            'Not counted in your budget. Count one again if '
                            'it was swiped away by mistake.',
                            style: KashoType.callout.copyWith(
                              color: t.textSecondary,
                            ),
                          ),
                          const SizedBox(height: KashoTokens.s4),
                          if (entries.isEmpty)
                            Text(
                              'Nothing ignored.',
                              key: const Key('ignored-none'),
                              style: KashoType.body.copyWith(
                                color: t.textTertiary,
                              ),
                            )
                          else
                            GroupedList(
                              glass: true,
                              children: [
                                for (final e in entries)
                                  DetailRow(
                                    key: Key('ignored-${e.id}'),
                                    label: e.title,
                                    caption:
                                        '${formatDay(e.transaction.date)} · '
                                        '${e.accountName} · ${e.sourceLabel}',
                                    value: hidden
                                        ? maskRupees(
                                            formatRupees(e.transaction.amount),
                                          )
                                        : '${e.isCredit ? '+' : ''}'
                                              '${formatRupees(e.transaction.amount)}',
                                    trailing: QuietButton(
                                      key: Key('count-again-${e.id}'),
                                      label: 'Count it again',
                                      onPressed: _busy.contains(e.id)
                                          ? null
                                          : () => _countAgain(e),
                                    ),
                                  ),
                              ],
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
