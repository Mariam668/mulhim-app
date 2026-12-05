import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

/// نافذة سفلية بسيطة لعرض تفاصيل أي عنصر (صف عنوان/قيمة + ملاحظة + أزرار).
void showInfoSheet(
  BuildContext context, {
  required String title,
  required List<(String, String)> rows,
  String? note,
  List<Widget> Function(BuildContext sheetContext)? actionsBuilder,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => Container(
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 22),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 14),
              Text(title, style: GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              for (final r in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 100,
                        child: Text(r.$1, style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textMuted)),
                      ),
                      Expanded(
                        child: Text(r.$2, style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
              if (note != null) ...[
                const SizedBox(height: 4),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
                  child: Text(note, style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.primaryDark, height: 1.7)),
                ),
              ],
              const SizedBox(height: 14),
              if (actionsBuilder != null)
                ...actionsBuilder(sheetContext)
              else
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(onPressed: () => Navigator.pop(sheetContext), child: const Text('إغلاق')),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message, style: GoogleFonts.tajawal())));
}
