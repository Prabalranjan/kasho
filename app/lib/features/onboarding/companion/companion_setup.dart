/// The companion setup (docs/design/ui-direction.md v2 §4): one question
/// per screen, the purse's voice line above it, a 4-part progress line,
/// shared-axis transitions, back/skip, then "doing the maths", the first
/// reveal and "roughly how much have you spent today?" (CEO decision
/// 2026-12-14, ADR-0002).
///
/// Every step fits one page (v2 §2.4): the question and the primary button
/// are always on screen, also with the keyboard open (the voice line folds
/// away and the question shrinks); bodies scroll only as an overflow
/// fallback at very large font sizes.
library;

import 'dart:async';

import 'package:animations/animations.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/home_controller.dart';
import '../../../app/kasho_services.dart';
import '../../../app/kasho_settings.dart';
import '../../../app/onboarding.dart';
import '../../../app/theme/kasho_motion.dart';
import '../../../app/theme/kasho_tokens.dart';
import '../../../core/calendar_date.dart';
import '../../../core/money.dart';
import '../../../domain/persona/default_persona_engine.dart';
import '../../../domain/persona/persona.dart';
import '../../../domain/persona/rupee_format.dart';
import '../../common/components/components.dart';
import '../../inputs/inputs.dart';
import 'other_banks.dart';
import 'setup_draft.dart';
import 'setup_lines.dart';

/// Called when setup is saved: the profile, and a rough amount already
/// spent today (zero when none).
typedef SetupDone = void Function(KashoProfile profile, Money spentToday);

/// The companion setup screen.
class CompanionSetup extends StatefulWidget {
  /// Creates the screen.
  const CompanionSetup({
    required this.services,
    required this.today,
    required this.onDone,
    this.onRestore,
    super.key,
  });

  /// "Restore from backup" on the first screen (WP 1e-02); no link when
  /// null.
  final VoidCallback? onRestore;

  /// Storage.
  final KashoServices services;

  /// Today's date.
  final CalendarDate Function() today;

  /// Setup finished.
  final SetupDone onDone;

  @override
  State<CompanionSetup> createState() => _CompanionSetupState();
}

enum _Phase { steps, thinking, reveal, todaySpend }

class _CompanionSetupState extends State<CompanionSetup> {
  final _draft = SetupDraft();
  final _name = TextEditingController();
  int _index = 0;
  bool _forward = true;
  _Phase _phase = _Phase.steps;
  String? _reaction;
  String? _error;
  KashoProfile? _profile;
  HomeSnapshot? _snapshot;
  Money _spentToday = Money.zero;
  bool _advancing = false;
  bool _done = false;

  /// A step opened from the review: Save and Back both return there.
  bool _fromReview = false;

  /// The answers as they were when a step was opened from the review, so
  /// Back can undo an edit that is invalid or unfinished.
  SetupDraft? _beforeEdit;

  static const _steps = SetupStepId.values;
  SetupStepId get _step => _steps[_index];
  PurseLanguage get _lang => _draft.persona.language;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _complete(Money spent) {
    if (_done) return;
    setState(() => _done = true);
    widget.onDone(_profile!, spent);
  }

  // Skip would throw away what was just entered: hide it then.
  bool get _hasData => switch (_step) {
    SetupStepId.bills => _draft.bills.isNotEmpty,
    SetupStepId.card => _draft.hasCard ?? false,
    SetupStepId.birthday => _draft.birthday != null,
    _ => false,
  };

  bool get _valid => switch (_step) {
    SetupStepId.salary => _draft.salary?.isPositive ?? false,
    SetupStepId.arrived => _draft.salaryArrived != null,
    SetupStepId.bank =>
      _draft.bankName.trim().isNotEmpty && _draft.bankBalance != null,
    SetupStepId.card => _draft.hasCard != null,
    _ => true,
  };

  /// Card follow-ups only apply with a card.
  bool _applies(SetupStepId step) => switch (step) {
    SetupStepId.cardOwed || SetupStepId.cardDue => _draft.hasCard ?? false,
    _ => true,
  };

  /// Back to the review after editing one answer (UI-06 item 3).
  void _backToReview() => setState(() {
    _fromReview = false;
    _beforeEdit = null;
    _forward = true;
    _index = _steps.indexOf(SetupStepId.review);
    _reaction = null;
    _error = null;
  });

  /// From the review, the card's follow-ups belong to the card answer.
  bool get _reviewGroupContinues =>
      (_step == SetupStepId.card && (_draft.hasCard ?? false)) ||
      _step == SetupStepId.cardOwed;

  void _back() {
    if (!_fromReview || _inCardFollowUp) return _go(-1);
    // Back keeps the edit only when Save would have accepted it. A card
    // switched to Yes here hasn't had its follow-ups (owed, due day), so
    // it is undone too: only Continue walks through them.
    final before = _beforeEdit;
    final cardUnfinished =
        _step == SetupStepId.card &&
        (_draft.hasCard ?? false) &&
        !(before?.hasCard ?? false);
    if (before != null && (!_valid || cardUnfinished)) {
      _draft.restoreFrom(before);
    }
    _backToReview();
  }

  bool get _inCardFollowUp =>
      _step == SetupStepId.cardOwed || _step == SetupStepId.cardDue;

  void _go(int delta) {
    var i = _index;
    do {
      i = (i + delta).clamp(0, _steps.length - 1);
    } while (i > 0 && i < _steps.length - 1 && !_applies(_steps[i]));
    setState(() {
      _forward = delta > 0;
      _index = i;
      _reaction = null;
      _error = null;
    });
  }

  Future<void> _continue() async {
    if (!_valid || _advancing) return;
    _advancing = true;
    try {
      await _advance();
    } finally {
      if (mounted) setState(() => _advancing = false);
    }
  }

  Future<void> _advance() async {
    if (_step == SetupStepId.name) {
      final n = _name.text.trim();
      _draft.name = n.isEmpty ? null : n;
      FocusScope.of(context).unfocus();
    }
    if (_step == SetupStepId.review) return _finish();
    if (_fromReview) {
      return _reviewGroupContinues ? _go(1) : _backToReview();
    }
    final react = reactLine(
      _step,
      _lang,
      name: _draft.name,
      amount: _draft.salary == null ? null : formatRupees(_draft.salary!),
      yes: _draft.salaryArrived,
    );
    if (react.isNotEmpty) {
      setState(() => _reaction = react);
      await Future<void>.delayed(KashoMotion.of(context).reaction);
      if (!mounted) return;
    }
    _go(1);
  }

  void _skip() {
    switch (_step) {
      case SetupStepId.birthday:
        _draft.birthday = null;
      case SetupStepId.cash:
        _draft.cash = Money.zero;
      case SetupStepId.card:
        _draft.hasCard = false;
      case SetupStepId.bills:
        _draft.bills.clear();
      case SetupStepId.savings:
        _draft.savings = Money.zero;
      default:
        break;
    }
    _fromReview ? _backToReview() : _go(1);
  }

  Future<void> _finish() async {
    setState(() {
      _phase = _Phase.thinking;
      _error = null;
    });
    final minimum = Future<void>.delayed(KashoMotion.of(context).thinking);
    try {
      final profile = await completeOnboarding(
        widget.services,
        _draft.toAnswers(),
        today: widget.today(),
      );
      final home = widget.services.home(profile, today: widget.today);
      await home.refresh();
      final state = home.state;
      home.dispose();
      await minimum;
      if (!mounted) return;
      unawaited(KashoHaptics.play(KashoHaptic.success));
      setState(() {
        _profile = profile;
        _snapshot = state is HomeReady ? state.snapshot : null;
        _phase = _Phase.reveal;
      });
    } on ArgumentError {
      _failed("One of the bills doesn't add up. Tap Bills to check it.");
    } on Object catch (e) {
      debugPrint('Setup save failed: ${e.runtimeType}');
      _failed(
        "Couldn't save on this phone. Try again; nothing was half-saved.",
      );
    }
  }

  void _failed(String message) {
    if (!mounted) return;
    setState(() {
      _phase = _Phase.steps;
      _error = message;
    });
  }

  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return PopScope(
      canPop: _phase == _Phase.steps && _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _phase == _Phase.steps && _index > 0) _back();
      },
      child: Scaffold(
        backgroundColor: t.bg,
        body: SafeArea(
          child: switch (_phase) {
            _Phase.steps => _stepsView(t),
            _Phase.thinking => _thinkingView(t),
            _Phase.reveal => _revealView(t),
            _Phase.todaySpend => _todaySpendView(t),
          },
        ),
      ),
    );
  }

  bool get _keyboardOpen => MediaQuery.viewInsetsOf(context).bottom > 0;

  Widget _stepsView(KashoTokens t) {
    final motion = KashoMotion.of(context);
    final chapter = chapterOf(_step);
    final line = _error ?? _reaction ?? askLine(_step, _lang);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: KashoTokens.gutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 52,
            child: Row(
              children: [
                if (_index > 0)
                  KashoIconButton(
                    key: const Key('setup-back'),
                    icon: LucideIcons300.chevronLeft,
                    tooltip: 'Back',
                    onPressed: _advancing ? null : _back,
                  )
                else
                  const SizedBox(width: 44),
                const SizedBox(width: KashoTokens.s2),
                Expanded(
                  child: chapter == null
                      ? const SizedBox()
                      : _Progress(chapter: chapter),
                ),
                const SizedBox(width: KashoTokens.s2),
                SizedBox(
                  width: 56,
                  child: optionalSteps.contains(_step) && !_hasData
                      ? QuietButton(
                          key: const Key('setup-skip'),
                          label: 'Skip',
                          onPressed: _advancing ? null : _skip,
                        )
                      : null,
                ),
              ],
            ),
          ),
          // The voice folds away while typing, so the field and the button
          // stay on screen above the keyboard (v2 §2.4).
          Collapsible(
            collapsed: _keyboardOpen,
            child: Padding(
              padding: const EdgeInsets.only(
                top: KashoTokens.s3,
                bottom: KashoTokens.s5,
              ),
              child: VoiceLine(line, key: const Key('setup-voice')),
            ),
          ),
          Expanded(
            child: PageTransitionSwitcher(
              duration: motion.step,
              reverse: !_forward,
              transitionBuilder: (child, primary, secondary) => motion.reduced
                  ? FadeTransition(opacity: primary, child: child)
                  : SharedAxisTransition(
                      animation: primary,
                      secondaryAnimation: secondary,
                      transitionType: SharedAxisTransitionType.horizontal,
                      fillColor: Colors.transparent,
                      child: child,
                    ),
              child: KeyedSubtree(key: ValueKey(_step), child: _stepBody(t)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(
              top: KashoTokens.s3,
              bottom: KashoTokens.s4,
            ),
            child: PrimaryButton(
              key: const Key('setup-continue'),
              label: switch (_step) {
                SetupStepId.welcome => 'Begin',
                SetupStepId.review => 'Looks right',
                _ when _fromReview && !_reviewGroupContinues => 'Save',
                _ => 'Continue',
              },
              onPressed: _valid && !_advancing ? _continue : null,
            ),
          ),
        ],
      ),
    );
  }

  /// A step: the question (shrinking while the keyboard is open), an
  /// optional "why", then [body]. With [fill] the body gets the exact space
  /// left (keypads size their keys to it); otherwise it scrolls only if it
  /// cannot fit.
  Widget _frame(
    KashoTokens t, {
    required String title,
    String? why,
    required Widget body,
    bool fill = false,
  }) {
    final motion = KashoMotion.of(context);
    final kb = _keyboardOpen;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedDefaultTextStyle(
          duration: motion.standard,
          curve: KashoMotion.emphasized,
          style: (kb ? KashoType.title : KashoType.display).copyWith(
            color: t.textPrimary,
          ),
          child: Text(title),
        ),
        if (why != null) ...[
          const SizedBox(height: KashoTokens.s2),
          Text(why, style: KashoType.callout.copyWith(color: t.textSecondary)),
        ],
        SizedBox(height: kb ? KashoTokens.s4 : KashoTokens.s6),
        Expanded(
          child: fill
              ? body
              : SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: body,
                ),
        ),
      ],
    );
  }

  Widget _stepBody(KashoTokens t) {
    final d = _draft;
    switch (_step) {
      case SetupStepId.welcome:
        return _frame(
          t,
          title: 'Know what you can spend, every day.',
          why: 'Two minutes of rough answers. Everything stays on this phone.',
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionLabel('Language'),
              const SizedBox(height: KashoTokens.s3),
              KashoChoiceChips<PurseLanguage>(
                options: {
                  for (final l in PurseLanguage.values)
                    l: purseLanguageLabel(l),
                },
                selected: d.persona.language,
                onChanged: (l) => setState(
                  () => d.persona = PersonaSettings(
                    personality: d.persona.personality,
                    language: l,
                  ),
                ),
              ),
              if (widget.onRestore case final restore?) ...[
                const SizedBox(height: KashoTokens.s6),
                QuietButton(
                  key: const Key('setup-restore'),
                  label: 'Restore from backup',
                  onPressed: restore,
                ),
              ],
            ],
          ),
        );
      case SetupStepId.name:
        return _frame(
          t,
          title: 'What should we call you?',
          why: 'Only for greetings.',
          body: KashoTextField(
            key: const Key('setup-name'),
            controller: _name,
            autofocus: true,
            maxLength: 24,
            hint: 'Your first name',
            large: true,
            textCapitalization: TextCapitalization.words,
            onSubmitted: (_) => _continue(),
          ),
        );
      case SetupStepId.birthday:
        return _frame(
          t,
          title: 'When is your birthday?',
          why: 'For a greeting on the day. Never used in the maths.',
          body: _BirthdayStep(
            initial: d.birthday,
            onChanged: (b) => d.birthday = b,
          ),
        );
      case SetupStepId.salary:
        return _frame(
          t,
          title: 'Monthly salary',
          why: 'What reaches your bank, after tax and PF.',
          fill: true,
          body: AmountKeypad(
            key: const Key('setup-salary'),
            initial: d.salary ?? Money.zero,
            semanticLabel: 'Monthly salary',
            onChanged: (m) => setState(() => d.salary = m),
          ),
        );
      case SetupStepId.salaryDay:
        return _frame(
          t,
          title: 'Which day does it arrive?',
          body: RoughDatePicker(
            initial: RoughDate.exact(d.salaryDay),
            onChanged: (r) => d.salaryDay = r.day,
          ),
        );
      case SetupStepId.arrived:
        return _frame(
          t,
          title: "Has this month's salary come in?",
          why: 'For the cycle that started on day ${d.salaryDay}.',
          body: Column(
            children: [
              ChoiceCard(
                key: const Key('arrived-yes'),
                label: "Yes, it's in",
                selected: d.salaryArrived ?? false,
                onTap: () => setState(() => d.salaryArrived = true),
              ),
              const SizedBox(height: KashoTokens.s3),
              ChoiceCard(
                key: const Key('arrived-no'),
                label: 'Not yet',
                selected: d.salaryArrived == false,
                onTap: () => setState(() => d.salaryArrived = false),
              ),
            ],
          ),
        );
      case SetupStepId.bank:
        return _frame(
          t,
          title: 'Salary account balance',
          why: 'Roughly what is in it right now.',
          fill: true,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              KashoChoiceChips<String>(
                scroll: true,
                options: const {
                  'HDFC': 'HDFC',
                  'SBI': 'SBI',
                  'ICICI': 'ICICI',
                  'Axis': 'Axis',
                  'Kotak': 'Kotak',
                  'TMB': 'TMB',
                  'PNB': 'PNB',
                  'Bank of Baroda': 'Baroda',
                  'Canara Bank': 'Canara',
                  'Union Bank': 'Union Bank',
                  'Indian Bank': 'Indian Bank',
                  'Bank of India': 'Bank of India',
                },
                selected: d.bankName,
                onChanged: (b) => setState(() => d.bankName = b),
              ),
              const SizedBox(height: KashoTokens.s2),
              OtherBanksRow(
                banks: d.otherBanks,
                onChanged: () => setState(() {}),
              ),
              const SizedBox(height: KashoTokens.s3),
              Expanded(
                child: AmountKeypad(
                  key: const Key('setup-balance'),
                  initial: d.bankBalance ?? Money.zero,
                  semanticLabel: 'Balance right now',
                  onChanged: (m) => setState(() => d.bankBalance = m),
                ),
              ),
            ],
          ),
        );
      case SetupStepId.cash:
        return _frame(
          t,
          title: 'Cash in your wallet',
          fill: true,
          body: AmountKeypad(
            initial: d.cash,
            semanticLabel: 'Cash in wallet',
            onChanged: (m) => d.cash = m,
          ),
        );
      case SetupStepId.card:
        return _frame(
          t,
          title: 'Do you use a credit card?',
          why: 'What you owe is set aside before daily spending.',
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ChoiceCard(
                key: const Key('card-yes'),
                label: 'Yes',
                selected: d.hasCard ?? false,
                onTap: () => setState(() => d.hasCard = true),
              ),
              const SizedBox(height: KashoTokens.s3),
              ChoiceCard(
                key: const Key('card-no'),
                label: 'No card',
                selected: d.hasCard == false,
                onTap: () => setState(() => d.hasCard = false),
              ),
              if (d.hasCard ?? false) ...[
                const SizedBox(height: KashoTokens.s5),
                const SectionLabel('Which card'),
                const SizedBox(height: KashoTokens.s3),
                KashoChoiceChips<String>(
                  options: const {
                    'HDFC Card': 'HDFC',
                    'SBI Card': 'SBI',
                    'ICICI Card': 'ICICI',
                    'Axis Card': 'Axis',
                    'Amex': 'Amex',
                  },
                  selected: d.cardName,
                  onChanged: (c) => setState(() => d.cardName = c),
                ),
              ],
            ],
          ),
        );
      case SetupStepId.cardOwed:
        return _frame(
          t,
          title: 'Owed on the card',
          why: 'Your unpaid bill plus swipes since the statement.',
          fill: true,
          body: AmountKeypad(
            key: const Key('setup-card-owed'),
            initial: d.cardOwed,
            semanticLabel: 'Amount owed on card',
            onChanged: (m) => d.cardOwed = m,
          ),
        );
      case SetupStepId.cardDue:
        return _frame(
          t,
          title: 'Card bill due',
          body: RoughDatePicker(
            initial: RoughDate.exact(d.cardDueDay),
            onChanged: (r) => d.cardDueDay = r.day,
          ),
        );
      case SetupStepId.bills:
        return _frame(
          t,
          title: 'What do you pay regularly?',
          why: 'Rent, EMIs, subscriptions. Yearly ones too.',
          body: _BillsStep(draft: d, onChanged: () => setState(() {})),
        );
      case SetupStepId.savings:
        final salary = d.salary ?? Money.zero;
        // Integer paise only (ADR-0004): p% of salary, to the nearest ₹500.
        Money pct(int p) {
          const step = 50000; // ₹500 in paise
          final raw = salary.paise * p ~/ 100;
          return Money.paise((raw + step ~/ 2) ~/ step * step);
        }
        return _frame(
          t,
          title: 'Save first, every month',
          why: 'Set aside before anything is spent.',
          fill: true,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (salary.isPositive) ...[
                KashoChoiceChips<int>(
                  scroll: true,
                  options: {
                    for (final p in [10, 20, 30])
                      p: '$p% · ${formatRupees(pct(p))}',
                  },
                  selected: null,
                  onChanged: (p) => setState(() => d.savings = pct(p)),
                ),
                const SizedBox(height: KashoTokens.s3),
              ],
              Expanded(
                child: AmountKeypad(
                  key: ValueKey('savings-${d.savings.paise}'),
                  initial: d.savings,
                  semanticLabel: 'Monthly savings',
                  onChanged: (m) => d.savings = m,
                ),
              ),
            ],
          ),
        );
      case SetupStepId.voice:
        return _frame(
          t,
          title: 'How should Kasho talk to you?',
          body: Column(
            children: [
              for (final (p, label) in [
                (Personality.sassy, 'Sassy'),
                (Personality.sweet, 'Sweet'),
                (Personality.calm, 'Calm'),
              ]) ...[
                ChoiceCard(
                  label: label,
                  caption: voiceText(
                    const DefaultPersonaEngine()
                        .messageFor(
                          const MorningBriefing(Money.rupees(870)),
                          settings: PersonaSettings(
                            personality: p,
                            language: d.persona.language,
                          ),
                          surface: MessageSurface.home,
                        )
                        .text,
                  ),
                  selected: d.persona.personality == p,
                  onTap: () => setState(
                    () => d.persona = PersonaSettings(
                      personality: p,
                      language: d.persona.language,
                    ),
                  ),
                ),
                const SizedBox(height: KashoTokens.s3),
              ],
            ],
          ),
        );
      case SetupStepId.review:
        return _frame(t, title: 'Check the details', body: _reviewList(t));
    }
  }

  Widget _reviewList(KashoTokens t) {
    final d = _draft;
    String money(Money? m) => m == null ? '—' : formatRupees(m);
    final rows = <(String, String, SetupStepId)>[
      ('Name', d.name ?? 'Not set', SetupStepId.name),
      (
        'Birthday',
        d.birthday == null
            ? 'Not set'
            : '${d.birthday!.day == null ? '' : '${d.birthday!.day} '}'
                  '${RoughDate.shortMonth(d.birthday!.month)} '
                  '${d.birthday!.year}',
        SetupStepId.birthday,
      ),
      ('Salary', money(d.salary), SetupStepId.salary),
      ('Salary day', RoughDate.ordinal(d.salaryDay), SetupStepId.salaryDay),
      (
        'This month',
        (d.salaryArrived ?? false) ? 'Salary is in' : 'Not yet',
        SetupStepId.arrived,
      ),
      ('${d.bankName} balance', money(d.bankBalance), SetupStepId.bank),
      if (d.otherBanks.isNotEmpty)
        (
          'Other banks',
          '${d.otherBanks.length} · '
              '${money(Money.sum(d.otherBanks.map((b) => b.balance)))}',
          SetupStepId.bank,
        ),
      ('Cash', money(d.cash), SetupStepId.cash),
      (
        'Credit card',
        (d.hasCard ?? false)
            ? '${d.cardName} · ${money(d.cardOwed)} owed'
            : 'None',
        SetupStepId.card,
      ),
      (
        'Bills',
        d.bills.isEmpty
            ? 'None'
            : '${d.bills.length} · ${money(d.billsPerMonth)}/mo',
        SetupStepId.bills,
      ),
      ('Savings', '${money(d.savings)}/mo', SetupStepId.savings),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GroupedList(
          children: [
            for (final (label, value, step) in rows)
              DetailRow(
                key: Key('review-${step.name}'),
                label: label,
                value: value,
                dense: true,
                onTap: () => _openFromReview(step),
              ),
          ],
        ),
        const SizedBox(height: KashoTokens.s3),
        Text(
          'Saved only on this phone. Change anything later in Settings.',
          style: KashoType.caption.copyWith(color: t.textTertiary),
        ),
      ],
    );
  }

  void _openFromReview(SetupStepId step) => setState(() {
    _fromReview = true;
    _beforeEdit = _draft.copy();
    _forward = false;
    _index = _steps.indexOf(step);
    if (step == SetupStepId.name) _name.text = _draft.name ?? '';
  });

  Widget _thinkingView(KashoTokens t) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: KashoTokens.gutter),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Doing the maths',
          textAlign: TextAlign.center,
          style: KashoType.display.copyWith(color: t.textPrimary),
        ),
        const SizedBox(height: KashoTokens.s5),
        const Center(child: SizedBox(width: 120, child: QuietProgress())),
      ],
    ),
  );

  Widget _revealView(KashoTokens t) {
    final s = _snapshot;
    final allowance = s?.day.allowance ?? Money.zero;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: KashoTokens.gutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(flex: 3),
          Text(
            'SAFE TO SPEND TODAY',
            textAlign: TextAlign.center,
            style: KashoType.overline.copyWith(color: t.textTertiary),
          ),
          const SizedBox(height: KashoTokens.s3),
          Center(
            child: HeroAmount(
              key: const Key('reveal-allowance'),
              amount: allowance,
            ),
          ),
          const SizedBox(height: KashoTokens.s4),
          if (s != null)
            Text(
              _asideLine(
                s.budget.fixedCostReserve,
                s.budget.goalPlan.totalAllocated,
                s.day.daysLeft,
              ),
              textAlign: TextAlign.center,
              style: KashoType.callout.copyWith(color: t.textSecondary),
            ),
          const Spacer(flex: 2),
          VoiceLine(
            s == null
                ? 'All set.'
                : 'You can spend this today and still pay every bill.',
            textAlign: TextAlign.center,
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.only(bottom: KashoTokens.s4),
            child: PrimaryButton(
              key: const Key('reveal-next'),
              label: 'Continue',
              onPressed: () => setState(() => _phase = _Phase.todaySpend),
            ),
          ),
        ],
      ),
    );
  }

  Widget _todaySpendView(KashoTokens t) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: KashoTokens.gutter),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: KashoTokens.s5),
        VoiceLine(todaySpendLine(_lang)),
        const SizedBox(height: KashoTokens.s5),
        Text(
          'Spent so far today',
          style: KashoType.display.copyWith(color: t.textPrimary),
        ),
        const SizedBox(height: KashoTokens.s4),
        Expanded(
          child: AmountKeypad(
            key: const Key('setup-today-spend'),
            semanticLabel: 'Spent today so far',
            onChanged: (m) => _spentToday = m,
          ),
        ),
        const SizedBox(height: KashoTokens.s3),
        PrimaryButton(
          key: const Key('today-spend-done'),
          label: 'Done',
          busy: _done,
          onPressed: () => _complete(_spentToday),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: KashoTokens.s2),
          child: QuietButton(
            key: const Key('today-spend-none'),
            label: 'Nothing yet today',
            onPressed: _done ? null : () => _complete(Money.zero),
          ),
        ),
      ],
    ),
  );
}

class _Progress extends StatelessWidget {
  const _Progress({required this.chapter});

  final SetupChapter chapter;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final motion = KashoMotion.of(context);
    const names = ['You', 'Salary', 'Money', 'Bills'];
    return Semantics(
      label: 'Step ${chapter.index + 1} of 4, ${names[chapter.index]}',
      excludeSemantics: true,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              for (final c in SetupChapter.values)
                Expanded(
                  child: AnimatedContainer(
                    duration: motion.standard,
                    height: 2,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: c.index <= chapter.index
                          ? t.textPrimary
                          : t.hairline,
                      borderRadius: BorderRadius.circular(KashoTokens.rPill),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: KashoTokens.s2),
          Text(
            names[chapter.index].toUpperCase(),
            style: KashoType.overline.copyWith(color: t.textTertiary),
          ),
        ],
      ),
    );
  }
}

class _BirthdayStep extends StatefulWidget {
  const _BirthdayStep({required this.initial, required this.onChanged});

  final Birthday? initial;
  final ValueChanged<Birthday?> onChanged;

  @override
  State<_BirthdayStep> createState() => _BirthdayStepState();
}

class _BirthdayStepState extends State<_BirthdayStep> {
  late int _month = widget.initial?.month ?? 1;
  late int _year = widget.initial?.year ?? DateTime.now().year - 25;
  late int _day = widget.initial?.day ?? 1;
  late bool _monthYearOnly =
      widget.initial != null && widget.initial!.day == null;

  void _emit() {
    final max = CalendarDate.daysInMonth(_year, _month);
    widget.onChanged(
      Birthday(
        month: _month,
        year: _year,
        day: _monthYearOnly ? null : _day.clamp(1, max),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final years = [for (var y = DateTime.now().year - 15; y >= 1940; y--) y];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KashoSegmented<bool>(
          segments: const {false: 'Full date', true: 'Month & year'},
          selected: _monthYearOnly,
          onChanged: (v) {
            setState(() => _monthYearOnly = v);
            _emit();
          },
        ),
        const SizedBox(height: KashoTokens.s5),
        SizedBox(
          height: KashoWheel.itemExtent * 5,
          child: Stack(
            children: [
              const KashoWheelBand(),
              Row(
                children: [
                  if (!_monthYearOnly)
                    Expanded(
                      child: KashoWheel<int>(
                        items: [for (var d = 1; d <= 31; d++) d],
                        labelOf: (d) => '$d',
                        initialIndex: _day - 1,
                        looping: true,
                        showSelectionBand: false,
                        semanticLabel: 'Day',
                        onChanged: (d) {
                          _day = d;
                          _emit();
                        },
                      ),
                    ),
                  Expanded(
                    flex: 2,
                    child: KashoWheel<int>(
                      items: [for (var m = 1; m <= 12; m++) m],
                      labelOf: RoughDate.shortMonth,
                      semanticValueOf: RoughDate.longMonth,
                      initialIndex: _month - 1,
                      looping: true,
                      showSelectionBand: false,
                      semanticLabel: 'Month',
                      onChanged: (m) {
                        _month = m;
                        _emit();
                      },
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: KashoWheel<int>(
                      items: years,
                      labelOf: (y) => '$y',
                      initialIndex: years
                          .indexOf(_year)
                          .clamp(0, years.length - 1),
                      showSelectionBand: false,
                      semanticLabel: 'Year',
                      onChanged: (y) {
                        _year = y;
                        _emit();
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BillsStep extends StatelessWidget {
  const _BillsStep({required this.draft, required this.onChanged});

  final SetupDraft draft;
  final VoidCallback onChanged;

  static const _templates = <(String, BillFrequency)>[
    ('Rent', BillFrequency.monthly),
    ('Home loan EMI', BillFrequency.monthly),
    ('Phone', BillFrequency.monthly),
    ('Internet', BillFrequency.monthly),
    ('Electricity', BillFrequency.monthly),
    ('Netflix', BillFrequency.monthly),
    ('Prime', BillFrequency.yearly),
    ('Hotstar', BillFrequency.yearly),
    ('Spotify', BillFrequency.monthly),
    ('YouTube', BillFrequency.monthly),
    ('Gym', BillFrequency.monthly),
    ('Insurance', BillFrequency.yearly),
  ];

  Future<void> _edit(
    BuildContext context, {
    DraftBill? bill,
    String? name,
    BillFrequency? frequency,
  }) async {
    final result = await showKashoSheet<DraftBill>(
      context: context,
      builder: (_) => BillSheet(
        isNew: bill == null,
        initial:
            bill ??
            DraftBill(
              name: name ?? '',
              amount: Money.zero,
              dueDay: 5,
              frequency: frequency ?? BillFrequency.monthly,
              renewalMonth:
                  (frequency ?? BillFrequency.monthly) == BillFrequency.monthly
                  ? null
                  : DateTime.now().month,
            ),
      ),
    );
    if (result == null) return;
    if (bill == null) {
      draft.bills.add(result);
    } else {
      draft.bills[draft.bills.indexOf(bill)] = result;
    }
    unawaited(KashoHaptics.play(KashoHaptic.light));
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (draft.bills.isNotEmpty) ...[
          GroupedList(
            children: [
              for (final b in draft.bills)
                Dismissible(
                  key: ObjectKey(b),
                  direction: DismissDirection.endToStart,
                  onDismissed: (_) {
                    draft.bills.remove(b);
                    onChanged();
                  },
                  background: const SwipeDeleteBackground(),
                  child: DetailRow(
                    label: b.name,
                    caption: b.frequency == BillFrequency.monthly
                        ? 'Around the ${RoughDate.ordinal(b.dueDay)}'
                        : 'Renews ${RoughDate.shortMonth(b.renewalMonth!)} · '
                              '${formatRupees(b.monthlyShare)}/mo set aside',
                    value: '${formatRupees(b.amount)}${b.cadence}',
                    onTap: () => _edit(context, bill: b),
                  ),
                ),
            ],
          ),
          const SizedBox(height: KashoTokens.s3),
          Text(
            '${formatRupees(draft.billsPerMonth)} a month set aside for bills',
            style: KashoType.callout.copyWith(color: t.textSecondary),
          ),
          const SizedBox(height: KashoTokens.s5),
        ],
        Wrap(
          spacing: KashoTokens.s2,
          runSpacing: KashoTokens.s2,
          children: [
            for (final (name, f) in _templates)
              KashoChip(
                label: name,
                onTap: () => _edit(context, name: name, frequency: f),
              ),
            KashoChip(
              key: const Key('bill-custom'),
              icon: LucideIcons300.plus,
              label: 'Other',
              onTap: () => _edit(context),
            ),
          ],
        ),
      ],
    );
  }
}

/// The bill sheet (ui-direction v2 §6.4): three short pages (name and how
/// often, amount, due date) under one header, so each page fits above the
/// keyboard or the keypad without scrolling. The primary button walks the
/// pages and saves on the last; the tabs jump straight to a page.
class BillSheet extends StatefulWidget {
  /// Creates the sheet editing [initial]; [isNew] picks the button label.
  const BillSheet({required this.initial, this.isNew = true, super.key});

  /// Starting values.
  final DraftBill initial;

  /// Adding (true) or editing (false) a bill.
  final bool isNew;

  @override
  State<BillSheet> createState() => _BillSheetState();
}

class _BillSheetState extends State<BillSheet> {
  late final _name = TextEditingController(text: widget.initial.name);
  late Money _amount = widget.initial.amount;
  late Money? _min = widget.initial.minAmount;
  late BillFrequency _frequency = widget.initial.frequency;
  late int _day = widget.initial.dueDay;
  late int _month = widget.initial.renewalMonth ?? DateTime.now().month;

  /// A template already named the bill: start on the amount.
  late int _page = widget.initial.name.trim().isEmpty || !widget.isNew ? 0 : 1;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _nameOk => _name.text.trim().isNotEmpty;

  bool get _amountOk =>
      _amount.isPositive && (_min == null || _min! <= _amount);

  bool get _valid => _nameOk && _amountOk;

  void _primary() {
    if (_page < 2) {
      if (_page == 0 && !_nameOk) return;
      if (_page == 1 && !_amountOk) return;
      FocusScope.of(context).unfocus();
      setState(() => _page++);
      return;
    }
    if (!_valid) {
      setState(() => _page = _nameOk ? 1 : 0);
      return;
    }
    Navigator.pop(
      context,
      DraftBill(
        name: _name.text.trim(),
        amount: _amount,
        minAmount: _frequency == BillFrequency.monthly ? _min : null,
        dueDay: _day,
        frequency: _frequency,
        renewalMonth: _frequency == BillFrequency.monthly ? null : _month,
      ),
    );
  }

  bool get _primaryEnabled => switch (_page) {
    0 => _nameOk,
    1 => _amountOk,
    _ => _valid,
  };

  @override
  Widget build(BuildContext context) {
    final title = _nameOk ? _name.text.trim() : 'New bill';
    return KashoSheet(
      title: title,
      expand: true,
      header: KashoSegmented<int>(
        key: const Key('bill-sheet-tabs'),
        segments: const {0: 'Name', 1: 'Amount', 2: 'Due'},
        selected: _page,
        onChanged: (p) {
          FocusScope.of(context).unfocus();
          setState(() => _page = p);
        },
      ),
      action: PrimaryButton(
        key: const Key('bill-sheet-save'),
        label: _page < 2 ? 'Next' : (widget.isNew ? 'Add bill' : 'Save'),
        onPressed: _primaryEnabled ? _primary : null,
      ),
      child: switch (_page) {
        0 => SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              KashoTextField(
                key: const Key('bill-sheet-name'),
                controller: _name,
                autofocus: _name.text.isEmpty,
                hint: 'Name, e.g. Rent',
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _primary(),
              ),
              const SizedBox(height: KashoTokens.s5),
              const SectionLabel('How often'),
              const SizedBox(height: KashoTokens.s3),
              KashoSegmented<BillFrequency>(
                segments: const {
                  BillFrequency.monthly: 'Monthly',
                  BillFrequency.quarterly: 'Quarterly',
                  BillFrequency.yearly: 'Yearly',
                },
                selected: _frequency,
                onChanged: (f) => setState(() => _frequency = f),
              ),
            ],
          ),
        ),
        1 => AmountKeypad(
          key: const Key('bill-sheet-amount'),
          initial: _amount,
          allowRange: _frequency == BillFrequency.monthly,
          initialRange: _min == null
              ? null
              : AmountRange(lowest: _min!, highest: _amount),
          semanticLabel: 'Bill amount',
          onChanged: (m) => setState(() {
            _amount = m;
            _min = null;
          }),
          onRangeChanged: (r) => setState(() {
            _amount = r.highest;
            _min = r.lowest;
          }),
        ),
        _ => SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: RoughDatePicker(
            key: ValueKey(_frequency),
            kind: _frequency == BillFrequency.monthly
                ? RoughDateKind.monthly
                : RoughDateKind.yearly,
            initial: _frequency == BillFrequency.monthly
                ? RoughDate.exact(_day)
                : RoughDate.exact(_day, month: _month),
            onChanged: (r) {
              _day = r.day;
              if (r.month != null) _month = r.month!;
            },
          ),
        ),
      },
    );
  }
}

/// The reveal's caption: what is kept aside, without "₹0" clauses.
String _asideLine(Money bills, Money goals, int daysLeft) {
  final days = daysLeft == 1 ? '1 day' : '$daysLeft days';
  final parts = [
    if (bills.isPositive) '${formatRupees(bills)} for bills',
    if (goals.isPositive) '${formatRupees(goals)} for savings',
  ];
  if (parts.isEmpty) return '$days to salary.';
  return '${parts.join(' and ')} kept aside. $days to salary.';
}
