import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../services/auth_service.dart';
import '../theme.dart';
import 'home_screen.dart';

const _welcomeBg = Color(0xFF00805F);
const _welcomeFooter = Color(0xFFD3EFE4);
const _errorBg = Color(0xFFFEF2F2);

/// Keluar: cabut token, lalu kosongkan tumpukan layar dan tampilkan login. Juga dipakai saat sesi berakhir.
void returnToLogin(BuildContext context) {
  unawaited(AuthService.signOut());
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
    (_) => false,
  );
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _auth = AuthService();
  final _username = TextEditingController();
  final _password = TextEditingController();

  bool _started = false; // false: layar sambutan, true: form masuk
  bool _showPassword = false;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_username.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'Lengkapi semua kolom.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    LoginResult result;
    try {
      result = await _auth.login(username: _username.text.trim().toLowerCase(), password: _password.text);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Tidak bisa terhubung ke server.';
      });
      return;
    }
    if (!mounted) return;

    if (result.ok) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => HomeScreen(username: result.session!.username)),
      );
      return;
    }

    setState(() {
      _loading = false;
      _error = result.error;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _started ? _buildForm() : _buildWelcome(context),
    );
  }

  Widget _buildWelcome(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ColoredBox(
            color: _welcomeBg,
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  const SizedBox(height: 40),
                  const Text(
                    'Saku',
                    style: TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w700),
                  ),
                  Expanded(
                    child: Center(
                      child: SizedBox(
                        width: MediaQuery.sizeOf(context).width * 0.7,
                        child: AspectRatio(
                          aspectRatio: 390 / 300,
                          child: SvgPicture.asset('assets/images/splash_art.svg'),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        ColoredBox(
          color: _welcomeFooter,
          child: Padding(
            padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + MediaQuery.paddingOf(context).bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Catat pemasukan dan pengeluaran pribadi Anda.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF16483A), fontSize: 14),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    onPressed: () => setState(() => _started = true),
                    style: FilledButton.styleFrom(backgroundColor: kPrimary),
                    child: const Text('Masuk ke Saku'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildForm() {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                tooltip: 'Kembali',
                onPressed: () => setState(() => _started = false),
                icon: const Icon(Icons.arrow_back, color: kText),
              ),
            ),
            const Text(
              'Saku',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: kPrimary),
            ),
            const SizedBox(height: 8),
            const Text(
              'Masuk ke Saku',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: kText),
            ),
            const SizedBox(height: 24),
            _label('Username'),
            TextField(
              controller: _username,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              enableSuggestions: false,
              decoration: _inputDecoration('Masukkan username'),
            ),
            const SizedBox(height: 16),
            _label('Password'),
            TextField(
              controller: _password,
              obscureText: !_showPassword,
              autocorrect: false,
              enableSuggestions: false,
              inputFormatters: [LengthLimitingTextInputFormatter(128)],
              onSubmitted: (_) => _loading ? null : _submit(),
              decoration: _inputDecoration('Masukkan password').copyWith(
                suffixIcon: IconButton(
                  tooltip: 'Tampilkan password',
                  onPressed: () => setState(() => _showPassword = !_showPassword),
                  icon: Icon(
                    _showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    color: kMuted,
                  ),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: _errorBg, borderRadius: BorderRadius.circular(12)),
                child: Text(_error!, style: const TextStyle(color: kExpense, fontSize: 13)),
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: _loading ? null : _submit,
                style: FilledButton.styleFrom(backgroundColor: kPrimary),
                child: _loading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Masuk'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF1D3A31)),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
    );
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(borderSide: const BorderSide(color: kPrimary, width: 2)),
    );
  }
}
