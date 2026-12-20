/// Menu → Bills & subscriptions → Monthly bills (CEO 2026-12-18): every
/// monthly bill, to add, change or remove without going to Settings.
library;

import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/bills_editor.dart';
import '../../app/home_controller.dart';
import '../../app/theme/kasho_tokens.dart';
import '../../core/money.dart';
import '../../domain/budget/cycle.dart';
import '../../domain/persona/rupee_format.dart';
import '../common/components/components.dart';
import '../common/components/pop_message.dart';
import '../settings/settings_screen.dart' show BillForm, BillSheet;
import 'home_cards.dart';
import 'limit_text.dart';

/// The monthly bills, with "Add a monthly bill".
class MonthlyBillsCard extends StatefulWidget {
  /// Creates the card.
  const MonthlyBillsCard({
    required this.controller,
    required this.hidden,
    super.key,
  });

  /// Home: bills come from its store and a change refreshes it.
  final HomeController controller;

  /// Amounts are hidden.
  final bool hidden;

  @override
  State<MonthlyBillsCard> createState() => _MonthlyBillsCardState();
}

class _MonthlyBillsCardState extends State<MonthlyBillsCard> {
  List<FixedCost>? _bills;

  late final _editor = BillsEditor(
    fixedCosts: widget.controller.fixedCosts,
    today: widget.controller.today,
    now: widget.controller.now,
    snapshots: widget.controller.snapshots,
  );

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final bills = await _editor.bills();
      if (mounted) setState(() => _bills = bills);
    } on Object catch (e) {
      debugPrint('Bills load failed: ${e.runtimeType}');
      if (mounted) setState(() => _bills = const []);
    }
  }

  Money? get _limit => switch (widget.controller.state) {
    HomeReady(:final snapshot) => snapshot.day.allowance,
    _ => null,
  };

  /// Saves, then says how today's limit moved (CEO 2026-12-18: a new bill
  /// counts today).
  Future<void> _run(Future<void> Function() op, String done) async {
    try {
      final before = _limit;
      await op();
      await widget.controller.refresh();
      await _load();
      final after = _limit;
      if (!mounted) return;
      showPopMessage(
        context,
        limitMovedText(
          done: done,
          before: before,
          after: after,
          plan: switch (widget.controller.state) {
            HomeReady(:final snapshot) => snapshot.plan,
            _ => null,
          },
          hidden: widget.hidden,
        ),
      );
    } on Object catch (e) {
      debugPrint('Bill change failed: ${e.runtimeType}');
      if (mounted) {
        showPopMessage(
          context,
          'Check the bill: a name, an amount above 0, and a due day.',
        );
      }
    }
  }

  Future<void> _edit([FixedCost? bill]) async {
    final form = await showKashoSheet<BillForm>(
      context: context,
      builder: (_) => BillSheet(bill: bill),
    );
    if (form == null) return;
    await _run(
      () => _editor.saveBill(
        id: bill?.id,
        name: form.name,
        maxAmount: form.max,
        minAmount: form.min,
        dueDay: form.dueDay,
      ),
      '${form.name.trim()} saved',
    );
  }

  String _amount(FixedCost b) {
    final text = b.isVariable
        ? '${formatRupees(b.minAmount)}–${formatRupees(b.maxAmount)}'
        : formatRupees(b.maxAmount);
    return widget.hidden ? maskRupees(text) : text;
  }

  @override
  Widget build(BuildContext context) {
    final bills = _bills;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomeCard(
          key: const Key('monthly-bills'),
          title: 'Monthly bills',
          child: bills == null
              ? const SizedBox(height: 48)
              : bills.isEmpty
              ? Text(
                  'Rent, EMI, phone, electricity: add the ones you pay every '
                  'month and Kasho keeps money for them.',
                  style: KashoType.body.copyWith(
                    color: KashoTokens.of(context).textSecondary,
                  ),
                )
              : GroupedList(
                  glass: true,
                  children: [
                    for (final b in bills)
                      DetailRow(
                        key: Key('monthly-bill-${b.id}'),
                        label: b.name,
                        caption: 'Due on day ${b.dueDayOfMonth}',
                        value: _amount(b),
                        onTap: () => _edit(b),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: KashoTokens.s3),
        GlassButton(
          key: const Key('add-monthly-bill'),
          icon: LucideIcons300.plus,
          label: 'Add a monthly bill',
          onPressed: _edit,
        ),
      ],
    );
  }
}
