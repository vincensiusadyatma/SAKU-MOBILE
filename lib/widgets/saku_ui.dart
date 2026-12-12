import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/finance.dart';
import '../screens/login_screen.dart';
import '../services/auth_service.dart';
import '../theme.dart';

/// Ikon status bar terang untuk layar yang atasnya header hijau.
const kLightStatusBar = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
);

const kHeroGradient = LinearGradient(
  colors: [kPrimary, kPrimaryDark],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

/// Header hijau dengan lengkung bawah. Tombol kembali muncul kalau layar dibuka sebagai route.
class SakuHeader extends StatelessWidget {
  const SakuHeader({super.key, required this.title, this.subtitle, this.trailing, this.child});

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.canPop(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: kLightStatusBar,
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: kHeroGradient,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
        ),
        padding: EdgeInsets.fromLTRB(12, MediaQuery.paddingOf(context).top + 8, 12, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (canPop)
                  IconButton(
                    tooltip: 'Kembali',
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(left: canPop ? 0 : 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white),
                        ),
                        if (subtitle != null) Text(subtitle!, style: const TextStyle(fontSize: 13, color: kOnHero)),
                      ],
                    ),
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
            if (child != null) ...[const SizedBox(height: 12), child!],
          ],
        ),
      ),
    );
  }
}

/// Kartu putih dengan garis pemisah di antara baris.
class SakuGroup extends StatelessWidget {
  const SakuGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: kCard,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 66, color: kDivider),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Baris menu dengan ikon bulat. Dipakai di daftar pengaturan dan menu aksi sheet.
class SakuMenuTile extends StatelessWidget {
  const SakuMenuTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.danger = false,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;
  final bool danger;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final tone = danger ? kExpense : kPrimary;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: danger ? kExpenseBg : kMint, borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, size: 20, color: tone),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: danger ? kExpense : kText),
                  ),
                  if (subtitle != null) Text(subtitle!, style: const TextStyle(fontSize: 12, color: kMuted)),
                ],
              ),
            ),
            trailing ?? const Icon(Icons.chevron_right, color: kMuted),
          ],
        ),
      ),
    );
  }
}

/// Panel bawah untuk form dan menu aksi. [builder] mengisi isinya.
Future<T?> showSakuSheet<T>(BuildContext context, WidgetBuilder builder) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: EdgeInsets.fromLTRB(20, 12, 20, 24 + MediaQuery.paddingOf(sheetContext).bottom),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: const Color(0xFFD9E2DE), borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 16),
              builder(sheetContext),
            ],
          ),
        ),
      ),
    ),
  );
}

class SakuButton extends StatelessWidget {
  const SakuButton({super.key, required this.label, required this.onPressed, this.danger = false});

  final String label;
  final VoidCallback? onPressed;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: danger ? kExpense : kPrimary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        onPressed: onPressed,
        child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      ),
    );
  }
}

InputDecoration sakuInput(String label, {String? prefixText}) => InputDecoration(
  labelText: label,
  prefixText: prefixText,
  filled: true,
  fillColor: kBg,
  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: kPrimary, width: 1.5),
  ),
);

/// Angka rupiah tanpa "Rp ": 1234000 → "1.234.000".
String digitsOf(int value) => rupiah(value).substring(3);

/// "1.234.000" → 1234000. Teks kosong → 0.
int parseRupiah(String text) => int.tryParse(text.replaceAll(RegExp(r'\D'), '')) ?? 0;

class RupiahInputFormatter extends TextInputFormatter {
  const RupiahInputFormatter();

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return const TextEditingValue();
    if (digits.length > 10) return oldValue; // batas kolom database
    final text = digitsOf(int.parse(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

Widget sakuAmountField(TextEditingController controller, {String label = 'Jumlah'}) => TextField(
  controller: controller,
  keyboardType: TextInputType.number,
  inputFormatters: const [RupiahInputFormatter()],
  decoration: sakuInput(label, prefixText: 'Rp '),
);

class SakuDateField extends StatelessWidget {
  const SakuDateField({super.key, required this.label, required this.value, required this.onChanged});

  final String label;
  final DateTime value;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: value,
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
        );
        if (picked != null) onChanged(picked);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(color: kBg, borderRadius: BorderRadius.circular(14)),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 12, color: kMuted)),
                  Text(shortDate(value), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            const Icon(Icons.calendar_today_outlined, size: 18, color: kPrimary),
          ],
        ),
      ),
    );
  }
}

/// Pilihan satu dari daftar, tampil sebagai chip.
class SakuChoices<T> extends StatelessWidget {
  const SakuChoices({
    super.key,
    required this.items,
    required this.selected,
    required this.labelOf,
    required this.onChanged,
  });

  final List<T> items;
  final T? selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final item in items)
          ChoiceChip(
            label: Text(
              labelOf(item),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: item == selected ? Colors.white : kText,
              ),
            ),
            selected: item == selected,
            selectedColor: kPrimary,
            backgroundColor: kBg,
            showCheckmark: false,
            side: BorderSide.none,
            shape: const StadiumBorder(),
            onSelected: (_) => onChanged(item),
          ),
      ],
    );
  }
}

class SakuEmpty extends StatelessWidget {
  const SakuEmpty(this.text, {super.key, this.icon = Icons.inbox_outlined});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      child: Column(
        children: [
          Icon(icon, size: 44, color: kMuted),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(color: kMuted),
          ),
        ],
      ),
    );
  }
}

String sakuMessage(Object e) => e is ApiException ? e.message : 'Tidak bisa terhubung ke server.';

void sakuSnack(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// Jalankan aksi ke server. Sesi habis → kembali ke login. Gagal → snackbar berisi pesan server.
/// Mengembalikan true bila berhasil.
Future<bool> sakuRun(BuildContext context, Future<void> Function() action, {String? success}) async {
  try {
    await action();
    if (context.mounted && success != null) sakuSnack(context, success);
    return true;
  } on UnauthorizedException {
    if (context.mounted) returnToLogin(context);
  } catch (e) {
    if (context.mounted) sakuSnack(context, sakuMessage(e));
  }
  return false;
}

/// Tampilan saat muat data gagal: pesan dan tombol coba lagi.
Widget sakuError(Object error, VoidCallback retry) {
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            sakuMessage(error),
            textAlign: TextAlign.center,
            style: const TextStyle(color: kExpense),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: retry,
            style: FilledButton.styleFrom(backgroundColor: kPrimary),
            child: const Text('Coba lagi'),
          ),
        ],
      ),
    ),
  );
}

/// Dialog konfirmasi. True bila pengguna menekan tombol aksi.
Future<bool> sakuConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Batal')),
        TextButton(
          onPressed: () => Navigator.pop(dialog, true),
          style: TextButton.styleFrom(foregroundColor: kExpense),
          child: Text(action),
        ),
      ],
    ),
  );
  return ok == true;
}

void sakuOpen(BuildContext context, Widget screen) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
}

/// Muat satu daftar dari API saat layar dibuka: isi [loaded] atau [loadError]. Sesi habis kembali ke login.
/// Layar menyediakan [fetch] dan boleh memanggil [reload] (tarik untuk muat ulang, coba lagi).
mixin SakuLoader<W extends StatefulWidget, T> on State<W> {
  T? loaded;
  Object? loadError;

  Future<T> fetch();

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    setState(() => loadError = null);
    try {
      final data = await fetch();
      if (mounted) setState(() => loaded = data);
    } on UnauthorizedException {
      if (mounted) returnToLogin(context);
    } catch (e) {
      if (mounted) setState(() => loadError = e);
    }
  }
}
