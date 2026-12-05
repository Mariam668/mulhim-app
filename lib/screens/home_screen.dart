import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/app_state.dart';
import '../services/access_store.dart';
import '../services/challenges_store.dart';
import '../services/companies_store.dart';
import '../services/ideas_store.dart';
import '../services/messages_store.dart';
import '../services/purchases_store.dart';
import '../services/ranking_store.dart';
import '../services/current_user.dart';
import '../services/solutions_store.dart';
import '../services/account_status_store.dart';
import '../widgets/account_status_banner.dart';
import '../theme/app_theme.dart';
import '../widgets/mulhim_logo.dart';
import '../widgets/notification_bell.dart';
import '../widgets/challenge_card.dart';
import '../models/app_data.dart';
import 'detail_screens.dart';
import 'solution_submission_screen.dart';
import 'access_requests_screen.dart';
import 'innovations_screen.dart';
import 'innovator_profile_screen.dart';
import 'marketplace_screen.dart';
import 'messages_screen.dart';
import 'search_screen.dart';
import 'company_dashboard_screen.dart';
import 'company_profile_screen.dart';

class HomeScreen extends StatefulWidget {
  final bool isCompany;
  const HomeScreen({super.key, required this.isCompany});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    challengesStore.start();
    solutionsStore.start();
    accessStore.start();
    appState.start();
    rankingStore.start();
    companiesStore.start();
    ideasStore.start();
    purchasesStore.start();
    messagesStore.start();
  }

  @override
  Widget build(BuildContext context) {
    final tabs = widget.isCompany
        ? [
            const CompanyDashboardScreen(),
            const MarketplaceScreen(),
            const AccessRequestsScreen(isCompany: true),
            const MessagesScreen(),
            const CompanyProfileScreen(),
          ]
        : [
            const _InnovatorHomeTab(),
            const SolutionSubmissionScreen(),
            const AccessRequestsScreen(isCompany: false),
            const MessagesScreen(),
            const InnovatorProfileScreen(),
          ];

    final destinations = widget.isCompany
        ? const [
            NavigationDestination(
                icon: Icon(Icons.home_outlined), label: 'الرئيسية'),
            NavigationDestination(
                icon: Icon(Icons.storefront_outlined), label: 'السوق'),
            NavigationDestination(
                icon: Icon(Icons.inbox_outlined), label: 'الطلبات'),
            NavigationDestination(
                icon: Icon(Icons.chat_bubble_outline), label: 'الرسائل'),
            NavigationDestination(
                icon: Icon(Icons.business_outlined), label: 'الحساب'),
          ]
        : const [
            NavigationDestination(
                icon: Icon(Icons.home_outlined), label: 'الرئيسية'),
            NavigationDestination(
                icon: Icon(Icons.add_circle_outline), label: 'إضافة حل'),
            NavigationDestination(
                icon: Icon(Icons.inbox_outlined), label: 'الطلبات'),
            NavigationDestination(
                icon: Icon(Icons.chat_bubble_outline), label: 'الرسائل'),
            NavigationDestination(
                icon: Icon(Icons.person_outline), label: 'الحساب'),
          ];

    return Scaffold(
      body: IndexedStack(index: _index, children: tabs),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) {
          // الشركة غير المعتمدة: السوق والطلبات والرسائل غير متاحة (الرئيسية والحساب متاحان)
          if (widget.isCompany &&
              (i == 1 || i == 2 || i == 3) &&
              !accountStatus.isApproved) {
            ensureApprovedCompany(context);
            return;
          }
          setState(() => _index = i);
        },
        destinations: destinations,
      ),
    );
  }
}

class _InnovatorHomeTab extends StatefulWidget {
  const _InnovatorHomeTab();

  @override
  State<_InnovatorHomeTab> createState() => _InnovatorHomeTabState();
}

class _InnovatorHomeTabState extends State<_InnovatorHomeTab> {
  String _query = '';

  void _openAll() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const ChallengesListScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([challengesStore, companiesStore]),
      builder: (context, _) => _content(context),
    );
  }

  Widget _content(BuildContext context) {
    final q = _query.trim();
    final searching = q.isNotEmpty;
    final foundChallenges = kChallenges
        .where((c) =>
            c.title.contains(q) ||
            c.company.toLowerCase().contains(q.toLowerCase()) ||
            c.category.contains(q))
        .toList();
    final foundCompanies = companiesStore.all
        .where((c) =>
            c.name.toLowerCase().contains(q.toLowerCase()) ||
            c.tag.toLowerCase().contains(q.toLowerCase()))
        .toList();
    final recommended = (List<ChallengeData>.from(kChallenges)
          ..sort((a, b) => b.matchPercent.compareTo(a.matchPercent)))
        .take(2)
        .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [
                MulhimLogo(size: 24),
                NotificationBell(isCompany: false),
              ],
            ),
            const SizedBox(height: 16),
            Text('مرحبًا، ${CurrentUser.firstName} 👋',
                style: GoogleFonts.tajawal(
                    fontSize: 19, fontWeight: FontWeight.w800)),
            Text('اكتشف الفرص المناسبة لاهتماماتك',
                style: GoogleFonts.tajawal(
                    fontSize: 12, color: AppColors.textSecondary)),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14)),
              child: TextField(
                readOnly: true,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const SearchScreen(isCompany: false))),
                onChanged: (v) => setState(() => _query = v),
                style: GoogleFonts.tajawal(fontSize: 12),
                decoration: InputDecoration(
                  isCollapsed: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  filled: false,
                  hintText: 'ابحث عن تحديات، شركات أو مبتكرين...',
                  hintStyle: GoogleFonts.tajawal(
                      fontSize: 12, color: AppColors.textPlaceholder),
                  prefixIcon: const Icon(Icons.search,
                      size: 18, color: AppColors.textMuted),
                  border: InputBorder.none,
                ),
              ),
            ),
            const SizedBox(height: 18),
            if (searching) ...[
              Text('نتائج البحث',
                  style: GoogleFonts.tajawal(
                      fontSize: 14, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              if (foundChallenges.isEmpty && foundCompanies.isEmpty)
                Text('لا توجد نتائج مطابقة',
                    style: GoogleFonts.tajawal(
                        fontSize: 12, color: AppColors.textMuted)),
              for (final c in foundCompanies)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    tileColor: AppColors.surface,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    leading: CircleAvatar(
                        backgroundColor: AppColors.primaryLight,
                        child: Text(c.name[0],
                            style: const TextStyle(color: AppColors.primary))),
                    title: Text(c.name,
                        style: GoogleFonts.tajawal(
                            fontSize: 13, fontWeight: FontWeight.bold)),
                    subtitle:
                        Text('شركة', style: GoogleFonts.tajawal(fontSize: 11)),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => CompanyDetailsScreen(company: c))),
                  ),
                ),
              for (final c in foundChallenges)
                Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ChallengeCard(challenge: c)),
            ] else ...[
              // صندوق التوصيات الذكية (ميزة AI الثانية: Personalized Challenge Recommendation)
              GestureDetector(
                onTap: _openAll,
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [AppColors.primary, AppColors.primaryDark]),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        const Icon(Icons.bolt, color: Colors.amber, size: 16),
                        const SizedBox(width: 6),
                        Text('ميزة مُلهم',
                            style: GoogleFonts.tajawal(
                                fontSize: 11, color: Colors.white70)),
                      ]),
                      const SizedBox(height: 6),
                      Text('AI يختار لك أفضل التحديات تلقائيًا',
                          style: GoogleFonts.tajawal(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Colors.white)),
                      const SizedBox(height: 4),
                      Text(
                          'النظام يحلل اهتماماتك ويرشح التحديات الأكثر توافقًا مع ملفك',
                          style: GoogleFonts.tajawal(
                              fontSize: 11,
                              color: Colors.white.withOpacity(0.85))),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const InnovationsScreen())),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(14)),
                  child: Row(children: [
                    const Icon(Icons.auto_awesome,
                        size: 18, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Text('ما يميز مُلهم',
                            style: GoogleFonts.tajawal(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary))),
                    const Icon(Icons.chevron_left,
                        size: 18, color: AppColors.primary),
                  ]),
                ),
              ),
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) =>
                        const SolutionSubmissionScreen(startWithIdea: true))),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14)),
                  child: Row(children: [
                    const Icon(Icons.lightbulb_outline,
                        size: 20, color: AppColors.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('عندك فكرة بدون تحدٍّ؟',
                                style: GoogleFonts.tajawal(
                                    fontSize: 13, fontWeight: FontWeight.bold)),
                            Text(
                                'اعرضها في سوق الابتكار، وتقدر الشركات تطلب الوصول لها أو شراءها',
                                style: GoogleFonts.tajawal(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                    height: 1.5)),
                          ]),
                    ),
                    const Icon(Icons.chevron_left,
                        size: 18, color: AppColors.textMuted),
                  ]),
                ),
              ),
              const SizedBox(height: 20),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('التحديات المقترحة لك',
                    style: GoogleFonts.tajawal(
                        fontSize: 14, fontWeight: FontWeight.bold)),
                GestureDetector(
                  onTap: _openAll,
                  child: Text('عرض الكل',
                      style: GoogleFonts.tajawal(
                          fontSize: 11, color: AppColors.primary)),
                ),
              ]),
              const SizedBox(height: 10),
              if (recommended.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16)),
                  child: Text(
                      challengesStore.error ??
                          'لا توجد تحديات منشورة حاليًا، ستظهر هنا فور نشر الشركات لتحدياتها',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.tajawal(
                          fontSize: 12,
                          color: challengesStore.error != null
                              ? Colors.red
                              : AppColors.textMuted)),
                ),
              for (final c in recommended)
                Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ChallengeCard(challenge: c)),
              const SizedBox(height: 10),
              Text('الشركات داخل المنصة',
                  style: GoogleFonts.tajawal(
                      fontSize: 14, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              if (companiesStore.all.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16)),
                  child: Text(
                      'لا توجد شركات معتمدة بعد، ستظهر هنا بعد موافقة إدارة المنصة.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.tajawal(
                          fontSize: 12, color: AppColors.textMuted)),
                )
              else
                SizedBox(
                  height: 150,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: companiesStore.all.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (_, i) =>
                        _CompanyTile(company: companiesStore.all[i]),
                  ),
                ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

class _CompanyTile extends StatelessWidget {
  final CompanyData company;
  const _CompanyTile({required this.company});

  @override
  Widget build(BuildContext context) {
    final count = challengesOfCompanyTile(company).length;
    final cc = AppColors.companyColor(company.name);
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => CompanyDetailsScreen(company: company))),
        child: Container(
          width: 96,
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: cc.bg, borderRadius: BorderRadius.circular(12)),
                child: Text(company.tag,
                    style: GoogleFonts.tajawal(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: cc.fg)),
              ),
              const SizedBox(height: 6),
              Text(company.name,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.tajawal(
                      fontSize: 12, fontWeight: FontWeight.bold)),
              Text('$count تحديات',
                  style: GoogleFonts.tajawal(
                      fontSize: 10, color: AppColors.textMuted)),
            ],
          ),
        ),
      ),
    );
  }
}
