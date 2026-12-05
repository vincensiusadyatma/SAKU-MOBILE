import 'finance.dart';

class TransactionItem {
  const TransactionItem({
    required this.id,
    required this.date,
    required this.amount,
    required this.note,
    required this.kind,
    required this.accountId,
    required this.accountName,
    required this.toAccountId,
    required this.toAccountName,
    required this.categoryId,
    required this.categoryName,
    required this.tags,
  });

  final int id;
  final DateTime date;
  final int amount;
  final String? note;
  final TxKind kind;
  final int accountId;
  final String accountName;
  final int? toAccountId;
  final String? toAccountName;
  final int? categoryId;
  final String? categoryName;
  final List<String> tags;

  factory TransactionItem.fromJson(Map<String, dynamic> j) => TransactionItem(
        id: j['id'] as int,
        date: DateTime.parse(j['date'] as String),
        amount: j['amount'] as int,
        note: j['note'] as String?,
        kind: TxKind.values.byName(j['kind'] as String),
        accountId: j['accountId'] as int,
        accountName: j['accountName'] as String,
        toAccountId: j['toAccountId'] as int?,
        toAccountName: j['toAccountName'] as String?,
        categoryId: j['categoryId'] as int?,
        categoryName: j['categoryName'] as String?,
        tags: (j['tags'] as List<dynamic>).cast<String>(),
      );

  // Sama dengan web: catatan dulu, lalu "Transfer" atau nama kategori.
  String get title {
    final n = note;
    if (n != null && n.isNotEmpty) return n;
    return kind == TxKind.transfer ? 'Transfer' : (categoryName ?? 'Transaksi');
  }

  String get subtitle =>
      '${shortDate(date)} · ${kind == TxKind.transfer ? '$accountName → $toAccountName' : accountName}';
}

class TransactionPage {
  const TransactionPage({
    required this.total,
    required this.page,
    required this.pages,
    required this.income,
    required this.expense,
    required this.items,
  });

  final int total;
  final int page;
  final int pages;
  final int income; // sesuai filter tanggal
  final int expense;
  final List<TransactionItem> items;

  factory TransactionPage.fromJson(Map<String, dynamic> j) => TransactionPage(
        total: j['total'] as int,
        page: j['page'] as int,
        pages: j['pages'] as int,
        income: j['income'] as int,
        expense: j['expense'] as int,
        items: [
          for (final i in (j['items'] as List<dynamic>).cast<Map<String, dynamic>>()) TransactionItem.fromJson(i),
        ],
      );
}

class AccountOption {
  const AccountOption({required this.id, required this.name});

  final int id;
  final String name;
}

class CategoryOption {
  const CategoryOption({required this.id, required this.name, required this.kind});

  final int id;
  final String name;
  final TxKind kind; // income atau expense
}

class FormOptions {
  const FormOptions({required this.accounts, required this.categories});

  final List<AccountOption> accounts;
  final List<CategoryOption> categories;

  factory FormOptions.fromJson(Map<String, dynamic> j) => FormOptions(
        accounts: [
          for (final a in (j['accounts'] as List<dynamic>).cast<Map<String, dynamic>>())
            AccountOption(id: a['id'] as int, name: a['name'] as String),
        ],
        categories: [
          for (final c in (j['categories'] as List<dynamic>).cast<Map<String, dynamic>>())
            CategoryOption(id: c['id'] as int, name: c['name'] as String, kind: TxKind.values.byName(c['type'] as String)),
        ],
      );
}

/// Isian form yang dikirim ke web. Web yang memeriksa ulang dan memastikan rekening dan kategori milik user.
class TransactionDraft {
  const TransactionDraft({
    required this.kind,
    required this.date,
    required this.amount,
    required this.accountId,
    this.categoryId,
    this.toAccountId,
    this.note = '',
    this.tags = '',
  });

  final TxKind kind;
  final DateTime date;
  final int amount;
  final int accountId;
  final int? categoryId;
  final int? toAccountId;
  final String note;
  final String tags; // dipisah koma, seperti di web

  Map<String, dynamic> toJson() => {
        'kind': kind.name,
        'date': isoDate(date),
        'amount': amount,
        'accountId': accountId,
        if (categoryId != null) 'categoryId': categoryId,
        if (toAccountId != null) 'toAccountId': toAccountId,
        'note': note,
        'tags': tags,
      };
}
