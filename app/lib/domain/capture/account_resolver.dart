/// Matches a notification's account hint to one of the user's accounts
/// (BLUEPRINT §7.4 "map account hints"; ADR-0012 §7).
///
/// Kasho learns from the review list: when the user confirms which account
/// "HDFC ··1234" or "PhonePe" is, that mapping is remembered and later
/// alerts resolve strongly.
library;

import '../ledger/ledger.dart';
import 'parsed_transaction.dart';

/// Learned-mapping key for alerts from [package] that name no account.
String appKey(String package) => 'app:$package';

/// An account picked for a hint.
final class ResolvedAccount {
  /// Creates a result.
  const ResolvedAccount(this.account, {required this.strong});

  /// The account.
  final Account account;

  /// True when the account is certain (a learned mapping, or the digits in
  /// the account's name); false for a best guess the user must check.
  final bool strong;
}

/// Resolves hints against the user's (non-archived) accounts.
final class AccountResolver {
  /// Creates a resolver. [learned] maps hint keys ([AccountHint.key] or
  /// [appKey]) to account ids.
  AccountResolver(List<Account> accounts, this.learned)
    : accounts = [
        for (final a in accounts)
          if (!a.isArchived) a,
      ];

  /// Accounts that can be picked.
  final List<Account> accounts;

  /// Remembered hint → account id.
  final Map<String, String> learned;

  Account? _byId(String? id) {
    for (final a in accounts) {
      if (a.id == id) return a;
    }
    return null;
  }

  /// The account for [hint] in an alert from [package]. [prefer] is the
  /// kind the alert implies (a credit-card spend → [AccountKind.creditCard]).
  /// Null only when the user has no accounts at all.
  ResolvedAccount? resolve(
    AccountHint hint, {
    required String package,
    AccountKind? prefer,
  }) {
    final key = hint.key;
    final learnedAccount = _byId(key == null ? null : learned[key]);
    if (learnedAccount != null) {
      return ResolvedAccount(learnedAccount, strong: true);
    }
    final digits = hint.last4;
    if (digits != null) {
      final named = [
        for (final a in accounts)
          if (RegExp('(^|\\D)$digits(\\D|\$)').hasMatch(a.name)) a,
      ];
      if (named.length == 1) return ResolvedAccount(named.single, strong: true);
    } else {
      final byApp = _byId(learned[appKey(package)]);
      if (byApp != null) return ResolvedAccount(byApp, strong: true);
    }
    return guess(hint, prefer: prefer);
  }

  /// A best guess (never strong): the one account of the institution and
  /// kind, else the only account of the preferred kind, else the first bank
  /// account, else the first account.
  ResolvedAccount? guess(AccountHint hint, {AccountKind? prefer}) {
    List<Account> where(bool Function(Account) test) => [
      for (final a in accounts)
        if (test(a)) a,
    ];
    final institution = hint.institution;
    if (institution != null) {
      final named = where(
        (a) =>
            (prefer == null || a.kind == prefer) && institution.namedIn(a.name),
      );
      if (named.length == 1) {
        return ResolvedAccount(named.single, strong: false);
      }
    }
    if (prefer != null) {
      final ofKind = where((a) => a.kind == prefer);
      if (ofKind.length == 1) {
        return ResolvedAccount(ofKind.single, strong: false);
      }
    }
    final banks = where((a) => a.kind == AccountKind.bank);
    if (banks.isNotEmpty) return ResolvedAccount(banks.first, strong: false);
    return accounts.isEmpty
        ? null
        : ResolvedAccount(accounts.first, strong: false);
  }

  /// The user's only account of [kind], if exactly one exists.
  Account? onlyOf(AccountKind kind) {
    final found = [
      for (final a in accounts)
        if (a.kind == kind) a,
    ];
    return found.length == 1 ? found.single : null;
  }
}
