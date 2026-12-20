/// Temporary Engine Preview screen (Phase 1A demo for the CEO).
///
/// Shows the real budget engine and purse persona running on Persona A.
/// Not a product screen; Phase 1B replaces it with onboarding and home.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../../domain/persona/default_persona_engine.dart';
import '../../domain/persona/persona.dart';
import '../../domain/persona/rupee_format.dart';
import 'persona_a_demo.dart';

/// Engine Preview: golden days, a what-if slider, and surprise mode.
class EnginePreviewScreen extends StatefulWidget {
  /// Creates the screen.
  const EnginePreviewScreen({super.key});

  @override
  State<EnginePreviewScreen> createState() => _EnginePreviewScreenState();
}

class _EnginePreviewScreenState extends State<EnginePreviewScreen> {
  final _demo = PersonaADemo();
  final _persona = const DefaultPersonaEngine();
  Personality _personality = Personality.sassy;
  PurseLanguage _language = PurseLanguage.english;
  double _whatIfRupees = 0;
  int _seed = 0;

  PersonaSettings get _settings =>
      PersonaSettings(personality: _personality, language: _language);

  static const _moodEmoji = {
    Mood.happy: '😊',
    Mood.nervous: '😬',
    Mood.dizzy: '😵‍💫',
    Mood.excited: '🤩',
    Mood.celebrating: '🥳',
    Mood.proud: '😎',
    Mood.missingYou: '🥺',
    Mood.lowCash: '🙃',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dec5 = CalendarDate(2026, 12, 5);
    final dec14 = CalendarDate(2026, 12, 14);
    final jan5 = CalendarDate(2027, 1, 5);
    final decInput = _demo.december();
    final janInput = _demo.january();

    final whatIf = Money.rupees(_whatIfRupees.round());
    final whatIfInput = _demo.december(extraSpend: whatIf, extraOn: dec14);
    final whatIfStatus = _demo.status(whatIfInput, dec14);
    final dec15 = _demo.status(whatIfInput, dec14.addDays(1));

    return Scaffold(
      appBar: AppBar(title: const Text('Kasho')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Engine Preview', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(
            'Phase 1A demo: the real engine and purse running on '
            'Persona A (₹78,000 salary on the 5th, EMI ₹8–12k, '
            '5 subscriptions, ₹15k savings). Real screens arrive in Phase 1B.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          _voicePicker(),
          const SizedBox(height: 12),
          _dayCard(
            title: 'Dec 5: salary day',
            subtitle: 'Savings goal only',
            allowance: _demo.status(decInput, dec5).allowance,
          ),
          _dayCard(
            title: 'Dec 14: NYE trip goal added',
            subtitle: '₹17,000 spent Dec 5–13 · trip ₹12–16k reserved',
            allowance: _demo.status(decInput, dec14).allowance,
          ),
          _dayCard(
            title: 'Jan 5: new month + 🎁 gift goal',
            subtitle: 'Savings ₹15k + gift ₹10k/month (₹50k by May)',
            allowance: _demo.status(janInput, jan5).allowance,
          ),
          const SizedBox(height: 16),
          _whatIfCard(whatIf, whatIfStatus.leftToday, dec15.allowance),
          const SizedBox(height: 16),
          _surpriseCard(),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _voicePicker() => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          DropdownButton<Personality>(
            value: _personality,
            items: [
              for (final p in Personality.values)
                DropdownMenuItem(value: p, child: Text(p.name)),
            ],
            onChanged: (p) => setState(() => _personality = p!),
          ),
          DropdownButton<PurseLanguage>(
            value: _language,
            items: [
              for (final l in PurseLanguage.values)
                DropdownMenuItem(value: l, child: Text(l.name)),
            ],
            onChanged: (l) => setState(() => _language = l!),
          ),
          TextButton(
            onPressed: () => setState(() => _seed++),
            child: const Text('Another line 🔄'),
          ),
        ],
      ),
    ),
  );

  Widget _dayCard({
    required String title,
    required String subtitle,
    required Money allowance,
  }) {
    final msg = _persona.messageFor(
      MorningBriefing(allowance),
      settings: _settings,
      surface: MessageSurface.home,
      seed: _seed,
    );
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleMedium),
            Text(subtitle, style: theme.textTheme.bodySmall),
            const SizedBox(height: 8),
            Text(
              'Safe to spend today: ${formatRupees(allowance)}',
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text('${_moodEmoji[msg.mood]}  ${msg.text}'),
          ],
        ),
      ),
    );
  }

  Widget _whatIfCard(Money spend, Money leftToday, Money tomorrow) {
    final theme = Theme.of(context);
    final mood = _persona.moodFor(
      allowance: _demo
          .status(_demo.december(), CalendarDate(2026, 12, 14))
          .allowance,
      spentToday: spend,
    );
    final reaction = spend.isPositive
        ? _persona.messageFor(
            SpendRecorded(
              amount: spend,
              leftToday: leftToday,
              merchant: 'Swiggy',
            ),
            settings: _settings,
            surface: MessageSurface.home,
            seed: _seed,
          )
        : null;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'What if I spend on Dec 14?',
              style: theme.textTheme.titleMedium,
            ),
            Slider(
              value: _whatIfRupees,
              max: 3000,
              divisions: 60,
              label: formatRupees(spend),
              onChanged: (v) => setState(() => _whatIfRupees = v),
            ),
            Text('Spend at Swiggy: ${formatRupees(spend)}'),
            Text(
              leftToday.isNegative
                  ? 'Over today by ${formatRupeesUp(-leftToday)}'
                  : 'Left today: ${formatRupees(leftToday)}',
              style: theme.textTheme.titleLarge,
            ),
            Text('Tomorrow\'s allowance becomes: ${formatRupees(tomorrow)}'),
            const SizedBox(height: 8),
            Text(
              reaction == null
                  ? '${_moodEmoji[mood]}  Move the slider 👆'
                  : '${_moodEmoji[reaction.mood]}  ${reaction.text}',
            ),
          ],
        ),
      ),
    );
  }

  Widget _surpriseCard() {
    final theme = Theme.of(context);
    PurseMessage progress(MessageSurface surface) => _persona.messageFor(
      GoalProgress(
        goalName: PersonaADemo.gift.name,
        isSurprise: true,
        percent: 40,
        remaining: const Money.rupees(30000),
      ),
      settings: _settings,
      surface: surface,
      seed: _seed,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Surprise mode 🎁', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Lock-screen notification:',
              style: theme.textTheme.labelLarge,
            ),
            Text(progress(MessageSurface.notification).text),
            const SizedBox(height: 8),
            Text(
              'Inside the goal (after unlock):',
              style: theme.textTheme.labelLarge,
            ),
            Text(progress(MessageSurface.goalDetail).text),
          ],
        ),
      ),
    );
  }
}
