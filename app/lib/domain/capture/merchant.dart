/// Merchant names → stable keys, and the merchant → category hook
/// (BLUEPRINT D3 "learns merchant → category from corrections", §7.3
/// MerchantRule). Learning itself is backlog B-24; this is the seam.
library;

const _noise = {
  'pvt',
  'private',
  'ltd',
  'limited',
  'llp',
  'inc',
  'com',
  'co',
  'india',
  'in',
  'the',
  'payments',
  'technologies',
  'services',
};

/// A stable key for [payee]: lower case, letters only, company suffixes and
/// code-like tokens dropped. `Swiggy` and `SWIGGY PVT LTD FOOD1` (REAL
/// samples R7, R8) both give `swiggy`; a VPA keeps its handle
/// (`payee77-1@okaxis` → `payee`).
String merchantKey(String payee) {
  var s = payee.toLowerCase().trim();
  final at = s.indexOf('@');
  if (at > 0) s = s.substring(0, at).replaceAll(RegExp(r'\d'), ' ');
  final words = s
      .split(RegExp(r'[^a-z0-9]+'))
      .where((w) => w.isNotEmpty)
      // Tokens with digits ("food1", "1995") are terminal/branch codes.
      .where((w) => !RegExp(r'\d').hasMatch(w))
      .where((w) => !_noise.contains(w))
      .toList();
  return words.join(' ');
}

/// Suggests a category for a merchant key.
abstract interface class CategorySuggester {
  /// Category id for [merchantKey], or null when unknown.
  String? categoryFor(String merchantKey);
}

/// Placeholder until merchant learning lands (backlog B-24): knows nothing.
final class NoCategorySuggester implements CategorySuggester {
  /// Creates the stub.
  const NoCategorySuggester();

  @override
  String? categoryFor(String merchantKey) => null;
}
