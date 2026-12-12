import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../theme.dart';
import '../widgets/saku_ui.dart';
import 'accounts_screen.dart';
import 'categories_screen.dart';
import 'login_screen.dart';
import 'password_screen.dart';
import 'recurring_screen.dart';
import 'tags_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final username = AuthService.current?.username ?? '';
    return Scaffold(
      backgroundColor: kBg,
      body: Column(
        children: [
          SakuHeader(
            title: 'Pengaturan',
            subtitle: 'Rekening, kategori, dan akun',
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: const Color(0x26FFFFFF), borderRadius: BorderRadius.circular(18)),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: kGold,
                    child: Text(
                      username.isEmpty ? '?' : username[0].toUpperCase(),
                      style: const TextStyle(fontWeight: FontWeight.w800, color: kText),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Masuk sebagai', style: TextStyle(fontSize: 12, color: Color(0xFFD5F3E6))),
                        Text(
                          username,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                const _Label('Keuangan'),
                SakuGroup(
                  children: [
                    SakuMenuTile(
                      icon: Icons.account_balance_wallet_outlined,
                      label: 'Rekening',
                      subtitle: 'Nama, jenis, dan saldo awal',
                      onTap: () => sakuOpen(context, const AccountsScreen()),
                    ),
                    SakuMenuTile(
                      icon: Icons.category_outlined,
                      label: 'Kategori',
                      subtitle: 'Kategori pemasukan dan pengeluaran',
                      onTap: () => sakuOpen(context, const CategoriesScreen()),
                    ),
                    SakuMenuTile(
                      icon: Icons.repeat,
                      label: 'Transaksi berulang',
                      subtitle: 'Gaji, langganan, dan pengeluaran rutin',
                      onTap: () => sakuOpen(context, const RecurringScreen()),
                    ),
                    SakuMenuTile(
                      icon: Icons.sell_outlined,
                      label: 'Tag',
                      subtitle: 'Ganti nama atau hapus tag',
                      onTap: () => sakuOpen(context, const TagsScreen()),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const _Label('Akun'),
                SakuGroup(
                  children: [
                    SakuMenuTile(
                      icon: Icons.lock_outline,
                      label: 'Ubah password',
                      subtitle: 'Sesi di perangkat lain akan keluar',
                      onTap: () => sakuOpen(context, const PasswordScreen()),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SakuGroup(
                  children: [
                    SakuMenuTile(
                      icon: Icons.logout,
                      label: 'Keluar',
                      danger: true,
                      onTap: () => returnToLogin(context),
                    ),
                  ],
                ),
              ],
            ),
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 0, 8),
      child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kMuted)),
    );
  }
}
