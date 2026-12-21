/// Home (ui-direction v2 §6.1): today's safe-to-spend as the one large
/// number, the purse's voice line under it, then this month and today as
/// quiet grouped lists. Amounts are hidden by default ([AmountPrivacy]).
library;

import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/services.dart' show SystemNavigator;
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/amount_privacy.dart';
import '../../app/capture/capture_review_controller.dart';
import '../../app/capture/capture_service.dart' show ListenerNotConnected;
import '../../app/capture/first_payment_guide.dart';
import '../../app/home_controller.dart';
import '../../app/home_view.dart';
import '../../app/theme/kasho_motion.dart';
import '../../app/theme/kasho_tokens.dart';
import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../../domain/budget/budget_engine.dart';
import '../../domain/budget/cycle.dart';
import '../../domain/budget/cycle_close.dart';
import '../../domain/capture/unread_alert.dart';
import '../../domain/ledger/ledger.dart';
import '../../domain/persona/past_day_lines.dart';
import '../../domain/persona/persona.dart';
import '../../domain/persona/rupee_format.dart';
import '../capture/capture_consent_screen.dart';
import '../capture/first_payment_sheets.dart';
import '../common/components/components.dart';
import '../common/components/pop_message.dart';
import '../common/dates.dart';
import '../common/rupee_input.dart';
import '../inputs/inputs.dart';
import '../inputs/moment_wheels.dart';
import '../plan/plan_chip.dart';
import '../summary/month_review_screen.dart';
import 'activity_screen.dart';
import 'categories_page.dart';
import 'day_entries.dart';
import 'day_summary.dart';
import 'duplicate_question.dart';
import 'fuel_tank.dart';
import 'home_cards.dart';
import 'home_sheets.dart';
import 'limit_text.dart';
import 'money_in_sheet.dart';
import 'refresh_payments.dart';
import 'review_section.dart';
import 'side_menu.dart';
import 'streak_line.dart';
import 'today_hero.dart';

/// The home screen over a [HomeController] (BLUEPRINT §6 home).
class HomeScreen extends StatefulWidget {
  /// Creates the screen.
  const HomeScreen({
    required this.controller,
    required this.accounts,
    this.privacy,
    this.onOpenSettings,
    this.onRefreshPayments,
    this.onEditPlan,
    this.guide,
    this.addSpendRequests,
    super.key,
  });

  /// Changes when a home-screen widget's "+ Add spend" opened Kasho: opens
  /// the add sheet (CEO 2026-12-21).
  final ValueListenable<int>? addSpendRequests;

  /// The first-payment guide (CEO 2026-12-21); none in tests and the demo.
  final FirstPaymentGuide? guide;

  /// Opens "Your plan" (ADR-0013): what the user plans to spend, today or
  /// every day until salary. No control when null.
  final Future<void> Function()? onEditPlan;

  /// State and actions.
  final HomeController controller;

  /// Accounts a spend can come from (first one preselected).
  final List<Account> accounts;

  /// Shown or hidden amounts; hidden (and not remembered) when null.
  final AmountPrivacy? privacy;

  /// Opens Settings: bills, accounts, salary, purse voice (BLUEPRINT §6).
  final VoidCallback? onOpenSettings;

  /// In-app Refresh: re-reads payment alerts still in the notification
  /// shade (ADR-0012). Returns how many new payments were saved, or null
  /// when notification access is off. No button when null.
  final Future<int?> Function()? onRefreshPayments;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  late final AmountPrivacy _privacy = widget.privacy ?? AmountPrivacy();

  /// The day picked in the strip; null means today (v3 §6).
  CalendarDate? _day;

  /// When the back gesture was last used on home (CEO 2026-12-20: swipe
  /// again to exit, like other apps).
  DateTime? _backAt;

  /// How long the second back gesture has to leave Kasho.
  static const _exitWindow = Duration(seconds: 2);

  void _back() {
    final now = DateTime.now();
    final last = _backAt;
    if (last != null && now.difference(last) < _exitWindow) {
      SystemNavigator.pop();
      return;
    }
    _backAt = now;
    showPopMessage(
      context,
      'Swipe again to exit',
      key: const Key('swipe-again'),
    );
  }

  /// Entries of [_day] (null while loading). Today's come with the
  /// snapshot.
  List<DayEntry>? _dayEntries;

  /// Days already loaded, so going back to one is instant; cleared when
  /// home changes (CEO 2026-12-16: no stutter when changing dates).
  final _dayCache = <CalendarDate, List<DayEntry>>{};

  /// [_dayEntries] still shows the previous day while [_day] loads.
  bool _dayStale = false;

  /// How [_day] went (null for today, before tracking, or not loaded yet).
  PastDay? _past;
  final _pastCache = <CalendarDate, PastDay?>{};

  /// Entries being removed: kept off every list until their write is done,
  /// so no reload in between can bring a swiped row back.
  final _removing = <String>{};

  /// Writes still in flight; the day is reloaded only once none are.
  int _writes = 0;

  /// Newest day load; an older load finishing late is dropped.
  int _dayLoad = 0;

  /// Where the day list sits, so the spending bar can scroll to it.
  final _dayKey = GlobalKey();
  final _scaffold = GlobalKey<ScaffoldState>();

  /// The day's stats are open (v4 §3: collapsed by default).
  bool _statsOpen = false;

  /// Add an entry is a round + except at the bottom of home, where it
  /// covers nothing (CEO 2026-12-16, second review).
  bool _addCollapsed = true;

  bool _onScroll(Notification n) {
    final ScrollMetrics m;
    switch (n) {
      case ScrollNotification(:final metrics, :final depth) when depth == 0:
        m = metrics;
      case ScrollMetricsNotification(:final metrics, :final depth)
          when depth == 0:
        m = metrics;
      default:
        return false;
    }
    if (m.axis != Axis.vertical) return false;
    final collapsed = m.extentAfter > 24;
    if (collapsed != _addCollapsed) {
      setState(() => _addCollapsed = collapsed);
    }
    return false;
  }

  /// The day's entries are open, inside the stats.
  bool _listOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.controller.addListener(_onHomeChanged);
    widget.controller.opened();
    WidgetsBinding.instance.addPostFrameCallback((_) => _runGuide());
    widget.addSpendRequests?.addListener(_onAddSpendRequest);
  }

  bool _addingFromWidget = false;

  /// A widget's "+ Add spend": waits for Kasho's return animation to finish
  /// so the sheet slides up smoothly, and never opens twice.
  Future<void> _onAddSpendRequest() async {
    if (_addingFromWidget) return;
    _addingFromWidget = true;
    try {
      await Future<void>.delayed(KashoMotion.of(context).step);
      if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
      await _addSpend();
    } finally {
      _addingFromWidget = false;
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onHomeChanged);
    widget.addSpendRequests?.removeListener(_onAddSpendRequest);
    _refill.dispose();
    WidgetsBinding.instance.removeObserver(this);
    if (widget.privacy == null) _privacy.dispose();
    super.dispose();
  }

  // A new day (or month) may have started while the app was in the
  // background: refresh on resume (ADR-0005 lazy rollover).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.controller.opened();
      // Back from Android's notification-access page: the next step.
      _runGuide();
    }
  }

  bool _guiding = false;

  /// While Kasho waits for the first alert (CEO 2026-12-21).
  bool _waitingFirst = false;

  /// The first alert already opened, so it opens once.
  String? _firstOpened;

  /// Shows the first-payment guide's next prompt, if any.
  Future<void> _runGuide() async {
    final guide = widget.guide;
    if (guide == null || _guiding || !mounted) return;
    _guiding = true;
    try {
      final prompt = await guide.next();
      _waitingFirst = await guide.waitingForFirstAlert();
      if (!mounted) return;
      switch (prompt) {
        case GuidePrompt.turnOn:
          final go = await showKashoSheet<bool>(
            context: context,
            builder: (_) => const TurnOnTrackingSheet(),
          );
          if (go ?? false) {
            await _turnOnAccess(guide);
          } else {
            await guide.later();
          }
        case GuidePrompt.makePayment:
          await showKashoSheet<void>(
            context: context,
            builder: (_) => const FirstPaymentSheet(),
          );
        case GuidePrompt.learned:
          unawaited(KashoHaptics.play(KashoHaptic.light));
          showPopMessage(
            context,
            'Got it. Kasho now knows how your bank writes. Payments like '
            'this are added by themselves.',
          );
        case null:
          break;
      }
    } on Object catch (e) {
      debugPrint('Guide failed: ${e.runtimeType}');
    } finally {
      _guiding = false;
    }
    _openFirstAlert();
  }

  Future<void> _turnOnAccess(FirstPaymentGuide guide) async {
    if (await guide.consented()) {
      await guide.openAccess();
      return;
    }
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => CaptureConsentScreen(onAgree: guide.agreeAndOpen),
      ),
    );
  }

  /// The first alert goes straight to To review: open it for the user.
  /// Answering it ends the wait; the guide then says Kasho learned it.
  void _openFirstAlert() {
    if (!_waitingFirst) return;
    final item = switch (widget.controller.state) {
      HomeReady(:final snapshot) =>
        snapshot.review
            .where((r) => r.transaction.source == TxnSource.notification)
            .firstOrNull,
      _ => null,
    };
    if (item == null || item.transaction.id == _firstOpened) return;
    _firstOpened = item.transaction.id;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await _openReview(item);
      await _runGuide();
    });
  }

  bool _refreshing = false;
  RefreshNote? _refreshNote;

  /// Shows [text] beside the Refresh button for a few seconds.
  void _note(String text) {
    if (!mounted) return;
    final note = RefreshNote(text);
    setState(() => _refreshNote = note);
    Future<void>.delayed(const Duration(milliseconds: 2800), () {
      if (mounted && identical(_refreshNote, note)) {
        setState(() => _refreshNote = null);
      }
    });
  }

  /// Refresh (CEO 2026-12-16, 2026-12-18): reads missed payments, takes a
  /// higher limit for today if money came in, then refills the tank.
  Future<void> _refreshPayments() async {
    final refresh = widget.onRefreshPayments;
    if (_refreshing) return;
    setState(() {
      _refreshing = true;
      _refreshNote = null;
    });
    try {
      final saved = refresh == null ? 0 : await refresh();
      final raised = await widget.controller.applyRaise();
      _refill.play();
      if (raised case (_, final after)) {
        final planned = switch (widget.controller.state) {
          HomeReady(:final snapshot) => snapshot.plan != null,
          _ => false,
        };
        _note(
          voiceText(
            planned
                ? 'Kasho’s number is now ${formatRupees(after)}'
                : 'Today’s limit is now ${formatRupees(after)}',
            maskAmounts: _privacy.hidden,
            language: widget.controller.profile.persona.language,
          ),
        );
        return;
      }
      _note(switch (saved) {
        null => 'Turn on notification access',
        0 => 'All caught up',
        1 => 'Found 1 missed payment',
        final n => 'Found $n missed payments',
      });
    } on ListenerNotConnected {
      _note('Reconnecting to your alerts. Try again in a moment');
    } on Object catch (e) {
      debugPrint('Refresh failed: ${e.runtimeType}');
      _note('Couldn’t refresh. Try again');
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  void _toast(String text) {
    if (!mounted) return;
    showPopMessage(
      context,
      voiceText(
        text,
        maskAmounts: _privacy.hidden,
        language: widget.controller.profile.persona.language,
      ),
    );
  }

  Future<void> _addSpend() async {
    final message = await showKashoSheet<PurseMessage>(
      context: context,
      builder: (_) => AddEntrySheet(
        controller: widget.controller,
        accounts: widget.accounts,
      ),
    );
    if (message != null) _toast(message.text);
  }

  /// Types in an alert Kasho could not read; saving it clears the alert.
  Future<void> _addUnread(UnreadAlert alert) async {
    final message = await showKashoSheet<PurseMessage>(
      context: context,
      builder: (_) => AddEntrySheet(
        controller: widget.controller,
        accounts: widget.accounts,
        from: alert,
      ),
    );
    if (message == null) return;
    final ok = await _write(() => widget.controller.setUnreadHandled(alert));
    _toast(
      ok
          ? message.text
          : "Saved, but the alert couldn't be cleared. Ignore it.",
    );
  }

  Future<void> _dismissUnread(UnreadAlert alert) async {
    final ok = await _write(() => widget.controller.setUnreadHandled(alert));
    if (!ok) {
      _toast("Couldn't ignore it. Try again.");
      return;
    }
    _undoToast('Alert ignored', () async {
      final back = await _write(
        () => widget.controller.setUnreadHandled(alert, handled: false),
      );
      if (!back) _toast("Couldn't bring it back. Try again.");
    });
  }

  // Something changed (a capture, an answer, a delete): an older day being
  // shown may have changed too. Not while one of our own writes is in
  // flight: the controller's optimistic notice comes before the write, and
  // a read then would still see the old row (it reloads after the write).
  /// Plays the refill on Refresh (CEO 2026-12-18).
  final _refill = RefillController();

  /// The rise already offered, so the pop-up shows once per rise.
  Money? _offered;

  /// Money came in or a balance was corrected: says Refresh shows today's
  /// new limit (CEO 2026-12-18, ADR-0005 amendment).
  void _offerRaise() {
    final raise = switch (widget.controller.state) {
      HomeReady(:final snapshot) => snapshot.raiseTo,
      _ => null,
    };
    if (raise == null || raise == _offered || _refreshing) return;
    // Asked where the money goes first; the answer re-prices today.
    if (snapshotHasMoneyInQuestion) return;
    _offered = raise;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      KashoHaptics.play(KashoHaptic.light);
      final plan = switch (widget.controller.state) {
        HomeReady(:final snapshot) => snapshot.plan,
        _ => null,
      };
      showPopMessage(
        context,
        plan == null
            ? 'Money came in. Refresh to see today’s new limit'
            : 'Money came in. Refresh to update Kasho’s number; your plan '
                  'stays as it is',
        actionLabel: 'Refresh',
        onAction: _refreshPayments,
      );
    });
  }

  /// A late entry re-closed a month (ADR-0016 §6): say so once. No amounts,
  /// so it is safe while amounts are hidden.
  void _tellChangedMonths() {
    final months = widget.controller.takeChangedMonths();
    if (months.isEmpty) return;
    final first = months.first;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showPopMessage(
        context,
        'A late entry changed the month from ${formatDay(first.start)}. '
        'What it carried into this month is updated.',
      );
    });
  }

  /// The spending floor cut a goal this cycle (CEO ruling 2026-12-21,
  /// B-07): say so once. Public name only (D13); no amount while hidden.
  void _tellGoalCapCut() {
    final cut = widget.controller.takeGoalCapCut();
    if (cut == null) return;
    final less = _privacy.hidden ? 'less' : '${formatRupeesUp(cut.less)} less';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showPopMessage(
        context,
        'Your goals ask for more than this month can spare, so '
        '${cut.label} gets $less and your days stay funded. You can lower '
        'it or move its date.',
      );
    });
  }

  bool get snapshotHasMoneyInQuestion => switch (widget.controller.state) {
    HomeReady(:final snapshot) => snapshot.moneyInQuestion != null,
    _ => false,
  };

  /// The money in being asked about, so the sheet opens once per entry.
  String? _askedMoneyIn;

  /// Extra money in while goals are behind (CEO ruling B-90): ask once
  /// where it goes. Closing the sheet keeps goals first, and counts as the
  /// answer; it can be changed later from the entry.
  void _offerMoneyIn() {
    final question = switch (widget.controller.state) {
      HomeReady(:final snapshot) => snapshot.moneyInQuestion,
      _ => null,
    };
    if (question == null || question.entry.id == _askedMoneyIn) return;
    _askedMoneyIn = question.entry.id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _askMoneyIn(question);
    });
  }

  Future<void> _askMoneyIn(MoneyInQuestion question) async {
    final forSpending = await showKashoSheet<Money>(
      context: context,
      builder: (_) => MoneyInSheet(question: question, hidden: _privacy.hidden),
    );
    final answer = forSpending ?? question.forSpending ?? Money.zero;
    final ok = await _write(
      () => widget.controller.setMoneyInUse(question.entry.id, answer),
    );
    if (!ok) _toast("Couldn't save that. Try again.");
  }

  void _onHomeChanged() {
    _tellChangedMonths();
    _tellGoalCapCut();
    _openFirstAlert();
    _offerMoneyIn();
    _offerRaise();
    _dayCache.clear();
    _pastCache.clear();
    if (_day != null && _writes == 0) _loadDay(_day!);
  }

  Future<void> _loadDay(CalendarDate day) async {
    final load = ++_dayLoad;
    List<DayEntry> entries;
    PastDay? past;
    try {
      entries = await widget.controller.entriesOn(day);
      past = await widget.controller.pastDay(day);
    } on Object catch (e) {
      debugPrint('Day load failed: ${e.runtimeType}');
      entries = const [];
    }
    _dayCache[day] = entries;
    _pastCache[day] = past;
    if (mounted && _day == day && load == _dayLoad) {
      setState(() {
        _dayEntries = entries;
        _past = past;
        _dayStale = false;
      });
    }
  }

  /// Runs one of home's writes: day reloads wait for it, then one reload
  /// shows the result.
  Future<T> _write<T>(Future<T> Function() run) async {
    _writes++;
    try {
      return await run();
    } finally {
      _writes--;
      if (_writes == 0 && mounted && _day != null) await _loadDay(_day!);
    }
  }

  List<DayEntry>? _shown(List<DayEntry>? entries) => entries == null
      ? null
      : [
          for (final e in entries)
            if (!_removing.contains(e.id)) e,
        ];

  void _selectDay(CalendarDate day, CalendarDate today) {
    if (day == today) {
      setState(() {
        _day = null;
        _dayEntries = null;
        _past = null;
        _dayStale = false;
      });
      return;
    }
    final cached = _dayCache[day];
    if (_pastCache.containsKey(day)) _past = _pastCache[day];
    final state = widget.controller.state;
    final shown = _day == null && state is HomeReady
        ? state.snapshot.entries
        : _dayEntries;
    setState(() {
      _day = day;
      // Keep the last day on screen (dimmed) until this one arrives, so
      // the summary never collapses to a spinner and back.
      _dayEntries = cached ?? shown;
      _dayStale = cached == null;
    });
    _loadDay(day);
  }

  /// The spending bar: show today's entries (stats and list open).
  void _showToday() {
    setState(() {
      _day = null;
      _dayEntries = null;
      _statsOpen = true;
      _listOpen = true;
    });
    final target = _dayKey.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(
        target,
        duration: KashoMotion.of(context).standard,
        curve: KashoMotion.emphasized,
      );
    }
  }

  Future<void> _openBreakdown(HomeSnapshot snapshot) => showKashoSheet<void>(
    context: context,
    builder: (_) =>
        AllowanceBreakdownSheet(snapshot: snapshot, hidden: _privacy.hidden),
  );

  /// All activity, or one account's (the Accounts card).
  Future<void> _openActivity({String? accountId}) => openActivity(
    context,
    controller: widget.controller,
    privacy: _privacy,
    onOpenEntry: _openEntry,
    accountId: accountId,
  );

  /// A side-menu choice (v4 §4).
  void _go(MenuDestination d) {
    Widget? page;
    switch (d) {
      case MenuDestination.home:
        return;
      case MenuDestination.activity:
        _openActivity();
        return;
      case MenuDestination.settings:
        widget.onOpenSettings?.call();
        return;
      case MenuDestination.bills:
        page = billsPage(controller: widget.controller, privacy: _privacy);
      case MenuDestination.categories:
        page = categoriesPage(controller: widget.controller, privacy: _privacy);
      case MenuDestination.review:
        page = monthReviewPage(
          controller: widget.controller,
          privacy: _privacy,
        );
      case MenuDestination.goals:
        page = goalsPage(controller: widget.controller, privacy: _privacy);
      case MenuDestination.accounts:
        page = accountsPage(
          controller: widget.controller,
          privacy: _privacy,
          onOpenAccount: (id) => _openActivity(accountId: id),
        );
    }
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page!));
  }

  Future<void> _openEntry(DayEntry entry) async {
    final action = await showKashoSheet<EntryAction>(
      context: context,
      builder: (_) => EntryDetailSheet(entry: entry, hidden: _privacy.hidden),
    );
    switch (action) {
      case EntryAction.change:
        await _openReview(entry.toReviewItem());
      case EntryAction.remove:
        await _removeEntry(entry);
      case EntryAction.edit:
        await _editEntry(entry);
      case EntryAction.moneyIn:
        final choice = await widget.controller.moneyInChoice(entry.transaction);
        if (choice == null) {
          _toast('Only money in from this month can be moved.');
        } else {
          await _askMoneyIn(choice);
        }
      case null:
        break;
    }
  }

  /// Changes a typed entry in the add sheet (B-36), with Undo.
  Future<void> _editEntry(DayEntry entry) async {
    final undo = await showKashoSheet<Future<bool> Function()>(
      context: context,
      builder: (_) => AddEntrySheet(
        controller: widget.controller,
        accounts: widget.accounts,
        initial: entry.transaction,
      ),
    );
    if (undo == null) return;
    _undoToast('${entry.title} changed', () async {
      final back = await _write(undo);
      if (!back) _toast("Couldn't change it back. Try again.");
    });
  }

  /// Month in review on [cycle] (the leftover card's "See your month").
  void _seeMonth(Cycle cycle) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => monthReviewPage(
        controller: widget.controller,
        privacy: _privacy,
        initial: cycle,
      ),
    ),
  );

  Future<void> _removeEntry(DayEntry entry) async {
    setState(() => _removing.add(entry.id));
    final ok = await _write(() => widget.controller.removeEntry(entry));
    if (mounted) setState(() => _removing.remove(entry.id));
    if (!ok) {
      _toast(
        entry.isCaptured
            ? "Couldn't ignore it. Try again."
            : "Couldn't delete it. Try again.",
      );
      return;
    }
    _undoToast(
      entry.isCaptured ? '${entry.title} ignored' : '${entry.title} deleted',
      () async {
        final back = await _write(() => widget.controller.restoreEntry(entry));
        if (!back) _toast("Couldn't bring it back. Try again.");
      },
    );
  }

  /// CEO 2026-12-16: every swipe can be undone.
  void _undoToast(String text, Future<void> Function() undo) {
    if (!mounted) return;
    showPopMessage(
      context,
      text,
      key: const Key('undo-toast'),
      actionKey: const Key('undo'),
      actionLabel: 'Undo',
      onAction: undo,
    );
  }

  Future<void> _answer(ReviewItem item, ReviewChoice choice) async {
    final ok = await _write(() => widget.controller.resolve(item, choice));
    if (!ok) _toast("Couldn't save that. Try again.");
  }

  Future<void> _openReview(ReviewItem item) async {
    final accounts = await widget.controller.pickableAccounts();
    final bills = await widget.controller.activeBills();
    if (!mounted) return;
    final answer = await showKashoSheet<ReviewAnswer>(
      context: context,
      builder: (_) =>
          ReviewChoiceSheet(item: item, accounts: accounts, bills: bills),
    );
    if (answer == null) return;
    final ok = await _write(
      () => widget.controller.resolve(
        item,
        answer.choice,
        accountId: answer.accountId,
        fixedCostId: answer.fixedCostId,
      ),
    );
    if (!ok) _toast("Couldn't save that. Try again.");
  }

  Money? _limitNow() => switch (widget.controller.state) {
    HomeReady(:final snapshot) => snapshot.day.allowance,
    _ => null,
  };

  Future<void> _chooseLeftover(ClosedCycle pending) async {
    final goals = await widget.controller.leftoverGoals();
    if (!mounted) return;
    final hidden = _privacy.hidden;
    final decision = await showKashoSheet<LeftoverDecision>(
      context: context,
      builder: (context) => KashoSheet(
        title: hidden
            ? 'Where should last month go?'
            : 'Where should ${formatRupees(pending.leftover)} go?',
        child: SingleChildScrollView(
          child: GroupedList(
            children: [
              for (final g in goals)
                DetailRow(
                  leading: LucideIcons300.target,
                  label: 'Into ${g.publicName}',
                  onTap: () => Navigator.of(context).pop(LeftoverToGoal(g.id)),
                ),
              DetailRow(
                key: const Key('leftover-carry'),
                leading: LucideIcons300.wallet,
                label: 'Keep it to spend this month',
                onTap: () =>
                    Navigator.of(context).pop(const LeftoverCarryOver()),
              ),
            ],
          ),
        ),
      ),
    );
    if (decision == null) return;
    final before = _limitNow();
    try {
      await widget.controller.decideLeftover(pending, decision);
    } on Object catch (e) {
      debugPrint('Leftover choice failed: ${e.runtimeType}');
      _toast("Couldn't save that choice. Pull down and try again.");
      return;
    }
    // The choice re-prices today (ADR-0005 amendment): say how.
    _toast(
      limitMovedText(
        done: decision is LeftoverCarryOver
            ? '${formatRupees(pending.leftover)} added to this month'
            : '${formatRupees(pending.leftover)} saved',
        before: before,
        after: _limitNow(),
        plan: switch (widget.controller.state) {
          HomeReady(:final snapshot) => snapshot.plan,
          _ => null,
        },
        hidden: _privacy.hidden,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => RefillScope(
    controller: _refill,
    child: ListenableBuilder(
      listenable: Listenable.merge([widget.controller, _privacy]),
      builder: (context, _) {
        final t = KashoTokens.of(context);
        final state = widget.controller.state;
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _back();
          },
          child: Scaffold(
            key: _scaffold,
            backgroundColor: t.bg,
            drawerScrimColor: t.scrim,
            // Edge swipes are only Android's back ("Swipe again to exit");
            // the menu opens from its button (CEO 2026-12-20).
            drawerEnableOpenDragGesture: false,
            drawer: HomeMenu(
              showSettings: widget.onOpenSettings != null,
              toCategorise: switch (state) {
                HomeReady(:final snapshot) => snapshot.categories.needed.length,
                _ => 0,
              },
              onSelect: _go,
            ),
            body: GlassBackdrop(
              warmth: state is HomeReady && !_privacy.hidden
                  ? tankWarmth(
                      _day != null && _past != null
                          ? _past!.used
                          : _usedOf(state.snapshot.limitDay),
                    )
                  : 0,
              child: SafeArea(
                child: switch (state) {
                  HomeLoading() => const Center(
                    child: SizedBox(width: 96, child: QuietProgress()),
                  ),
                  HomeFailed(:final message) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(KashoTokens.s6),
                      child: Text(
                        message,
                        textAlign: TextAlign.center,
                        style: KashoType.body.copyWith(color: t.textSecondary),
                      ),
                    ),
                  ),
                  HomeReady(:final snapshot) => Stack(
                    children: [
                      Positioned.fill(
                        child: NotificationListener<Notification>(
                          onNotification: _onScroll,
                          child: RefreshIndicator(
                            color: t.accent,
                            backgroundColor: t.raised,
                            onRefresh: widget.controller.refresh,
                            child: _HomeBody(
                              snapshot: snapshot,
                              name: widget.controller.profile.displayName,
                              language:
                                  widget.controller.profile.persona.language,
                              privacy: _privacy,
                              onLeftover: _chooseLeftover,
                              onSeeMonth: _seeMonth,
                              selectedDay: _day ?? snapshot.today,
                              dayEntries: _shown(
                                _day == null ? snapshot.entries : _dayEntries,
                              ),
                              dayKey: _dayKey,
                              dayStale: _dayStale,
                              past: _day == null ? null : _past,
                              onSelectDay: (d) => _selectDay(d, snapshot.today),
                              onOpenEntry: _openEntry,
                              onRemoveEntry: _removeEntry,
                              onShowToday: _showToday,
                              onOpenBreakdown: () => _openBreakdown(snapshot),
                              onOpenActivity: _openActivity,
                              statsOpen: _statsOpen,
                              listOpen: _listOpen,
                              onToggleStats: () => setState(() {
                                _statsOpen = !_statsOpen;
                                if (!_statsOpen) _listOpen = false;
                              }),
                              onToggleList: () =>
                                  setState(() => _listOpen = !_listOpen),
                              onOpenMenu: () =>
                                  _scaffold.currentState?.openDrawer(),
                              onRefreshPayments:
                                  widget.onRefreshPayments == null
                                  ? null
                                  : _refreshPayments,
                              refreshing: _refreshing,
                              refreshNote: _refreshNote,
                              onOpenGoals: () => _go(MenuDestination.goals),
                              onConfirm: (i) =>
                                  _answer(i, i.suggested ?? ReviewChoice.spend),
                              onIgnore: (i) => _answer(i, ReviewChoice.ignore),
                              onOpenReview: _openReview,
                              onAddUnread: _addUnread,
                              onDismissUnread: _dismissUnread,
                              onPickBalance: () =>
                                  _go(MenuDestination.accounts),
                              onEditPlan: widget.onEditPlan,
                            ),
                          ),
                        ),
                      ),
                      // Pinned glass: the list scrolls under it (v4 §2).
                      Positioned(
                        left: KashoTokens.gutter,
                        right: KashoTokens.gutter,
                        bottom: KashoTokens.s4,
                        child: GlassButton(
                          key: const Key('add-spend'),
                          icon: LucideIcons300.plus,
                          label: 'Add an entry',
                          collapsed: _addCollapsed,
                          onPressed: _addSpend,
                        ),
                      ),
                    ],
                  ),
                },
              ),
            ),
          ),
        );
      },
    ),
  );
}

/// Greeting by time of day.
String _greeting(DateTime now, String? name) {
  final part = now.hour < 12
      ? 'Good morning'
      : now.hour < 17
      ? 'Good afternoon'
      : 'Good evening';
  return name == null ? part : '$part, $name';
}

class _HomeBody extends StatelessWidget {
  const _HomeBody({
    required this.snapshot,
    required this.name,
    required this.language,
    required this.privacy,
    required this.onLeftover,
    this.onSeeMonth,
    required this.selectedDay,
    required this.dayEntries,
    required this.dayStale,
    required this.past,
    required this.dayKey,
    required this.onSelectDay,
    required this.onOpenEntry,
    required this.onRemoveEntry,
    required this.onShowToday,
    required this.onOpenBreakdown,
    required this.onOpenActivity,
    required this.statsOpen,
    required this.listOpen,
    required this.onToggleStats,
    required this.onToggleList,
    required this.onOpenMenu,
    this.onRefreshPayments,
    this.refreshing = false,
    this.refreshNote,
    required this.onOpenGoals,
    required this.onConfirm,
    required this.onIgnore,
    required this.onOpenReview,
    required this.onAddUnread,
    required this.onDismissUnread,
    required this.onPickBalance,
    this.onEditPlan,
  });

  final VoidCallback onPickBalance;
  final Future<void> Function()? onEditPlan;

  final HomeSnapshot snapshot;
  final String? name;
  final PurseLanguage language;
  final AmountPrivacy privacy;
  final ValueChanged<ClosedCycle> onLeftover;

  /// Opens Month in review on a closed cycle (WP 1e-03).
  final ValueChanged<Cycle>? onSeeMonth;
  final CalendarDate selectedDay;
  final List<DayEntry>? dayEntries;

  /// [dayEntries] belong to the previous day while the picked one loads.
  final bool dayStale;

  /// The picked past day, shown in the hero instead of today.
  final PastDay? past;
  final GlobalKey dayKey;
  final ValueChanged<CalendarDate> onSelectDay;
  final ValueChanged<DayEntry> onOpenEntry;
  final ValueChanged<DayEntry> onRemoveEntry;
  final VoidCallback onShowToday;
  final VoidCallback onOpenBreakdown;
  final VoidCallback onOpenActivity;
  final bool statsOpen;
  final bool listOpen;
  final VoidCallback onToggleStats;
  final VoidCallback onToggleList;
  final VoidCallback onOpenMenu;
  final VoidCallback? onRefreshPayments;
  final bool refreshing;
  final RefreshNote? refreshNote;
  final VoidCallback onOpenGoals;
  final ValueChanged<ReviewItem> onConfirm;
  final ValueChanged<ReviewItem> onIgnore;
  final ValueChanged<ReviewItem> onOpenReview;
  final ValueChanged<UnreadAlert> onAddUnread;
  final ValueChanged<UnreadAlert> onDismissUnread;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final motion = KashoMotion.of(context);
    final s = snapshot;
    // The plan, when set, is the limit the hero and tank show (ADR-0013).
    final day = s.limitDay;
    final hidden = privacy.hidden;
    final used = _usedOf(day);
    final dayOfCycle = s.cycle.lengthInDays - day.daysLeft + 1;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      // Room under the last card for the pinned glass button.
      padding: const EdgeInsets.fromLTRB(
        KashoTokens.gutter,
        KashoTokens.s2,
        KashoTokens.gutter,
        56 + KashoTokens.s4 + KashoTokens.s8,
      ),
      children: [
        Text(
          _greeting(DateTime.now(), name),
          style: KashoType.headline.copyWith(color: t.textPrimary),
        ),
        Text(
          formatDay(s.today),
          style: KashoType.caption.copyWith(color: t.textTertiary),
        ),
        // Menu and eye under the greeting, on the left, within reach
        // (CEO 2026-12-16); the first sits on the gutter edge.
        Transform.translate(
          offset: const Offset(-KashoTokens.s3, 0),
          child: Row(
            children: [
              KashoIconButton(
                key: const Key('open-menu'),
                icon: LucideIcons300.menu,
                tooltip: 'Menu',
                color: t.textSecondary,
                onPressed: onOpenMenu,
              ),
              KashoIconButton(
                key: const Key('toggle-amounts'),
                icon: privacy.hiddenByChoice
                    ? LucideIcons300.eyeOff
                    : LucideIcons300.eye,
                tooltip: privacy.hiddenByChoice
                    ? 'Show amounts'
                    : 'Hide amounts',
                color: t.textSecondary,
                onPressed: () {
                  KashoHaptics.play(KashoHaptic.light);
                  privacy.toggle();
                },
              ),
              if (onRefreshPayments != null)
                RefreshPaymentsButton(
                  busy: refreshing,
                  onPressed: onRefreshPayments!,
                ),
              const SizedBox(width: KashoTokens.s2),
              Flexible(
                // Pops out of the Refresh button and back into it.
                child: AnimatedSwitcher(
                  duration: motion.pop,
                  reverseDuration: motion.quick,
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.centerLeft,
                    children: [...previous, ?current],
                  ),
                  transitionBuilder: (child, animation) => popTransition(
                    child,
                    animation,
                    alignment: Alignment.centerLeft,
                  ),
                  child: switch (refreshNote) {
                    final note? => HopNote(
                      key: ValueKey(note),
                      text: note.text,
                    ),
                    null => const SizedBox.shrink(),
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: KashoTokens.s8),
        FadeUp(
          index: 0,
          child: FuelTank(
            used: past?.used ?? used,
            hidden: hidden,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: KashoTokens.s4,
                vertical: KashoTokens.s6,
              ),
              child: AnimatedSwitcher(
                duration: motion.standard,
                child: switch (past) {
                  final p? => _PastHero(
                    key: ValueKey(p.day),
                    past: p,
                    onShowToday: onShowToday,
                    hidden: hidden,
                    privacy: privacy,
                  ),
                  null => TodayHero(
                    key: const ValueKey('today'),
                    day: day,
                    hidden: hidden,
                    privacy: privacy,
                    onOpenBreakdown: onOpenBreakdown,
                    onShowToday: onShowToday,
                    balance: s.balance,
                    onPickBalance: onPickBalance,
                  ),
                },
              ),
            ),
          ),
        ),
        if (onEditPlan case final editPlan?) ...[
          const SizedBox(height: KashoTokens.s3),
          // Kept, invisible, on a past day: the page keeps its height, so
          // the day strip never jumps under the finger (CEO 2026-12-20).
          Visibility(
            key: const Key('plan-area'),
            visible: past == null,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: Column(
              children: [
                Center(
                  child: PlanChip(
                    plan: s.plan,
                    kashoSays: s.day.allowance,
                    hidden: hidden,
                    onTap: editPlan,
                  ),
                ),
                StreakLine(days: s.streak, language: language),
              ],
            ),
          ),
          const SizedBox(height: KashoTokens.s6),
        ] else
          const SizedBox(height: KashoTokens.s10),
        FadeUp(
          index: 1,
          child: HeroLines(
            lines: 3,
            style: KashoType.voice,
            child: VoiceLine(
              switch (past) {
                final p? => pastDayLine(
                  spent: p.spent,
                  limit: p.limit,
                  language: language,
                  seed: p.day.day,
                ),
                null => s.greeting.text,
              },
              key: const Key('voice-line'),
              maskAmounts: hidden,
              language: language,
              textAlign: TextAlign.center,
            ),
          ),
        ),
        if (s.review.isNotEmpty || s.unread.isNotEmpty) ...[
          const SizedBox(height: KashoTokens.s8),
          FadeUp(
            index: 2,
            child: ReviewSection(
              items: s.review,
              accountNames: {
                for (final a in s.accounts) a.account.id: a.account.name,
              },
              hidden: hidden,
              onConfirm: onConfirm,
              onIgnore: onIgnore,
              onOpen: onOpenReview,
              unread: s.unread,
              onAddUnread: onAddUnread,
              onDismissUnread: onDismissUnread,
            ),
          ),
        ],
        const SizedBox(height: KashoTokens.s8),
        FadeUp(
          index: 3,
          child: Column(
            key: dayKey,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionLabel(
                selectedDay == s.today
                    ? 'Today'
                    : '${weekdayOf(selectedDay)}, ${formatDay(selectedDay)}',
              ),
              const SizedBox(height: KashoTokens.s3),
              DayStrip(
                today: s.today,
                selected: selectedDay,
                onSelect: onSelectDay,
                spentOn: daysWithSpending(s.week),
              ),
              const SizedBox(height: KashoTokens.s3),
              _SmoothSize(
                duration: motion.standard,
                child: AnimatedOpacity(
                  opacity: dayStale ? 0.4 : 1,
                  duration: motion.quick,
                  child: DaySummaryCard(
                    entries: dayEntries,
                    hidden: hidden,
                    statsOpen: statsOpen,
                    listOpen: listOpen,
                    onToggleStats: onToggleStats,
                    onToggleList: onToggleList,
                    emptyText: selectedDay == s.today
                        ? 'Nothing recorded yet today.'
                        : 'Nothing recorded this day.',
                    list: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DayEntryList(
                          entries: dayEntries ?? const [],
                          hidden: hidden,
                          onOpen: onOpenEntry,
                          onRemove: onRemoveEntry,
                        ),
                        const SizedBox(height: KashoTokens.s2),
                        Text(
                          'Tap an entry for its details. Swipe left to remove it.',
                          style: KashoType.caption.copyWith(
                            color: t.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: QuietButton(
                  key: const Key('all-activity'),
                  label: 'All activity',
                  onPressed: onOpenActivity,
                ),
              ),
            ],
          ),
        ),
        if (s.savingsGoals.isNotEmpty) ...[
          const SizedBox(height: KashoTokens.s8),
          FadeUp(
            index: 4,
            child: PlannedToSaveCard(
              goals: s.savingsGoals,
              hidden: hidden,
              onOpen: onOpenGoals,
            ),
          ),
        ],
        if (s.week.any((d) => d.spent != Money.zero)) ...[
          const SizedBox(height: KashoTokens.s8),
          FadeUp(
            index: 4,
            child: WeekCard(
              week: s.week,
              selected: selectedDay,
              hidden: hidden,
              onSelectDay: onSelectDay,
            ),
          ),
        ],
        const SizedBox(height: KashoTokens.s8),
        FadeUp(
          index: 5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionLabel(
                'This month',
                trailing: Text(
                  'Day $dayOfCycle of ${s.cycle.lengthInDays}',
                  style: KashoType.caption.copyWith(color: t.textTertiary),
                ),
              ),
              const SizedBox(height: KashoTokens.s3),
              GroupedList(
                glass: true,
                children: [
                  _AmountRow(
                    key: const Key('free-this-month'),
                    label: 'Free this month',
                    amount: s.budget.remaining,
                    hidden: hidden,
                    onTap: onOpenBreakdown,
                  ),
                  DetailRow(
                    label: 'Next salary',
                    value: day.daysLeft == 1
                        ? 'Tomorrow'
                        : 'In ${day.daysLeft} days',
                  ),
                  for (final pending in s.pendingLeftovers) ...[
                    _AmountRow(
                      key: ValueKey(('leftover-card', pending.cycle.start)),
                      label: 'Left from last month',
                      caption:
                          'Choose where it goes. From '
                          '${formatDay(pending.defaultDecisionDay)} it goes '
                          'to your top goal, or stays in this month.',
                      amount: pending.leftover,
                      hidden: hidden,
                      accent: true,
                      onTap: () => onLeftover(pending),
                    ),
                    if (onSeeMonth != null)
                      DetailRow(
                        key: ValueKey(('see-month', pending.cycle.start)),
                        leading: LucideIcons300.calendarRange,
                        label: 'See your month',
                        caption:
                            '${formatDay(pending.cycle.start)} – '
                            '${formatDay(pending.cycle.end)}',
                        onTap: () => onSeeMonth!(pending.cycle),
                      ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.label,
    required this.amount,
    required this.hidden,
    this.caption,
    this.accent = false,
    this.onTap,
    super.key,
  });

  final String label;
  final Money amount;
  final bool hidden;
  final String? caption;
  final bool accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return DetailRow(
      label: label,
      caption: caption,
      onTap: onTap,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          MoneyText(
            formatRupees(amount),
            hidden: hidden,
            textAlign: TextAlign.end,
            style: KashoType.amount.copyWith(
              color: accent ? t.accent : t.textPrimary,
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: KashoTokens.s2),
            Icon(LucideIcons300.chevronRight, size: 18, color: t.textTertiary),
          ],
        ],
      ),
    );
  }
}

/// What the add sheet records.
enum _Entry { spend, salary, income }

/// The add-entry sheet (ui-direction v2 §6.2): a spend, the salary or other
/// money in. The amount is typed on the number keyboard in a large, centred
/// field; the sheet keeps the amount, the note and Save above the keyboard
/// without scrolling.
class AddEntrySheet extends StatefulWidget {
  /// Creates the sheet.
  const AddEntrySheet({
    required this.controller,
    required this.accounts,
    this.from,
    this.initial,
    super.key,
  });

  /// The alert being typed in: suggests the amount and dates the entry.
  final UnreadAlert? from;

  /// A typed spend or money in being changed (B-36): the sheet starts from
  /// it, keeps its kind, offers its day and time, and pops the undo
  /// (`HomeController.editEntry`).
  final LedgerTransaction? initial;

  /// Records the entry.
  final HomeController controller;

  /// Accounts to pick from (first preselected).
  final List<Account> accounts;

  @override
  State<AddEntrySheet> createState() => _AddEntrySheetState();
}

class _AddEntrySheetState extends State<AddEntrySheet> {
  late final _amount = TextEditingController(
    text: switch (widget.initial?.amount ?? widget.from?.amount) {
      final m? => _typed(m),
      null => '',
    },
  );
  late final _note = TextEditingController(text: widget.initial?.merchant);
  late String _accountId =
      widget.initial?.accountId ?? widget.accounts.first.id;
  late _Entry _entry =
      (widget.initial?.type == TxnType.income ||
          (widget.from?.moneyIn ?? false))
      ? _Entry.income
      : _Entry.spend;

  /// When a changed entry happened; null: as it was.
  CalendarDate? _day;
  int? _minutes;
  String? _error;
  bool _saving = false;

  /// [m] as the user would type it: "250" or "250.50".
  static String _typed(Money m) {
    final paise = m.paise % 100;
    final rupees = '${m.paise ~/ 100}';
    return paise == 0 ? rupees : '$rupees.${paise.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final amount = parseRupees(_amount.text);
    if (amount == null || amount == Money.zero) {
      setState(() => _error = 'Enter an amount, e.g. 250');
      return;
    }
    setState(() => _saving = true);
    final Object? message;
    try {
      if (widget.initial != null) {
        message = await _change(widget.initial!, amount);
      } else {
        // B-26: the same spend may already be in from its bank alert.
        final answer = _entry != _Entry.spend
            ? (add: true, alertId: null)
            : await addDespiteAlert(
                context,
                widget.controller,
                amount: amount,
                paidAt: widget.from?.postedAt,
              );
        if (answer == null || !answer.add) {
          if (!mounted) return;
          if (answer == null) return setState(() => _saving = false);
          return Navigator.of(context).pop(_notAdded);
        }
        message = await _record(amount, separateFrom: answer.alertId);
      }
    } on Object catch (e) {
      debugPrint('Saving entry failed: ${e.runtimeType}');
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = "Couldn't save. Try again; nothing was recorded twice.";
      });
      return;
    }
    if (message == null) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = "Couldn't save the change. Try again.";
      });
      return;
    }
    if (mounted) Navigator.of(context).pop(message);
  }

  static const _notAdded = PurseMessage(
    text: 'Not added: Kasho already has it from your bank alert.',
    mood: Mood.happy,
  );

  Future<PurseMessage> _record(Money amount, {String? separateFrom}) async =>
      switch (_entry) {
        _Entry.spend => await widget.controller.addSpend(
          amount: amount,
          accountId: _accountId,
          merchant: _note.text,
          paidAt: widget.from?.postedAt,
          separateFrom: separateFrom,
        ),
        _Entry.salary || _Entry.income => await widget.controller.addIncome(
          amount: amount,
          accountId: _accountId,
          isSalary: _entry == _Entry.salary,
          note: _note.text,
          paidAt: widget.from?.postedAt,
        ),
      };

  /// Saves the change to [old] and returns its undo (B-36).
  Future<Future<bool> Function()?> _change(
    LedgerTransaction old,
    Money amount,
  ) {
    final c = widget.controller;
    var at = old.timestamp;
    var date = old.date;
    if (_day != null || _minutes != null) {
      final d = _day ?? old.date;
      final local = old.timestamp.toLocal();
      final m = _minutes ?? local.hour * 60 + local.minute;
      at = DateTime(d.year, d.month, d.day, m ~/ 60, m % 60);
      // Never in the future.
      if (at.isAfter(c.now())) at = c.now();
      date = d;
    }
    return c.editEntry(
      old,
      LedgerTransaction(
        id: old.id,
        accountId: _accountId,
        amount: amount,
        direction: old.direction,
        type: old.type,
        date: date,
        timestamp: at,
        source: old.source,
        merchant: _note.text,
      ),
    );
  }

  /// Picks the day and time of a changed entry.
  Future<void> _pickWhen(LedgerTransaction old) async {
    final today = widget.controller.today();
    final current = _day ?? old.date;
    final local = old.timestamp.toLocal();
    var minutes = _minutes ?? local.hour * 60 + local.minute;
    var day = current;
    // Only days of this cycle that were tracked, up to today.
    final cycleStart = widget.controller.calendar.cycleContaining(today).start;
    final tracked = widget.controller.profile.trackingStart;
    final earliest = tracked.isAfter(cycleStart) ? tracked : cycleStart;
    final days = [
      for (var d = today; !d.isBefore(earliest); d = d.addDays(-1)) d,
      if (current.isBefore(earliest)) current,
    ];
    String label(CalendarDate d) => d == today
        ? 'Today'
        : d == today.addDays(-1)
        ? 'Yesterday'
        : '${weekdayOf(d)} ${formatDay(d)}';
    final ok = await showKashoSheet<bool>(
      context: context,
      builder: (context) => KashoSheet(
        title: 'When was it?',
        action: PrimaryButton(
          key: const Key('when-save'),
          label: 'Done',
          onPressed: () => Navigator.of(context).pop(true),
        ),
        child: MomentWheels(
          minutes: minutes,
          days: days,
          day: current,
          dayLabel: label,
          onChanged: (d, m) {
            day = d ?? day;
            minutes = m;
          },
        ),
      ),
    );
    if (ok != true || !mounted) return;
    setState(() {
      _day = day;
      _minutes = minutes;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final spending = _entry == _Entry.spend;
    final amountStyle = KashoType.amountInput.copyWith(
      fontSize: 44,
      color: t.textPrimary,
    );
    final initial = widget.initial;
    return KashoSheet(
      title: switch (_entry) {
        _Entry.spend when initial != null => 'Change spend',
        _Entry.income when initial != null => 'Change money in',
        _Entry.spend => 'New spend',
        _Entry.salary => 'Salary received',
        _Entry.income => 'Money in',
      },
      // A change keeps the entry's kind (B-36).
      header: initial != null
          ? null
          : KashoSegmented<_Entry>(
              key: const Key('entry-kind'),
              segments: const {
                _Entry.spend: 'Spend',
                _Entry.salary: 'Salary',
                _Entry.income: 'Other in',
              },
              selected: _entry,
              onChanged: (e) => setState(() => _entry = e),
            ),
      action: PrimaryButton(
        key: const Key('save-spend'),
        label: 'Save',
        busy: _saving,
        onPressed: _saving ? null : _save,
      ),
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.from case final alert?)
              Text(
                'Alert from ${formatMoment(alert.postedAt)}. Check the amount '
                'in your messages.',
                key: const Key('from-alert'),
                textAlign: TextAlign.center,
                style: KashoType.caption.copyWith(color: t.textSecondary),
              ),
            TextField(
              key: const Key('spend-amount'),
              controller: _amount,
              autofocus: true,
              textAlign: TextAlign.center,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: amountStyle,
              cursorColor: t.accent,
              cursorWidth: 1.5,
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              decoration: InputDecoration(
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                hintText: '0',
                hintStyle: amountStyle.copyWith(color: t.textTertiary),
                prefixText: '₹ ',
                prefixStyle: amountStyle.copyWith(
                  fontSize: 22,
                  color: t.textSecondary,
                ),
                errorText: _error,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: KashoTokens.s2,
                ),
              ),
            ),
            const SizedBox(height: KashoTokens.s3),
            KashoTextField(
              key: const Key('spend-note'),
              controller: _note,
              hint: spending
                  ? 'Where? Swiggy, auto, chai… (optional)'
                  : 'From? Bonus, cashback… (optional)',
              textCapitalization: TextCapitalization.sentences,
            ),
            if (widget.accounts.length > 1) ...[
              const SizedBox(height: KashoTokens.s4),
              KashoChoiceChips<String>(
                scroll: true,
                options: {for (final a in widget.accounts) a.id: a.name},
                selected: _accountId,
                onChanged: (id) => setState(() => _accountId = id),
              ),
            ],
            if (initial != null) ...[
              const SizedBox(height: KashoTokens.s4),
              GroupedList(
                children: [
                  DetailRow(
                    key: const Key('entry-when'),
                    dense: true,
                    label: 'When',
                    value: _whenText(initial),
                    onTap: () => _pickWhen(initial),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _whenText(LedgerTransaction old) {
    final d = _day ?? old.date;
    final local = old.timestamp.toLocal();
    final m = _minutes ?? local.hour * 60 + local.minute;
    final at = DateTime(d.year, d.month, d.day, m ~/ 60, m % 60);
    return '${formatDay(d)}, ${formatTime(at)}';
  }
}

/// [AnimatedSize] that is skipped under Remove animations (a zero-length
/// AnimatedSize re-dirties itself during layout).
class _SmoothSize extends StatelessWidget {
  const _SmoothSize({required this.duration, required this.child});

  final Duration duration;
  final Widget child;

  @override
  Widget build(BuildContext context) => duration == Duration.zero
      ? child
      : AnimatedSize(
          duration: duration,
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: child,
        );
}

/// Share of today's limit used, 0…1.
double _usedOf(DayStatus day) => day.allowance.isPositive
    ? (day.spentToday.paise / day.allowance.paise).clamp(0.0, 1.0)
    : (day.spentToday.isPositive ? 1.0 : 0.0);

/// The hero for a picked past day (CEO 2026-12-16): what was spent against
/// that day's limit, and what the difference did to the days after it.
class _PastHero extends StatelessWidget {
  const _PastHero({
    required this.past,
    required this.onShowToday,
    required this.hidden,
    required this.privacy,
    super.key,
  });

  final PastDay past;
  final VoidCallback onShowToday;
  final bool hidden;
  final AmountPrivacy privacy;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final over = past.difference.isNegative;
    String m(String text) => hidden ? maskRupees(text) : text;
    return Column(
      key: const Key('past-hero'),
      children: [
        Text(
          'SPENT ON ${weekdayOf(past.day)}, ${formatDay(past.day)}'
              .toUpperCase(),
          style: KashoType.overline.copyWith(color: t.textTertiary),
        ),
        const SizedBox(height: KashoTokens.s4),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onLongPressStart: (_) => privacy.peek(true),
          onLongPressEnd: (_) => privacy.peek(false),
          onLongPressCancel: () => privacy.peek(false),
          child: HeroAmount(
            key: const Key('past-spent'),
            amount: past.spent,
            hidden: hidden,
          ),
        ),
        const SizedBox(height: KashoTokens.s5),
        // Same place, same gesture as today's share: back to today.
        SpentShare(
          label: hidden
              ? 'Back to today'
              : spentShareLabel(past.spent, past.limit),
          semanticLabel: 'Back to today',
          over: over && !hidden,
          onTap: onShowToday,
        ),
        const SizedBox(height: KashoTokens.s3),
        HeroLines(
          lines: 1,
          style: KashoType.callout,
          child: Text(
            m(
              'of ${formatRupees(past.limit)} '
              '${past.recorded ? 'that day' : '(about)'}',
            ),
            key: const Key('past-limit'),
            maxLines: 1,
            style: KashoType.callout.copyWith(
              color: t.textSecondary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(height: KashoTokens.s2),
        HeroLines(
          style: KashoType.callout,
          child: Text(
            m(past.effectLine),
            key: const Key('past-effect'),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: KashoType.callout.copyWith(
              color: over ? t.attention : t.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
