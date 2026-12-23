/// Settings: change setup later (BLUEPRINT §6; WP 1b-06), in the v2 look
/// (ui-direction v2 §6.3): grouped lists on tonal surfaces, sheets that
/// keep their field and button above the keyboard.
///
/// Salary amount, monthly bills, accounts (bank, cash, credit card), the
/// purse's voice and privacy. Changes are saved as they are made.
library;

import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/amount_privacy.dart';
import '../../app/appearance.dart';
import '../../app/backup/backup_key.dart';
import '../../app/capture/capture_module.dart';
import '../../app/home_controller.dart';
import '../../app/kasho_settings.dart';
import '../../app/security/app_lock.dart';
import '../../app/settings_controller.dart';
import '../../app/theme/kasho_motion.dart';
import '../../app/theme/kasho_page_transition.dart';
import '../../app/theme/kasho_tokens.dart';
import '../../core/money.dart';
import '../../domain/budget/cycle.dart';
import '../../domain/goals/goal.dart';
import '../../domain/ledger/ledger.dart';
import '../../domain/persona/persona.dart';
import '../../domain/persona/rupee_format.dart';
import '../../platform/backup_key_bridge.dart';
import '../../platform/device_auth.dart';
import '../../platform/document_bridge.dart';
import '../../platform/phone_features.dart';
import '../capture/capture_status_screen.dart';
import '../common/components/components.dart';
import '../common/components/pop_message.dart';
import '../common/dates.dart';
import '../common/rupee_input.dart';
import '../common/yearly_sheet.dart';
import '../home/account_sheet.dart' show MovedInField;
import '../home/limit_text.dart';
import '../inputs/inputs.dart';
import '../onboarding/companion/setup_lines.dart' show purseLanguageLabel;
import 'data_section.dart';
import 'lock_section.dart';
import 'reminders_section.dart';
import 'spend_alerts_section.dart';

/// The settings screen (BLUEPRINT §6).
class SettingsScreen extends StatefulWidget {
  /// Creates the screen.
  const SettingsScreen({
    required this.controller,
    this.privacy,
    this.appearance,
    this.onReset,
    this.lock,
    this.documents = const MethodChannelDocumentBridge(),
    this.backupKeys,
    this.onRestored,
    super.key,
  });

  /// "Lock Kasho" (WP 1e-02); no row when null.
  final AppLock? lock;

  /// Backup and export files (WP 1e-02).
  final DocumentBridge documents;

  /// The backup secret and the phone's unlock (WP 1e-05); the phone's own
  /// when null.
  final BackupKeyManager? backupKeys;

  /// A backup replaced everything: reopen the app (WP 1e-02); no restore
  /// row when null.
  final VoidCallback? onRestored;

  /// Reads and saves the setup.
  final SettingsController controller;

  /// Hidden or shown amounts (the "Hide amounts" row); no row when null.
  final AmountPrivacy? privacy;

  /// Light, dark or system (the "Appearance" row); no row when null.
  final Appearance? appearance;

  /// Erases everything and restarts setup, called after the deliberate
  /// confirmation in the "Erase all data" sheet; no row when null.
  final VoidCallback? onReset;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

/// The categories of v4 §6, each its own page.
enum _Category {
  salary('Salary & pay', LucideIcons300.briefcase, Key('cat-salary')),
  security('Security', LucideIcons300.shieldCheck, Key('cat-security')),
  bills(
    'Bills & subscriptions',
    LucideIcons300.calendarClock,
    Key('cat-bills'),
  ),
  accounts('Accounts & cards', LucideIcons300.landmark, Key('cat-accounts')),
  tracking('Automatic tracking', LucideIcons300.bellRing, Key('cat-tracking')),
  alerts('Spend alerts', LucideIcons300.bell, Key('cat-alerts')),
  reminders('Reminders', LucideIcons300.alarmClock, Key('cat-reminders')),
  look('Appearance & privacy', LucideIcons300.sunMoon, Key('cat-look')),
  voice('Voice & language', LucideIcons300.messageCircle, Key('cat-voice')),
  data('Data', LucideIcons300.database, Key('cat-data'));

  const _Category(this.label, this.icon, this.rowKey);
  final String label;
  final IconData icon;
  final Key rowKey;
}

/// One thing search can find.
final class _Found {
  const _Found(this.label, this.words, this.category);

  final String label;

  /// Other words people use for it.
  final String words;

  /// The page it is on.
  final _Category category;

  /// Every typed word starts a word of this setting.
  bool matches(String query) {
    final mine = '$label $words ${category.label}'.toLowerCase().split(' ');
    return query
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .every((q) => mine.any((w) => w.startsWith(q)));
  }
}

class _SettingsScreenState extends State<SettingsScreen> {
  KashoProfile? _profile;
  List<FixedCost> _bills = const [];
  List<Goal> _yearly = const [];
  List<Account> _accounts = const [];

  /// The search on the list; empty shows the categories.
  final _search = TextEditingController();

  /// The open category page; null shows the list.
  _Category? _open;

  late final BackupKeyManager _defaultKeys = BackupKeyManager(
    auth: LocalDeviceAuth(),
    bridge: const MethodChannelBackupKeyBridge(),
  );

  SettingsController get _c => widget.controller;

  bool get _hidden => widget.privacy?.hidden ?? false;

  /// [text] with ₹ amounts masked while amounts are hidden.
  String _m(String text) => _hidden ? maskRupees(text) : text;

  void _privacyChanged() => setState(() {});

  @override
  void initState() {
    super.initState();
    widget.privacy?.addListener(_privacyChanged);
    _reload();
  }

  @override
  void dispose() {
    widget.privacy?.removeListener(_privacyChanged);
    _search.dispose();
    super.dispose();
  }

  bool _loadFailed = false;

  Future<void> _reload() async {
    try {
      final profile = await _c.profile();
      final bills = await _c.bills();
      final yearly = await _c.goals.yearlyBills();
      final accounts = await _c.accounts();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _bills = bills;
        _yearly = yearly;
        _accounts = accounts;
        _loadFailed = false;
      });
    } on Object catch (e) {
      debugPrint('Settings load failed: ${e.runtimeType}');
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  Future<void> _run(
    Future<void> Function() action,
    String done, {
    String failure = 'That doesn’t look right. Check the details.',
    String Function(String done)? message,
  }) async {
    try {
      await action();
      await _reload();
      _toast(message?.call(done) ?? done);
    } on ArgumentError {
      _toast(failure);
    } on Object catch (e) {
      debugPrint('Settings save failed: ${e.runtimeType}');
      _toast('Couldn’t save. Try again.');
    }
  }

  void _toast(String text) {
    if (!mounted) return;
    showPopMessage(context, text);
  }

  /// Which categories show (Appearance & privacy and Data need their hooks).
  List<_Category> get _categories => [
    for (final c in _Category.values)
      if (switch (c) {
        _Category.look => widget.appearance != null || widget.privacy != null,
        _Category.data => widget.onReset != null,
        _Category.alerts ||
        _Category.reminders => hasAndroidFeatures,
        _ => true,
      })
        c,
  ];

  String? _summary(_Category c, KashoProfile p) => switch (c) {
    _Category.salary => _m(
      '${formatRupees(p.expectedSalary)} · day ${p.salaryDay}',
    ),
    _Category.security => 'Secure app and backup',
    _Category.bills =>
      '${_count(_bills.length, 'monthly bill')} · '
          '${_count(_yearly.length, 'yearly bill')}',
    _Category.accounts => _count(_accounts.length, 'account'),
    _Category.tracking =>
      hasAndroidFeatures ? 'Bank and UPI alerts' : 'Bank messages',
    _Category.alerts => 'Big payments and today’s limit',
    _Category.reminders => 'Morning and night',
    _Category.look => 'Light, dark and hidden amounts',
    _Category.voice => purseLanguageLabel(p.persona.language),
    _Category.data => 'Export or erase',
  };

  /// Everything search can find: each setting with the words people use for
  /// it, then the user's own bills and accounts.
  List<_Found> get _findable => [
    for (final (label, words, c) in const [
      ('Monthly salary', 'salary pay income amount', _Category.salary),
      ('Salary day', 'salary pay date credited', _Category.salary),
      (
        'Monthly bills',
        'bill rent emi loan subscription due add',
        _Category.bills,
      ),
      (
        'Yearly bills',
        'bill subscription annual prime insurance renewal fees add',
        _Category.bills,
      ),
      (
        'Add an account or credit card',
        'bank account card cash balance upi',
        _Category.accounts,
      ),
      (
        'Automatic tracking',
        'notification alert sms bank upi permission battery read',
        _Category.tracking,
      ),
      (
        'Light or dark',
        'theme appearance mode colour color night',
        _Category.look,
      ),
      ('Lively', 'lively colour color tint green red theme', _Category.look),
      ('Hide amounts on open', 'privacy private eye mask', _Category.look),
      (
        'Show amounts on widgets',
        'widget home screen privacy amounts',
        _Category.look,
      ),
      (
        'Spend alerts',
        'alert notification notify limit percent big payment warn',
        _Category.alerts,
      ),
      (
        'Reminders',
        'reminder morning night daily notification time remind',
        _Category.reminders,
      ),
      ('Voice', 'personality purse tone messages', _Category.voice),
      ('Language', 'english hinglish hindi voice', _Category.voice),
      (
        'Erase all data and start again',
        'delete reset clear data',
        _Category.data,
      ),
      (
        'Secure app',
        'lock kasho fingerprint face pin secure privacy',
        _Category.security,
      ),
      (
        'Back up now',
        'backup save copy google password manager',
        _Category.security,
      ),
      (
        'Restore from backup',
        'restore backup recover new phone',
        _Category.security,
      ),
      ('Export payments (CSV)', 'export csv spreadsheet data', _Category.data),
    ])
      if (_categories.contains(c) &&
          (hasAndroidFeatures || label != 'Show amounts on widgets') &&
          (widget.appearance != null ||
              (label != 'Light or dark' && label != 'Lively')) &&
          (widget.privacy != null ||
              (label != 'Hide amounts on open' &&
                  label != 'Show amounts on widgets')))
        _Found(label, words, c),
    for (final b in _bills) _Found(b.name, 'monthly bill', _Category.bills),
    for (final g in _yearly) _Found(g.name, 'yearly bill', _Category.bills),
    for (final a in _accounts) _Found(a.name, 'account', _Category.accounts),
  ];

  static String _count(int n, String noun) => '$n $noun${n == 1 ? '' : 's'}';

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final profile = _profile;
    final open = _open;
    Widget section(String title, List<Widget> rows, [String? note]) => Padding(
      padding: const EdgeInsets.only(top: KashoTokens.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionLabel(title),
          const SizedBox(height: KashoTokens.s3),
          GroupedList(children: rows),
          if (note != null) ...[
            const SizedBox(height: KashoTokens.s2),
            Text(
              note,
              style: KashoType.caption.copyWith(color: t.textTertiary),
            ),
          ],
        ],
      ),
    );
    Widget addRow(Key key, String label, VoidCallback onTap) => DetailRow(
      key: key,
      label: label,
      leading: LucideIcons300.plus,
      trailing: const SizedBox(),
      onTap: onTap,
    );

    List<Widget> page(_Category c, KashoProfile profile) => switch (c) {
      _Category.salary => [
        section('Salary', [
          DetailRow(
            key: const Key('edit-salary'),
            label: 'Monthly salary',
            value: _m(formatRupees(profile.expectedSalary)),
            onTap: () => _editSalary(profile),
          ),
          DetailRow(
            label: 'Arrives on',
            value: 'Day ${profile.salaryDay} of the month',
          ),
        ], 'The salary day can’t be changed yet.'),
      ],
      _Category.bills => [
        section(
          'Monthly bills',
          [
            for (final b in _bills)
              DetailRow(
                label: b.name,
                caption: 'Due on day ${b.dueDayOfMonth}',
                value: _m(
                  '${b.isVariable ? '${formatRupees(b.minAmount)}–' : ''}'
                  '${formatRupees(b.maxAmount)}',
                ),
                onTap: () => _editBill(b),
                trailing: KashoIconButton(
                  icon: LucideIcons300.trash2,
                  tooltip: 'Remove ${b.name}',
                  color: t.textTertiary,
                  onPressed: () =>
                      _run(() => _c.removeBill(b), '${b.name} removed'),
                ),
              ),
            addRow(const Key('add-bill'), 'Add a bill', () => _editBill(null)),
          ],
          'Set aside before daily spending. A new bill already due this '
              'month starts next month.',
        ),
        section(
          'Yearly bills',
          [
            for (final g in _yearly)
              DetailRow(
                key: Key('yearly-${g.id}'),
                label: g.name,
                caption: g.deadline == null
                    ? null
                    : 'Renews ${formatDayYear(g.deadline!)}',
                value: _m(formatRupees(g.targetMax ?? Money.zero)),
                onTap: () => _editYearly(g),
                trailing: KashoIconButton(
                  icon: LucideIcons300.trash2,
                  tooltip: 'Remove ${g.name}',
                  color: t.textTertiary,
                  onPressed: () =>
                      _run(() => _c.goals.remove(g), '${g.name} removed'),
                ),
              ),
            addRow(
              const Key('add-yearly'),
              'Add a yearly bill',
              () => _editYearly(null),
            ),
          ],
          'Prime, insurance, school fees: a little is set aside every '
              'month so the renewal month doesn’t hurt.',
        ),
      ],
      _Category.accounts => [
        section(
          'Accounts',
          [
            for (final a in _accounts)
              DetailRow(
                leading: _accountIcon(a.kind),
                label: a.name,
                caption: switch (a.kind) {
                  AccountKind.creditCard => 'Credit card',
                  AccountKind.bank => 'Bank account',
                  AccountKind.cash => 'Cash',
                  AccountKind.wallet => 'Wallet',
                },
              ),
            addRow(
              const Key('add-account'),
              'Add an account or credit card',
              _addAccount,
            ),
          ],
          'To fix a balance, open the menu on home, then Accounts. A credit '
              'card’s amount owed is set aside from this month.',
        ),
      ],
      _Category.tracking => const [],
      _Category.alerts => [
        SpendAlertsSection(
          settings: _c.services.settings,
          bridge: CaptureModule.of(_c.services).bridge,
          hidden: _hidden,
        ),
      ],
      _Category.reminders => [
        RemindersSection(
          settings: _c.services.settings,
          permission: CaptureModule.of(_c.services).bridge,
        ),
      ],
      _Category.look => [
        if (widget.appearance case final appearance?)
          section('Appearance', [
            ListenableBuilder(
              listenable: appearance,
              builder: (context, _) => Padding(
                padding: const EdgeInsets.all(KashoTokens.s4),
                child: KashoChoiceChips<AppearanceMode>(
                  key: const Key('appearance'),
                  options: const {
                    AppearanceMode.system: 'System',
                    AppearanceMode.light: 'Light',
                    AppearanceMode.dark: 'Dark',
                  },
                  selected: appearance.mode,
                  onChanged: appearance.set,
                ),
              ),
            ),
            ListenableBuilder(
              listenable: appearance,
              builder: (context, _) => DetailRow(
                key: const Key('lively'),
                label: 'Lively',
                caption:
                    'The whole app takes today’s colour: green, then yellow, '
                    'orange and red as you use your limit',
                trailing: Switch(
                  value: appearance.lively,
                  onChanged: appearance.setLively,
                ),
              ),
            ),
          ]),
        if (widget.privacy case final privacy?)
          section('Privacy', [
            DetailRow(
              key: const Key('hide-amounts'),
              label: 'Hide amounts on open',
              caption: 'Show ₹ •••• until you tap the eye',
              trailing: Switch(
                value: privacy.hiddenByChoice,
                onChanged: privacy.setHidden,
              ),
            ),
            if (hasAndroidFeatures)
              _WidgetAmountsRow(settings: _c.services.settings),
          ]),
      ],
      _Category.security => [
        if (widget.lock case final lock?) LockSection(lock: lock),
        BackupSection(
          services: _c.services,
          documents: widget.documents,
          keys: widget.backupKeys ?? _defaultKeys,
          now: _c.now,
          onRestored: widget.onRestored,
        ),
      ],
      _Category.voice => [
        section('Voice', [
          Padding(
            padding: const EdgeInsets.all(KashoTokens.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                KashoChoiceChips<Personality>(
                  options: {
                    for (final p in Personality.values)
                      p: p.name[0].toUpperCase() + p.name.substring(1),
                  },
                  selected: profile.persona.personality,
                  onChanged: (p) => _run(
                    () => _c.updateProfile(
                      persona: PersonaSettings(
                        personality: p,
                        language: profile.persona.language,
                      ),
                    ),
                    'Voice changed',
                  ),
                ),
                const SizedBox(height: KashoTokens.s3),
                KashoChoiceChips<PurseLanguage>(
                  options: {
                    for (final l in PurseLanguage.values)
                      l: purseLanguageLabel(l),
                  },
                  selected: profile.persona.language,
                  onChanged: (l) => _run(
                    () => _c.updateProfile(
                      persona: PersonaSettings(
                        personality: profile.persona.personality,
                        language: l,
                      ),
                    ),
                    'Language changed',
                  ),
                ),
              ],
            ),
          ),
        ]),
      ],
      _Category.data => [
        DataSection(
          services: _c.services,
          documents: widget.documents,
          now: _c.now,
        ),
        if (widget.onReset case final onReset?)
          section('Start again', [
            DetailRow(
              key: const Key('reset-kasho'),
              leading: LucideIcons300.rotateCcw,
              label: 'Erase all data and start again',
              onTap: () => _confirmReset(onReset),
            ),
          ], 'Removes everything Kasho keeps on this phone.'),
      ],
    };

    void choose(_Category c) {
      KashoHaptics.play(KashoHaptic.light);
      FocusScope.of(context).unfocus();
      if (c == _Category.tracking) {
        openAutomaticTracking(context, CaptureModule.of(_c.services));
        return;
      }
      setState(() => _open = c);
    }

    List<Widget> list(KashoProfile profile) {
      final query = _search.text.trim();
      final found = [
        for (final f in _findable)
          if (f.matches(query)) f,
      ];
      return [
        const SizedBox(height: KashoTokens.s5),
        KashoTextField(
          key: const Key('settings-search'),
          controller: _search,
          hint: 'Search settings',
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: KashoTokens.s4),
        if (query.isEmpty)
          GroupedList(
            children: [
              for (final c in _categories)
                DetailRow(
                  key: c.rowKey,
                  leading: c.icon,
                  label: c.label,
                  caption: _summary(c, profile),
                  onTap: () => choose(c),
                ),
            ],
          )
        else if (found.isEmpty)
          Text(
            'Nothing found. Try “bill”, “bank” or “dark”.',
            key: const Key('settings-none'),
            style: KashoType.body.copyWith(color: t.textSecondary),
          )
        else
          GroupedList(
            children: [
              for (final (i, f) in found.indexed)
                DetailRow(
                  key: Key('found-$i'),
                  leading: f.category.icon,
                  label: f.label,
                  caption: f.category.label,
                  onTap: () => choose(f.category),
                ),
            ],
          ),
      ];
    }

    return PopScope(
      canPop: open == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _open = null);
      },
      child: Scaffold(
        backgroundColor: t.bg,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  KashoTokens.s2,
                  KashoTokens.s1,
                  KashoTokens.gutter,
                  0,
                ),
                child: Row(
                  children: [
                    KashoIconButton(
                      key: const Key('settings-back'),
                      icon: LucideIcons300.chevronLeft,
                      tooltip: 'Back',
                      onPressed: () => open == null
                          ? Navigator.maybePop(context)
                          : setState(() => _open = null),
                    ),
                    const Spacer(),
                    if (widget.privacy case final privacy?)
                      KashoIconButton(
                        key: const Key('settings-eye'),
                        icon: privacy.hidden
                            ? LucideIcons300.eyeOff
                            : LucideIcons300.eye,
                        tooltip: privacy.hidden
                            ? 'Show amounts'
                            : 'Hide amounts',
                        color: t.textSecondary,
                        onPressed: () {
                          KashoHaptics.play(KashoHaptic.light);
                          privacy.toggle();
                        },
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  KashoTokens.gutter,
                  KashoTokens.s2,
                  KashoTokens.gutter,
                  0,
                ),
                child: KashoPageSwitcher(
                  child: Align(
                    key: ValueKey(open),
                    alignment: Alignment.centerLeft,
                    child: Text(
                      open?.label ?? 'Settings',
                      key: const Key('settings-title'),
                      style: KashoType.display.copyWith(color: t.textPrimary),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: profile == null
                    ? Center(
                        child: _loadFailed
                            ? Padding(
                                padding: const EdgeInsets.all(KashoTokens.s6),
                                child: Text(
                                  'Couldn’t open settings. Go back and try '
                                  'again; nothing was changed.',
                                  textAlign: TextAlign.center,
                                  style: KashoType.body.copyWith(
                                    color: t.textSecondary,
                                  ),
                                ),
                              )
                            : const SizedBox(width: 96, child: QuietProgress()),
                      )
                    : KashoPageSwitcher(
                        child: ListView(
                          key: ValueKey(open),
                          padding: const EdgeInsets.fromLTRB(
                            KashoTokens.gutter,
                            0,
                            KashoTokens.gutter,
                            KashoTokens.s10,
                          ),
                          children: open == null
                              ? list(profile)
                              : page(open, profile),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmReset(VoidCallback onReset) async {
    final erase = await showKashoSheet<bool>(
      context: context,
      builder: (_) => const _ResetSheet(),
    );
    if (erase ?? false) onReset();
  }

  static IconData _accountIcon(AccountKind kind) => switch (kind) {
    AccountKind.bank => LucideIcons300.landmark,
    AccountKind.creditCard => LucideIcons300.creditCard,
    AccountKind.cash => LucideIcons300.banknote,
    AccountKind.wallet => LucideIcons300.wallet,
  };

  Future<void> _editSalary(KashoProfile profile) async {
    final amount = await showKashoSheet<Money>(
      context: context,
      builder: (_) => _SalarySheet(initial: profile.expectedSalary),
    );
    if (amount == null) return;
    await _run(
      () => _c.updateProfile(expectedSalary: amount),
      'Salary saved',
      failure: 'Couldn’t save the salary. Try again.',
    );
  }

  Future<void> _editBill(FixedCost? bill) async {
    final result = await showKashoSheet<BillForm>(
      context: context,
      builder: (_) => BillSheet(bill: bill),
    );
    if (result == null) return;
    await _run(
      () => _c.saveBill(
        id: bill?.id,
        name: result.name,
        maxAmount: result.max,
        minAmount: result.min,
        dueDay: result.dueDay,
      ),
      '${result.name} saved',
      failure: 'Check the bill: a name, an amount above 0, and a due day.',
    );
  }

  Future<void> _editYearly(Goal? pot) async {
    final result = await showKashoSheet<YearlyForm>(
      context: context,
      builder: (_) => YearlySheet(pot: pot, today: _c.today()),
    );
    if (result == null) return;
    await _run(
      () => _c.goals.saveYearlyBill(
        id: pot?.id,
        name: result.name,
        amount: result.amount,
        renewsOn: result.renewsOn,
      ),
      '${result.name} saved',
      failure: 'Check the bill: a name, an amount above 0 and a renewal date.',
    );
  }

  Future<void> _addAccount() async {
    var firstMonth = false;
    try {
      firstMonth = await _c.inFirstMonth();
    } on Object catch (e) {
      debugPrint('First month check failed: ${e.runtimeType}');
    }
    if (!mounted) return;
    final result = await showKashoSheet<_AccountForm>(
      context: context,
      builder: (_) => _AccountSheet(firstMonth: firstMonth),
    );
    if (result == null) return;
    // A new account re-prices today at once (ADR-0005 amendment): say how.
    Money? limit() => switch (_c.home?.state) {
      HomeReady(:final snapshot) => snapshot.day.allowance,
      _ => null,
    };
    final before = limit();
    await _run(
      () => _c.addAccount(
        name: result.name,
        kind: result.kind,
        balance: result.balance,
        dueDay: result.dueDay,
        forSpending: result.forSpending,
        movedIn: result.movedIn,
      ),
      '${result.name} added',
      failure: 'Check the account: a name and a balance of 0 or more.',
      message: (done) => limitMovedText(
        done: done,
        before: before,
        after: limit(),
        plan: switch (_c.home?.state) {
          HomeReady(:final snapshot) => snapshot.plan,
          _ => null,
        },
        hidden: _hidden,
      ),
    );
  }
}

/// A compact due-day picker: the day wheel with three rows.
/// "Show amounts on widgets" (CEO 2026-12-21): off by default, since anyone
/// can see a home screen. The widgets follow when Settings closes.
class _WidgetAmountsRow extends StatefulWidget {
  const _WidgetAmountsRow({required this.settings});

  final KashoSettings settings;

  @override
  State<_WidgetAmountsRow> createState() => _WidgetAmountsRowState();
}

class _WidgetAmountsRowState extends State<_WidgetAmountsRow> {
  bool _show = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final show = await widget.settings.widgetShowAmounts();
    if (mounted) setState(() => _show = show);
  }

  Future<void> _set(bool show) async {
    setState(() => _show = show);
    try {
      await widget.settings.setWidgetShowAmounts(show);
    } on Object {
      if (mounted) setState(() => _show = !show);
    }
  }

  @override
  Widget build(BuildContext context) => DetailRow(
    key: const Key('widget-amounts'),
    label: 'Show amounts on widgets',
    caption: 'Off: home-screen widgets show ₹ •••• and the tank only',
    trailing: Switch(value: _show, onChanged: _set),
  );
}

class _DueDay extends StatelessWidget {
  const _DueDay({required this.day, required this.onChanged});

  final int day;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: KashoWheel.itemExtent * 3,
    child: KashoWheel<int>(
      items: [for (var d = 1; d <= 31; d++) d],
      labelOf: (d) => 'Day $d',
      semanticValueOf: RoughDate.ordinal,
      semanticLabel: 'Due day',
      initialIndex: day - 1,
      looping: true,
      visibleItems: 3,
      onChanged: onChanged,
    ),
  );
}

/// A sheet's error, scrolled into view when it appears (CEO 2026-12-22).
Widget _errorText(BuildContext context, String? error) =>
    error == null ? const SizedBox() : FieldMessage(error);

/// What [BillSheet] returns.
final class BillForm {
  /// Creates the answer.
  const BillForm(this.name, this.max, this.min, this.dueDay);

  /// The bill's name.
  final String name;

  /// The highest amount.
  final Money max;

  /// The lowest amount when it varies.
  final Money? min;

  /// Day of the month it is due.
  final int dueDay;
}

/// Adds or edits a monthly bill (Settings and Menu → Bills).
class BillSheet extends StatefulWidget {
  /// Creates the sheet; [bill] null adds one.
  const BillSheet({this.bill, super.key});

  /// The bill being edited.
  final FixedCost? bill;

  @override
  State<BillSheet> createState() => _BillSheetState();
}

class _BillSheetState extends State<BillSheet> {
  late final _name = TextEditingController(text: widget.bill?.name ?? '');
  late final _max = TextEditingController(
    text: widget.bill == null ? '' : rupeesForInput(widget.bill!.maxAmount),
  );
  late final _min = TextEditingController(
    text: widget.bill == null || !widget.bill!.isVariable
        ? ''
        : rupeesForInput(widget.bill!.minAmount),
  );
  late int _due = widget.bill?.dueDayOfMonth ?? 1;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _max.dispose();
    _min.dispose();
    super.dispose();
  }

  void _save() {
    final max = parseRupees(_max.text);
    final min = _min.text.trim().isEmpty ? null : parseRupees(_min.text);
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Name this bill');
    } else if (max == null || !max.isPositive) {
      setState(() => _error = 'Enter the highest amount, e.g. 12000');
    } else if (_min.text.trim().isNotEmpty && (min == null || min > max)) {
      setState(() => _error = 'Lowest must not be above highest');
    } else {
      Navigator.pop(context, BillForm(_name.text, max, min, _due));
    }
  }

  @override
  Widget build(BuildContext context) {
    const money = TextInputType.numberWithOptions(decimal: true);
    return KashoSheet(
      title: widget.bill == null ? 'Add a bill' : 'Edit bill',
      action: PrimaryButton(
        key: const Key('save-bill'),
        label: 'Save',
        onPressed: _save,
      ),
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KashoTextField(
              key: const Key('bill-name'),
              controller: _name,
              hint: 'Rent, EMI, credit card bill…',
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: KashoTokens.s3),
            Row(
              children: [
                Expanded(
                  child: KashoTextField(
                    key: const Key('bill-max'),
                    controller: _max,
                    keyboardType: money,
                    prefix: '₹ ',
                    hint: 'Highest',
                  ),
                ),
                const SizedBox(width: KashoTokens.s3),
                Expanded(
                  child: KashoTextField(
                    controller: _min,
                    keyboardType: money,
                    prefix: '₹ ',
                    hint: 'Lowest, if it varies',
                  ),
                ),
              ],
            ),
            const SizedBox(height: KashoTokens.s4),
            _DueDay(day: _due, onChanged: (d) => _due = d),
            _errorText(context, _error),
          ],
        ),
      ),
    );
  }
}

final class _AccountForm {
  const _AccountForm(
    this.name,
    this.kind,
    this.balance,
    this.dueDay, {
    required this.forSpending,
    this.movedIn = Money.zero,
  });
  final bool forSpending;

  /// First month: the part of [balance] moved in from known accounts (B-63).
  final Money movedIn;
  final String name;
  final AccountKind kind;
  final Money balance;
  final int? dueDay;
}

class _AccountSheet extends StatefulWidget {
  const _AccountSheet({this.firstMonth = false});

  /// Today is in the first month: ask how much came from known accounts.
  final bool firstMonth;

  @override
  State<_AccountSheet> createState() => _AccountSheetState();
}

class _AccountSheetState extends State<_AccountSheet> {
  final _name = TextEditingController();
  final _balance = TextEditingController();
  final _movedIn = TextEditingController();
  AccountKind _kind = AccountKind.creditCard;
  bool _spending = true;
  int _due = 3;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _balance.dispose();
    _movedIn.dispose();
    super.dispose();
  }

  bool get _isCard => _kind == AccountKind.creditCard;

  /// B-63: asked only in the first month, for an account used for daily
  /// spending.
  bool get _asksMovedIn => widget.firstMonth && !_isCard && _spending;

  void _save() {
    final balance = parseRupees(_balance.text);
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Give it a name, e.g. HDFC Card');
    } else if (balance == null) {
      setState(
        () => _error = _isCard
            ? 'Enter what you owe now (0 is fine)'
            : 'Enter the balance now (0 is fine)',
      );
    } else {
      final moved = _asksMovedIn && _movedIn.text.trim().isNotEmpty
          ? parseRupees(_movedIn.text)
          : Money.zero;
      if (moved == null || moved.isNegative) {
        setState(() => _error = 'Enter the amount moved in (0 is fine)');
        return;
      }
      if (moved > balance) {
        setState(() => _error = 'That is more than the balance');
        return;
      }
      Navigator.pop(
        context,
        _AccountForm(
          _name.text,
          _kind,
          balance,
          _isCard ? _due : null,
          forSpending: !_isCard && _spending,
          movedIn: moved,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => KashoSheet(
    title: 'Add an account',
    header: KashoSegmented<AccountKind>(
      key: const Key('kind-card'),
      segments: const {
        AccountKind.creditCard: 'Credit card',
        AccountKind.bank: 'Bank',
        AccountKind.cash: 'Cash',
      },
      selected: _kind,
      onChanged: (k) => setState(() => _kind = k),
    ),
    action: PrimaryButton(
      key: const Key('save-account'),
      label: 'Add',
      onPressed: _save,
    ),
    child: SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KashoTextField(
            key: const Key('account-name'),
            controller: _name,
            hint: _isCard ? 'Name, e.g. HDFC Card' : 'Name, e.g. TMB',
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: KashoTokens.s3),
          KashoTextField(
            key: const Key('account-balance'),
            controller: _balance,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            prefix: '₹ ',
            hint: _isCard ? 'Amount you owe right now' : 'Balance right now',
            helper: _isCard
                ? 'Your unpaid bill plus swipes since the statement'
                : null,
          ),
          if (_isCard) ...[
            const SizedBox(height: KashoTokens.s4),
            _DueDay(day: _due, onChanged: (d) => _due = d),
          ] else ...[
            const SizedBox(height: KashoTokens.s3),
            DetailRow(
              label: 'Use for daily spending',
              caption: 'Off for savings you don’t want to spend',
              trailing: Switch(
                key: const Key('account-spending'),
                value: _spending,
                onChanged: (v) => setState(() => _spending = v),
              ),
            ),
            if (_asksMovedIn) ...[
              const SizedBox(height: KashoTokens.s3),
              MovedInField(controller: _movedIn),
            ],
          ],
          _errorText(context, _error),
        ],
      ),
    ),
  );
}

class _SalarySheet extends StatefulWidget {
  const _SalarySheet({required this.initial});
  final Money initial;

  @override
  State<_SalarySheet> createState() => _SalarySheetState();
}

class _SalarySheetState extends State<_SalarySheet> {
  late final _text = TextEditingController(
    text: rupeesForInput(widget.initial),
  );
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _save() {
    final amount = parseRupees(_text.text);
    if (amount == null || !amount.isPositive) {
      setState(() => _error = 'Enter your monthly salary, e.g. 78000');
      return;
    }
    Navigator.pop(context, amount);
  }

  @override
  Widget build(BuildContext context) => KashoSheet(
    title: 'Monthly salary',
    action: PrimaryButton(label: 'Save', onPressed: _save),
    child: SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      child: KashoTextField(
        key: const Key('salary-input'),
        controller: _text,
        autofocus: true,
        large: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        prefix: '₹ ',
        error: _error,
        onSubmitted: (_) => _save(),
      ),
    ),
  );
}

/// "Erase all data and start again": says exactly what goes, then asks for
/// a press-and-hold (WP 1b-UI-06). Pops `true` only when the hold
/// completes. It does not remove the "Kasho backup" key in Google Password
/// Manager (ADR-0015): that opens the user's old backup files.
class _ResetSheet extends StatelessWidget {
  const _ResetSheet();

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final body = KashoType.body.copyWith(color: t.textSecondary);
    return KashoSheet(
      title: 'Erase everything?',
      action: HoldToConfirm(
        key: const Key('reset-hold'),
        label: 'Hold to erase',
        holdingLabel: 'Keep holding',
        onConfirmed: () => Navigator.pop(context, true),
      ),
      secondary: QuietButton(
        key: const Key('reset-cancel'),
        label: 'Keep my data',
        onPressed: () => Navigator.pop(context, false),
      ),
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Every account, bill, goal, entry and setting on this phone '
              'is erased, and Kasho starts again from the first question.',
              style: body,
            ),
            const SizedBox(height: KashoTokens.s3),
            Text(
              'This can’t be undone. Only a backup you saved with “Back up '
              'now” can bring it back.',
              style: body,
            ),
          ],
        ),
      ),
    );
  }
}
