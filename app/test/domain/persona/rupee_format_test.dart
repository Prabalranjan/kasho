import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/persona/rupee_format.dart';

void main() {
  group('formatRupees', () {
    test('groups digits the Indian way', () {
      expect(formatRupees(Money.zero), '₹0');
      expect(formatRupees(const Money.rupees(7)), '₹7');
      expect(formatRupees(const Money.rupees(870)), '₹870');
      expect(formatRupees(const Money.rupees(1669)), '₹1,669');
      expect(formatRupees(const Money.rupees(13500)), '₹13,500');
      expect(formatRupees(const Money.rupees(100000)), '₹1,00,000');
      expect(formatRupees(const Money.rupees(1234567)), '₹12,34,567');
      expect(formatRupees(const Money.rupees(123456789)), '₹12,34,56,789');
    });

    test('truncates paise, never rounding up', () {
      expect(formatRupees(const Money.paise(87099)), '₹870');
      expect(formatRupees(const Money.paise(99)), '₹0');
    });

    test('formatRupeesUp rounds shortfalls up to the whole rupee', () {
      expect(formatRupeesUp(Money.zero), '₹0');
      expect(formatRupeesUp(const Money.paise(1)), '₹1');
      expect(formatRupeesUp(const Money.paise(58)), '₹1');
      expect(formatRupeesUp(const Money.paise(100)), '₹1');
      expect(formatRupeesUp(const Money.paise(107201)), '₹1,073');
      expect(formatRupeesUp(const Money.rupees(100000)), '₹1,00,000');
      expect(() => formatRupeesUp(const Money.paise(-1)), throwsArgumentError);
    });

    test('negative amounts get a leading minus', () {
      expect(formatRupees(const Money.rupees(-3000)), '-₹3,000');
      expect(formatRupees(const Money.paise(-150)), '-₹1');
    });
  });

  test('groupIndianDigits rejects negatives', () {
    expect(() => groupIndianDigits(-1), throwsArgumentError);
    expect(groupIndianDigits(1000), '1,000');
    expect(groupIndianDigits(10000000), '1,00,00,000');
  });
}
