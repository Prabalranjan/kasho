/// All activity (WP 1b-UI-07 A, ui-direction v3 §10): every counted
/// payment, paid or received, typed or captured, grouped by day, newest
/// first, with All / Paid / Received, account and date filters (dates: CEO
/// 2026-12-18), and what was paid and received in what is shown. Each row
/// opens the same line-item details as home.
library;

import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/amount_privacy.dart';
import '../../app/home_controller.dart';
import '../../app/home_view.dart';
import '../../app/theme/kasho_motion.dart';
import '../../app/theme/kasho_tokens.dart';
import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../../domain/ledger/ledger.dart';
import '../../domain/persona/rupee_format.dart';
import '../common/components/components.dart';
import '../common/dates.dart';
import 'activity_groups.dart';
import 'activity_period.dart';
import 'categories_page.dart' show categoryIcon;
import 'day_entries.dart';
import 'ignored_screen.dart';

/// Which way the money went.
enum ActivityFilter {
  /// Everything.
  all('All'),

  /// Money out: spends, bills, savings, lending, repaying (no own
  /// transfers).
  paid('Paid'),

  /// Money in: salary, income, refunds, repayments.
  received('Received');

  const ActivityFilter(this.label);

  /// Shown in the dropdown.
  final String label;

  /// Whether [e] passes.
  bool accepts(DayEntry e) => switch (this) {
    ActivityFilter.all => true,
    ActivityFilter.paid =>
      !e.isCredit && e.transaction.type != TxnType.transfer,
    ActivityFilter.received =>
      e.isCredit && e.transaction.type != TxnType.transfer,
  };
}

/// Whether [e] touches [accountId] (either leg of a transfer).
bool touchesAccount(DayEntry e, String accountId) =>
    e.transaction.accountId == accountId || e.partner?.accountId == accountId;

/// Opens the activity view, optionally on one account.
Future<void> openActivity(
  BuildContext context, {
  required HomeController controller,
  required AmountPrivacy privacy,
  required Future<void> Function(DayEntry) onOpenEntry,
  String? accountId,
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => ActivityScreen(
      controller: controller,
      privacy: privacy,
      onOpenEntry: onOpenEntry,
      accountId: accountId,
    ),
  ),
);

/// The activity view.
class ActivityScreen extends StatefulWidget {
  /// Creates the view.
  const ActivityScreen({
    required this.controller,
    required this.privacy,
    required this.onOpenEntry,
    this.accountId,
    super.key,
  });

  /// Source of the entries; a change reloads the list.
  final HomeController controller;

  /// The amount mask, shared with home.
  final AmountPrivacy privacy;

  /// Opens the line-item details (and its change / remove actions).
  final Future<void> Function(DayEntry) onOpenEntry;

  /// Start filtered to this account.
  final String? accountId;

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  List<DayEntry>? _entries;
  List<Account> _accounts = const [];
  ActivityFilter _filter = ActivityFilter.all;
  late String? _account = widget.accountId;
  ActivityPeriod _period = ActivityPeriod.any;
  bool _failed = false;

  /// Every payment, or totals by category (the default, CEO 2026-12-18).
  bool _everyPayment = false;

  /// Category lines opened to show their payments.
  final _opened = <String>{};

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final every = await widget.controller.settings?.activityEveryPayment();
      final answers =
          await widget.controller.settings?.payeeCategories() ??
          const <String, String>{};
      final entries = await widget.controller.activity();
      final accounts = await widget.controller.pickableAccounts();
      if (!mounted) return;
      setState(() {
        _entries = entries;
        _accounts = accounts;
        _failed = false;
        if (every != null) _everyPayment = every;
        _answers = answers;
      });
    } on Object catch (e) {
      debugPrint('Activity load failed: ${e.runtimeType}');
      if (mounted) setState(() => _failed = true);
    }
  }

  List<DayEntry> get _shown => [
    for (final e in _entries ?? const <DayEntry>[])
      if (_filter.accepts(e) &&
          _period.contains(e.transaction.date) &&
          (_account == null || touchesAccount(e, _account!)))
        e,
  ];

  /// Applies the date choice [kind]; "Pick dates…" opens a calendar.
  Future<void> _pickPeriod(PeriodKind kind) async {
    final today = widget.controller.today();
    if (kind != PeriodKind.range) {
      setState(() => _period = ActivityPeriod.forKind(kind, today));
      return;
    }
    final last = DateTime(today.year, today.month, today.day);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: last,
      initialDateRange: DateTimeRange(
        start: last.subtract(const Duration(days: 6)),
        end: last,
      ),
      helpText: 'Show payments between',
    );
    if (picked == null || !mounted) return;
    setState(
      () => _period = ActivityPeriod.range(
        CalendarDate.fromDateTime(picked.start),
        CalendarDate.fromDateTime(picked.end),
      ),
    );
  }

  /// The date menu's label for the current choice.
  String get _periodLabel => _period.kind == PeriodKind.range
      ? _period.from == _period.to
            ? formatDay(_period.from!)
            : '${formatDay(_period.from!)} – ${formatDay(_period.to!)}'
      : _period.kind.label;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return ListenableBuilder(
      listenable: widget.privacy,
      builder: (context, _) => Scaffold(
        key: const Key('activity-screen'),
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
                          'All activity',
                          style: KashoType.title.copyWith(color: t.textPrimary),
                        ),
                      ),
                      KashoIconButton(
                        key: const Key('open-ignored'),
                        icon: LucideIcons300.archiveRestore,
                        tooltip: 'Ignored payments',
                        onPressed: () async {
                          await openIgnored(
                            context,
                            controller: widget.controller,
                            privacy: widget.privacy,
                          );
                          if (mounted) await _load();
                        },
                      ),
                      KashoIconButton(
                        icon: widget.privacy.hidden
                            ? LucideIcons300.eyeOff
                            : LucideIcons300.eye,
                        tooltip: widget.privacy.hidden
                            ? 'Show amounts'
                            : 'Hide amounts',
                        onPressed: () {
                          KashoHaptics.play(KashoHaptic.light);
                          widget.privacy.toggle();
                        },
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    KashoTokens.gutter,
                    KashoTokens.s3,
                    KashoTokens.gutter,
                    KashoTokens.s3,
                  ),
                  child: Row(
                    children: [
                      _Dropdown<ActivityFilter>(
                        key: const Key('activity-filter'),
                        value: _filter,
                        items: {
                          for (final f in ActivityFilter.values) f: f.label,
                        },
                        onChanged: (f) => setState(() => _filter = f),
                      ),
                      const SizedBox(width: KashoTokens.s2),
                      Expanded(
                        child: _Dropdown<String?>(
                          expand: true,
                          key: const Key('activity-account'),
                          // Until the accounts load, the chosen one has no
                          // item yet.
                          value: _accounts.any((a) => a.id == _account)
                              ? _account
                              : null,
                          items: {
                            null: 'All accounts',
                            for (final a in _accounts) a.id: a.name,
                          },
                          onChanged: (a) => setState(() => _account = a),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    KashoTokens.gutter,
                    0,
                    KashoTokens.gutter,
                    KashoTokens.s2,
                  ),
                  child: Row(
                    children: [
                      _Dropdown<PeriodKind>(
                        key: const Key('activity-period'),
                        value: _period.kind,
                        items: {
                          for (final k in PeriodKind.values)
                            k:
                                k == PeriodKind.range &&
                                    _period.kind == PeriodKind.range
                                ? _periodLabel
                                : k.label,
                        },
                        onChanged: _pickPeriod,
                      ),
                      const SizedBox(width: KashoTokens.s3),
                      Expanded(child: _totals(t)),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    KashoTokens.gutter,
                    KashoTokens.s2,
                    KashoTokens.gutter,
                    0,
                  ),
                  child: KashoChoiceChips<bool>(
                    key: const Key('activity-view'),
                    options: const {
                      false: 'By category',
                      true: 'Every payment',
                    },
                    selected: _everyPayment,
                    onChanged: (v) {
                      KashoHaptics.play(KashoHaptic.selection);
                      setState(() => _everyPayment = v);
                      unawaited(
                        widget.controller.settings?.setActivityEveryPayment(v),
                      );
                    },
                  ),
                ),
                Expanded(
                  child: _everyPayment || _shownOrNull == null
                      ? _list(t)
                      : _groups(t),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// "Paid ₹2,340 · Received ₹500" for what is shown (own transfers left
  /// out), masked with the amounts.
  Widget _totals(KashoTokens t) {
    if (_entries == null) return const SizedBox.shrink();
    var paid = Money.zero, received = Money.zero;
    for (final e in _shown) {
      if (e.transaction.type == TxnType.transfer) continue;
      if (e.isCredit) {
        received += e.transaction.amount;
      } else {
        paid += e.transaction.amount;
      }
    }
    final hidden = widget.privacy.hidden;
    String money(Money m) => hidden ? '₹ ••••' : formatRupees(m);
    return Text(
      'Paid ${money(paid)} · Received ${money(received)}',
      key: const Key('activity-totals'),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.end,
      style: KashoType.caption.copyWith(
        color: t.textSecondary,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }

  /// What is shown, or null while loading, failed or empty (the list then
  /// says so).
  List<DayEntry>? get _shownOrNull {
    if (_failed || _entries == null) return null;
    final shown = _shown;
    return shown.isEmpty ? null : shown;
  }

  /// Payee key → category: every answer the user gave, however old the
  /// payment (review of WP 1d-05).
  Map<String, String> _answers = const {};

  /// Totals by category; a line opens to its payments.
  Widget _groups(KashoTokens t) {
    final hidden = widget.privacy.hidden;
    final groups = groupActivity(_shownOrNull!, _answers);
    return ListView(
      key: const Key('activity-groups'),
      padding: const EdgeInsets.fromLTRB(
        KashoTokens.gutter,
        KashoTokens.s4,
        KashoTokens.gutter,
        KashoTokens.s10,
      ),
      children: [
        for (final g in groups) ...[
          GroupedList(
            glass: true,
            children: [
              DetailRow(
                key: Key('activity-group-${g.key}'),
                leading: switch (g.key) {
                  moneyInKey => LucideIcons300.arrowDownLeft,
                  ownMovesKey => LucideIcons300.arrowLeftRight,
                  _ => categoryIcon(g.category),
                },
                label: g.label,
                caption:
                    '${g.entries.length} '
                    '${g.entries.length == 1 ? 'payment' : 'payments'}',
                value: hidden
                    ? maskRupees(formatRupees(g.total))
                    : formatRupees(g.total),
                trailing: Icon(
                  _opened.contains(g.key)
                      ? LucideIcons300.chevronUp
                      : LucideIcons300.chevronDown,
                  size: 18,
                  color: t.textTertiary,
                ),
                onTap: () => setState(() {
                  if (!_opened.remove(g.key)) _opened.add(g.key);
                }),
              ),
              if (_opened.contains(g.key))
                for (final e in g.entries)
                  EntryRow(
                    entry: e,
                    hidden: hidden,
                    showDate: true,
                    onTap: () => widget.onOpenEntry(e),
                  ),
            ],
          ),
          const SizedBox(height: KashoTokens.s3),
        ],
      ],
    );
  }

  Widget _list(KashoTokens t) {
    if (_failed) {
      return Center(
        child: Text(
          "Couldn't load your activity. Go back and try again.",
          style: KashoType.body.copyWith(color: t.textSecondary),
        ),
      );
    }
    if (_entries == null) {
      return const Center(child: SizedBox(width: 96, child: QuietProgress()));
    }
    final shown = _shown;
    if (shown.isEmpty) {
      return Center(
        child: Text(
          'Nothing here yet.',
          key: const Key('activity-empty'),
          style: KashoType.callout.copyWith(color: t.textTertiary),
        ),
      );
    }
    final days = <CalendarDate, List<DayEntry>>{};
    for (final e in shown) {
      (days[e.transaction.date] ??= []).add(e);
    }
    final hidden = widget.privacy.hidden;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        KashoTokens.gutter,
        0,
        KashoTokens.gutter,
        KashoTokens.s10,
      ),
      children: [
        for (final MapEntry(key: day, value: entries) in days.entries) ...[
          const SizedBox(height: KashoTokens.s5),
          SectionLabel(
            '${weekdayOf(day)}, ${formatDay(day)}',
            key: Key('activity-day-${day.year}-${day.month}-${day.day}'),
          ),
          const SizedBox(height: KashoTokens.s3),
          GroupedList(
            glass: true,
            children: [
              for (final e in entries)
                EntryRow(
                  entry: e,
                  hidden: hidden,
                  onTap: () => widget.onOpenEntry(e),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// A compact dropdown on glass.
class _Dropdown<T> extends StatelessWidget {
  const _Dropdown({
    required this.value,
    required this.items,
    required this.onChanged,
    this.expand = false,
    super.key,
  });

  /// Fill the given width, ellipsising long names.
  final bool expand;

  final T value;
  final Map<T, String> items;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return GlassSurface(
      borderRadius: BorderRadius.circular(KashoTokens.rPill),
      padding: const EdgeInsets.symmetric(horizontal: KashoTokens.s4),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isDense: true,
          isExpanded: expand,
          borderRadius: BorderRadius.circular(KashoTokens.rCard),
          dropdownColor: t.raised,
          iconEnabledColor: t.textSecondary,
          icon: const Padding(
            padding: EdgeInsets.only(left: KashoTokens.s1),
            child: Icon(LucideIcons300.chevronDown, size: 16),
          ),
          style: KashoType.label.copyWith(color: t.textPrimary),
          padding: const EdgeInsets.symmetric(vertical: KashoTokens.s2),
          items: [
            for (final MapEntry(:key, :value) in items.entries)
              DropdownMenuItem<T>(
                value: key,
                child: Text(value, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (v) {
            if (v is T) {
              KashoHaptics.play(KashoHaptic.selection);
              onChanged(v);
            }
          },
        ),
      ),
    );
  }
}
