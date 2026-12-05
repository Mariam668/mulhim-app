import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/account_status_store.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';

/// أكبر حجم لصورة السجل التجاري (بالبايت)
const int kMaxCrBytes = 700 * 1024;

/// يفتح اختيار صورة السجل التجاري. يرجّع null إذا ألغت أو الصورة كبيرة.
Future<Uint8List?> pickCommercialRegImage(BuildContext context) async {
  final res = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
  if (res == null || res.files.isEmpty) return null;
  final bytes = res.files.single.bytes;
  if (bytes == null) return null;
  if (bytes.length > kMaxCrBytes) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('حجم الصورة أكبر من 700 كيلوبايت، اختاري صورة أصغر', style: GoogleFonts.tajawal()),
      ));
    }
    return null;
  }
  return bytes;
}

/// رسالة تمنع الإجراء إذا كانت الشركة غير معتمدة. ترجّع true إذا مسموح.
bool ensureApprovedCompany(BuildContext context) {
  if (accountStatus.isApproved) return true;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(
      accountStatus.isRejected
          ? 'تم رفض تسجيل شركتكم، عدّلوا الصورة وأعيدوا الإرسال أولًا'
          : 'غير مصرح لكم حاليًا، تُتاح هذه الصلاحية بعد قبول حساب الشركة',
      style: GoogleFonts.tajawal(),
    ),
  ));
  return false;
}

/// شريط حالة حساب الشركة: قيد المراجعة / مرفوض مع الأسباب وزر إعادة الإرسال
class AccountStatusBanner extends StatefulWidget {
  const AccountStatusBanner({super.key});

  @override
  State<AccountStatusBanner> createState() => _AccountStatusBannerState();
}

class _AccountStatusBannerState extends State<AccountStatusBanner> {
  bool _busy = false;

  Future<void> _resend() async {
    final bytes = await pickCommercialRegImage(context);
    if (bytes == null) return;
    setState(() => _busy = true);
    try {
      await AuthService.resubmitCompany(bytes);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('تم إرسال طلبكم للمراجعة من جديد', style: GoogleFonts.tajawal()),
      ));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AuthService.messageFor(e), style: GoogleFonts.tajawal())));
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: accountStatus,
      builder: (context, _) {
        if (accountStatus.isPending) {
          return _box(
            bg: AppColors.statusPendingBg,
            fg: AppColors.statusPending,
            icon: Icons.hourglass_top,
            title: 'حسابكم بانتظار المراجعة',
            body: 'نراجع السجل التجاري يدويًا، وتستغرق المراجعة عادةً يوم عمل واحد. '
                'لا يمكنكم استخدام أقسام المنصة إلا بعد قبول الحساب.',
          );
        }
        if (accountStatus.isRejected) {
          return _box(
            bg: AppColors.statusRejectedBg,
            fg: AppColors.statusRejected,
            icon: Icons.error_outline,
            title: 'تم رفض تسجيل شركتكم',
            body: accountStatus.rejectReasons.isEmpty
                ? 'عدّلوا بيانات السجل التجاري وأعيدوا الإرسال.'
                : 'الأسباب:\n${accountStatus.rejectReasons.map((r) => '• $r').join('\n')}',
            action: _busy
                ? const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)))
                : OutlinedButton.icon(
                    onPressed: _resend,
                    icon: const Icon(Icons.upload_file, size: 16),
                    label: Text('رفع صورة جديدة وإعادة الإرسال', style: GoogleFonts.tajawal(fontSize: 12)),
                  ),
          );
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _box({required Color bg, required Color fg, required IconData icon, required String title, required String body, Widget? action}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: 8),
          Expanded(child: Text(title, style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold, color: fg))),
        ]),
        const SizedBox(height: 6),
        Text(body, style: GoogleFonts.tajawal(fontSize: 11.5, height: 1.7, color: AppColors.textPrimary)),
        if (action != null) ...[const SizedBox(height: 8), action],
      ]),
    );
  }
}