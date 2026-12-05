import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import 'support_screen.dart';
import 'welcome_screen.dart';

/// شاشة الحساب الموقوف: تعرض سبب الإيقاف وتتيح خدمة العملاء لطلب المراجعة فقط.
class SuspendedScreen extends StatelessWidget {
  final String role;
  final String reason;
  const SuspendedScreen({super.key, required this.role, required this.reason});

  Future<void> _logout(BuildContext context) async {
    await AuthService.signOut();
    AuthService.suspendReason = null;
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (r) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(
              width: 84,
              height: 84,
              decoration: const BoxDecoration(color: AppColors.statusRejectedBg, shape: BoxShape.circle),
              child: const Icon(Icons.block, size: 44, color: AppColors.statusRejected),
            ),
            const SizedBox(height: 20),
            Text('تم إيقاف حسابك', style: GoogleFonts.tajawal(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('سبب الإيقاف', style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textMuted)),
                const SizedBox(height: 4),
                Text(reason, style: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
              ]),
            ),
            const SizedBox(height: 12),
            Text(
              'لا يمكنك استخدام باقي خدمات المنصة أثناء الإيقاف. يمكنك إرسال طلب مراجعة لقرار الإيقاف عبر خدمة العملاء.',
              textAlign: TextAlign.center,
              style: GoogleFonts.tajawal(fontSize: 13, color: AppColors.textSecondary, height: 1.6),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SupportScreen(role: role))),
                icon: const Icon(Icons.support_agent),
                label: Text('خدمة العملاء', style: GoogleFonts.tajawal(fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => _logout(context),
                child: Text('تسجيل الخروج', style: GoogleFonts.tajawal(fontWeight: FontWeight.bold)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}