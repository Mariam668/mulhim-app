import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_service.dart';
import '../services/challenges_store.dart';
import '../services/current_user.dart';
import '../services/ranking_store.dart';
import '../services/solutions_store.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../theme/app_theme.dart';
import '../widgets/info_sheet.dart';
import '../widgets/notification_bell.dart';
import 'balance_screen.dart';
import 'my_ideas_screen.dart';
import 'notifications_screen.dart';
import 'support_screen.dart';
import 'welcome_screen.dart';

class InnovatorProfileScreen extends StatelessWidget {
  const InnovatorProfileScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    await AuthService.signOut();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const WelcomeScreen()), (r) => false);
  }

  Widget _tile(BuildContext context, IconData icon, String title, String subtitle, VoidCallback onTap, {bool danger = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(color: danger ? AppColors.statusRejectedBg : AppColors.primaryLight, borderRadius: BorderRadius.circular(10)),
                alignment: Alignment.center,
                child: Icon(icon, size: 16, color: danger ? AppColors.statusRejected : AppColors.primary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold, color: danger ? AppColors.statusRejected : AppColors.textPrimary)),
                  Text(subtitle, style: GoogleFonts.tajawal(fontSize: 10, color: AppColors.textMuted)),
                ]),
              ),
              const Icon(Icons.chevron_left, size: 18, color: AppColors.textMuted),
            ]),
          ),
        ),
      ),
    );
  }

  /// الشارات الرقمية وشهادات التنفيذ التي حصل عليها المبتكر
  List<Widget> _rewardsSection() {
    final badges = solutionsStore.items.where((s) => s.badgeNo.isNotEmpty).toList();
    final certs = solutionsStore.items.where((s) => s.certificateNo.isNotEmpty).toList();
    Widget item(IconData icon, String title, String code) => Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            Icon(icon, size: 22, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
                SelectableText(code, style: GoogleFonts.tajawal(fontSize: 10, color: AppColors.textSecondary)),
              ]),
            ),
          ]),
        );
    return [
      Text('الشارات والشهادات', style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      if (badges.isEmpty && certs.isEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text('تحصل على شارة عند قبول حلك، وعلى شهادة عند تنفيذه داخل الشركة',
              style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textMuted)),
        ),
      for (final s in badges) item(Icons.verified, 'شارة: ${s.title}', s.badgeNo),
      for (final s in certs) item(Icons.workspace_premium, 'شهادة تنفيذ: ${s.title}', s.certificateNo),
      const SizedBox(height: 8),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([rankingStore, solutionsStore, challengesStore]),
      builder: (context, _) => _content(context),
    );
  }

  Widget _content(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final points = rankingStore.pointsOf(uid);
    final rank = rankingStore.rankOf(uid);
    final total = solutionsStore.items.length;
    final accepted = solutionsStore.items.where((s) => s.status == 'accepted').length;
    final rejected = solutionsStore.items.where((s) => s.status == 'rejected').length;
    final pending = total - accepted - rejected;
    final interests = challengesStore.interests;
    final skills = challengesStore.skills;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Align(alignment: Alignment.centerLeft, child: const NotificationBell(isCompany: false)),
            Center(
              child: Column(
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: const BoxDecoration(gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark]), shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: Text(CurrentUser.initials, style: GoogleFonts.tajawal(fontSize: 22, color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 10),
                  Text(CurrentUser.name, style: GoogleFonts.tajawal(fontSize: 17, fontWeight: FontWeight.w800)),
                  Text('مبتكر في مُلهم', style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary)),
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
                  _StatItem(
                    value: '$total',
                    label: 'الحلول',
                    onTap: () => showInfoSheet(context, title: 'حلولي', rows: [('إجمالي الحلول', '$total'), ('قيد المراجعة', '$pending'), ('مقبولة', '$accepted'), ('مرفوضة', '$rejected')]),
                  ),
                  _StatItem(
                    value: '$accepted',
                    label: 'المقبولة',
                    onTap: () => showInfoSheet(context, title: 'الحلول المقبولة', rows: [('حلول مقبولة', '$accepted')], note: 'تحصل على نقاط التحدي وشارة رقمية عند قبول الشركة لحلك.'),
                  ),
                  _StatItem(value: rank == null ? '—' : '#$rank', label: 'الترتيب',
                      onTap: () => showInfoSheet(
                        context,
                        title: 'ترتيبك',
                        rows: [('ترتيبك بين المبتكرين', rank == null ? '—' : 'رقم $rank'), ('إجمالي النقاط', '$points')],
                        note: 'يظهر لك ترتيبك أنت فقط، أما قائمة الترتيب الكاملة فتراها الشركات.',
                      )),
                  _StatItem(
                    value: '$points',
                    label: 'النقاط',
                    onTap: () => showInfoSheet(
                      context,
                      title: 'النقاط',
                      rows: [('إجمالي النقاط', '$points'), ('الترتيب بين المبتكرين', rank == null ? '—' : 'رقم $rank')],
                      note: 'تحصل على نقاط التحدي عند القبول، ونقاط تقدير ثابتة على كل حل غير مختار، وعلى أساس النقاط يُحسب الترتيب.',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text('الاهتمامات', style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            if (interests.isEmpty)
              Text('لم تختر اهتمامات بعد', style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textMuted))
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: interests
                    .map((s) => Chip(
                          label: Text(s, style: GoogleFonts.tajawal(fontSize: 11)),
                          backgroundColor: AppColors.surface,
                          side: BorderSide.none,
                        ))
                    .toList(),
              ),
            const SizedBox(height: 16),
            Text('المهارات', style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            if (skills.isEmpty)
              Text('لم تحدد مهارات بعد', style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textMuted))
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: skills
                    .map((s) => Chip(
                          label: Text(s, style: GoogleFonts.tajawal(fontSize: 11)),
                          backgroundColor: AppColors.surface,
                          side: BorderSide.none,
                        ))
                    .toList(),
              ),
            const SizedBox(height: 16),
            ..._rewardsSection(),
            Text('الحساب', style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            _tile(context, Icons.account_balance_wallet_outlined, 'الرصيد', 'رصيدك من مبيعات الأفكار والمكافآت',
                () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BalanceScreen()))),
            _tile(context, Icons.lightbulb_outline, 'أفكاري في السوق', 'انشر فكرة وتابع طلبات الشراء',
                () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MyIdeasScreen()))),
            _tile(context, Icons.notifications_outlined, 'الإشعارات', 'طلبات الوصول ونتائج حلولك',
                () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationsScreen(isCompany: false)))),
            _tile(context, Icons.support_agent, 'خدمة العملاء', 'أرسل مشكلة أو استفسارًا وتابع رد الإدارة',
                () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SupportScreen(role: 'innovator')))),
            _tile(context, Icons.lock_outline, 'الخصوصية والأمان', 'كلمة المرور، التحكم في الوصول',
                () => showInfoSheet(context, title: 'الخصوصية والأمان', rows: const [('كلمة المرور', '••••••••'), ('التحكم في الوصول', 'موافقة صريحة لكل طلب')], note: 'لا تُشارك ملفاتك أو تفاصيل أفكارك مع أي شركة إلا بموافقتك.')),
            _tile(context, Icons.logout, 'تسجيل الخروج', 'الخروج من الحساب الحالي', () => _logout(context), danger: true),
          ],
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String value, label;
  final VoidCallback? onTap;
  const _StatItem({required this.value, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          children: [
            Text(value, style: GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primary)),
            Text(label, style: GoogleFonts.tajawal(fontSize: 10, color: AppColors.textMuted)),
          ],
        ),
      ),
    );
  }
}