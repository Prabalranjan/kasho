/// Month in review (WP 1e-03): menu → "Month in review", or "See your
/// month" on the month-end leftover card. One cycle at a time: the
/// equation (in − bills − goals − spent = left, to the paise, from the
/// engine's own numbers), spending by category, and the days within the
/// limit with the best and toughest day. Amounts follow the eye; goals are
/// shown as one total, so a surprise goal is never named (D13).
library;

import 'package:material_ui/material_ui.dart';

import '../../app/amount_privacy.dart';
import '../../app/home_controller.dart';
import '../../app/summary/month_review_controller.dart';
import '../../app/theme/kasho_motion.dart';
import '../../app/theme/kasho_tokens.dart';
import '../../core/money.dart';
import '../../domain/budget/cycle.dart';
import '../../domain/persona/persona.dart';
import '../../domain/persona/review_lines.dart';
import '../../domain/persona/rupee_format.dart';
import '../../domain/summary/month_review.dart';
import '../common/components/components.dart';
import '../common/dates.dart';
import '../home/day_entries.dart' show weekdayOf;
import '../home/side_menu.dart';

/// The Month in review page over [controller], opening on [initial] (the
/// running cycle when null).
Widget monthReviewPage({
  required HomeController controller,
  required AmountPrivacy privacy,
  Cycle? initial,
}) => MenuPage(
  key: const Key('month-review-page'),
  title: 'Month in review',
  controller: controller,
  privacy: privacy,
  content: (context, s) => [
    MonthReviewView(
      key: const Key('month-review'),
      controller: MonthReviewController.fromHome(controller),
      hidden: privacy.hidden,
      language: controller.profile.persona.language,
      initial: initial,
    ),
  ],
);

/// The review itself: cycle picker, the companion's line, the equation,
/// categories and days.
class MonthReviewView extends StatefulWidget {
  /// Creates the view.
  const MonthReviewView({
    required this.controller,
    required this.hidden,
    required this.language,
    this.initial,
    super.key,
  });

  /// Loads the cycles and their reviews.
  final MonthReviewController controller;

  /// Amounts masked.
  final bool hidden;

  /// The companion's language.
  final PurseLanguage language;

  /// The cycle to open on; the running one when null.
  final Cycle? initial;

  @override
  State<MonthReviewView> createState() => _MonthReviewViewState();
}

class _MonthReviewViewState extends State<MonthReviewView> {
  List<Cycle>? _cycles;
  Cycle? _cycle;
  MonthReview? _review;
  bool _failed = false;
  int _load = 0;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      final cycles = await widget.controller.cycles();
      if (!mounted) return;
      final initial = widget.initial;
      setState(() {
        _cycles = cycles;
        _cycle = initial != null && cycles.contains(initial)
            ? initial
            : cycles.first;
      });
      await _show(_cycle!);
    } on Object catch (e) {
      debugPrint('Month review failed: ${e.runtimeType}');
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _show(Cycle cycle) async {
    final load = ++_load;
    setState(() => _cycle = cycle);
    try {
      final review = await widget.controller.load(cycle);
      if (!mounted || load != _load) return;
      setState(() {
        _review = review;
        _failed = false;
      });
    } on Object catch (e) {
      debugPrint('Month review failed: ${e.runtimeType}');
      if (mounted && load == _load) setState(() => _failed = true);
    }
  }

  String _label(Cycle c, int index) =>
      index == 0 ? 'This month' : '${formatDay(c.start)} – ${formatDay(c.end)}';

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final cycles = _cycles;
    final review = _review;
    if (_failed && review == null) {
      return Text(
        'Kasho could not load this month. Go back and try again.',
        style: KashoType.body.copyWith(color: t.textSecondary),
      );
    }
    if (cycles == null || review == null) {
      return const Padding(
        padding: EdgeInsets.only(top: KashoTokens.s10),
        child: Center(child: SizedBox(width: 96, child: QuietProgress())),
      );
    }
    return AnimatedOpacity(
      opacity: review.cycle == _cycle ? 1 : 0.4,
      duration: KashoMotion.of(context).quick,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (cycles.length > 1) ...[
            KashoChoiceChips<Cycle>(
              key: const Key('review-cycles'),
              scroll: true,
              options: {for (final (i, c) in cycles.indexed) c: _label(c, i)},
              selected: _cycle,
              onChanged: _show,
            ),
            const SizedBox(height: KashoTokens.s5),
          ],
          VoiceLine(
            monthReviewLine(review, widget.language),
            key: const Key('review-line'),
            maskAmounts: widget.hidden,
            language: widget.language,
          ),
          const SizedBox(height: KashoTokens.s6),
          _Equation(review: review, hidden: widget.hidden),
          const SizedBox(height: KashoTokens.s8),
          _Categories(review: review, hidden: widget.hidden),
          const SizedBox(height: KashoTokens.s8),
          _Days(review: review, hidden: widget.hidden),
          // TODO(1f-03): ask about interests here (emergency fund, gold,
          // SIP…) once the first month has closed: below the days, only for
          // a closed cycle, never at setup (CEO ruling 2026-12-20, BLUEPRINT
          // decision log). No UI until WP 1f-03.
        ],
      ),
    );
  }
}

/// One line of the equation: a label and a signed amount.
class _Line extends StatelessWidget {
  const _Line({
    required this.label,
    required this.amount,
    required this.hidden,
    this.sign = '',
    this.caption,
    this.strong = false,
    super.key,
  });

  final String label;
  final Money amount;
  final String sign;
  final String? caption;
  final bool hidden;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final negative = amount.isNegative;
    final shown = negative ? -amount : amount;
    final s = negative ? (sign == '−' ? '+' : '−') : sign;
    return DetailRow(
      label: label,
      caption: caption,
      trailing: MoneyText(
        '$s${formatRupees(shown)}',
        hidden: hidden,
        textAlign: TextAlign.end,
        style: KashoType.amount.copyWith(
          color: strong ? t.accent : t.textPrimary,
        ),
      ),
    );
  }
}

class _Equation extends StatelessWidget {
  const _Equation({required this.review, required this.hidden});

  final MonthReview review;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final r = review;
    String rs(Money m) => formatRupees(m.isNegative ? -m : m);
    // "− ₹500 x"; a negative amount flips the sign.
    String term(String op, Money m, String what) {
      final flipped = m.isNegative ? (op == '+' ? '−' : '+') : op;
      return '$flipped ${rs(m)} $what';
    }

    final terms = [
      '${r.moneyIn.isNegative ? '−' : ''}${rs(r.moneyIn)} in',
      if (!r.openingFunds.isZero) term('+', r.openingFunds, 'at the start'),
      if (!r.carriedOver.isZero) term('+', r.carriedOver, 'carried in'),
      term('−', r.bills, 'bills'),
      if (!r.cardOwed.isZero) term('−', r.cardOwed, 'card owed'),
      term('−', r.goalsSetAside, 'goals'),
      term('−', r.spent, 'spent'),
      if (!r.laterChanges.isZero) term('+', r.laterChanges, 'changed later'),
    ];
    final equation =
        '${terms.join(' ')} = ${r.left.isNegative ? '−' : ''}${rs(r.left)} left';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(
          r.isClosed ? 'Where the month went' : 'Where the month is going',
          trailing: Text(
            r.isClosed
                ? '${formatDay(r.cycle.start)} – ${formatDay(r.cycle.end)}'
                : 'To ${formatDay(r.asOf)}',
            style: KashoType.caption.copyWith(color: t.textTertiary),
          ),
        ),
        const SizedBox(height: KashoTokens.s3),
        GroupedList(
          glass: true,
          children: [
            _Line(
              key: const Key('review-in'),
              label: 'Money in',
              caption: 'Salary and other money in',
              amount: r.moneyIn,
              sign: '+',
              hidden: hidden,
            ),
            if (!r.openingFunds.isZero)
              _Line(
                key: const Key('review-opening'),
                label: 'In hand when you started',
                amount: r.openingFunds,
                sign: '+',
                hidden: hidden,
              ),
            if (!r.carriedOver.isZero)
              _Line(
                key: const Key('review-carried'),
                label: 'From last month',
                amount: r.carriedOver,
                sign: '+',
                hidden: hidden,
              ),
            _Line(
              key: const Key('review-bills'),
              label: 'Bills',
              caption: r.isClosed ? null : 'Paid, and set aside for the rest',
              amount: r.bills,
              sign: '−',
              hidden: hidden,
            ),
            if (!r.cardOwed.isZero)
              _Line(
                key: const Key('review-card'),
                label: 'Card owed when you started',
                amount: r.cardOwed,
                sign: '−',
                hidden: hidden,
              ),
            _Line(
              key: const Key('review-goals'),
              label: 'Set aside for goals',
              amount: r.goalsSetAside,
              sign: '−',
              hidden: hidden,
            ),
            _Line(
              key: const Key('review-spent'),
              label: 'Spent',
              amount: r.spent,
              sign: '−',
              hidden: hidden,
            ),
            if (!r.laterChanges.isZero)
              _Line(
                key: const Key('review-later'),
                label: 'Changed after the month closed',
                caption: 'Entries edited later; the month keeps its leftover',
                amount: r.laterChanges,
                sign: '+',
                hidden: hidden,
              ),
            _Line(
              key: const Key('review-left'),
              label: r.isClosed ? 'Left at the end' : 'Free so far',
              amount: r.left,
              hidden: hidden,
              strong: true,
            ),
          ],
        ),
        const SizedBox(height: KashoTokens.s2),
        Text(
          hidden ? maskRupees(equation) : equation,
          key: const Key('review-equation'),
          style: KashoType.caption.copyWith(color: t.textTertiary),
        ),
      ],
    );
  }
}

class _Categories extends StatelessWidget {
  const _Categories({required this.review, required this.hidden});

  final MonthReview review;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final rows = review.spentByCategory;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel('Spent by category'),
        const SizedBox(height: KashoTokens.s3),
        if (rows.isEmpty)
          Text(
            'Nothing spent yet.',
            style: KashoType.body.copyWith(color: t.textSecondary),
          )
        else
          GroupedList(
            glass: true,
            children: [
              for (final c in rows)
                _Line(
                  key: Key('review-category-${c.name ?? 'other'}'),
                  label: c.name ?? 'Other',
                  caption: c.name == null
                      ? 'Payees without a category, and goal spending '
                            'beyond the goal'
                      : null,
                  amount: c.total,
                  hidden: hidden,
                ),
            ],
          ),
      ],
    );
  }
}

class _Days extends StatelessWidget {
  const _Days({required this.review, required this.hidden});

  final MonthReview review;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final days = review.days;
    final best = review.bestDay;
    final toughest = review.toughestDay;
    String dayName(DayResult d) => '${weekdayOf(d.day)}, ${formatDay(d.day)}';
    String howItWent(DayResult d) => d.isWithin
        ? '${formatRupees(d.left)} under'
        : '${formatRupeesUp(-d.left)} over';
    String masked(String text) => hidden ? maskRupees(text) : text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel('Days'),
        const SizedBox(height: KashoTokens.s3),
        if (days.isEmpty)
          Text(
            'Days show here once they have passed with a limit set.',
            style: KashoType.body.copyWith(color: t.textSecondary),
          )
        else
          GroupedList(
            glass: true,
            children: [
              DetailRow(
                key: const Key('review-within'),
                label: 'Within the limit',
                value: '${review.daysWithinLimit} of ${days.length} days',
              ),
              if (best != null)
                DetailRow(
                  key: const Key('review-best'),
                  label: 'Best day',
                  caption: dayName(best),
                  value: masked(howItWent(best)),
                ),
              if (toughest != null)
                DetailRow(
                  key: const Key('review-toughest'),
                  label: 'Toughest day',
                  caption: dayName(toughest),
                  value: masked(howItWent(toughest)),
                ),
            ],
          ),
      ],
    );
  }
}
