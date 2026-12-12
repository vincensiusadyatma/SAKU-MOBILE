import 'package:flutter/material.dart';

import '../models/planning.dart';
import '../services/planning_api.dart';
import '../theme.dart';
import '../widgets/saku_ui.dart';

class TagsScreen extends StatefulWidget {
  const TagsScreen({super.key});

  @override
  State<TagsScreen> createState() => _TagsScreenState();
}

class _TagsScreenState extends State<TagsScreen> with SakuLoader<TagsScreen, List<TagItem>> {
  @override
  Future<List<TagItem>> fetch() => fetchTags();

  void _sheet(TagItem tag) {
    final name = TextEditingController(text: tag.name);
    showSakuSheet<void>(context, (sheet) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Ubah tag', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          Text(
            'Mengganti nama berlaku di ${tag.uses} transaksi yang memakai tag ini.',
            style: const TextStyle(fontSize: 13, color: kMuted),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: name,
            maxLength: 24,
            decoration: sakuInput('Nama tag').copyWith(counterText: '', prefixText: '#'),
          ),
          const SizedBox(height: 16),
          SakuButton(
            label: 'Simpan',
            onPressed: () async {
              final value = name.text.trim();
              if (value.isEmpty || value.contains(',')) {
                sakuSnack(context, 'Isi satu nama tag saja, tanpa koma.');
                return;
              }
              Navigator.pop(sheet);
              final ok = await sakuRun(context, () => renameTag(tag.id, value), success: 'Tag diubah.');
              if (ok) reload();
            },
          ),
          const SizedBox(height: 8),
          SakuMenuTile(
            icon: Icons.delete_outline,
            label: 'Hapus tag',
            subtitle: 'Transaksinya tetap ada, hanya tag-nya yang lepas',
            danger: true,
            onTap: () async {
              final nav = Navigator.of(sheet);
              final yes = await sakuConfirm(
                context,
                title: 'Hapus tag?',
                message: '#${tag.name} akan dilepas dari ${tag.uses} transaksi.',
                action: 'Hapus',
              );
              if (!yes || !mounted) return;
              nav.pop();
              final ok = await sakuRun(context, () => deleteTag(tag.id), success: 'Tag dihapus.');
              if (ok) reload();
            },
          ),
        ],
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = loaded;
    return Scaffold(
      backgroundColor: kBg,
      body: Column(
        children: [
          SakuHeader(
            title: 'Tag',
            subtitle: data == null ? null : '${data.length} tag',
          ),
          Expanded(child: _content(data)),
        ],
      ),
    );
  }

  Widget _content(List<TagItem>? data) {
    if (data == null) {
      if (loadError != null) return sakuError(loadError!, reload);
      return const Center(child: CircularProgressIndicator());
    }
    if (data.isEmpty) {
      return const SakuEmpty('Belum ada tag. Tag dibuat dari form transaksi.', icon: Icons.sell_outlined);
    }

    return RefreshIndicator(
      onRefresh: reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          SakuGroup(
            children: [
              for (final t in data)
                SakuMenuTile(
                  icon: Icons.sell_outlined,
                  label: '#${t.name}',
                  subtitle: '${t.uses} transaksi',
                  onTap: () => _sheet(t),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
