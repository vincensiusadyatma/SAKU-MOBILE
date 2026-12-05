// Nilai dibaca saat build dari env.json (lihat env.example.json), tidak ditulis di kode:
//   flutter run --dart-define-from-file=env.json
const apiBaseUrl = String.fromEnvironment('API_BASE_URL');
