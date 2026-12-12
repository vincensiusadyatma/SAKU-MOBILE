import 'package:flutter/material.dart';

import '../services/planning_api.dart';
import '../theme.dart';
import '../widgets/saku_ui.dart';

class PasswordScreen extends StatefulWidget {
  const PasswordScreen({super.key});

  @override
  State<PasswordScreen> createState() => _PasswordScreenState();
}

class _PasswordScreenState extends State<PasswordScreen> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_next.text.length < 8) {
      sakuSnack(context, 'Password baru minimal 8 karakter.');
      return;
    }
    if (_next.text != _confirm.text) {
      sakuSnack(context, 'Konfirmasi password tidak sama.');
      return;
    }
    setState(() => _busy = true);
    final ok = await sakuRun(
      context,
      () => changePassword(
        currentPassword: _current.text,
        newPassword: _next.text,
        confirmPassword: _confirm.text,
      ),
      success: 'Password diubah.',
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: Column(
        children: [
          const SakuHeader(title: 'Ubah password', subtitle: 'Sesi di perangkat lain akan keluar'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: kCard,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _field(_current, 'Password saat ini'),
                      const SizedBox(height: 12),
                      _field(_next, 'Password baru (minimal 8 karakter)'),
                      const SizedBox(height: 12),
                      _field(_confirm, 'Ulangi password baru'),
                      const SizedBox(height: 20),
                      SakuButton(label: _busy ? 'Menyimpan...' : 'Simpan password', onPressed: _busy ? null : _save),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(TextEditingController c, String label) {
    return TextField(
      controller: c,
      obscureText: true,
      autocorrect: false,
      enableSuggestions: false,
      decoration: sakuInput(label),
    );
  }
}
