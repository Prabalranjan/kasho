import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/features/common/rupee_input.dart';

void main() {
  test('accepts the ways people type rupees', () {
    expect(parseRupees('1500'), const Money.rupees(1500));
    expect(parseRupees('1,500'), const Money.rupees(1500));
    expect(parseRupees(' ₹1,50,000 '), const Money.rupees(150000));
    expect(parseRupees('99.5'), const Money.paise(9950));
    expect(parseRupees('0.05'), const Money.paise(5));
  });

  test('rejects anything else', () {
    for (final bad in ['', ' ', 'abc', '-5', '1.234', '12a', '1.2.3']) {
      expect(parseRupees(bad), isNull, reason: bad);
    }
  });

  test('amounts go back into fields without losing paise', () {
    expect(rupeesForInput(const Money.rupees(499)), '499');
    expect(rupeesForInput(const Money.paise(49950)), '499.50');
    expect(rupeesForInput(const Money.paise(5)), '0.05');
    expect(
      parseRupees(rupeesForInput(const Money.paise(8500075))),
      const Money.paise(8500075),
    );
  });
}
