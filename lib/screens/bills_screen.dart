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

const _warn = Color(0xFFB7791F);

DateTime _today() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

/// Hari sampai jatuh tempo. Negatif berarti sudah lewat.
int daysUntil(DateTime due) => DateTime(due.year, due.month, due.day).difference(_today()).inDays;

class BillsScreen extends StatefulWidget {
  const BillsScreen({super.key});

  @override
  State<BillsScreen> createState() => _BillsScreenState();
}

class _BillsScreenState extends State<BillsScreen> {
  BillList? _data;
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
      final data = await fetchBills();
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

  // Form tagihan (tambah dan ubah)

  void _formSheet([BillItem? existing]) {
    final title = TextEditingController(text: existing?.title ?? '');
    final amount = TextEditingController(text: existing == null ? '' : digitsOf(existing.amount));
    var due = existing?.dueDate ?? _today();

    showSakuSheet<void>(context, (sheet) {
      return StatefulBuilder(
        builder: (context, setSheet) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              existing == null ? 'Tambah tagihan' : 'Ubah tagihan',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: title,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 80,
              decoration: sakuInput('Nama tagihan').copyWith(counterText: ''),
            ),
            const SizedBox(height: 8),
            sakuAmountField(amount),
            const SizedBox(height: 8),
            SakuDateField(
              label: 'Jatuh tempo',
              value: due,
              onChanged: (d) => setSheet(() => due = d),
            ),
            const SizedBox(height: 20),
            SakuButton(
              label: 'Simpan',
              onPressed: () async {
                final value = parseRupiah(amount.text);
                if (title.text.trim().isEmpty || value <= 0) {
                  sakuSnack(context, 'Isi nama tagihan dan jumlah lebih dari 0.');
                  return;
                }
                Navigator.pop(sheet);
                final ok = await sakuRun(
                  this.context,
                  () => saveBill(id: existing?.id, title: title.text.trim(), amount: value, dueDate: due),
                  success: 'Tagihan disimpan.',
                );
                if (ok) _load();
              },
            ),
          ],
        ),
      );
    });
  }

  // Aksi pada satu tagihan

  void _actions(BillItem b) {
    showSakuSheet<void>(context, (sheet) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(b.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          Text(
            '${rupiah(b.amount)} · Jatuh tempo ${shortDate(b.dueDate)}',
            style: const TextStyle(color: kMuted),
          ),
          const SizedBox(height: 12),
          if (!b.isPaid)
            SakuMenuTile(
              icon: Icons.check_circle_outline,
              label: 'Tandai lunas',
              subtitle: 'Dicatat sebagai pengeluaran',
              onTap: () {
                Navigator.pop(sheet);
                _paySheet(b);
              },
            )
          else
            SakuMenuTile(
              icon: Icons.undo,
              label: 'Batalkan pembayaran',
              subtitle: 'Pengeluaran pembayaran ikut dihapus',
              onTap: () async {
                Navigator.pop(sheet);
                final ok = await sakuRun(context, () => unpayBill(b.id), success: 'Pembayaran dibatalkan.');
                if (ok) _load();
              },
            ),
          SakuMenuTile(
            icon: Icons.edit_outlined,
            label: 'Ubah tagihan',
            onTap: () {
              Navigator.pop(sheet);
              _formSheet(b);
            },
          ),
          SakuMenuTile(
            icon: Icons.delete_outline,
            label: 'Hapus tagihan',
            danger: true,
            onTap: () async {
              Navigator.pop(sheet);
              final ok = await sakuRun(context, () => deleteBill(b.id), success: 'Tagihan dihapus.');
              if (ok) _load();
            },
          ),
        ],
      );
    });
  }

  Future<void> _paySheet(BillItem b) async {
    final FormOptions options;
    try {
      options = await fetchOptions();
    } on UnauthorizedException {
      if (mounted) returnToLogin(context);
      return;
    } catch (e) {
      if (mounted) sakuSnack(context, sakuMessage(e));
      return;
    }
    if (!mounted) return;
    final expenses = options.categories.where((c) => c.kind == TxKind.expense).toList();
    if (options.accounts.isEmpty || expenses.isEmpty) {
      sakuSnack(context, 'Tambah rekening dan kategori pengeluaran dulu.');
      return;
    }

    var date = _today();
    var accountId = options.accounts.first.id;
    var categoryId = expenses.first.id;

    showSakuSheet<void>(context, (sheet) {
      return StatefulBuilder(
        builder: (context, setSheet) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Bayar ${b.title}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            Text('Dicatat sebagai pengeluaran ${rupiah(b.amount)}', style: const TextStyle(color: kMuted)),
            const SizedBox(height: 16),
            SakuDateField(label: 'Tanggal bayar', value: date, onChanged: (d) => setSheet(() => date = d)),
            const SizedBox(height: 16),
            const _Label('Rekening'),
            const SizedBox(height: 8),
            SakuChoices<int>(
              items: [for (final a in options.accounts) a.id],
              selected: accountId,
              labelOf: (id) => options.accounts.firstWhere((a) => a.id == id).name,
              onChanged: (id) => setSheet(() => accountId = id),
            ),
            const SizedBox(height: 16),
            const _Label('Kategori'),
            const SizedBox(height: 8),
            SakuChoices<int>(
              items: [for (final c in expenses) c.id],
              selected: categoryId,
              labelOf: (id) => expenses.firstWhere((c) => c.id == id).name,
              onChanged: (id) => setSheet(() => categoryId = id),
            ),
            const SizedBox(height: 20),
            SakuButton(
              label: 'Catat pembayaran',
              onPressed: () async {
                Navigator.pop(sheet);
                final ok = await sakuRun(
                  this.context,
                  () => payBill(b.id, date: date, accountId: accountId, categoryId: categoryId),
                  success: 'Tagihan lunas.',
                );
                if (ok) _load();
              },
            ),
          ],
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return Scaffold(
      backgroundColor: kBg,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: kGold,
        foregroundColor: kText,
        icon: const Icon(Icons.add),
        label: const Text('Tambah tagihan', style: TextStyle(fontWeight: FontWeight.w700)),
        onPressed: () => _formSheet(),
      ),
      body: Column(
        children: [
          SakuHeader(
            title: 'Tagihan',
            subtitle: data == null ? null : '${data.unpaid.length} belum lunas',
            child: data == null ? null : _Totals(data: data),
          ),
          Expanded(child: _content(data)),
        ],
      ),
    );
  }

  Widget _content(BillList? data) {
    if (data == null) {
      if (_error != null) return sakuError(_error!, _load);
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          const _Label('Belum lunas'),
          const SizedBox(height: 8),
          if (data.unpaid.isEmpty)
            Container(
              decoration: kCard,
              child: const SakuEmpty('Tidak ada tagihan yang belum lunas.', icon: Icons.task_alt),
            )
          else
            SakuGroup(
              children: [
                for (final b in data.unpaid) _BillRow(bill: b, onTap: () => _actions(b)),
              ],
            ),
          if (data.paid.isNotEmpty) ...[
            const SizedBox(height: 20),
            const _Label('Lunas'),
            const SizedBox(height: 8),
            SakuGroup(
              children: [
                for (final b in data.paid) _BillRow(bill: b, onTap: () => _actions(b)),
              ],
            ),
          ],
          if (_loading) const Padding(padding: EdgeInsets.all(12), child: LinearProgressIndicator(minHeight: 2)),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kMuted),
    );
  }
}

class _Totals extends StatelessWidget {
  const _Totals({required this.data});

  final BillList data;

  @override
  Widget build(BuildContext context) {
    final total = data.unpaid.fold<int>(0, (s, b) => s + b.amount);
    final next = data.unpaid.isEmpty ? null : data.unpaid.first;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: const Color(0x26FFFFFF), borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Total belum lunas', style: TextStyle(fontSize: 12, color: Color(0xFFD5F3E6))),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              rupiah(total),
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white),
            ),
          ),
          if (next != null) ...[
            const SizedBox(height: 8),
            Text(
              'Berikutnya: ${next.title}, ${_when(daysUntil(next.dueDate))}',
              style: const TextStyle(fontSize: 12, color: Color(0xFFD5F3E6)),
            ),
          ],
        ],
      ),
    );
  }
}

String _when(int days) => days < 0 ? 'lewat ${-days} hari' : days == 0 ? 'hari ini' : '$days hari lagi';

class _BillRow extends StatelessWidget {
  const _BillRow({required this.bill, required this.onTap});

  final BillItem bill;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final days = daysUntil(bill.dueDate);
    final Color tone;
    final String status;
    if (bill.isPaid) {
      tone = kPrimary;
      status = 'Dibayar ${shortDate(bill.paidOn!)}';
    } else {
      tone = days < 0 ? kExpense : (days <= 5 ? _warn : kMuted);
      status = 'Jatuh tempo ${shortDate(bill.dueDate)} · ${_when(days)}';
    }

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: bill.isPaid ? kMint : tone.withAlpha(25),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(bill.isPaid ? Icons.check : Icons.receipt_long_outlined, size: 20, color: tone),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    bill.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  Text(status, style: TextStyle(fontSize: 12, color: tone)),
                ],
              ),
            ),
            Text(rupiah(bill.amount), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}
