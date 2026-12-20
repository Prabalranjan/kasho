import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/domain/capture/notification_parser.dart';

import 'corpus/bank_wordings.dart';
import 'corpus/common_banks.dart';
import 'corpus/corpus.dart';
import 'corpus/more_banks.dart';

/// correct / WRONG (wrong direction or amount, or a non-payment read as
/// one: the dangerous case) / unread.
String score(Sample s, ParseOutcome o) {
  final e = s.expect;
  if (e is ExpectTxn) {
    if (o is Parsed) {
      final p = o.transaction;
      return p.amount.paise == e.paise && p.direction == e.direction
          ? 'correct'
          : 'WRONG';
    }
    return 'unread';
  }
  return o is Parsed ? 'WRONG' : 'correct';
}

void main() {
  final registry = ParserRegistry.standard();
  test('bank wordings: nothing is read wrong, nothing common is unread', () {
    final all = [...unionReal, ...commonBanks, ...moreBanks, ...bankWordings];
    final counts = <String, int>{};
    final lines = <String>[];
    for (final s in all) {
      final r = score(s, registry.parse(s.notification()));
      counts[r] = (counts[r] ?? 0) + 1;
      if (r != 'correct') lines.add('$r ${s.id}');
    }
    // ignore: avoid_print
    print('SCORE $counts of ${all.length}\n${lines.join('\n')}');
    expect(counts['WRONG'] ?? 0, 0, reason: lines.join(', '));
    expect(counts['unread'] ?? 0, 0, reason: lines.join(', '));
  });
}
