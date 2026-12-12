import 'package:flutter/material.dart';

// Warna dari src/app/globals.css dan halaman dashboard web.
const kPrimary = Color(0xFF007A5C);
const kPrimaryDark = Color(0xFF00664B);
const kMint = Color(0xFFE6F4EF);
const kBg = Color(0xFFF6F9F7);
const kGold = Color(0xFFF4C453);
const kExpense = Color(0xFFB91C1C);
const kText = Color(0xFF10261F);
const kMuted = Color(0xFF64748B);
const kOnHero = Color(0xFFD5F3E6); // teks sekunder di atas header hijau
const kGlass = Color(0x26FFFFFF); // panel tembus pandang di atas header hijau
const kExpenseBg = Color(0xFFFFF5F4);
const kDivider = Color(0xFFEEF2F0);

const kCard = BoxDecoration(color: Colors.white, borderRadius: BorderRadius.all(Radius.circular(16)));

ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: kPrimary),
    scaffoldBackgroundColor: kBg,
    // InkSparkle (bawaan Android 12+) memakai shader dan patah-patah di HP ringan.
    splashFactory: InkRipple.splashFactory,
  );
}
