import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/finance.dart';
import '../services/auth_service.dart';
import '../services/dashboard_repository.dart';
import '../theme.dart';
import 'accounts_screen.dart';
import 'bills_screen.dart';
import 'budget_screen.dart';
import 'categories_screen.dart';
import 'login_screen.dart';
import 'recurring_screen.dart';
import 'settings_screen.dart';
import 'transaction_form_screen.dart';
import 'transactions_screen.dart';

const _warn = Color(0xFFB7791F);

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.username});

  final String username;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _hideBalance = true;
  DashboardData? _data;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final data = await loadDashboard();
      if (!mounted) return;
      setState(() => _data = data);
    } on UnauthorizedException {
      _logout();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e is ApiException ? e.message : 'Tidak bisa mengambil data. Periksa koneksi.');
    }
  }

  void _logout() {
    if (mounted) returnToLogin(context);
  }

  /// Buka layar, lalu muat ulang ringkasan karena transaksi mungkin berubah di sana.
  Future<void> _openScreen(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
    if (mounted) _load();
  }

  void _open(String name) {
    if (name == 'Keluar') return _logout();
    final screen = switch (name) {
      'Transaksi' => const TransactionsScreen(),
      'Transaksi baru' => const TransactionFormScreen(),
      'Tagihan' => const BillsScreen(),
      'Budget' => const BudgetScreen(),
      'Kategori' => const CategoriesScreen(),
      'Rekening' => const AccountsScreen(),
      'Rutin' => const RecurringScreen(),
      'Pengaturan' => const SettingsScreen(),
      _ => null,
    };
    if (screen != null) {
      unawaited(_openScreen(screen));
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$name belum dibuat')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        backgroundColor: kGold,
        foregroundColor: kText,
        onPressed: () => _open('Transaksi baru'),
        child: const Icon(Icons.add),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: _BottomBar(onTap: _open),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    final data = _data;
    if (data == null) {
      return SafeArea(
        child: Center(
          child: _error == null
              ? const CircularProgressIndicator()
              : Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: kExpense)),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _load,
                        style: FilledButton.styleFrom(backgroundColor: kPrimary),
                        child: const Text('Coba lagi'),
                      ),
                      TextButton(onPressed: _logout, child: const Text('Keluar')),
                    ],
                  ),
                ),
        ),
      );
    }

    final now = DateTime.now().toUtc().add(const Duration(hours: 7));
    final today = DateTime(now.year, now.month, now.day);

    return RefreshIndicator(
      onRefresh: _load,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 96),
        child: Stack(
          children: [
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 200,
              child: ColoredBox(color: kPrimary),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _TopBar(onAction: _open),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  child: Text(
                    'HALO, ${widget.username.toUpperCase()}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                _BalanceCard(
                  balance: data.totalBalance,
                  accountCount: data.accounts.length,
                  income: data.income,
                  expense: data.expense,
                  hidden: _hideBalance,
                  onToggle: () => setState(() => _hideBalance = !_hideBalance),
                  onAction: _open,
                ),
                const SizedBox(height: 12),
                _Banner(message: data.insights.first, onTap: () => _open('Laporan')),
                const SizedBox(height: 16),
                _MenuGrid(onTap: _open),
                _Section(
                  title: 'Pengeluaran per kategori',
                  subtitle: data.periodLabel,
                  child: data.spending.isEmpty
                      ? const _Empty('Belum ada pengeluaran bulan ini.')
                      : Column(
                          children: [
                            for (final c in data.spending) _CategoryRow(spend: c, total: data.expense),
                          ],
                        ),
                ),
                _Section(
                  title: 'Rekening',
                  subtitle: _hideBalance ? 'Rp ••••••••' : rupiah(data.totalBalance),
                  child: data.accounts.isEmpty
                      ? const _Empty('Belum ada rekening.')
                      : Column(children: [for (final a in data.accounts) _AccountTile(account: a, hidden: _hideBalance)]),
                ),
                _Section(
                  title: 'Catatan',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [for (final text in data.insights) _NoteTile(text: text)],
                  ),
                ),
                _Section(
                  title: 'Tagihan mendatang',
                  subtitle: '${data.unpaidBills.length} belum lunas',
                  child: data.unpaidBills.isEmpty
                      ? const _Empty('Tidak ada tagihan yang belum lunas.')
                      : Column(
                          children: [
                            for (final b in data.unpaidBills.take(3)) _BillTile(bill: b, today: today),
                          ],
                        ),
                ),
                _Section(
                  title: 'Transaksi terbaru',
                  child: data.recent.isEmpty
                      ? const _Empty('Belum ada transaksi.')
                      : Column(children: [for (final t in data.recent) _TxTile(tx: t)]),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onAction});

  final void Function(String) onAction;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
        child: Row(
          children: [
            SvgPicture.asset('assets/images/pocket_art.svg', height: 30),
            const SizedBox(width: 8),
            const Text(
              'Saku',
              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const Spacer(),
            IconButton(
              tooltip: 'Pengaturan',
              icon: const Icon(Icons.settings_outlined, color: Colors.white),
              onPressed: () => onAction('Pengaturan'),
            ),
            IconButton(
              tooltip: 'Keluar',
              icon: const Icon(Icons.logout, color: Colors.white),
              onPressed: () => onAction('Keluar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({
    required this.balance,
    required this.accountCount,
    required this.income,
    required this.expense,
    required this.hidden,
    required this.onToggle,
    required this.onAction,
  });

  final int balance;
  final int accountCount;
  final int income;
  final int expense;
  final bool hidden;
  final VoidCallback onToggle;
  final void Function(String) onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Color(0x1F000000), blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              border: Border.all(color: kPrimary),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$accountCount rekening',
              style: const TextStyle(color: kPrimary, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 14),
          const Text('Total saldo', style: TextStyle(color: kMuted, fontSize: 12)),
          Row(
            children: [
              Expanded(
                child: Text(
                  hidden ? 'Rp ••••••••' : rupiah(balance),
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: kText),
                ),
              ),
              IconButton(
                tooltip: hidden ? 'Tampilkan saldo' : 'Sembunyikan saldo',
                onPressed: onToggle,
                icon: Icon(
                  hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  color: kMuted,
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          Row(
            children: [
              _CardAction(icon: Icons.swap_horiz, label: 'Transaksi', onTap: () => onAction('Transaksi')),
              _CardAction(
                icon: Icons.account_balance_outlined,
                label: 'Rekening Lain',
                onTap: () => onAction('Rekening'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _SummaryTile(
                label: 'Pemasukan bulan ini',
                value: rupiah(income),
                color: kPrimary,
                background: kMint,
              ),
              const SizedBox(width: 8),
              _SummaryTile(
                label: 'Pengeluaran bulan ini',
                value: rupiah(expense),
                color: kExpense,
                background: const Color(0xFFFFF5F4),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CardAction extends StatelessWidget {
  const _CardAction({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: kPrimary),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: kPrimary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({required this.label, required this.value, required this.color, required this.background});

  final String label;
  final String value;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 12, color: kMuted)),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.message, required this.onTap});

  final String message;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [kPrimary, kPrimaryDark]),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Catatan bulan ini',
                  style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(message, style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ],
            ),
          ),
          TextButton(
            onPressed: onTap,
            style: TextButton.styleFrom(foregroundColor: kGold),
            child: const Text('Lihat laporan'),
          ),
        ],
      ),
    );
  }
}

class _MenuGrid extends StatelessWidget {
  const _MenuGrid({required this.onTap});

  final void Function(String) onTap;

  static const _items = [
    (Icons.swap_horiz, 'Transaksi'),
    (Icons.receipt_long, 'Tagihan'),
    (Icons.category_outlined, 'Kategori'),
    (Icons.pie_chart_outline, 'Budget'),
    (Icons.bar_chart, 'Laporan'),
    (Icons.account_balance_wallet_outlined, 'Rekening'),
    (Icons.repeat, 'Rutin'),
    (Icons.settings_outlined, 'Pengaturan'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: kCard,
      child: GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 4,
        children: [
          for (final (icon, label) in _items)
            InkWell(
              onTap: () => onTap(label),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(color: kMint, borderRadius: BorderRadius.circular(14)),
                    child: Icon(icon, color: kPrimary),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12, color: kText),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, this.subtitle = '', required this.child});

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: kCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          if (subtitle.isNotEmpty) Text(subtitle, style: const TextStyle(fontSize: 12, color: kMuted)),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: const TextStyle(fontSize: 13, color: kMuted));
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.spend, required this.total});

  final CategorySpend spend;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: spend.color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(spend.name, style: const TextStyle(fontSize: 13, color: kMuted)),
              ),
              Text(
                rupiah(spend.amount),
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: kText),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : spend.amount / total,
              minHeight: 6,
              color: spend.color,
              backgroundColor: kBg,
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountTile extends StatelessWidget {
  const _AccountTile({required this.account, required this.hidden});

  final Account account;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(account.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                Text(account.type.label, style: const TextStyle(fontSize: 12, color: kMuted)),
              ],
            ),
          ),
          Text(
            hidden ? 'Rp ••••••••' : rupiah(account.balance),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: account.balance < 0 ? kExpense : kText,
            ),
          ),
        ],
      ),
    );
  }
}

class _NoteTile extends StatelessWidget {
  const _NoteTile({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 6),
            width: 8,
            height: 8,
            decoration: const BoxDecoration(color: Color(0xFFE0A526), shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13, color: Color(0xFF334155)))),
        ],
      ),
    );
  }
}

class _BillTile extends StatelessWidget {
  const _BillTile({required this.bill, required this.today});

  final Bill bill;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final days = bill.dueDate.difference(today).inDays;
    final when = days < 0 ? 'Lewat ${-days} hari' : days == 0 ? 'Hari ini' : '$days hari lagi';
    final tone = days < 0 ? kExpense : (days <= 5 ? _warn : kMuted);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: kBg, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(bill.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                Text(
                  'Jatuh tempo ${shortDate(bill.dueDate)}',
                  style: const TextStyle(fontSize: 12, color: kMuted),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(rupiah(bill.amount), style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(when, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: tone)),
            ],
          ),
        ],
      ),
    );
  }
}

class _TxTile extends StatelessWidget {
  const _TxTile({required this.tx});

  final Transaction tx;

  @override
  Widget build(BuildContext context) {
    final (sign, tone, label) = switch (tx.kind) {
      TxKind.income => ('+', kPrimary, 'Pemasukan'),
      TxKind.expense => ('−', kExpense, 'Pengeluaran'),
      TxKind.transfer => ('', kText, 'Transfer'),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tx.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                Text(
                  '$label · ${shortDate(tx.date)}',
                  style: const TextStyle(fontSize: 12, color: kMuted),
                ),
              ],
            ),
          ),
          Text(
            '$sign${rupiah(tx.amount)}',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: tone),
          ),
        ],
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.onTap});

  final void Function(String) onTap;

  @override
  Widget build(BuildContext context) {
    return BottomAppBar(
      color: Colors.white,
      shape: const CircularNotchedRectangle(),
      notchMargin: 8,
      height: 64,
      child: Row(
        children: [
          _NavItem(icon: Icons.home_filled, label: 'Beranda', selected: true, onTap: () {}),
          _NavItem(icon: Icons.swap_horiz, label: 'Transaksi', onTap: () => onTap('Transaksi')),
          const SizedBox(width: 64),
          _NavItem(icon: Icons.receipt_long, label: 'Tagihan', onTap: () => onTap('Tagihan')),
          _NavItem(icon: Icons.settings_outlined, label: 'Pengaturan', onTap: () => onTap('Pengaturan')),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.icon, required this.label, required this.onTap, this.selected = false});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final color = selected ? kPrimary : kMuted;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: color,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
