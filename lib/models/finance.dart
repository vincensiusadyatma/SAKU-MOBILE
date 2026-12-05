import 'package:flutter/material.dart';

enum AccountType { bank, cash, ewallet }

extension AccountTypeLabel on AccountType {
  String get label => switch (this) {
        AccountType.bank => 'Rekening bank',
        AccountType.cash => 'Tunai',
        AccountType.ewallet => 'E-wallet',
      };
}

class Account {
  const Account({required this.name, required this.type, required this.balance});

  final String name;
  final AccountType type;
  final int balance; // Rupiah
}

enum TxKind { income, expense, transfer }

class Transaction {
  const Transaction({required this.date, required this.title, required this.amount, required this.kind});

  final DateTime date;
  final String title;
  final int amount; // Rupiah
  final TxKind kind;
}

class Bill {
  const Bill({required this.title, required this.amount, required this.dueDate});

  final String title;
  final int amount; // Rupiah
  final DateTime dueDate; // hanya tanggal, jam 00:00
}

class CategorySpend {
  const CategorySpend({required this.name, required this.amount, required this.color});

  final String name;
  final int amount; // Rupiah
  final Color color;
}

// Sama seperti Intl id-ID di src/lib/format.ts: "Rp 1.234.000".
String rupiah(int value) {
  final digits = value.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write('.');
    buf.write(digits[i]);
  }
  return '${value < 0 ? '-' : ''}Rp $buf';
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

String shortDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

/// YYYY-MM-DD, format tanggal yang dipakai API web.
String isoDate(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

const _monthsLong = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

String monthLabelLong(DateTime d) => '${_monthsLong[d.month - 1]} ${d.year}';
