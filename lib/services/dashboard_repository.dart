import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/finance.dart';
import '../theme.dart';
import 'auth_service.dart';

// Warna grafik sama dengan web (src/app/page.tsx): urutan pengeluaran terbesar, sisanya warna terakhir.
const _palette = [kPrimary, Color(0xFF00A57A), kGold, Color(0xFF86D4B5), Color(0xFF94A3B8)];

class DashboardData {
  const DashboardData({
    required this.periodLabel,
    required this.totalBalance,
    required this.accounts,
    required this.income,
    required this.expense,
    required this.spending,
    required this.unpaidBills,
    required this.recent,
    required this.insights,
  });

  final String periodLabel;
  final int totalBalance;
  final List<Account> accounts;
  final int income; // bulan ini
  final int expense; // bulan ini
  final List<CategorySpend> spending;
  final List<Bill> unpaidBills; // urut jatuh tempo
  final List<Transaction> recent;
  final List<String> insights;

  factory DashboardData.fromJson(Map<String, dynamic> json) {
    List<Map<String, dynamic>> list(String key) => (json[key] as List<dynamic>).cast<Map<String, dynamic>>();

    final spending = list('spending');
    return DashboardData(
      periodLabel: json['periodLabel'] as String,
      totalBalance: json['totalBalance'] as int,
      income: json['income'] as int,
      expense: json['expense'] as int,
      accounts: [
        for (final a in list('accounts'))
          Account(
            name: a['name'] as String,
            type: AccountType.values.byName(a['type'] as String),
            balance: a['balance'] as int,
          ),
      ],
      spending: [
        for (var i = 0; i < spending.length; i++)
          CategorySpend(
            name: spending[i]['name'] as String,
            amount: spending[i]['value'] as int,
            color: _palette[i < _palette.length ? i : _palette.length - 1],
          ),
      ],
      unpaidBills: [
        for (final b in list('unpaidBills'))
          Bill(
            title: b['title'] as String,
            amount: b['amount'] as int,
            dueDate: DateTime.parse(b['dueDate'] as String),
          ),
      ],
      recent: [
        for (final t in list('recent'))
          Transaction(
            date: DateTime.parse(t['date'] as String),
            title: t['title'] as String,
            amount: t['amount'] as int,
            kind: TxKind.values.byName(t['kind'] as String),
          ),
      ],
      insights: (json['insights'] as List<dynamic>).cast<String>(),
    );
  }
}

/// Ambil ringkasan dari web (GET /api/mobile/dashboard) dengan token hasil login.
Future<DashboardData> loadDashboard() async {
  final session = AuthService.current;
  if (session == null || !DateTime.now().isBefore(session.expiresAt)) throw const UnauthorizedException();

  final res = await http.get(
    Uri.parse('$apiBaseUrl/api/mobile/dashboard'),
    headers: {'Authorization': 'Bearer ${session.accessToken}'},
  );
  if (res.statusCode == 401) throw const UnauthorizedException();
  if (res.statusCode != 200) throw ApiException('Gagal mengambil data (${res.statusCode}).');
  return DashboardData.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
}
