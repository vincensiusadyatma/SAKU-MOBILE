import 'package:flutter/material.dart';

import '../models/finance.dart';
import '../models/planning.dart';
import '../models/transactions.dart';
import '../services/auth_service.dart';
import '../services/planning_api.dart';
import '../services/transactions_api.dart';
import '../theme.dart';
import '../widgets/saku_ui.dart';
import 'login_screen.dart';

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  BudgetMonth? _data;
  Object? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await fetchBudgets(monthKey(_month));
      if (!mounted) return;
      setState(() => _data = data);
    } on UnauthorizedException {
      if (mounted) returnToLogin(context);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _shift(int delta) {
    setState(() => _month = DateTime(_month.year, _month.month + delta));
    _load();
  }

  Future<void> _copy() async {
    final ok = await sakuRun(context, () async {
      final copied = await copyBudgets(monthKey(_month));
      if (mounted) sakuSnack(context, copied == 0 ? 'Tidak ada batas yang perlu disalin.' : '$copied batas disalin.');
    });
    if (ok) _load();
  }

  // Tambah budget

  void _addSheet() {
    final data = _data;
    if (data == null) return;
    final available = data.available;
    if (available.isEmpty) {
      sakuSnack(context, 'Tidak ada kategori pengeluaran yang bisa ditambah.');
      return;
    }
    final limit = TextEditingController();
    var selected = available.first.id;

    showSakuSheet<void>(context, (sheet) {
      return StatefulBuilder(
        builder: (context, setSheet) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Tambah budget', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            Text(data.monthLabel, style: const TextStyle(color: kMuted)),
            const SizedBox(height: 16),
            const Text('Kategori', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: kMuted)),
            const SizedBox(height: 8),
            SakuChoices(
              items: [for (final c in available) c.id],
              selected: selected,
              labelOf: (id) => available.firstWhere((c) => c.id == id).name,
              onChanged: (id) => setSheet(() => selected = id),
            ),
            const SizedBox(height: 16),
            sakuAmountField(limit, label: 'Batas bulanan'),
            const SizedBox(height: 20),
            SakuButton(
              label: 'Simpan budget',
              onPressed: () async {
                final amount = parseRupiah(limit.text);
                if (amount <= 0) {
                  sakuSnack(context, 'Isi batas dengan angka lebih dari 0.');
                  return;
                }
                Navigator.pop(sheet);
                final ok = await sakuRun(
                  this.context,
                  () => createBudget(categoryId: selected, month: data.month, limit: amount),
                  success: 'Budget disimpan.',
                );
                if (ok) _load();
              },
            ),
          ],
        ),
      );
    });
  }

  // Aksi pada satu budget

  void _actions(BudgetItem b) {
    showSakuSheet<void>(context, (sheet) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(b.categoryName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          Text(
            '${rupiah(b.spent)} dari ${rupiah(b.limitAmount)}',
            style: const TextStyle(color: kMuted),
          ),
          const SizedBox(height: 12),
          SakuMenuTile(
            icon: Icons.south_west,
            label: 'Catat pengeluaran',
            subtitle: 'Tercatat sebagai pengeluaran di transaksi',
            onTap: () {
              Navigator.pop(sheet);
              _spendSheet(b);
            },
          ),
          SakuMenuTile(
            icon: Icons.edit_outlined,
            label: 'Ubah batas',
            onTap: () {
              Navigator.pop(sheet);
              _limitSheet(b);
            },
          ),
          SakuMenuTile(
            icon: Icons.delete_outline,
            label: 'Hapus budget',
            danger: true,
            onTap: () async {
              Navigator.pop(sheet);
              final ok = await sakuRun(
                context,
                () => deleteBudget(b.id),
                success: 'Budget dihapus.',
              );
              if (ok) _load();
            },
          ),
        ],
      );
    });
  }

  void _limitSheet(BudgetItem b) {
    final limit = TextEditingController(text: digitsOf(b.limitAmount));
    showSakuSheet<void>(context, (sheet) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Ubah batas ${b.categoryName}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          sakuAmountField(limit, label: 'Batas bulanan'),
          const SizedBox(height: 20),
          SakuButton(
            label: 'Simpan batas',
            onPressed: () async {
              final amount = parseRupiah(limit.text);
              if (amount <= 0) {
                sakuSnack(context, 'Isi batas dengan angka lebih dari 0.');
                return;
              }
              Navigator.pop(sheet);
              final ok = await sakuRun(context, () => updateBudget(b.id, amount), success: 'Batas diubah.');
              if (ok) _load();
            },
          ),
        ],
      );
    });
  }

  Future<void> _spendSheet(BudgetItem b) async {
    final options = await _accountsOrNull();
    if (!mounted || options == null) return;
    if (options.isEmpty) {
      sakuSnack(context, 'Tambah rekening dulu untuk mencatat pengeluaran.');
      return;
    }

    final today = DateTime.now();
    final month = _month;
    final inMonth = today.year == month.year && today.month == month.month;
    final remaining = b.remaining > 0 ? b.remaining : b.limitAmount;
    final amount = TextEditingController(text: digitsOf(remaining));
    var date = inMonth ? DateTime(today.year, today.month, today.day) : DateTime(month.year, month.month);
    var accountId = options.first.id;

    showSakuSheet<void>(context, (sheet) {
      return StatefulBuilder(
        builder: (context, setSheet) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Pakai ${b.categoryName}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            Text('Sisa ${rupiah(b.remaining)}', style: const TextStyle(color: kMuted)),
            const SizedBox(height: 16),
            sakuAmountField(amount, label: 'Jumlah pengeluaran'),
            const SizedBox(height: 12),
            SakuDateField(label: 'Tanggal', value: date, onChanged: (d) => setSheet(() => date = d)),
            const SizedBox(height: 16),
            const Text('Rekening', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: kMuted)),
            const SizedBox(height: 8),
            SakuChoices(
              items: [for (final a in options) a.id],
              selected: accountId,
              labelOf: (id) => options.firstWhere((a) => a.id == id).name,
              onChanged: (id) => setSheet(() => accountId = id),
            ),
            const SizedBox(height: 20),
            SakuButton(
              label: 'Catat pengeluaran',
              onPressed: () async {
                final value = parseRupiah(amount.text);
                if (value <= 0) {
                  sakuSnack(context, 'Isi jumlah dengan angka lebih dari 0.');
                  return;
                }
                Navigator.pop(sheet);
                final ok = await sakuRun(
                  this.context,
                  () => spendFromBudget(b.id, date: date, amount: value, accountId: accountId),
                  success: 'Pengeluaran dicatat.',
                );
                if (ok) _load();
              },
            ),
          ],
        ),
      );
    });
  }

  /// Rekening untuk form pengeluaran. Null bila gagal (sudah ditampilkan).
  Future<List<AccountOption>?> _accountsOrNull() async {
    try {
      return (await fetchOptions()).accounts;
    } on UnauthorizedException {
      if (mounted) returnToLogin(context);
    } catch (e) {
      if (mounted) sakuSnack(context, sakuMessage(e));
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return Scaffold(
      backgroundColor: kBg,
      floatingActionButton: data == null
          ? null
          : FloatingActionButton.extended(
              backgroundColor: kGold,
              foregroundColor: kText,
              icon: const Icon(Icons.add),
              label: const Text('Tambah budget', style: TextStyle(fontWeight: FontWeight.w700)),
              onPressed: _addSheet,
            ),
      body: Column(
        children: [
          SakuHeader(
            title: 'Budget',
            subtitle: 'Batas pengeluaran per kategori',
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Bulan sebelumnya',
                  icon: const Icon(Icons.chevron_left, color: Colors.white),
                  onPressed: () => _shift(-1),
                ),
                Expanded(
                  child: Text(
                    monthLabelLong(_month),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                  ),
                ),
                IconButton(
                  tooltip: 'Bulan berikutnya',
                  icon: const Icon(Icons.chevron_right, color: Colors.white),
                  onPressed: () => _shift(1),
                ),
              ],
            ),
          ),
          Expanded(child: _content(data)),
        ],
      ),
    );
  }

  Widget _content(BudgetMonth? data) {
    if (data == null) {
      if (_error != null) return sakuError(_error!, _load);
      return const Center(child: CircularProgressIndicator());
    }
    final limit = data.budgets.fold<int>(0, (s, b) => s + b.limitAmount);
    final spent = data.budgets.fold<int>(0, (s, b) => s + b.spent);

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          if (data.budgets.isNotEmpty) _Summary(limit: limit, spent: spent),
          if (data.prevCount > 0) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: kCard,
              child: Row(
                children: [
                  const Icon(Icons.content_copy_outlined, color: kPrimary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${data.prevCount} batas dari bulan lalu bisa disalin.',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  TextButton(onPressed: _loading ? null : _copy, child: const Text('Salin')),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (data.budgets.isEmpty)
            const SakuEmpty('Belum ada budget di bulan ini.', icon: Icons.pie_chart_outline)
          else
            for (final b in data.budgets) Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _BudgetCard(item: b, onTap: () => _actions(b)),
            ),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.limit, required this.spent});

  final int limit;
  final int spent;

  @override
  Widget build(BuildContext context) {
    final ratio = limit == 0 ? 0.0 : (spent / limit).clamp(0.0, 1.0).toDouble();
    final over = spent > limit;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: kCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: _Figure(label: 'Total batas', value: rupiah(limit))),
              Expanded(
                child: _Figure(
                  label: 'Terpakai',
                  value: rupiah(spent),
                  tone: over ? kExpense : kText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _Bar(value: ratio, color: over ? kExpense : kPrimary),
          const SizedBox(height: 8),
          Text(
            over ? 'Melewati batas ${rupiah(spent - limit)}' : 'Sisa ${rupiah(limit - spent)}',
            style: TextStyle(fontSize: 12, color: over ? kExpense : kMuted),
          ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value, this.tone = kText});

  final String label;
  final String value;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: kMuted)),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: tone)),
        ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.value, required this.color});

  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: LinearProgressIndicator(
        value: value,
        minHeight: 8,
        color: color,
        backgroundColor: kMint,
      ),
    );
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({required this.item, required this.onTap});

  final BudgetItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final over = item.remaining < 0;
    final near = !over && item.ratio >= 0.8;
    final (status, tone) = over
        ? ('Lewat', kExpense)
        : near
            ? ('Hampir habis', const Color(0xFFB7791F))
            : ('Aman', kPrimary);

    return Container(
      decoration: kCard,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.categoryName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: tone.withAlpha(30),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      status,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: tone),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _Bar(value: item.ratio.clamp(0.0, 1.0).toDouble(), color: tone),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${rupiah(item.spent)} dari ${rupiah(item.limitAmount)}',
                      style: const TextStyle(fontSize: 12, color: kMuted),
                    ),
                  ),
                  Text(
                    over ? 'Lewat ${rupiah(-item.remaining)}' : 'Sisa ${rupiah(item.remaining)}',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: tone),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
