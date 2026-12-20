/// The quiet streak line under the plan chip (WP 1e-03, BLUEPRINT §5
/// "Touchpoints: Streaks"): "5 days within your limit" from 2 days on; a
/// broken streak shows nothing (never shame).
library;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/kasho_tokens.dart';
import '../../domain/persona/persona.dart';
import '../../domain/persona/reminder_lines.dart';

/// The line, or nothing below [streakShownFrom] days.
class StreakLine extends StatelessWidget {
  /// Creates the line.
  const StreakLine({required this.days, required this.language, super.key});

  /// Days in a row within the limit, ending yesterday.
  final int days;

  /// The companion's language.
  final PurseLanguage language;

  @override
  Widget build(BuildContext context) {
    final text = streakLine(days, language);
    if (text == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: KashoTokens.s2),
      child: Text(
        text,
        key: const Key('streak-line'),
        textAlign: TextAlign.center,
        style: KashoType.caption.copyWith(
          color: KashoTokens.of(context).textSecondary,
        ),
      ),
    );
  }
}
