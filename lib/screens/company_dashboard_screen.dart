import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/access_request.dart';
import '../services/access_store.dart';
import '../services/challenges_store.dart';
import '../services/purchases_store.dart';
import '../services/current_user.dart';
import '../services/solutions_store.dart';
import '../theme/app_theme.dart';
import '../models/app_state.dart';
import '../widgets/account_status_banner.dart';
import '../services/account_status_store.dart';
import '../widgets/info_sheet.dart';
import '../widgets/notification_bell.dart';
import 'access_requests_screen.dart';
import 'challenge_creation_screen.dart';
import 'detail_screens.dart';
import 'marketplace_screen.dart';
import 'search_screen.dart';
import 'ranking_screen.dart';

class CompanyDashboardScreen extends StatelessWidget {
  const CompanyDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([appState, challengesStore, solutionsStore, accessStore, purchasesStore, accountStatus]),
      builder: (context, _) => _content(context),
    );
  }

  Widget _content(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: () {},
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(8)),
                    alignment: Alignment.center,
                    child: Text(CurrentUser.initials, style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary)),
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'بحث',
                  icon: const Icon(Icons.search, size: 22, color: AppColors.textSecondary),
                  onPressed: () {
                    if (!ensureApprovedCompany(context)) return;
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SearchScreen(isCompany: true)));
                  },
                ),
                const NotificationBell(isCompany: true),
              ],
            ),
            const SizedBox(height: 10),
            Text('مرحبًا بك 👋', style: GoogleFonts.tajawal(fontSize: 13, color: AppColors.textSecondary)),
            Text(CurrentUser.name, style: GoogleFonts.tajawal(fontSize: 19, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            const AccountStatusBanner(),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppColors.primary, AppColors.primaryDark]),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Icon(Icons.bolt, color: Colors.amber, size: 14),
                    const SizedBox(width: 6),
                    Text('مدعوم بالذكاء الاصطناعي', style: GoogleFonts.tajawal(fontSize: 10, color: Colors.white70)),
                  ]),
                  const SizedBox(height: 4),
                  Text('اكتشف أفضل المبتكرين وطوّر أعمالك', style: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
                  const SizedBox(height: 10),
                  Row(children: [
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.white), minimumSize: const Size(0, 34)),
                      onPressed: () {
                        if (!ensureApprovedCompany(context)) return;
                        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MarketplaceScreen(showBack: true)));
                      },
                      child: Text('استكشف الآن ←', style: GoogleFonts.tajawal(fontSize: 11, color: Colors.white)),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.white), minimumSize: const Size(0, 34)),
                      onPressed: () {
                        if (!ensureApprovedCompany(context)) return;
                        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RankingScreen()));
                      },
                      icon: const Icon(Icons.leaderboard_outlined, size: 14, color: Colors.white),
                      label: Text('ترتيب المبتكرين', style: GoogleFonts.tajawal(fontSize: 11, color: Colors.white)),
                    ),
                  ]),
                ],
              ),
            ),
            const SizedBox(height: 14),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.25,
              children: [
                _statCard('${solutionsStore.items.length}', 'الحلول', Icons.lightbulb_outline, AppColors.accentAmber, badge: 'مستلمة', onTap: () => _go(context, const SolutionsListScreen())),
                _statCard('${challengesStore.mine.length}', 'التحديات', Icons.flag_outlined, AppColors.accentPurple, badge: 'منشورة', onTap: () => _go(context, const MyChallengesScreen())),
                _statCard('${accessStore.items.length}', 'الطلبات', Icons.inbox_outlined, AppColors.accentBlue, badge: '${accessStore.pendingCount} معلّق', onTap: () => _openRequests(context)),
                _statCard('${purchasesStore.completed.length}', 'المشتريات', Icons.shopping_bag_outlined, AppColors.accentTeal, badge: '${purchasesStore.pendingCount} معلّق', onTap: () => _go(context, const PurchasesScreen())),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Text('🔔 طلبات الوصول المرسلة', style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(color: AppColors.statusRejectedBg, borderRadius: BorderRadius.circular(8)),
                      child: Text('${accessStore.pendingCount} معلّق', style: GoogleFonts.tajawal(fontSize: 9, color: AppColors.statusRejected)),
                    ),
                  ]),
                  const SizedBox(height: 10),
                  if (accessStore.items.isEmpty)
                    Text('ما أرسلت أي طلب وصول بعد', style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textMuted)),
                  for (int i = 0; i < accessStore.items.length && i < 2; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    InkWell(onTap: () => _openRequests(context), child: _requestRow(accessStore.items[i])),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('الحلول المقدّمة (حسب وقت الوصول)', style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold)),
              GestureDetector(
                onTap: () => _go(context, const SolutionsListScreen()),
                child: Text('عرض الكل', style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.primary)),
              ),
            ]),
            const SizedBox(height: 10),
            if (solutionsStore.items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text('لم يصل أي حل بعد', style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textMuted)),
              ),
            for (int i = 0; i < solutionsStore.items.length && i < 3; i++)
              Padding(padding: const EdgeInsets.only(bottom: 8), child: SolutionTile(order: i + 1, item: solutionsStore.items[i])),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  if (!ensureApprovedCompany(context)) return;
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ChallengeCreationScreen()));
                },
                child: const Text('+ تحدي جديد'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statCard(String value, String label, IconData icon, AccentPair a, {required String badge, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Colors.white, a.bg],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: a.fg.withOpacity(0.15)),
        boxShadow: [
          BoxShadow(color: a.fg.withOpacity(0.10), blurRadius: 14, offset: const Offset(0, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: a.fg, borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, size: 20, color: Colors.white),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: AppColors.statusApprovedBg, borderRadius: BorderRadius.circular(10)),
              child: Text(badge, style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.statusApproved)),
            ),
          ]),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value, style: GoogleFonts.tajawal(fontSize: 34, height: 1.1, fontWeight: FontWeight.w800, color: a.fg)),
            Text(label, style: GoogleFonts.tajawal(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
          ]),
        ],
      ),
    ),
    );
  }

  Widget _requestRow(AccessRequest r) {
    final (bg, fg, label) = r.status == RequestStatus.approved
        ? (AppColors.statusApprovedBg, AppColors.statusApproved, 'موافقة')
        : r.status == RequestStatus.rejected
            ? (AppColors.statusRejectedBg, AppColors.statusRejected, 'مرفوض')
            : (AppColors.statusPendingBg, AppColors.statusPending, 'معلّق');
    return Row(
      children: [
        CircleAvatar(radius: 14, backgroundColor: AppColors.primaryLight, child: Text(r.innovatorInitials, style: const TextStyle(fontSize: 11, color: AppColors.primary))),
        const SizedBox(width: 8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r.innovatorName, style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.bold)),
            Text(r.solutionTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.tajawal(fontSize: 10, color: AppColors.textMuted)),
          ]),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
          child: Text(label, style: GoogleFonts.tajawal(fontSize: 9, color: fg)),
        ),
      ],
    );
  }

  /// يفتح الشاشة فقط لو حساب الشركة معتمد، وإلا تظهر رسالة "غير مصرح"
  void _go(BuildContext context, Widget screen) {
    if (!ensureApprovedCompany(context)) return;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  void _openRequests(BuildContext context) {
    if (!ensureApprovedCompany(context)) return;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AccessRequestsScreen(isCompany: true, showBack: true)));
  }
}