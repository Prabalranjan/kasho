/// The answers collected by the companion setup, step by step
/// (ui-direction §4). Mutable while the user moves back and forth; turned
/// into [OnboardingAnswers] at the end.
library;

import '../../../app/kasho_settings.dart';
import '../../../app/onboarding.dart';
import '../../../core/money.dart';
import '../../../domain/persona/persona.dart';

/// One bill as entered in setup.
final class DraftBill {
  /// Creates a bill.
  DraftBill({
    required this.name,
    required this.amount,
    required this.dueDay,
    this.minAmount,
    this.frequency = BillFrequency.monthly,
    this.renewalMonth,
  });

  /// Name.
  String name;

  /// Highest amount (or the amount).
  Money amount;

  /// Lowest amount for a bill that varies.
  Money? minAmount;

  /// Due day of month.
  int dueDay;

  /// How often it repeats.
  BillFrequency frequency;

  /// Renewal month for quarterly/yearly bills.
  int? renewalMonth;

  /// Monthly amount set aside, for the running total (yearly ÷ 12,
  /// quarterly ÷ 3, rounded up).
  Money get monthlyShare => switch (frequency) {
    BillFrequency.monthly => amount,
    BillFrequency.quarterly => amount.ceilDiv(3),
    BillFrequency.yearly => amount.ceilDiv(12),
  };

  /// "₹649/mo", "₹1,499/yr", "₹999 every 3 months".
  String get cadence => switch (frequency) {
    BillFrequency.monthly => '/mo',
    BillFrequency.quarterly => ' every 3 months',
    BillFrequency.yearly => '/yr',
  };
}

/// Everything collected so far.
final class SetupDraft {
  /// Purse voice and language (Welcome, Voice).
  PersonaSettings persona = const PersonaSettings();

  /// Name (Skip leaves it null).
  String? name;

  /// Birthday (optional).
  Birthday? birthday;

  /// Monthly salary.
  Money? salary;

  /// Salary day.
  int salaryDay = 1;

  /// "Has this month's salary already come?"
  bool? salaryArrived;

  /// Main bank name.
  String bankName = 'HDFC';

  /// Bank balance now.
  Money? bankBalance;

  /// Other bank accounts used for spending.
  final List<BankAnswer> otherBanks = [];

  /// Cash in wallet.
  Money cash = Money.zero;

  /// Uses a credit card.
  bool? hasCard;

  /// Card name.
  String cardName = 'HDFC Card';

  /// Amount owed on the card now.
  Money cardOwed = Money.zero;

  /// Card bill due day.
  int cardDueDay = 3;

  /// Bills and subscriptions.
  final List<DraftBill> bills = [];

  /// Monthly savings.
  Money savings = Money.zero;

  /// A deep copy, so an edit opened from the review can be undone.
  SetupDraft copy() => SetupDraft()..restoreFrom(this);

  /// Overwrites every answer with [other]'s (bills deep-copied).
  void restoreFrom(SetupDraft other) {
    persona = other.persona;
    name = other.name;
    birthday = other.birthday;
    salary = other.salary;
    salaryDay = other.salaryDay;
    salaryArrived = other.salaryArrived;
    bankName = other.bankName;
    bankBalance = other.bankBalance;
    cash = other.cash;
    otherBanks
      ..clear()
      ..addAll(other.otherBanks);
    hasCard = other.hasCard;
    cardName = other.cardName;
    cardOwed = other.cardOwed;
    cardDueDay = other.cardDueDay;
    savings = other.savings;
    bills
      ..clear()
      ..addAll([
        for (final b in other.bills)
          DraftBill(
            name: b.name,
            amount: b.amount,
            dueDay: b.dueDay,
            minAmount: b.minAmount,
            frequency: b.frequency,
            renewalMonth: b.renewalMonth,
          ),
      ]);
  }

  /// Total set aside per month for bills.
  Money get billsPerMonth => Money.sum(bills.map((b) => b.monthlyShare));

  /// The final answers. Throws [StateError] if a required answer is
  /// missing (the flow never lets that happen).
  OnboardingAnswers toAnswers() {
    final salary = this.salary;
    final balance = bankBalance;
    final arrived = salaryArrived;
    if (salary == null || balance == null || arrived == null) {
      throw StateError('setup incomplete');
    }
    return OnboardingAnswers(
      salaryDay: salaryDay,
      expectedSalary: salary,
      bankName: bankName,
      bankBalance: balance,
      cashInHand: cash,
      otherBanks: [...otherBanks],
      salaryAlreadyArrived: arrived,
      monthlySavings: savings,
      persona: persona,
      displayName: name,
      birthday: birthday,
      card: hasCard ?? false
          ? CardAnswer(name: cardName, owed: cardOwed, dueDay: cardDueDay)
          : null,
      bills: [
        for (final b in bills)
          BillAnswer(
            name: b.name,
            maxAmount: b.amount,
            minAmount: b.minAmount,
            dueDay: b.dueDay,
            frequency: b.frequency,
            renewalMonth: b.renewalMonth,
          ),
      ],
    );
  }
}
