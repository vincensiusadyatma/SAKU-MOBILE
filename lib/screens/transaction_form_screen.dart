import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/finance.dart';
import '../models/transactions.dart';
import '../services/auth_service.dart';
import '../services/transactions_api.dart';
import '../theme.dart';
import 'login_screen.dart';

const _maxAmount = 2000000000; // sama dengan MAX_AMOUNT di web (src/lib/limits.ts)

class TransactionFormScreen extends StatefulWidget {
  const TransactionFormScreen({super.key, this.existing});

  /// Diisi untuk mengubah transaksi. Kosong untuk transaksi baru.
  final TransactionItem? existing;

  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  final _tags = TextEditingController();

  FormOptions? _options;
  String? _loadError;
  String? _error;
  bool _saving = false;

  TxKind _kind = TxKind.expense;
  DateTime _date = DateTime.now();
  int? _accountId;
  int? _toAccountId;
  int? _categoryId;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final t = widget.existing;
    if (t != null) {
      _kind = t.kind;
      _date = t.date;
      _amount.text = '${t.amount}';
      _note.text = t.note ?? '';
      _tags.text = t.tags.join(', ');
      _accountId = t.accountId;
      _toAccountId = t.toAccountId;
      _categoryId = t.categoryId;
    }
    _loadOptions();
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    _tags.dispose();
    super.dispose();
  }

  Future<void> _loadOptions() async {
    setState(() => _loadError = null);
    try {
      final options = await fetchOptions();
      if (!mounted) return;
      setState(() {
        _options = options;
        _accountId ??= options.accounts.isEmpty ? null : options.accounts.first.id;
      });
    } on UnauthorizedException {
      if (mounted) returnToLogin(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadError = e is ApiException ? e.message : 'Tidak bisa terhubung ke server.');
    }
  }

  void _changeKind(TxKind next) {
    setState(() {
      _kind = next;
      if (next == TxKind.transfer) {
        _categoryId = null;
      } else {
        // Buang kategori yang tidak cocok dengan jenis baru, dan tujuan transfer.
        final current = _options?.categories.where((c) => c.id == _categoryId).firstOrNull;
        if (current?.kind != next) _categoryId = null;
        _toAccountId = null;
      }
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final amount = int.tryParse(_amount.text) ?? 0;
    final isTransfer = _kind == TxKind.transfer;

    String? problem;
    if (amount <= 0 || amount > _maxAmount) {
      problem = 'Jumlah harus lebih dari 0 dan paling banyak Rp 2.000.000.000.';
    } else if (_accountId == null) {
      problem = 'Pilih rekening.';
    } else if (isTransfer && _toAccountId == null) {
      problem = 'Pilih rekening tujuan.';
    } else if (!isTransfer && _categoryId == null) {
      problem = 'Pilih kategori.';
    }
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await saveTransaction(
        TransactionDraft(
          kind: _kind,
          date: _date,
          amount: amount,
          accountId: _accountId!,
          categoryId: isTransfer ? null : _categoryId,
          toAccountId: isTransfer ? _toAccountId : null,
          note: _note.text.trim(),
          tags: _tags.text.trim(),
        ),
        id: widget.existing?.id,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on UnauthorizedException {
      if (mounted) returnToLogin(context);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e is ApiException ? e.message : 'Tidak bisa terhubung ke server.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
        title: Text(
          _isEdit ? 'Ubah transaksi' : 'Tambah transaksi',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: _body(),
    );
  }

  Widget _body() {
    final options = _options;
    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_loadError!, textAlign: TextAlign.center, style: const TextStyle(color: kExpense)),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _loadOptions,
                style: FilledButton.styleFrom(backgroundColor: kPrimary),
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }
    if (options == null) return const Center(child: CircularProgressIndicator());
    if (options.accounts.isEmpty || options.categories.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Belum ada rekening atau kategori. Tambahkan lewat web, lalu buka lagi halaman ini.',
          style: TextStyle(color: kMuted),
        ),
      );
    }

    final isTransfer = _kind == TxKind.transfer;
    final categories = options.categories.where((c) => c.kind == _kind).toList();
    final destinations = options.accounts.where((a) => a.id != _accountId).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<TxKind>(
          segments: const [
            ButtonSegment(value: TxKind.expense, label: Text('Pengeluaran')),
            ButtonSegment(value: TxKind.income, label: Text('Pemasukan')),
            ButtonSegment(value: TxKind.transfer, label: Text('Transfer')),
          ],
          selected: {_kind},
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(selectedBackgroundColor: kMint, selectedForegroundColor: kPrimary),
          onSelectionChanged: (s) => _changeKind(s.first),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: kCard,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Jumlah', style: TextStyle(fontSize: 13, color: kMuted)),
              TextField(
                controller: _amount,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
                decoration: const InputDecoration(prefixText: 'Rp ', hintText: '0', border: InputBorder.none),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: kCard,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isTransfer) ...[
                const Text('Kategori', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final c in categories)
                      ChoiceChip(
                        label: Text(c.name),
                        selected: _categoryId == c.id,
                        selectedColor: kMint,
                        onSelected: (_) => setState(() => _categoryId = c.id),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
              DropdownButtonFormField<int>(
                // Key ikut berubah supaya pilihan baru tampil saat nilai diatur dari kode.
                key: ValueKey('from-$_accountId'),
                initialValue: _accountId,
                decoration: InputDecoration(
                  labelText: isTransfer ? 'Dari rekening' : 'Rekening',
                  border: const OutlineInputBorder(),
                ),
                items: [for (final a in options.accounts) DropdownMenuItem(value: a.id, child: Text(a.name))],
                onChanged: (id) => setState(() {
                  _accountId = id;
                  if (_toAccountId == id) _toAccountId = null;
                }),
              ),
              if (isTransfer) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  key: ValueKey('to-$_accountId-$_toAccountId'),
                  initialValue: _toAccountId,
                  decoration: const InputDecoration(labelText: 'Ke rekening', border: OutlineInputBorder()),
                  items: [for (final a in destinations) DropdownMenuItem(value: a.id, child: Text(a.name))],
                  onChanged: (id) => setState(() => _toAccountId = id),
                ),
              ],
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today, size: 18),
                label: Text(shortDate(_date)),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  alignment: Alignment.centerLeft,
                  foregroundColor: kText,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _note,
                inputFormatters: [LengthLimitingTextInputFormatter(200)],
                decoration: const InputDecoration(labelText: 'Keterangan (opsional)', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _tags,
                autocorrect: false,
                inputFormatters: [LengthLimitingTextInputFormatter(300)],
                decoration: const InputDecoration(
                  labelText: 'Tag (opsional)',
                  helperText: 'Pisahkan dengan koma',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(12)),
            child: Text(_error!, style: const TextStyle(color: kExpense, fontSize: 13)),
          ),
        ],
        const SizedBox(height: 16),
        SizedBox(
          height: 52,
          child: FilledButton(
            onPressed: _saving ? null : _save,
            style: FilledButton.styleFrom(backgroundColor: kPrimary),
            child: _saving
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : Text(_isEdit ? 'Simpan perubahan' : 'Simpan transaksi'),
          ),
        ),
      ],
    );
  }
}
