/// Account sheet (CEO 2026-12-18): one account's balance and its
/// daily-spending switch.
library;

import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/home_view.dart';
import '../../app/theme/kasho_tokens.dart';
import '../../core/money.dart';
import '../../domain/ledger/ledger.dart';
import '../../domain/persona/rupee_format.dart';
import '../common/components/components.dart';
import '../common/rupee_input.dart';

/// How a different balance came about.
enum BalanceReason {
  /// Money moved that Kasho missed: record it.
  missed,

  /// Nothing moved: only Kasho's figure was wrong.
  correct,
}

/// The answer of [EditAccountSheet].
final class AccountEdit {
  /// Creates the answer.
  const AccountEdit({this.target, this.reason, this.forSpending, this.movedIn});

  /// New balance (owed, for a card); null when unchanged.
  final Money? target;

  /// Why it changed; set with [target].
  final BalanceReason? reason;

  /// New daily-spending switch; null when unchanged.
  final bool? forSpending;

  /// New first-month moved-in amount (B-63); null when unchanged.
  final Money? movedIn;
}

/// "Did any of this money come from your other accounts since you started
/// Kasho?" (B-63): that part of the balance is already counted in another
/// account, so the first month counts it once.
class MovedInField extends StatelessWidget {
  /// Creates the field over [controller] (rupees; empty means ₹0).
  const MovedInField({required this.controller, super.key});

  /// The typed amount.
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Did any of this money come from your other accounts since you '
          'started Kasho?',
          style: KashoType.callout.copyWith(color: t.textPrimary),
        ),
        const SizedBox(height: KashoTokens.s2),
        KashoTextField(
          key: const Key('moved-in'),
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          prefix: '₹ ',
          hint: '0',
          helper: 'That part is counted once, in the account it came from',
        ),
      ],
    );
  }
}

/// Edits one account's balance and its daily-spending switch.
class EditAccountSheet extends StatefulWidget {
  /// Creates the sheet.
  const EditAccountSheet({
    required this.account,
    required this.hidden,
    this.firstMonth = false,
    this.movedIn = Money.zero,
    super.key,
  });

  /// Ask the moved-in amount (B-63): today is in the first month and the
  /// account was added after setup.
  final bool firstMonth;

  /// The moved-in amount saved so far (B-63).
  final Money movedIn;

  /// The account and its tracked balance.
  final AccountBalance account;

  /// Amounts masked: the current balance is not filled in or compared.
  final bool hidden;

  @override
  State<EditAccountSheet> createState() => _EditAccountSheetState();
}

class _EditAccountSheetState extends State<EditAccountSheet> {
  late final String _initial = widget.hidden || _now.isNegative
      ? ''
      : rupeesForInput(_now);
  late final _text = TextEditingController(text: _initial);
  late bool _spending = widget.account.forSpending;
  late final String _movedInitial = widget.hidden || !widget.movedIn.isPositive
      ? ''
      : rupeesForInput(widget.movedIn);
  late final _movedIn = TextEditingController(text: _movedInitial);
  BalanceReason? _reason;
  String? _error;

  Money get _now => widget.account.balance;
  bool get _card => widget.account.account.kind == AccountKind.creditCard;

  @override
  void dispose() {
    _text.dispose();
    _movedIn.dispose();
    super.dispose();
  }

  /// B-63: only in the first month, for an account added after setup and
  /// used for daily spending.
  bool get _asksMovedIn => widget.firstMonth && !_card && _spending;

  /// The account's starting balance once [target] is saved: a correction
  /// moves it by the difference (`HomeController.correctBalance`); a
  /// recorded payment or money in leaves it.
  Money _openingAfter(Money? target, BalanceReason? reason) {
    final opening = widget.account.account.openingBalance;
    if (target == null || reason != BalanceReason.correct) return opening;
    return opening + (target - _now);
  }

  /// The typed balance when it differs from the tracked one.
  Money? get _target {
    if (_text.text.trim() == _initial) return null;
    final typed = parseRupees(_text.text);
    return typed == null || typed == _now ? null : typed;
  }

  /// The change reads as money spent: a lower balance, or more owed.
  bool _spent(Money target) => _card ? target > _now : target < _now;

  void _save() {
    final text = _text.text.trim();
    if (text != _initial && parseRupees(text) == null) {
      setState(() => _error = 'Enter the balance, e.g. 12500');
      return;
    }
    final target = _target;
    // A card that owes less was paid: only a correction makes sense.
    final reason = target != null && _card && !_spent(target)
        ? BalanceReason.correct
        : _reason;
    if (target != null && reason == null) {
      setState(() => _error = 'Pick what happened first');
      return;
    }
    Money? movedIn;
    final movedText = _movedIn.text.trim();
    if (_asksMovedIn && movedText != _movedInitial) {
      movedIn = movedText.isEmpty ? Money.zero : parseRupees(movedText);
      if (movedIn == null || movedIn.isNegative) {
        setState(() => _error = 'Enter the amount moved in (0 is fine)');
        return;
      }
    }
    // Checked against the starting balance as it will be after this save
    // (a correction moves it), before anything is saved (review of WP
    // 1e-01): never half a save.
    final moved = movedIn ?? widget.movedIn;
    if (_asksMovedIn && moved > _openingAfter(target, reason)) {
      setState(() => _error = 'That is more than the balance you started with');
      return;
    }
    if (movedIn == widget.movedIn) movedIn = null;
    Navigator.of(context).pop(
      AccountEdit(
        target: target,
        reason: target == null ? null : reason,
        forSpending: _spending == widget.account.forSpending ? null : _spending,
        movedIn: movedIn,
      ),
    );
  }

  String _question(Money target) {
    if (widget.hidden) {
      return 'This is different from Kasho’s figure. What happened?';
    }
    final more = target > _now;
    final difference = formatRupees(more ? target - _now : _now - target);
    return '$difference ${more ? 'more' : 'less'} than Kasho has. '
        'What happened?';
  }

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final target = _target;
    return KashoSheet(
      title: widget.account.account.name,
      action: PrimaryButton(
        key: const Key('save-balance'),
        label: 'Save',
        onPressed: _save,
      ),
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KashoTextField(
              key: const Key('balance-amount'),
              controller: _text,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              prefix: '₹ ',
              hint: _card ? 'Amount you owe right now' : 'Balance right now',
              helper: _card
                  ? 'What you owe on this card right now'
                  : 'What your bank shows right now',
              onChanged: (_) => setState(() => _error = null),
            ),
            if (target != null && (!_card || _spent(target))) ...[
              const SizedBox(height: KashoTokens.s4),
              Text(
                _question(target),
                key: const Key('balance-question'),
                style: KashoType.callout.copyWith(color: t.textPrimary),
              ),
              const SizedBox(height: KashoTokens.s2),
              GroupedList(
                children: [
                  for (final (reason, label, caption) in [
                    if (_spent(target))
                      (
                        BalanceReason.missed,
                        'Kasho missed a payment',
                        'Counts as spent today',
                      )
                    else
                      (
                        BalanceReason.missed,
                        'Money came in',
                        'Adds to this month’s money',
                      ),
                    (
                      BalanceReason.correct,
                      'Just correct the balance',
                      'Nothing is added to your payments',
                    ),
                  ])
                    DetailRow(
                      key: Key('balance-${reason.name}'),
                      leading: _reason == reason
                          ? LucideIcons300.circleCheck
                          : LucideIcons300.circle,
                      label: label,
                      caption: caption,
                      trailing: const SizedBox.shrink(),
                      onTap: () => setState(() {
                        _reason = reason;
                        _error = null;
                      }),
                    ),
                ],
              ),
            ],
            if (!_card) ...[
              const SizedBox(height: KashoTokens.s4),
              GroupedList(
                children: [
                  DetailRow(
                    label: 'Use for daily spending',
                    caption: 'Off for savings you don’t want to spend',
                    trailing: Switch(
                      key: const Key('account-spending'),
                      value: _spending,
                      onChanged: (v) => setState(() => _spending = v),
                    ),
                  ),
                ],
              ),
            ],
            if (_asksMovedIn) ...[
              const SizedBox(height: KashoTokens.s4),
              MovedInField(controller: _movedIn),
            ],
            if (_error case final error?)
              Padding(
                padding: const EdgeInsets.only(top: KashoTokens.s3),
                child: Text(
                  error,
                  key: const Key('balance-error'),
                  style: KashoType.callout.copyWith(color: t.attention),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
