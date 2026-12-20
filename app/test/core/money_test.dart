import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/money.dart';

void main() {
  group('construction', () {
    test('paise and rupees', () {
      expect(const Money.paise(150).paise, 150);
      expect(const Money.rupees(78000).paise, 7800000);
      expect(Money.zero.paise, 0);
    });

    test('rupees truncates toward zero', () {
      expect(const Money.paise(199).rupees, 1);
      expect(const Money.paise(-199).rupees, -1);
    });

    test('sign helpers', () {
      expect(const Money.paise(-1).isNegative, isTrue);
      expect(const Money.paise(1).isPositive, isTrue);
      expect(Money.zero.isZero, isTrue);
      expect(Money.zero.isNegative || Money.zero.isPositive, isFalse);
    });
  });

  group('arithmetic', () {
    test('plus, minus, negate, times', () {
      const a = Money.rupees(10);
      const b = Money.paise(250);
      expect(a + b, const Money.paise(1250));
      expect(a - b, const Money.paise(750));
      expect(-a, const Money.rupees(-10));
      expect(b.times(3), const Money.paise(750));
      expect(b.times(-2), const Money.paise(-500));
    });

    test('floorDiv rounds down, also for negatives', () {
      expect(const Money.paise(10).floorDiv(3), const Money.paise(3));
      expect(const Money.paise(9).floorDiv(3), const Money.paise(3));
      expect(const Money.paise(-10).floorDiv(3), const Money.paise(-4));
      expect(const Money.paise(-9).floorDiv(3), const Money.paise(-3));
      expect(const Money.rupees(51754).floorDiv(31), const Money.paise(166948));
    });

    test('ceilDiv rounds up, also for negatives', () {
      expect(const Money.paise(10).ceilDiv(3), const Money.paise(4));
      expect(const Money.paise(9).ceilDiv(3), const Money.paise(3));
      expect(const Money.paise(-10).ceilDiv(3), const Money.paise(-3));
      expect(const Money.rupees(45000).ceilDiv(5), const Money.rupees(9000));
    });

    test('division by zero or negative parts throws', () {
      expect(() => const Money.rupees(1).floorDiv(0), throwsArgumentError);
      expect(() => const Money.rupees(1).ceilDiv(-1), throwsArgumentError);
    });

    test('rupee rounding', () {
      expect(
        const Money.paise(166948).floorToRupee(),
        const Money.rupees(1669),
      );
      expect(const Money.paise(166948).ceilToRupee(), const Money.rupees(1670));
      expect(const Money.paise(-150).floorToRupee(), const Money.rupees(-2));
      expect(const Money.paise(-150).ceilToRupee(), const Money.rupees(-1));
      expect(const Money.rupees(5).floorToRupee(), const Money.rupees(5));
      expect(const Money.rupees(5).ceilToRupee(), const Money.rupees(5));
    });
  });

  group('aggregation and comparison', () {
    const one = Money.rupees(1);
    const two = Money.rupees(2);

    test('max, min, sum', () {
      expect(Money.max(one, two), two);
      expect(Money.max(two, one), two);
      expect(Money.min(one, two), one);
      expect(Money.min(two, one), one);
      expect(Money.sum([one, two, -one]), two);
      expect(Money.sum(const []), Money.zero);
    });

    test('operators and compareTo', () {
      expect(one < two, isTrue);
      expect(one <= one, isTrue);
      expect(two > one, isTrue);
      expect(two >= two, isTrue);
      expect(two < one, isFalse);
      expect(one.compareTo(two), lessThan(0));
      expect(([two, one]..sort()).first, one);
    });

    test('value equality and hashCode', () {
      expect(const Money.paise(100), const Money.rupees(1));
      expect(const Money.paise(100).hashCode, const Money.rupees(1).hashCode);
      expect(const Money.rupees(1) == const Money.rupees(2), isFalse);
      // ignore: unrelated_type_equality_checks
      expect(const Money.rupees(1) == 100, isFalse);
    });

    test('debug toString', () {
      expect(const Money.rupees(1669).toString(), '₹1669.00');
      expect(const Money.paise(-1250).toString(), '-₹12.50');
      expect(const Money.paise(5).toString(), '₹0.05');
    });
  });
}
