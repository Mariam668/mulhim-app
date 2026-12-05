import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/account_status_store.dart';
import '../services/auth_service.dart';
import '../services/challenges_store.dart';
import '../services/purchases_store.dart';
import '../services/current_user.dart';
import '../services/solutions_store.dart';
import '../theme/app_theme.dart';
import '../widgets/info_sheet.dart';
import 'detail_screens.dart';
import 'notifications_screen.dart';
import 'support_screen.dart';
import 'welcome_screen.dart';

/// أكبر حجم لشعار الشركة (بالبايت)
const int kMaxLogoBytes = 200 * 1024;

class CompanyProfileScreen extends StatelessWidget {
  const CompanyProfileScreen({super.key});

  /// اختيار صورة الشعار وحفظها في حساب الشركة (تظهر في الملف فورًا)
  Future<void> _pickLogo(BuildContext context) async {
    final res = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
    if (res == null || res.files.isEmpty) return;
    final bytes = res.files.single.bytes;
    if (bytes == null) return;
    if (bytes.length > kMaxLogoBytes) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('حجم الشعار أكبر من 200 كيلوبايت، اختاري صورة أصغر', style: GoogleFonts.tajawal())));
      }
      return;
    }
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).update({'logo': base64Encode(bytes)});
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم تحديث شعار الشركة', style: GoogleFonts.tajawal())));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AuthService.messageFor(e), style: GoogleFonts.tajawal())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([challengesStore, solutionsStore, purchasesStore, accountStatus]),
      builder: (context, _) => _content(context),
    );
  }

  Widget _content(BuildContext context) {
    final email = FirebaseAuth.instance.currentUser?.email ?? '—';
    final cc = AppColors.companyColor(CurrentUser.name);
    final logoBytes = accountStatus.logo.isEmpty ? null : base64Decode(accountStatus.logo);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Align(alignment: Alignment.centerRight, child: Text('ملف الشركة', style: GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.bold))),
            const SizedBox(height: 16),
            Center(
              child: Column(
                children: [
                  GestureDetector(
                    onTap: () => _pickLogo(context),
                    child: Stack(clipBehavior: Clip.none, children: [
                      Container(
                        width: 80,
                        height: 80,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(color: cc.bg, borderRadius: BorderRadius.circular(20)),
                        alignment: Alignment.center,
                        child: logoBytes != null
                            ? Image.memory(logoBytes, width: 80, height: 80, fit: BoxFit.cover)
                            : Text(CurrentUser.initials, style: GoogleFonts.tajawal(fontSize: 20, fontWeight: FontWeight.bold, color: cc.fg)),
                      ),
                      Positioned(
                        bottom: -4,
                        left: -4,
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
                          child: const Icon(Icons.camera_alt, size: 13, color: Colors.white),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 10),
                  Text(CurrentUser.name, style: GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.w800)),
                  TextButton(
                    onPressed: () => _pickLogo(context),
                    child: Text(logoBytes == null ? 'إضافة شعار الشركة' : 'تغيير الشعار', style: GoogleFonts.tajawal(fontSize: 11)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _Stat(value: '${purchasesStore.completed.length}', label: 'المشتريات', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PurchasesScreen()))),
                  _Stat(value: '${solutionsStore.items.length}', label: 'الحلول', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SolutionsListScreen()))),
                  _Stat(value: '${challengesStore.mine.length}', label: 'التحديات', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MyChallengesScreen()))),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text('إعدادات الحساب', style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            _settingTile(context, Icons.mail_outline, 'معلومات التواصل', 'البريد الإلكتروني، رقم الهاتف',
                () => showInfoSheet(context, title: 'معلومات التواصل', rows: [('البريد الإلكتروني', email)])),
            _settingTile(context, Icons.settings_outlined, 'إعدادات الشركة', 'إدارة الحساب والتوثيق',
                () => showInfoSheet(context, title: 'إعدادات الشركة', rows: [('اسم الشركة', CurrentUser.name)])),
            _settingTile(context, Icons.account_balance_wallet_outlined, 'المحفظة المالية', 'الرصيد، الفواتير، البطاقات',
                () => showInfoSheet(context, title: 'المحفظة المالية', rows: [('المشتريات المكتملة', '${purchasesStore.completed.length}')], note: 'تُسجَّل كل عملية شراء برقم مرجعي وختم زمني.')),
            _settingTile(context, Icons.lock_outline, 'الخصوصية والأمان', 'كلمة المرور، التحكم في الوصول',
                () => showInfoSheet(context, title: 'الخصوصية والأمان', rows: const [('كلمة المرور', '••••••••'), ('التحكم في الوصول', 'مفتاح مزدوج لكل ملف')], note: 'كل وصول للملفات يُسجَّل في سجل الوصول (Access Log).')),
            _settingTile(context, Icons.notifications_outlined, 'الإشعارات', 'تخصيص التنبيهات والتحديثات',
                () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationsScreen(isCompany: true)))),
            _settingTile(context, Icons.support_agent, 'خدمة العملاء', 'أرسل مشكلة أو استفسارًا وتابع رد الإدارة',
                () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SupportScreen(role: 'company')))),
            const SizedBox(height: 10),
            _settingTile(context, Icons.logout, 'تسجيل الخروج', 'الخروج من الحساب الحالي', () => _logout(context), danger: true),
          ],
        ),
      ),
    );
  }

  Future<void> _logout(BuildContext context) async {
    await AuthService.signOut();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const WelcomeScreen()), (r) => false);
  }

  Widget _settingTile(BuildContext context, IconData icon, String title, String subtitle, VoidCallback onTap, {bool danger = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: danger ? AppColors.statusRejectedBg : AppColors.primaryLight, borderRadius: BorderRadius.circular(10)),
            alignment: Alignment.center,
            child: Icon(icon, size: 16, color: danger ? AppColors.statusRejected : AppColors.primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold, color: danger ? AppColors.statusRejected : AppColors.textPrimary)),
                Text(subtitle, style: GoogleFonts.tajawal(fontSize: 10, color: AppColors.textMuted)),
              ],
            ),
          ),
          const Icon(Icons.chevron_left, size: 18, color: AppColors.textMuted),
        ],
      ),
    ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String value, label;
  final VoidCallback? onTap;
  const _Stat({required this.value, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Column(children: [
          Text(value, style: GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primary)),
          Text(label, style: GoogleFonts.tajawal(fontSize: 10, color: AppColors.textMuted)),
        ]),
      ),
    );
  }
}