/// Setup's other bank accounts (CEO 2026-12-18): many people spend from
/// more than the account their salary reaches.
library;

import 'package:material_ui/material_ui.dart';

import '../../../app/onboarding.dart';
import '../../../app/theme/kasho_tokens.dart';
import '../../../domain/persona/rupee_format.dart';
import '../../common/components/components.dart';
import '../../common/rupee_input.dart';

/// One line under the bank chips: the other accounts, and a way to add one.
class OtherBanksRow extends StatelessWidget {
  /// Creates the row; [banks] is changed in place.
  const OtherBanksRow({
    required this.banks,
    required this.onChanged,
    super.key,
  });

  /// The accounts added so far.
  final List<BankAnswer> banks;

  /// Called after a change.
  final VoidCallback onChanged;

  Future<void> _edit(BuildContext context, [int? index]) async {
    final result = await showKashoSheet<_BankEdit>(
      context: context,
      builder: (_) => _BankSheet(initial: index == null ? null : banks[index]),
    );
    if (result == null) return;
    final bank = result.bank;
    if (index == null) {
      if (bank != null) banks.add(bank);
    } else if (bank == null) {
      banks.removeAt(index);
    } else {
      banks[index] = bank;
    }
    onChanged();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final (i, b) in banks.indexed)
          _Chip(
            key: Key('other-bank-$i'),
            text: '${b.name} ${formatRupees(b.balance)}',
            onTap: () => _edit(context, i),
          ),
        _Chip(
          key: const Key('add-other-bank'),
          text: banks.isEmpty ? '+ I spend from another bank too' : '+ Another',
          add: true,
          onTap: () => _edit(context),
        ),
      ],
    ),
  );
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.text,
    required this.onTap,
    this.add = false,
    super.key,
  });

  final String text;
  final VoidCallback onTap;
  final bool add;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: KashoTokens.s2),
      child: Semantics(
        button: true,
        child: Pressable(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: KashoTokens.s3,
              vertical: KashoTokens.s2,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(KashoTokens.rPill),
              border: Border.all(color: add ? t.hairline : t.accent),
            ),
            child: Text(
              text,
              style: KashoType.label.copyWith(
                color: add ? t.textSecondary : t.accent,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// [bank] null: remove it.
final class _BankEdit {
  const _BankEdit(this.bank);

  final BankAnswer? bank;
}

class _BankSheet extends StatefulWidget {
  const _BankSheet({this.initial});

  final BankAnswer? initial;

  @override
  State<_BankSheet> createState() => _BankSheetState();
}

class _BankSheetState extends State<_BankSheet> {
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _balance = TextEditingController(
    text: switch (widget.initial) {
      final b? => rupeesForInput(b.balance),
      null => '',
    },
  );
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _balance.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    final balance = parseRupees(_balance.text);
    if (name.isEmpty || balance == null) {
      setState(
        () => _error = name.isEmpty
            ? 'Give it a name, e.g. TMB'
            : 'Enter the balance now (0 is fine)',
      );
      return;
    }
    Navigator.pop(context, _BankEdit(BankAnswer(name: name, balance: balance)));
  }

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return KashoSheet(
      title: 'Another bank account',
      action: PrimaryButton(
        key: const Key('save-other-bank'),
        label: 'Save',
        onPressed: _save,
      ),
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KashoTextField(
              key: const Key('other-bank-name'),
              controller: _name,
              hint: 'Bank, e.g. TMB',
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: KashoTokens.s3),
            KashoTextField(
              key: const Key('other-bank-balance'),
              controller: _balance,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              prefix: '₹ ',
              hint: 'Balance right now',
              helper: 'It becomes part of your daily limit this month',
            ),
            if (_error case final error?)
              Padding(
                padding: const EdgeInsets.only(top: KashoTokens.s2),
                child: Text(
                  error,
                  style: KashoType.callout.copyWith(color: t.attention),
                ),
              ),
            if (widget.initial != null)
              TextButton(
                key: const Key('remove-other-bank'),
                onPressed: () => Navigator.pop(context, const _BankEdit(null)),
                child: const Text('Remove this account'),
              ),
          ],
        ),
      ),
    );
  }
}
