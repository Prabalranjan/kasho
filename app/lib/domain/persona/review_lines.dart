/// The companion's line on top of Month in review (WP 1e-03): what went
/// well, said kindly; an overspent month is never shamed. English and
/// Hinglish; other languages fall back to English (backlog).
library;

import '../../core/money.dart';
import '../summary/month_review.dart';
import 'persona.dart';
import 'rupee_format.dart';

/// The line for [review].
String monthReviewLine(MonthReview review, PurseLanguage language) {
  final hi = language == PurseLanguage.hinglish;
  final within = review.daysWithinLimit;
  final counted = review.days.length;
  final left = review.left;
  final saved = formatRupees(review.goalsSetAside);
  if (left.isPositive) {
    final l = formatRupees(left);
    return review.isClosed
        ? (hi
              ? 'Is mahine $l bach gaye, aur $saved goals ke liye alag rakhe.'
              : 'This month ended with $l to spare, and $saved set aside '
                    'for your goals.')
        : (hi
              ? 'Ab tak $l free hai is mahine. Achha chal raha hai.'
              : 'So far $l is still free this month. Going well.');
  }
  if (counted > 0 && within > 0) {
    return hi
        ? '$counted mein se $within din limit ke andar. Har din naya mauka hai.'
        : '$within of $counted days stayed within the limit. Every day is a '
              'fresh start.';
  }
  return left == Money.zero
      ? (hi
            ? 'Har rupaya kaam mein laga. $saved goals ke liye bhi rakhe.'
            : 'Every rupee had a job, and $saved went to your goals.')
      : (hi
            ? 'Mahina thoda tight raha. Agla mahina naya hai.'
            : 'A tight month. The next one starts fresh.');
}
