import 'package:flutter/material.dart';

import '../models/finance.dart';
import '../models/planning.dart';
import '../services/auth_service.dart';
import '../services/planning_api.dart';
import '../theme.dart';
import '../widgets/saku_ui.dart';
import 'login_screen.dart';

class AccountsScreen extends StatefulWidget {
  const AccountsScreen({super.key});

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  List<AccountItem>? _data;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final data = await fetchAccounts();
      if (!mounted) return;
      setState(() => _data = data);
    } on UnauthorizedException {
      if (mounted) returnToLogin(context);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _formSheet([AccountItem? existing]) {
    final name = TextEditingController(text: existing?.name ?? '');
    final initial = TextEditingController(text: digitsOf(existing?.initialBalance ?? 0));
    var type = existing?.type ?? AccountType.bank;

    showSakuSheet<void>(context, (sheet) {
      return StatefulBuilder(
        builder: (context, setSheet) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              existing == null ? 'Tambah rekening' : 'Ubah rekening',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: name,
              maxLength: 50,
              textCapitalization: TextCapitalization.words,
              decoration: sakuInput('Nama rekening').copyWith(counterText: ''),
            ),
            const SizedBox(height: 8),
            sakuAmountField(initial, label: 'Saldo awal'),
            const SizedBox(height: 16),
            const Text('Jenis', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: kMuted)),
            const SizedBox(height: 8),
            SakuChoices<AccountType>(
              items: AccountType.values,
              selected: type,
              labelOf: (t) => t.label,
              onChanged: (t) => setSheet(() => type = t),
            ),
            const SizedBox(height: 20),
            SakuButton(
              label: 'Simpan',
              onPressed: () async {
                if (name.text.trim().isEmpty) {
                  sakuSnack(context, 'Nama rekening wajib diisi.');
                  return;
                }
                Navigator.pop(sheet);
                final ok = await sakuRun(
                  this.context,
                  () => saveAccount(
                    id: existing?.id,
                    name: name.text.trim(),
                    initialBalance: parseRupiah(initial.text),
                    type: type,
                  ),
                  success: 'Rekening disimpan.',
                );
                if (ok) _load();
              },
            ),
            if (existing != null) ...[
              const SizedBox(height: 8),
              SakuMenuTile(
                icon: Icons.delete_outline,
                label: 'Hapus rekening',
                danger: true,
                onTap: () async {
                  final nav = Navigator.of(sheet);
                  final yes = await sakuConfirm(
                    this.context,
                    title: 'Hapus rekening?',
                    message: '"${existing.name}" akan dihapus. Rekening yang sudah dipakai tidak bisa dihapus.',
                    action: 'Hapus',
                  );
                  if (!yes || !mounted) return;
                  nav.pop();
                  final ok = await sakuRun(this.context, () => deleteAccount(existing.id), success: 'Rekening dihapus.');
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
    final total = data?.fold<int>(0, (s, a) => s + a.balance);
    return Scaffold(
      backgroundColor: kBg,
      floatingActionButton: data == null
          ? null
          : FloatingActionButton.extended(
              backgroundColor: kGold,
              foregroundColor: kText,
              icon: const Icon(Icons.add),
              label: const Text('Tambah rekening', style: TextStyle(fontWeight: FontWeight.w700)),
              onPressed: () => _formSheet(),
            ),
      body: Column(
        children: [
          SakuHeader(
            title: 'Rekening',
            subtitle: data == null ? null : '${data.length} rekening',
            child: total == null
                ? null
                : Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: const Color(0x26FFFFFF),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Total saldo', style: TextStyle(fontSize: 12, color: Color(0xFFD5F3E6))),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            rupiah(total),
                            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          Expanded(child: _content(data)),
        ],
      ),
    );
  }

  Widget _content(List<AccountItem>? data) {
    if (data == null) {
      if (_error != null) return sakuError(_error!, _load);
      return const Center(child: CircularProgressIndicator());
    }
    if (data.isEmpty) {
      return const SakuEmpty('Belum ada rekening. Tekan tombol Tambah untuk membuatnya.', icon: Icons.account_balance_outlined);
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          SakuGroup(
            children: [
              for (final a in data)
                InkWell(
                  onTap: () => _formSheet(a),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(color: kMint, borderRadius: BorderRadius.circular(12)),
                          child: Icon(_iconOf(a.type), size: 20, color: kPrimary),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(a.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                              Text(a.type.label, style: const TextStyle(fontSize: 12, color: kMuted)),
                            ],
                          ),
                        ),
                        Text(
                          rupiah(a.balance),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: a.balance < 0 ? kExpense : kText,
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

IconData _iconOf(AccountType t) => switch (t) {
      AccountType.bank => Icons.account_balance_outlined,
      AccountType.cash => Icons.payments_outlined,
      AccountType.ewallet => Icons.phone_iphone,
    };
