import 'package:flutter/material.dart';

import '../models/finance.dart';
import '../models/planning.dart';
import '../services/planning_api.dart';
import '../theme.dart';
import '../widgets/saku_ui.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> with SakuLoader<CategoriesScreen, List<CategoryItem>> {
  @override
  Future<List<CategoryItem>> fetch() => fetchCategories();

  /// Tambah kategori baru (existing == null) atau ganti nama. Jenis kategori tetap setelah dibuat.
  void _formSheet([CategoryItem? existing]) {
    final name = TextEditingController(text: existing?.name ?? '');
    var kind = existing?.kind ?? TxKind.expense;

    showSakuSheet<void>(context, (sheet) {
      return StatefulBuilder(
        builder: (context, setSheet) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              existing == null ? 'Tambah kategori' : 'Ubah kategori',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: name,
              maxLength: 40,
              textCapitalization: TextCapitalization.words,
              decoration: sakuInput('Nama kategori').copyWith(counterText: ''),
            ),
            const SizedBox(height: 16),
            const Text('Jenis', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: kMuted)),
            const SizedBox(height: 8),
            if (existing == null)
              SakuChoices<TxKind>(
                items: const [TxKind.income, TxKind.expense],
                selected: kind,
                labelOf: _kindLabel,
                onChanged: (k) => setSheet(() => kind = k),
              )
            else
              Text(_kindLabel(kind), style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 20),
            SakuButton(
              label: 'Simpan',
              onPressed: () async {
                if (name.text.trim().isEmpty) {
                  sakuSnack(context, 'Nama kategori wajib diisi.');
                  return;
                }
                Navigator.pop(sheet);
                final ok = await sakuRun(
                  this.context,
                  () => existing == null
                      ? createCategory(name: name.text.trim(), kind: kind)
                      : renameCategory(existing.id, name.text.trim()),
                  success: 'Kategori disimpan.',
                );
                if (ok) reload();
              },
            ),
            if (existing != null) ...[
              const SizedBox(height: 8),
              SakuMenuTile(
                icon: Icons.delete_outline,
                label: 'Hapus kategori',
                danger: true,
                onTap: () async {
                  final nav = Navigator.of(sheet);
                  final yes = await sakuConfirm(
                    this.context,
                    title: 'Hapus kategori?',
                    message: '"${existing.name}" akan dihapus. Kategori yang sudah dipakai tidak bisa dihapus.',
                    action: 'Hapus',
                  );
                  if (!yes || !mounted) return;
                  nav.pop();
                  final ok = await sakuRun(this.context, () => deleteCategory(existing.id), success: 'Kategori dihapus.');
                  if (ok) reload();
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
    final data = loaded;
    return Scaffold(
      backgroundColor: kBg,
      floatingActionButton: data == null
          ? null
          : FloatingActionButton.extended(
              backgroundColor: kGold,
              foregroundColor: kText,
              icon: const Icon(Icons.add),
              label: const Text('Tambah kategori', style: TextStyle(fontWeight: FontWeight.w700)),
              onPressed: () => _formSheet(),
            ),
      body: Column(
        children: [
          SakuHeader(
            title: 'Kategori',
            subtitle: data == null ? null : '${data.length} kategori',
          ),
          Expanded(child: _content(data)),
        ],
      ),
    );
  }

  Widget _content(List<CategoryItem>? data) {
    if (data == null) {
      if (loadError != null) return sakuError(loadError!, reload);
      return const Center(child: CircularProgressIndicator());
    }
    if (data.isEmpty) return const SakuEmpty('Belum ada kategori.', icon: Icons.category_outlined);

    return RefreshIndicator(
      onRefresh: reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          for (final kind in const [TxKind.income, TxKind.expense]) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 0, 8),
              child: Text(
                _kindLabel(kind),
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kMuted),
              ),
            ),
            SakuGroup(
              children: [
                for (final c in data.where((c) => c.kind == kind))
                  SakuMenuTile(
                    icon: kind == TxKind.income ? Icons.south_west : Icons.north_east,
                    label: c.name,
                    onTap: () => _formSheet(c),
                  ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ],
      ),
    );
  }
}

String _kindLabel(TxKind k) => k == TxKind.income ? 'Pemasukan' : 'Pengeluaran';
