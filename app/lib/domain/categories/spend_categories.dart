/// Spend categories by payee (CEO 2026-12-18; BLUEPRINT D3): who is paid
/// regularly, what the user called it, and what each category cost.
///
/// The user's answer is kept per payee, never copied onto payments, so one
/// answer covers past and future payments and can be changed at any time.
library;

import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../capture/merchant.dart';
import '../ledger/ledger.dart';

/// Categories offered for every payee; the user can also name their own.
const spendCategoryNames = [
  'Food',
  'Travel',
  'Groceries',
  'Bills',
  'Shopping',
  'Health',
  'Family',
  'Other',
];

/// Words in a payee's name that suggest a category (CEO 2026-12-18: Kasho
/// suggests, the user decides). Matched on whole words of the name, in
/// lower case; the first category with a match wins.
const categoryHints = <String, List<String>>{
  'Food': [
    'swiggy',
    'zomato',
    'eatsure',
    'dominos',
    'domino',
    'pizza',
    'mcdonalds',
    'kfc',
    'burger',
    'cafe',
    'coffee',
    'starbucks',
    'chai',
    'tea',
    'bakery',
    'restaurant',
    'hotel',
    'dhaba',
    'biryani',
    'canteen',
    'mess',
    'food',
    'sweets',
    'juice',
    'kitchen',
  ],
  'Groceries': [
    'blinkit',
    'zepto',
    'bigbasket',
    'instamart',
    'dmart',
    'jiomart',
    'reliance',
    'more',
    'grocery',
    'groceries',
    'kirana',
    'supermarket',
    'mart',
    'vegetables',
    'veg',
    'fruits',
    'milk',
    'dairy',
    'store',
    'stores',
    'provision',
    'provisions',
    'general',
  ],
  'Travel': [
    'uber',
    'ola',
    'rapido',
    'irctc',
    'redbus',
    'metro',
    'railway',
    'rail',
    'auto',
    'cab',
    'taxi',
    'petrol',
    'fuel',
    'diesel',
    'hpcl',
    'bpcl',
    'iocl',
    'indianoil',
    'shell',
    'fastag',
    'parking',
    'makemytrip',
    'goibibo',
    'indigo',
    'airways',
    'bus',
    'travels',
  ],
  'Bills': [
    'airtel',
    'jio',
    'vodafone',
    'vi',
    'bsnl',
    'electricity',
    'bescom',
    'tneb',
    'tangedco',
    'msedcl',
    'power',
    'water',
    'gas',
    'broadband',
    'recharge',
    'dth',
    'tatasky',
    'tataplay',
    'netflix',
    'hotstar',
    'prime',
    'spotify',
    'youtube',
    'rent',
    'maintenance',
    'insurance',
    'lic',
  ],
  'Shopping': [
    'amazon',
    'flipkart',
    'myntra',
    'ajio',
    'meesho',
    'nykaa',
    'decathlon',
    'croma',
    'trends',
    'lifestyle',
    'zudio',
    'shoppers',
    'fashion',
    'textiles',
    'electronics',
    'mall',
  ],
  'Health': [
    'apollo',
    'pharmacy',
    'pharma',
    'medical',
    'medicals',
    'medplus',
    'netmeds',
    'pharmeasy',
    'tata1mg',
    '1mg',
    'hospital',
    'clinic',
    'diagnostics',
    'lab',
    'labs',
    'dental',
    'doctor',
    'gym',
    'fitness',
    'cult',
    'chemist',
    'chemists',
  ],
};

/// Kasho's guess at [payee]'s category from words in the name, or null when
/// nothing in it hints at one (then the user is simply asked).
String? suggestCategory(String payee) {
  final words = {
    for (final w in payee.toLowerCase().split(RegExp('[^a-z0-9]+')))
      if (w.isNotEmpty) w,
  };
  for (final MapEntry(key: category, value: hints) in categoryHints.entries) {
    if (hints.any(words.contains)) return category;
  }
  return null;
}

/// Payee text Kasho writes itself for a payment it missed: not a payee.
const missedPaymentName = 'Missed payment';

/// Days in a row that make a payee regular.
const regularDaysInARow = 3;

/// Payments within [regularWindowDays] that make a payee regular.
const regularPayments = 4;

/// See [regularPayments].
const regularWindowDays = 14;

/// How far back regular payees are looked for.
const categoryLookbackDays = 60;

/// The payee's stable key, or null when there is no payee to speak of. A
/// phone-number UPI id has no letters to key on, so it is kept as it is.
String? payeeKeyOf(String? payee) {
  final text = payee?.trim() ?? '';
  if (text.isEmpty || text == missedPaymentName) return null;
  final key = merchantKey(text);
  return key.isEmpty ? text.toLowerCase() : key;
}

/// [name] as a category: one of [spendCategoryNames] whatever its case, else
/// the user's own words; null when blank.
String? categoryNamed(String name) {
  final text = name.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (text.isEmpty) return null;
  for (final known in spendCategoryNames) {
    if (known.toLowerCase() == text.toLowerCase()) return known;
  }
  return text;
}

/// One payee and what went to them.
final class PayeeSpending {
  /// Creates the entry.
  const PayeeSpending({
    required this.key,
    required this.name,
    required this.payments,
    required this.total,
    required this.monthTotal,
    required this.isRegular,
    this.category,
  });

  /// Stable key ([payeeKeyOf]).
  final String key;

  /// The name on the latest payment.
  final String name;

  /// Payments in the period looked at.
  final int payments;

  /// Paid in the period looked at.
  final Money total;

  /// Paid this month, less refunds.
  final Money monthTotal;

  /// Paid on several days in a row, or often.
  final bool isRegular;

  /// The user's answer; null until given.
  final String? category;

  /// Regular, and the user hasn't said what it is.
  bool get needsCategory => isRegular && category == null;

  /// On the Spend categories page: paid again and again, or already given a
  /// category (CEO 2026-12-18: one-off payments are left out).
  bool get isTracked => isRegular || category != null;

  /// Kasho's guess from the name ([suggestCategory]).
  String? get suggestion => suggestCategory(name);
}

/// One category's total this month.
typedef CategoryTotal = ({String? name, Money total});

/// Everything the Spend categories page shows.
final class SpendCategories {
  /// Creates the view.
  const SpendCategories({required this.payees, required this.totals});

  /// Sorts [txns] by payee and category. [answers] maps a payee key to its
  /// category; [monthStart] is where this month's totals begin.
  factory SpendCategories.of(
    List<LedgerTransaction> txns, {
    required Map<String, String> answers,
    required CalendarDate monthStart,
  }) {
    final byPayee = <String, List<LedgerTransaction>>{};
    for (final t in txns) {
      final spend = t.type == TxnType.spend;
      if (!t.isCounted || !(spend || t.type == TxnType.refund)) continue;
      final key = payeeKeyOf(t.merchant);
      if (key != null) (byPayee[key] ??= []).add(t);
    }
    final payees = <PayeeSpending>[];
    for (final MapEntry(:key, value: all) in byPayee.entries) {
      final spends = [
        for (final t in all)
          if (t.type == TxnType.spend) t,
      ]..sort((a, b) => a.date.compareTo(b.date));
      if (spends.isEmpty) continue;
      payees.add(
        PayeeSpending(
          key: key,
          name: spends.last.merchant!.trim(),
          payments: spends.length,
          total: Money.sum(spends.map((t) => t.amount)),
          monthTotal: Money.sum([
            for (final t in all)
              if (!t.date.isBefore(monthStart))
                t.type == TxnType.spend ? t.amount : -t.amount,
          ]),
          isRegular: isRegularPayee([for (final t in spends) t.date]),
          category: answers[key],
        ),
      );
    }
    // Biggest first; ties by name so the order never jumps around.
    payees.sort((a, b) {
      final byTotal = b.total.compareTo(a.total);
      return byTotal != 0 ? byTotal : a.key.compareTo(b.key);
    });
    // Only payees with a category count (CEO 2026-12-18: the page is about
    // repeated payments, not every one-off).
    final month = <String, Money>{};
    for (final p in payees) {
      if (p.category case final c?) {
        month[c] = (month[c] ?? Money.zero) + p.monthTotal;
      }
    }
    final totals =
        <CategoryTotal>[
          for (final MapEntry(:key, :value) in month.entries)
            if (value.isPositive) (name: key, total: value),
        ]..sort((a, b) {
          final byTotal = b.total.compareTo(a.total);
          return byTotal != 0
              ? byTotal
              : (a.name ?? '').compareTo(b.name ?? '');
        });
    return SpendCategories(payees: payees, totals: totals);
  }

  /// Payees of the period, biggest first.
  final List<PayeeSpending> payees;

  /// This month by category, biggest first.
  final List<CategoryTotal> totals;

  /// Regular payees waiting for the user's answer.
  List<PayeeSpending> get needed => [
    for (final p in payees)
      if (p.needsCategory) p,
  ];

  /// Payees already given a category and paid this month. One-off payees
  /// are not listed (CEO 2026-12-18).
  List<PayeeSpending> get others => [
    for (final p in payees)
      if (p.isTracked && !p.needsCategory && p.monthTotal.isPositive) p,
  ];
}

/// Paid on [regularDaysInARow] days in a row, or [regularPayments] times
/// within [regularWindowDays]. [dates] are in order, one per payment.
bool isRegularPayee(List<CalendarDate> dates) {
  var inARow = dates.isEmpty ? 0 : 1;
  for (var i = 1; i < dates.length && inARow < regularDaysInARow; i++) {
    if (dates[i] == dates[i - 1]) continue;
    inARow = dates[i] == dates[i - 1].addDays(1) ? inARow + 1 : 1;
  }
  if (inARow >= regularDaysInARow) return true;
  for (var i = regularPayments - 1; i < dates.length; i++) {
    final first = dates[i - regularPayments + 1];
    if (dates[i].isBefore(first.addDays(regularWindowDays))) return true;
  }
  return false;
}
