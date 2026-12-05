import 'package:flutter/material.dart';

import '../models/finance.dart';
import '../models/transactions.dart';
import '../services/auth_service.dart';
import '../services/transactions_api.dart';
import '../theme.dart';
import 'login_screen.dart';
import 'transaction_form_screen.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final _search = TextEditingController();
  final _items = <TransactionItem>[];

  TxKind? _kind;
  DateTimeRange? _range;
  int _page = 0;
  int _pages = 1;
  int _total = 0;
  int _income = 0;
  int _expense = 0;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  bool get _filtered => _kind != null || _range != null || _search.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _message(Object e) => e is ApiException ? e.message : 'Tidak bisa terhubung ke server.';

  void _snack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  /// [more]: tambah halaman berikutnya ke daftar. Selain itu, muat ulang dari halaman 1.
  Future<void> _load({bool more = false}) async {
    if (more && (_loadingMore || _page >= _pages)) return;
    setState(() {
      if (more) {
        _loadingMore = true;
      } else {
        _loading = true;
        _error = null;
      }
    });

    try {
      final page = await fetchTransactions(
        kind: _kind,
        query: _search.text.trim(),
        from: _range?.start,
        to: _range?.end,
        page: more ? _page + 1 : 1,
      );
      if (!mounted) return;
      setState(() {
        if (!more) _items.clear();
        _items.addAll(page.items);
        _page = page.page;
        _pages = page.pages;
        _total = page.total;
        _income = page.income;
        _expense = page.expense;
      });
    } on UnauthorizedException {
      if (mounted) returnToLogin(context);
      return;
    } catch (e) {
      if (!mounted) return;
      if (more) {
        _snack(_message(e));
      } else {
        setState(() => _error = _message(e));
      }
    }
    if (mounted) {
      setState(() {
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  Future<void> _pickRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      initialDateRange: _range,
    );
    if (picked == null) return;
    setState(() => _range = picked);
    _load();
  }

  Future<void> _openForm([TransactionItem? existing]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => TransactionFormScreen(existing: existing)),
    );
    if (saved == true && mounted) _load();
  }

  Future<void> _delete(TransactionItem t) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Hapus transaksi?'),
        content: Text('"${t.title}" akan dihapus. Saldo rekening ikut berubah.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            style: TextButton.styleFrom(foregroundColor: kExpense),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await deleteTransaction(t.id);
      if (mounted) _load();
    } on UnauthorizedException {
      if (mounted) returnToLogin(context);
    } catch (e) {
      if (mounted) _snack(_message(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        backgroundColor: kGold,
        foregroundColor: kText,
        tooltip: 'Tambah transaksi',
        onPressed: () => _openForm(),
        child: const Icon(Icons.add),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            _hero(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [_filters(), ..._list()],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hero() {
    final net = _income - _expense;
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [kPrimary, kPrimaryDark], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 16, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (Navigator.canPop(context))
                IconButton(
                  tooltip: 'Kembali',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              if (Navigator.canPop(context)) const SizedBox(width: 12),
              const Text(
                'Transaksi',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Text('Selisih', style: TextStyle(fontSize: 12, color: Color(0xFFD5F3E6))),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '${net < 0 ? '−' : ''}${rupiah(net.abs())}',
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Colors.white),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _flowPill(icon: Icons.south_west, label: 'Pemasukan', value: _income),
              const SizedBox(width: 12),
              _flowPill(icon: Icons.north_east, label: 'Pengeluaran', value: _expense),
            ],
          ),
        ],
      ),
    );
  }

  Widget _flowPill({required IconData icon, required String label, required int value}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: const Color(0x26FFFFFF), borderRadius: BorderRadius.circular(16)),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: const BoxDecoration(color: Color(0x33FFFFFF), shape: BoxShape.circle),
              child: Icon(icon, size: 16, color: Colors.white),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFFD5F3E6))),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      rupiah(value),
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filters() {
    final chipShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(20));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _search,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _load(),
          decoration: InputDecoration(
            hintText: 'Cari keterangan atau kategori',
            hintStyle: const TextStyle(color: kMuted, fontSize: 14),
            filled: true,
            fillColor: Colors.white,
            isDense: true,
            prefixIcon: const Icon(Icons.search, color: kMuted),
            suffixIcon: _search.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Hapus pencarian',
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () {
                      _search.clear();
                      _load();
                    },
                  ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final (kind, label) in const [
                (null, 'Semua'),
                (TxKind.income, 'Pemasukan'),
                (TxKind.expense, 'Pengeluaran'),
                (TxKind.transfer, 'Transfer'),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(
                      label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _kind == kind ? Colors.white : kText,
                      ),
                    ),
                    selected: _kind == kind,
                    selectedColor: kPrimary,
                    backgroundColor: Colors.white,
                    showCheckmark: false,
                    side: BorderSide.none,
                    shape: chipShape,
                    onSelected: (_) {
                      setState(() => _kind = kind);
                      _load();
                    },
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            ActionChip(
              avatar: const Icon(Icons.date_range, size: 18, color: kPrimary),
              label: Text(
                _range == null ? 'Semua tanggal' : '${shortDate(_range!.start)} – ${shortDate(_range!.end)}',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: kText),
              ),
              backgroundColor: Colors.white,
              side: BorderSide.none,
              shape: chipShape,
              onPressed: _pickRange,
            ),
            if (_range != null)
              IconButton(
                tooltip: 'Hapus filter tanggal',
                icon: const Icon(Icons.close, size: 18),
                onPressed: () {
                  setState(() => _range = null);
                  _load();
                },
              ),
          ],
        ),
      ],
    );
  }

  String _dayLabel(DateTime d) {
    final now = DateTime.now();
    if (d == DateTime(now.year, now.month, now.day)) return 'Hari ini';
    if (d == DateTime(now.year, now.month, now.day - 1)) return 'Kemarin';
    return shortDate(d);
  }

  List<Widget> _list() {
    if (_loading) {
      return const [Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))];
    }
    if (_error != null) {
      return [
        Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: kExpense)),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _load,
                style: FilledButton.styleFrom(backgroundColor: kPrimary),
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      ];
    }
    if (_items.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            _filtered
                ? 'Tidak ada transaksi yang cocok. Coba ubah tanggal, jenis, atau kata pencarian.'
                : 'Belum ada transaksi. Tekan + untuk mulai mencatat.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: kMuted),
          ),
        ),
      ];
    }

    // Kelompokkan per tanggal, urutan dari server dipertahankan.
    final groups = <DateTime, List<TransactionItem>>{};
    for (final t in _items) {
      final day = DateTime(t.date.year, t.date.month, t.date.day);
      groups.putIfAbsent(day, () => []).add(t);
    }

    return [
      Padding(
        padding: const EdgeInsets.only(left: 4, top: 12),
        child: Text('$_total transaksi', style: const TextStyle(fontSize: 12, color: kMuted)),
      ),
      for (final g in groups.entries) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
          child: Text(
            _dayLabel(g.key),
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kText),
          ),
        ),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: kCard,
          child: Column(
            children: [
              for (var i = 0; i < g.value.length; i++) ...[
                if (i > 0) const Divider(height: 1, indent: 66, color: Color(0xFFEEF2F0)),
                _TransactionRow(
                  item: g.value[i],
                  onTap: () => _openForm(g.value[i]),
                  onDelete: () => _delete(g.value[i]),
                ),
              ],
            ],
          ),
        ),
      ],
      if (_page < _pages)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Center(
            child: _loadingMore
                ? const Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator())
                : TextButton(onPressed: () => _load(more: true), child: const Text('Muat lebih banyak')),
          ),
        ),
    ];
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({required this.item, required this.onTap, required this.onDelete});

  final TransactionItem item;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final (sign, tone, icon, bubble) = switch (item.kind) {
      TxKind.income => ('+', kPrimary, Icons.south_west, kMint),
      TxKind.expense => ('−', kExpense, Icons.north_east, const Color(0xFFFFF5F4)),
      TxKind.transfer => ('', kText, Icons.swap_horiz, kBg),
    };
    final account = item.kind == TxKind.transfer ? '${item.accountName} → ${item.toAccountName}' : item.accountName;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: bubble, shape: BoxShape.circle),
              child: Icon(icon, size: 18, color: tone),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    account,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: kMuted),
                  ),
                  if (item.tags.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Wrap(
                        spacing: 4,
                        children: [
                          for (final tag in item.tags)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text('#$tag', style: const TextStyle(fontSize: 11, color: kMuted)),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Text(
              '$sign${rupiah(item.amount)}',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: tone),
            ),
            IconButton(
              tooltip: 'Hapus',
              icon: const Icon(Icons.delete_outline, size: 20, color: kMuted),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}
