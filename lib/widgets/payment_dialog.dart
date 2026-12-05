import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

/// نافذة بيانات البطاقة: لا يُحفظ من البطاقة إلا آخر 4 أرقام.
/// لو مُرّر ackText يظهر مربع إقرار لازم يُحدَّد قبل الدفع.
/// ترجّع آخر 4 أرقام عند التأكيد، أو null إذا ألغى المستخدم.
Future<String?> showCardDialog(
  BuildContext context, {
  required String title,
  required String amountText,
  String? extraNote,
  String? ackText,
}) async {
  final number = TextEditingController();
  final expiry = TextEditingController();
  final cvv = TextEditingController();
  String? error;
  bool acked = false;
  String digitsOf(String v) => v.replaceAll(RegExp(r'[^0-9]'), '');

  final ok = await showDialog<bool>(
    context: context,
    builder: (d) => StatefulBuilder(
      builder: (d, setS) {
        String? validate() {
          if (digitsOf(number.text).length != 16) return 'رقم البطاقة يجب أن يكون 16 رقمًا';
          final m = RegExp(r'^(\d{2})/(\d{2})$').firstMatch(expiry.text.trim());
          if (m == null) return 'اكتب تاريخ الانتهاء بصيغة 08/28';
          final month = int.parse(m.group(1)!);
          final year = 2000 + int.parse(m.group(2)!);
          if (month < 1 || month > 12) return 'الشهر غير صحيح';
          if (!DateTime(year, month + 1).isAfter(DateTime.now())) return 'البطاقة منتهية';
          if (digitsOf(cvv.text).length != 3) return 'رمز الأمان من 3 أرقام';
          if (ackText != null && !acked) return 'يجب الموافقة على الإقرار قبل الدفع';
          return null;
        }

        return AlertDialog(
          title: Text(title, style: GoogleFonts.tajawal(fontWeight: FontWeight.bold, fontSize: 15)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('المبلغ: $amountText', style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold)),
                if (extraNote != null && extraNote.isNotEmpty)
                  Text(extraNote, style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.statusPending)),
                if (ackText != null)
                  CheckboxListTile(
                    value: acked,
                    onChanged: (v) => setS(() => acked = v ?? false),
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(ackText, style: GoogleFonts.tajawal(fontSize: 11, height: 1.6)),
                  ),
                const SizedBox(height: 10),
                TextField(
                  controller: number,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(hintText: 'رقم البطاقة'),
                ),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(child: TextField(controller: expiry, keyboardType: TextInputType.datetime, decoration: const InputDecoration(hintText: 'MM/YY'))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: cvv, keyboardType: TextInputType.number, obscureText: true, decoration: const InputDecoration(hintText: 'CVV'))),
                ]),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(error!, style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.statusRejected)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('إلغاء')),
            TextButton(
              onPressed: () {
                final err = validate();
                if (err != null) {
                  setS(() => error = err);
                } else {
                  Navigator.pop(d, true);
                }
              },
              child: Text('ادفع $amountText'),
            ),
          ],
        );
      },
    ),
  );
  if (ok != true) return null;
  final digits = digitsOf(number.text);
  return digits.substring(digits.length - 4);
}