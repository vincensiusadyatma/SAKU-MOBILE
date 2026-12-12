import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'config.dart';
import 'screens/login_screen.dart';
import 'theme.dart';

void main() {
  // Build rilis wajib HTTPS; debug boleh HTTP untuk server lokal.
  if (kReleaseMode && !apiBaseUrl.startsWith('https://')) {
    throw StateError('API_BASE_URL harus https:// pada build rilis.');
  }
  runApp(const SakuApp());
}

class SakuApp extends StatelessWidget {
  const SakuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Saku',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const LoginScreen(),
    );
  }
}
