import '../models/finance.dart';
import '../models/planning.dart';
import '../services/auth_service.dart';
import 'api_client.dart';

// Budget
Future<BudgetMonth> fetchBudgets(String month) async =>
    BudgetMonth.fromJson(await apiRequest('GET', '/api/mobile/budgets', query: {'month': month}));

Future<void> createBudget({required int categoryId, required String month, required int limit}) =>
    apiRequest('POST', '/api/mobile/budgets', body: {'categoryId': categoryId, 'month': month, 'limitAmount': limit});

Future<void> updateBudget(int id, int limit) =>
    apiRequest('PUT', '/api/mobile/budgets/$id', body: {'limitAmount': limit});

Future<void> deleteBudget(int id) => apiRequest('DELETE', '/api/mobile/budgets/$id');

/// Salin batas bulan lalu. Mengembalikan jumlah batas yang benar-benar tersalin.
Future<int> copyBudgets(String month) async =>
    (await apiRequest('POST', '/api/mobile/budgets/copy', body: {'month': month}))['copied'] as int;

Future<void> spendFromBudget(int id, {required DateTime date, required int amount, required int accountId}) =>
    apiRequest(
      'POST',
      '/api/mobile/budgets/$id/spend',
      body: {'date': isoDate(date), 'amount': amount, 'accountId': accountId},
    );

// Tagihan
Future<BillList> fetchBills() async => BillList.fromJson(await apiRequest('GET', '/api/mobile/bills'));

Future<void> saveBill({int? id, required String title, required int amount, required DateTime dueDate}) {
  final body = {'title': title, 'amount': amount, 'dueDate': isoDate(dueDate)};
  return id == null
      ? apiRequest('POST', '/api/mobile/bills', body: body)
      : apiRequest('PUT', '/api/mobile/bills/$id', body: body);
}

Future<void> deleteBill(int id) => apiRequest('DELETE', '/api/mobile/bills/$id');

Future<void> payBill(int id, {required DateTime date, required int accountId, required int categoryId}) =>
    apiRequest(
      'POST',
      '/api/mobile/bills/$id/pay',
      body: {'date': isoDate(date), 'accountId': accountId, 'categoryId': categoryId},
    );

Future<void> unpayBill(int id) => apiRequest('POST', '/api/mobile/bills/$id/unpay');

// Rekening
Future<List<AccountItem>> fetchAccounts() async {
  final json = await apiRequest('GET', '/api/mobile/accounts');
  return [for (final a in (json['accounts'] as List<dynamic>).cast<Map<String, dynamic>>()) AccountItem.fromJson(a)];
}

Future<void> saveAccount({int? id, required String name, required int initialBalance, required AccountType type}) {
  final body = {'name': name, 'initialBalance': initialBalance, 'type': type.name};
  return id == null
      ? apiRequest('POST', '/api/mobile/accounts', body: body)
      : apiRequest('PUT', '/api/mobile/accounts/$id', body: body);
}

Future<void> deleteAccount(int id) => apiRequest('DELETE', '/api/mobile/accounts/$id');

// Kategori
Future<List<CategoryItem>> fetchCategories() async {
  final json = await apiRequest('GET', '/api/mobile/categories');
  return [for (final c in (json['categories'] as List<dynamic>).cast<Map<String, dynamic>>()) CategoryItem.fromJson(c)];
}

Future<void> createCategory({required String name, required TxKind kind}) =>
    apiRequest('POST', '/api/mobile/categories', body: {'name': name, 'type': kind.name});

Future<void> renameCategory(int id, String name) =>
    apiRequest('PUT', '/api/mobile/categories/$id', body: {'name': name});

Future<void> deleteCategory(int id) => apiRequest('DELETE', '/api/mobile/categories/$id');

// Transaksi berulang
Future<List<RecurringItem>> fetchRecurring() async {
  final json = await apiRequest('GET', '/api/mobile/recurring');
  return [for (final r in (json['recurring'] as List<dynamic>).cast<Map<String, dynamic>>()) RecurringItem.fromJson(r)];
}

Future<void> saveRecurring({
  int? id,
  required String note,
  required int amount,
  required int accountId,
  required int categoryId,
  required int dayOfMonth,
  required String startMonth,
}) {
  final body = {
    'note': note,
    'amount': amount,
    'accountId': accountId,
    'categoryId': categoryId,
    'dayOfMonth': dayOfMonth,
    'startMonth': startMonth,
  };
  return id == null
      ? apiRequest('POST', '/api/mobile/recurring', body: body)
      : apiRequest('PUT', '/api/mobile/recurring/$id', body: body);
}

Future<void> deleteRecurring(int id) => apiRequest('DELETE', '/api/mobile/recurring/$id');

// Tag
Future<List<TagItem>> fetchTags() async {
  final json = await apiRequest('GET', '/api/mobile/tags');
  return [for (final t in (json['tags'] as List<dynamic>).cast<Map<String, dynamic>>()) TagItem.fromJson(t)];
}

Future<void> renameTag(int id, String name) => apiRequest('PUT', '/api/mobile/tags/$id', body: {'name': name});

Future<void> deleteTag(int id) => apiRequest('DELETE', '/api/mobile/tags/$id');

// Password. Server mencabut semua sesi lain dan memberi token baru untuk perangkat ini.
Future<void> changePassword({
  required String currentPassword,
  required String newPassword,
  required String confirmPassword,
}) async {
  final json = await apiRequest(
    'POST',
    '/api/mobile/password',
    body: {'currentPassword': currentPassword, 'newPassword': newPassword, 'confirmPassword': confirmPassword},
  );
  final old = AuthService.current!;
  AuthService.current = AuthSession(
    accessToken: json['accessToken'] as String,
    expiresAt: DateTime.fromMillisecondsSinceEpoch((json['expiresAt'] as int) * 1000),
    userId: old.userId,
    username: old.username,
  );
}
