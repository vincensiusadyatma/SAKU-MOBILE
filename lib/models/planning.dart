import 'finance.dart';

// Model untuk budget, tagihan, rekening, kategori, transaksi berulang, dan tag. Bentuk JSON dari /api/mobile/*.

/// "2026-12" untuk bulan Desember 2026.
String monthKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}';

DateTime _day(Object? v) => DateTime.parse(v as String);

class BudgetItem {
  const BudgetItem({
    required this.id,
    required this.categoryId,
    required this.categoryName,
    required this.limitAmount,
    required this.spent,
  });

  final int id;
  final int categoryId;
  final String categoryName;
  final int limitAmount;
  final int spent;

  int get remaining => limitAmount - spent;
  double get ratio => limitAmount == 0 ? 0 : spent / limitAmount;

  factory BudgetItem.fromJson(Map<String, dynamic> j) => BudgetItem(
        id: j['id'] as int,
        categoryId: j['categoryId'] as int,
        categoryName: j['categoryName'] as String,
        limitAmount: j['limitAmount'] as int,
        spent: j['spent'] as int,
      );
}

class BudgetMonth {
  const BudgetMonth({
    required this.month,
    required this.monthLabel,
    required this.budgets,
    required this.available,
    required this.prevCount,
  });

  final String month;
  final String monthLabel;
  final List<BudgetItem> budgets;
  final List<({int id, String name})> available; // kategori pengeluaran yang belum punya batas
  final int prevCount; // jumlah batas di bulan sebelumnya

  factory BudgetMonth.fromJson(Map<String, dynamic> j) => BudgetMonth(
        month: j['month'] as String,
        monthLabel: j['monthLabel'] as String,
        budgets: [for (final b in (j['budgets'] as List<dynamic>).cast<Map<String, dynamic>>()) BudgetItem.fromJson(b)],
        available: [
          for (final c in (j['available'] as List<dynamic>).cast<Map<String, dynamic>>())
            (id: c['id'] as int, name: c['name'] as String),
        ],
        prevCount: j['prevCount'] as int,
      );
}

class BillItem {
  const BillItem({required this.id, required this.title, required this.amount, required this.dueDate, this.paidOn});

  final int id;
  final String title;
  final int amount;
  final DateTime dueDate;
  final DateTime? paidOn;

  bool get isPaid => paidOn != null;

  factory BillItem.fromJson(Map<String, dynamic> j) => BillItem(
        id: j['id'] as int,
        title: j['title'] as String,
        amount: j['amount'] as int,
        dueDate: _day(j['dueDate']),
        paidOn: j['paidOn'] == null ? null : _day(j['paidOn']),
      );
}

class BillList {
  const BillList({required this.unpaid, required this.paid});

  final List<BillItem> unpaid;
  final List<BillItem> paid;

  factory BillList.fromJson(Map<String, dynamic> j) => BillList(
        unpaid: [for (final b in (j['unpaid'] as List<dynamic>).cast<Map<String, dynamic>>()) BillItem.fromJson(b)],
        paid: [for (final b in (j['paid'] as List<dynamic>).cast<Map<String, dynamic>>()) BillItem.fromJson(b)],
      );
}

class AccountItem {
  const AccountItem({
    required this.id,
    required this.name,
    required this.type,
    required this.initialBalance,
    required this.balance,
  });

  final int id;
  final String name;
  final AccountType type;
  final int initialBalance;
  final int balance;

  factory AccountItem.fromJson(Map<String, dynamic> j) => AccountItem(
        id: j['id'] as int,
        name: j['name'] as String,
        type: AccountType.values.byName(j['type'] as String),
        initialBalance: j['initialBalance'] as int,
        balance: j['balance'] as int,
      );
}

class CategoryItem {
  const CategoryItem({required this.id, required this.name, required this.kind});

  final int id;
  final String name;
  final TxKind kind; // income atau expense

  factory CategoryItem.fromJson(Map<String, dynamic> j) => CategoryItem(
        id: j['id'] as int,
        name: j['name'] as String,
        kind: TxKind.values.byName(j['type'] as String),
      );
}

class RecurringItem {
  const RecurringItem({
    required this.id,
    required this.note,
    required this.amount,
    required this.accountId,
    required this.categoryId,
    required this.dayOfMonth,
    required this.startMonth,
    required this.categoryName,
    required this.kind,
    required this.accountName,
  });

  final int id;
  final String note;
  final int amount;
  final int accountId;
  final int categoryId;
  final int dayOfMonth;
  final String startMonth; // YYYY-MM
  final String categoryName;
  final TxKind kind;
  final String accountName;

  factory RecurringItem.fromJson(Map<String, dynamic> j) => RecurringItem(
        id: j['id'] as int,
        note: j['note'] as String,
        amount: j['amount'] as int,
        accountId: j['accountId'] as int,
        categoryId: j['categoryId'] as int,
        dayOfMonth: j['dayOfMonth'] as int,
        startMonth: j['startMonth'] as String,
        categoryName: j['categoryName'] as String,
        kind: TxKind.values.byName(j['categoryType'] as String),
        accountName: j['accountName'] as String,
      );
}

class TagItem {
  const TagItem({required this.id, required this.name, required this.uses});

  final int id;
  final String name;
  final int uses;

  factory TagItem.fromJson(Map<String, dynamic> j) => TagItem(
        id: j['id'] as int,
        name: j['name'] as String,
        uses: (j['uses'] as num).toInt(),
      );
}
