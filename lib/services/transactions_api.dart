import '../models/finance.dart';
import '../models/transactions.dart';
import 'api_client.dart';

Future<TransactionPage> fetchTransactions({
  TxKind? kind,
  String query = '',
  DateTime? from,
  DateTime? to,
  int page = 1,
}) async {
  final json = await apiRequest('GET', '/api/mobile/transactions', query: {
    if (kind != null) 'kind': kind.name,
    if (query.isNotEmpty) 'q': query,
    if (from != null) 'dari': isoDate(from),
    if (to != null) 'sampai': isoDate(to),
    'page': '$page',
  });
  return TransactionPage.fromJson(json);
}

Future<FormOptions> fetchOptions() async {
  return FormOptions.fromJson(await apiRequest('GET', '/api/mobile/options'));
}

/// Buat transaksi baru, atau ubah yang ada kalau [id] diisi.
Future<void> saveTransaction(TransactionDraft draft, {int? id}) async {
  await apiRequest(
    id == null ? 'POST' : 'PUT',
    id == null ? '/api/mobile/transactions' : '/api/mobile/transactions/$id',
    body: draft.toJson(),
  );
}

Future<void> deleteTransaction(int id) async {
  await apiRequest('DELETE', '/api/mobile/transactions/$id');
}
