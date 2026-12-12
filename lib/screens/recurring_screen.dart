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

class RecurringScreen extends StatefulWidget {
  const RecurringScreen({super.key});

  @override
  State<RecurringScreen> createState() => _RecurringScreenState();
}

class _RecurringScreenState extends State<RecurringScreen> {
  List<RecurringItem>? _data;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final data = await fetchRecurring();
      if (!mounted) return;
      setState(() => _data = data);
    } on UnauthorizedException {
      if (mounted) returnToLogin(context);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  /// Form transaksi berulang. Rekening dan kategori diambil dari server; bila gagal, sheet tidak dibuka.
  Future<void> _formSheet([RecurringItem? existing]) async {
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
    if (options.accounts.isEmpty || options.categories.isEmpty) {
      sakuSnack(context, 'Tambah rekening dan kategori dulu.');
      return;
    }

    final note = TextEditingController(text: existing?.note ?? '');
    final amount = TextEditingController(text: existing == null ? '' : digitsOf(existing.amount));
    var accountId = existing?.accountId ?? options.accounts.first.id;
    var categoryId = existing?.categoryId ?? options.categories.first.id;
    var day = existing?.dayOfMonth ?? 1;
    var start = existing == null
        ? DateTime(DateTime.now().year, DateTime.now().month)
        : DateTime.parse('${existing.startMonth}-01');

    showSakuSheet<void>(context, (sheet) {
      return StatefulBuilder(
        builder: (context, setSheet) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              existing == null ? 'Tambah transaksi berulang' : 'Ubah transaksi berulang',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: note,
              maxLength: 80,
              textCapitalization: TextCapitalization.sentences,
              decoration: sakuInput('Keterangan').copyWith(counterText: ''),
            ),
            const SizedBox(height: 8),
            sakuAmountField(amount),
            const SizedBox(height: 16),
            const _Label('Kategori'),
            const SizedBox(height: 8),
            SakuChoices<int>(
              items: [for (final c in options.categories) c.id],
              selected: categoryId,
              labelOf: (id) => options.categories.firstWhere((c) => c.id == id).name,
              onChanged: (id) => setSheet(() => categoryId = id),
            ),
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
            DropdownButtonFormField<int>(
              initialValue: day,
              decoration: sakuInput('Tanggal tiap bulan'),
              items: [for (var d = 1; d <= 28; d++) DropdownMenuItem(value: d, child: Text('Tanggal $d'))],
              onChanged: (d) => setSheet(() => day = d ?? day),
            ),
            const SizedBox(height: 8),
            SakuDateField(
              label: 'Mulai dari bulan',
              value: start,
              onChanged: (d) => setSheet(() => start = DateTime(d.year, d.month)),
            ),
            const SizedBox(height: 20),
            SakuButton(
              label: 'Simpan',
              onPressed: () async {
                final value = parseRupiah(amount.text);
                if (note.text.trim().isEmpty || value <= 0) {
                  sakuSnack(context, 'Isi keterangan dan jumlah lebih dari 0.');
                  return;
                }
                Navigator.pop(sheet);
                final ok = await sakuRun(
                  this.context,
                  () => saveRecurring(
                    id: existing?.id,
                    note: note.text.trim(),
                    amount: value,
                    accountId: accountId,
                    categoryId: categoryId,
                    dayOfMonth: day,
                    startMonth: monthKey(start),
                  ),
                  success: 'Transaksi berulang disimpan.',
                );
                if (ok) _load();
              },
            ),
            if (existing != null) ...[
              const SizedBox(height: 8),
              SakuMenuTile(
                icon: Icons.delete_outline,
                label: 'Hapus transaksi berulang',
                subtitle: 'Transaksi yang sudah dibuat tetap ada',
                danger: true,
                onTap: () async {
                  final nav = Navigator.of(sheet);
                  final yes = await sakuConfirm(
                    this.context,
                    title: 'Hapus transaksi berulang?',
                    message: '"${existing.note}" tidak akan dibuat lagi.',
                    action: 'Hapus',
                  );
                  if (!yes || !mounted) return;
                  nav.pop();
                  final ok = await sakuRun(this.context, () => deleteRecurring(existing.id), success: 'Dihapus.');
                  if (ok) _load();
                },
              ),
            ],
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
      floatingActionButton: data == null
          ? null
          : FloatingActionButton.extended(
              backgroundColor: kGold,
              foregroundColor: kText,
              icon: const Icon(Icons.add),
              label: const Text('Tambah berulang', style: TextStyle(fontWeight: FontWeight.w700)),
              onPressed: () => _formSheet(),
            ),
      body: Column(
        children: [
          SakuHeader(
            title: 'Transaksi berulang',
            subtitle: 'Dicatat otomatis tiap bulan',
            child: data == null
                ? null
                : Text(
                    '${data.length} transaksi berulang',
                    style: const TextStyle(fontSize: 13, color: Color(0xFFD5F3E6)),
                  ),
          ),
          Expanded(child: _content(data)),
        ],
      ),
    );
  }

  Widget _content(List<RecurringItem>? data) {
    if (data == null) {
      if (_error != null) return sakuError(_error!, _load);
      return const Center(child: CircularProgressIndicator());
    }
    if (data.isEmpty) {
      return const SakuEmpty('Belum ada transaksi berulang. Contoh: gaji, langganan, atau cicilan.', icon: Icons.repeat);
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          SakuGroup(
            children: [
              for (final r in data)
                InkWell(
                  onTap: () => _formSheet(r),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: r.kind == TxKind.income ? kMint : const Color(0xFFFFF5F4),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.repeat,
                            size: 20,
                            color: r.kind == TxKind.income ? kPrimary : kExpense,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(r.note, maxLines: 1, overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                              Text(
                                '${r.categoryName} · ${r.accountName}',
                                style: const TextStyle(fontSize: 12, color: kMuted),
                              ),
                              Text(
                                'Tiap tanggal ${r.dayOfMonth}, mulai ${monthLabelLong(DateTime.parse('${r.startMonth}-01'))}',
                                style: const TextStyle(fontSize: 12, color: kMuted),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${r.kind == TxKind.income ? '+' : '−'}${rupiah(r.amount)}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: r.kind == TxKind.income ? kPrimary : kExpense,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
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
    return Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: kMuted));
  }
}
