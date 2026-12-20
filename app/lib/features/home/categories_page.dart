/// Menu → Spend categories (CEO 2026-12-18): only payees paid again and
/// again. Kasho suggests a category from the name; the user says yes or
/// picks one. One-off payments are left out.
library;

import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/amount_privacy.dart';
import '../../app/home_controller.dart';
import '../../app/theme/kasho_tokens.dart';
import '../../core/money.dart';
import '../../domain/categories/spend_categories.dart';
import '../../domain/persona/rupee_format.dart';
import '../common/components/components.dart';
import '../common/components/pop_message.dart';
import 'home_cards.dart';
import 'side_menu.dart';

/// The icon of a category; the user's own get a plain tag.
IconData categoryIcon(String? name) => switch (name) {
  null => LucideIcons300.circleQuestionMark,
  'Food' => LucideIcons300.utensils,
  'Travel' => LucideIcons300.bus,
  'Groceries' => LucideIcons300.shoppingBasket,
  'Bills' => LucideIcons300.receipt,
  'Shopping' => LucideIcons300.shoppingBag,
  'Health' => LucideIcons300.heartPulse,
  'Family' => LucideIcons300.users,
  _ => LucideIcons300.tag,
};

/// The Spend categories page.
Widget categoriesPage({
  required HomeController controller,
  required AmountPrivacy privacy,
}) => MenuPage(
  key: const Key('categories-page'),
  title: 'Spend categories',
  controller: controller,
  privacy: privacy,
  content: (context, s) {
    final t = KashoTokens.of(context);
    final hidden = privacy.hidden;
    final view = s.categories;
    final month = Money.sum(view.totals.map((c) => c.total));

    Future<void> save(PayeeSpending p, String? category) async {
      try {
        await controller.setCategory(p.key, category);
        if (!context.mounted) return;
        showPopMessage(
          context,
          category == null
              ? '${p.name} has no category now'
              : '${p.name} is $category from now on',
          actionLabel: 'Undo',
          onAction: () => controller.setCategory(p.key, p.category),
        );
      } on Object catch (e) {
        debugPrint('Category save failed: ${e.runtimeType}');
        if (context.mounted) {
          showPopMessage(context, 'Couldn’t save that. Try again.');
        }
      }
    }

    Future<void> pick(PayeeSpending p) async {
      final choice = await showKashoSheet<CategoryChoice>(
        context: context,
        builder: (_) => CategorySheet(
          payee: p,
          own: {
            for (final other in view.payees)
              if (other.category case final c?
                  when !spendCategoryNames.contains(c))
                c,
          },
        ),
      );
      if (choice != null && choice.category != p.category) {
        await save(p, choice.category);
      }
    }

    Widget amount(Money m) => MoneyText(
      formatRupees(m),
      hidden: hidden,
      textAlign: TextAlign.end,
      style: KashoType.amount.copyWith(color: t.textPrimary),
    );
    String times(int n) => '$n payment${n == 1 ? '' : 's'}';

    return [
      if (view.needed.isNotEmpty)
        HomeCard(
          key: const Key('categories-needed'),
          title: 'Needs a category',
          child: GroupedList(
            glass: true,
            children: [
              for (final p in view.needed)
                DetailRow(
                  key: Key('payee-${p.key}'),
                  leading: categoryIcon(p.suggestion),
                  label: p.name,
                  caption: switch (p.suggestion) {
                    final s? => '${times(p.payments)} lately. Looks like $s?',
                    null => '${times(p.payments)} lately. What is it for?',
                  },
                  onTap: () => pick(p),
                  trailing: switch (p.suggestion) {
                    // One tap takes Kasho's guess; the row opens the choices.
                    final s? => KashoChip(
                      key: Key('accept-${p.key}'),
                      label: 'Yes, $s',
                      selected: true,
                      onTap: () => save(p, s),
                    ),
                    null => amount(p.total),
                  },
                ),
            ],
          ),
        ),
      if (view.totals.isEmpty)
        Text(
          'Nothing here yet. When you pay the same place again and again, '
          'Kasho suggests a category for it here. One-off payments stay out.',
          key: const Key('categories-none'),
          style: KashoType.body.copyWith(color: t.textSecondary),
        )
      else
        HomeCard(
          key: const Key('categories-month'),
          title: 'This month',
          child: GroupedList(
            glass: true,
            children: [
              for (final c in view.totals)
                DetailRow(
                  key: Key('category-${c.name ?? 'none'}'),
                  leading: categoryIcon(c.name),
                  label: c.name ?? '',
                  caption: '${_share(c.total, month)}% of regular spending',
                  trailing: amount(c.total),
                ),
            ],
          ),
        ),
      if (view.others.isNotEmpty)
        HomeCard(
          key: const Key('categories-payees'),
          title: 'Regular payees this month',
          child: GroupedList(
            glass: true,
            children: [
              for (final p in view.others)
                DetailRow(
                  key: Key('payee-${p.key}'),
                  leading: categoryIcon(p.category),
                  label: p.name,
                  caption: p.category ?? 'Tap to choose a category',
                  onTap: () => pick(p),
                  trailing: amount(p.monthTotal),
                ),
            ],
          ),
        ),
    ];
  },
);

/// [part] of [whole] in whole percent.
int _share(Money part, Money whole) =>
    whole.isPositive ? (part.paise * 100 / whole.paise).round() : 0;

/// The answer of [CategorySheet]; [category] null clears it.
typedef CategoryChoice = ({String? category});

/// One tap picks a category for a payee, or the user types their own.
class CategorySheet extends StatefulWidget {
  /// Creates the sheet.
  const CategorySheet({required this.payee, this.own = const {}, super.key});

  /// Who was paid.
  final PayeeSpending payee;

  /// Categories the user named before.
  final Set<String> own;

  @override
  State<CategorySheet> createState() => _CategorySheetState();
}

class _CategorySheetState extends State<CategorySheet> {
  final _name = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _pick(String? category) =>
      Navigator.of(context).pop<CategoryChoice>((category: category));

  void _saveOwn() {
    final name = categoryNamed(_name.text);
    if (name == null) {
      setState(() => _error = 'Pick one above, or type your own');
      return;
    }
    _pick(name);
  }

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final p = widget.payee;
    final names = [...spendCategoryNames, ...widget.own.toList()..sort()];
    return KashoSheet(
      title: 'What is ${p.name} for?',
      action: PrimaryButton(
        key: const Key('save-category'),
        label: 'Use my own',
        onPressed: _saveOwn,
      ),
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Used for every payment to them, past and future.',
              style: KashoType.callout.copyWith(color: t.textSecondary),
            ),
            const SizedBox(height: KashoTokens.s4),
            Wrap(
              spacing: KashoTokens.s2,
              runSpacing: KashoTokens.s2,
              children: [
                for (final name in names)
                  _CategoryChip(
                    key: Key('pick-$name'),
                    name: name,
                    selected: name == p.category,
                    onTap: () => _pick(name),
                  ),
              ],
            ),
            const SizedBox(height: KashoTokens.s4),
            KashoTextField(
              key: const Key('own-category'),
              controller: _name,
              hint: 'Your own, e.g. Chai',
              maxLength: 24,
              error: _error,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() => _error = null),
              onSubmitted: (_) => _saveOwn(),
            ),
            if (p.category != null)
              TextButton(
                key: const Key('clear-category'),
                onPressed: () => _pick(null),
                child: const Text('Remove the category'),
              ),
          ],
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.name,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final color = selected ? t.accent : t.textPrimary;
    return Semantics(
      button: true,
      selected: selected,
      child: Pressable(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: KashoTokens.s4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(KashoTokens.rPill),
            border: Border.all(color: selected ? t.accent : t.hairline),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(categoryIcon(name), size: 18, color: color),
              const SizedBox(width: KashoTokens.s2),
              Flexible(
                child: Text(
                  name,
                  overflow: TextOverflow.ellipsis,
                  style: KashoType.label.copyWith(color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
