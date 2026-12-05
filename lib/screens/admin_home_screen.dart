import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/app_data.dart' show fullDateTimeText, formatPrice;
import '../services/account_status_store.dart';
import '../services/admin_store.dart';
import '../services/auth_service.dart';
import '../services/support_store.dart';
import '../theme/app_theme.dart';
import '../widgets/charts.dart';
import '../widgets/mulhim_logo.dart';
import '../widgets/info_sheet.dart';
import 'welcome_screen.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _index = 0;
  final _qc = TextEditingController();
  String _q = '';

  /// بحث سريع بالاسم داخل قوائم الأدمن
  bool _match(dynamic v) => _q.trim().isEmpty || '${v ?? ''}'.toLowerCase().contains(_q.trim().toLowerCase());

  Widget _searchBar() => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
        child: TextField(
          controller: _qc,
          onChanged: (v) => setState(() => _q = v),
          style: GoogleFonts.tajawal(fontSize: 13),
          decoration: InputDecoration(
            hintText: 'ابحث بالاسم...',
            prefixIcon: const Icon(Icons.search, size: 18, color: AppColors.textMuted),
            isDense: true,
            suffixIcon: _q.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close, size: 16),
                    onPressed: () => setState(() {
                      _q = '';
                      _qc.clear();
                    }),
                  ),
          ),
        ),
      );

  @override
  void initState() {
    super.initState();
    adminStore.start();
    supportStore.startAll();
  }

  @override
  void dispose() {
    _qc.dispose();
    adminStore.stop();
    supportStore.stopAll();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([adminStore, supportStore]),
      builder: (context, _) {
        final pages = [_overview(), _companiesTab(), _innovatorsTab(), _challengesTab(), _supportTab(), _logsTab()];
        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(child: pages[_index]),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() {
              _index = i;
              _q = '';
              _qc.clear();
            }),
            destinations: [
              NavigationDestination(icon: Icon(Icons.dashboard_outlined), label: 'الرئيسية'),
              NavigationDestination(icon: Icon(Icons.business_outlined), label: 'الشركات'),
              NavigationDestination(icon: Icon(Icons.groups_outlined), label: 'المبتكرون'),
              NavigationDestination(icon: Icon(Icons.flag_outlined), label: 'التحديات'),
              NavigationDestination(
                icon: Badge(isLabelVisible: supportStore.openCount > 0, label: Text('${supportStore.openCount}'), child: const Icon(Icons.support_agent_outlined)),
                label: 'الدعم',
              ),
              NavigationDestination(icon: Icon(Icons.fact_check_outlined), label: 'السجلات'),
            ],
          ),
        );
      },
    );
  }

  Future<void> _logout() async {
    await AuthService.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const WelcomeScreen()), (r) => false);
  }

  Future<void> _setStatus(Map<String, dynamic> u, String status, String okMsg, {List<String> reasons = const []}) async {
    final err = await adminStore.setUserStatus(u, status, reasons: reasons);
    _toast(err ?? okMsg);
  }

  /// نافذة اختيار أسباب جاهزة (رفض تسجيل شركة أو إيقاف حساب). ترجّع null عند الإلغاء.
  Future<List<String>?> _pickReasons(String title, List<String> options) {
    final chosen = <String>{};
    return showDialog<List<String>>(
      context: context,
      builder: (d) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(title, style: GoogleFonts.tajawal(fontWeight: FontWeight.bold, fontSize: 15)),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              for (final o in options)
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: chosen.contains(o),
                  onChanged: (v) => setD(() => v == true ? chosen.add(o) : chosen.remove(o)),
                  title: Text(o, style: GoogleFonts.tajawal(fontSize: 12)),
                ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d), child: const Text('إلغاء')),
            TextButton(
              onPressed: chosen.isEmpty ? null : () => Navigator.pop(d, options.where(chosen.contains).toList()),
              child: const Text('تأكيد'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _rejectCompany(Map<String, dynamic> c) async {
    final r = await _pickReasons('سبب رفض تسجيل الشركة', kCompanyRejectReasons);
    if (r == null) return;
    await _setStatus(c, 'rejected', 'تم رفض ${c['name'] ?? ''}', reasons: r);
  }

  Future<void> _suspend(Map<String, dynamic> u) async {
    final company = u['role'] == 'company';
    final r = await _pickReasons('سبب إيقاف الحساب', company ? kCompanySuspendReasons : kInnovatorSuspendReasons);
    if (r == null) return;
    await _setStatus(u, 'suspended', 'تم إيقاف ${u['name'] ?? ''}', reasons: r);
  }

  /// مراجعة تسجيل شركة: بياناتها + صورة السجل التجاري ثم قبول أو رفض
  Future<void> _reviewCompany(Map<String, dynamic> c) async {
    final name = (c['name'] ?? '') as String;
    final st = (c['status'] ?? 'pending') as String;
    final img = await adminStore.commercialRegImage(c['id'] as String);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(name, style: GoogleFonts.tajawal(fontWeight: FontWeight.bold, fontSize: 15)),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('البريد: ${c['email'] ?? '—'}', style: GoogleFonts.tajawal(fontSize: 12)),
            Text('الجوال: ${c['phone'] ?? '—'}', style: GoogleFonts.tajawal(fontSize: 12)),
            Text('رقم السجل التجاري: ${c['commercialReg'] ?? '—'}', style: GoogleFonts.tajawal(fontSize: 12)),
            Text('الحالة: ${_statusLabel(st)}', style: GoogleFonts.tajawal(fontSize: 12)),
            if (st == 'rejected' && (c['rejectReasons'] as List?)?.isNotEmpty == true)
              Text('أسباب الرفض: ${(c['rejectReasons'] as List).join('، ')}', style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.statusRejected)),
            if (st == 'suspended' && ((c['suspendReason'] ?? '') as String).isNotEmpty)
              Text('سبب الإيقاف: ${c['suspendReason']}', style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.statusRejected)),
            const SizedBox(height: 10),
            Text('صورة السجل التجاري (طابقيها مع الموقع الرسمي):', style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            if (img == null)
              Text('لا توجد صورة مرفوعة', style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textMuted))
            else
              InteractiveViewer(child: Image.memory(img, fit: BoxFit.contain)),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('إغلاق')),
          if (st == 'pending') ...[
            TextButton(
              onPressed: () {
                Navigator.pop(d);
                _rejectCompany(c);
              },
              child: Text('رفض', style: GoogleFonts.tajawal(color: AppColors.statusRejected)),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(d);
                _setStatus(c, 'approved', 'تمت الموافقة على $name');
              },
              child: const Text('قبول'),
            ),
          ],
        ],
      ),
    );
  }

  // ---------- مشترك ----------
  Widget _header(String title, {bool logout = false}) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
        child: Row(children: [
          Expanded(child: Text(title, style: GoogleFonts.tajawal(fontSize: 19, fontWeight: FontWeight.w800))),
          if (logout)
            IconButton(
              tooltip: 'تسجيل الخروج',
              icon: const Icon(Icons.logout, color: AppColors.primary),
              onPressed: _logout,
            ),
        ]),
      );

  Widget _card({required Widget child, VoidCallback? onTap}) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Padding(padding: const EdgeInsets.all(14), child: child),
          ),
        ),
      );

  Widget _chip(String text, Color fg, Color bg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
        child: Text(text, style: GoogleFonts.tajawal(fontSize: 10, fontWeight: FontWeight.bold, color: fg)),
      );

  Widget _statusChip(String s) {
    switch (s) {
      case 'approved':
        return _chip('مفعّل', AppColors.statusApproved, AppColors.statusApprovedBg);
      case 'rejected':
        return _chip('مرفوض', AppColors.statusRejected, AppColors.statusRejectedBg);
      case 'suspended':
        return _chip('موقوف', AppColors.statusRejected, AppColors.statusRejectedBg);
      default:
        return _chip('بانتظار المراجعة', AppColors.statusPending, AppColors.statusPendingBg);
    }
  }

  void _toast(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m, style: GoogleFonts.tajawal())));

  // ---------- الرئيسية ----------
  Widget _overview() {
    return ListView(
      padding: const EdgeInsets.only(bottom: 20),
      children: [
        _header('لوحة الأدمن', logout: true),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppColors.primary, AppColors.primaryDark]),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(children: [
                const MulhimLogoWhiteBox(),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('إدارة منصة مُلهم', style: GoogleFonts.tajawal(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white)),
                    Text('راقب الحسابات والتحديات والوصول', style: GoogleFonts.tajawal(fontSize: 11, color: Colors.white70)),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 14),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.35,
              children: [
                _stat('${adminStore.innovators.length}', 'المبتكرون', Icons.groups_outlined, AppColors.accentPurple),
                _stat('${adminStore.companies.length}', 'الشركات', Icons.business_outlined, AppColors.accentBlue),
                _stat('${adminStore.challenges.length}', 'التحديات', Icons.flag_outlined, AppColors.accentTeal),
                _stat('${adminStore.solutions.length}', 'الحلول', Icons.lightbulb_outline, AppColors.accentAmber),
              ],
            ),
            const SizedBox(height: 16),
            _section('المبتكرون وحالاتهم', [
              DonutChart(centerLabel: 'مبتكر', items: [
                ChartItem('مفعّلون', adminStore.countUsers(adminStore.innovators, 'approved'), AppColors.statusApproved),
                ChartItem('موقوفون', adminStore.countUsers(adminStore.innovators, 'suspended'), AppColors.statusRejected),
              ]),
            ]),
            _section('الشركات وحالاتها', [
              DonutChart(centerLabel: 'شركة', items: [
                ChartItem('مفعّلة', adminStore.countUsers(adminStore.companies, 'approved'), AppColors.statusApproved),
                ChartItem('بانتظار المراجعة', adminStore.countUsers(adminStore.companies, 'pending'), AppColors.accentAmber.fg),
                ChartItem('مرفوضة', adminStore.countUsers(adminStore.companies, 'rejected'), AppColors.statusRejected),
                ChartItem('موقوفة', adminStore.countUsers(adminStore.companies, 'suspended'), AppColors.textMuted),
              ]),
            ]),
            _section('التسجيل الجديد', [
              HBarChart(items: [
                ChartItem('مبتكرون اليوم', adminStore.registeredToday(adminStore.innovators), AppColors.primary),
                ChartItem('شركات اليوم', adminStore.registeredToday(adminStore.companies), AppColors.accentBlue.fg),
                ChartItem('مبتكرون (7 أيام)', adminStore.registeredWithin(adminStore.innovators, const Duration(days: 7)), AppColors.primary),
                ChartItem('شركات (7 أيام)', adminStore.registeredWithin(adminStore.companies, const Duration(days: 7)), AppColors.accentBlue.fg),
              ]),
            ]),
            _section('عمليات شراء الأفكار', [
              HBarChart(items: [
                ChartItem('بانتظار المبتكر', adminStore.purchasesIn('pending'), AppColors.accentAmber.fg),
                ChartItem('بانتظار الدفع', adminStore.purchasesIn('reserved'), AppColors.accentAmber.fg),
                ChartItem('مدفوعة (محتجزة)', adminStore.purchasesIn('held'), AppColors.accentBlue.fg),
                ChartItem('تم التسليم', adminStore.purchasesIn('delivered'), AppColors.accentTeal.fg),
                ChartItem('اكتملت', adminStore.purchasesIn('transferred'), AppColors.statusApproved),
                ChartItem('مرفوضة', adminStore.purchasesIn('rejected'), AppColors.statusRejected),
                ChartItem('ملغاة', adminStore.purchasesIn('cancelled'), AppColors.textMuted),
                ChartItem('بدون اتفاق', adminStore.purchasesIn('no_agreement'), AppColors.textMuted),
              ]),
            ]),
            _section('تنبيهات التشابه', [
              _kv('عدد التنبيهات', '${adminStore.similarityAlerts.length}'),
            ]),
            Text('تحتاج مراجعتك', style: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            _card(
              child: Row(children: [
                const Icon(Icons.business_outlined, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('${adminStore.pendingCompanies} شركات بانتظار الموافقة',
                      style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
                ),
                TextButton(onPressed: () => setState(() => _index = 1), child: const Text('مراجعة')),
              ]),
            ),
          ]),
        ),
      ],
    );
  }

  Widget _section(String title, List<Widget> rows) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ...rows,
          ]),
        ),
      );

  Widget _kv(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Expanded(child: Text(label, style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary))),
          Text(value, style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.primaryDark)),
        ]),
      );

  Widget _stat(String value, String label, IconData icon, AccentPair a) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [Colors.white, a.bg]),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: a.fg.withValues(alpha: 0.15)),
          boxShadow: [BoxShadow(color: a.fg.withValues(alpha: 0.10), blurRadius: 14, offset: const Offset(0, 6))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: a.fg, borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, size: 20, color: Colors.white),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(value, style: GoogleFonts.tajawal(fontSize: 32, height: 1.1, fontWeight: FontWeight.w800, color: a.fg)),
              Text(label, style: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
            ]),
          ],
        ),
      );

  // ---------- الشركات ----------
  String _statusLabel(String st) =>
      {'approved': 'مفعّل', 'pending': 'بانتظار المراجعة', 'rejected': 'مرفوض', 'suspended': 'موقوف'}[st] ?? st;

  Widget _empty(String text) => Center(child: Text(text, style: GoogleFonts.tajawal(color: AppColors.textMuted)));

  Widget _companiesTab() {
    final list = adminStore.companies.where((c) => _match(c['name'])).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _header('إدارة الشركات'),
      _searchBar(),
      Expanded(
        child: list.isEmpty
            ? _empty('لا توجد شركات مسجّلة بعد')
            : ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final c = list[i];
                  final name = (c['name'] ?? '') as String;
                  final st = (c['status'] ?? 'pending') as String;
                  final phone = (c['phone'] ?? '—') as String;
                  return _card(
                    onTap: () => _reviewCompany(c),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        CircleAvatar(
                          backgroundColor: AppColors.primaryLight,
                          child: Text(name.isEmpty ? '?' : name[0], style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(name, style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold)),
                            Text('جوال: $phone', style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textMuted)),
                          ]),
                        ),
                        _statusChip(st),
                      ]),
                      const SizedBox(height: 10),
                      if (st == 'pending')
                        Row(children: [
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(minimumSize: const Size(0, 38)),
                              onPressed: () => _setStatus(c, 'approved', 'تمت الموافقة على $name'),
                              child: Text('قبول', style: GoogleFonts.tajawal(fontSize: 12)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38)),
                              onPressed: () => _rejectCompany(c),
                              child: Text('رفض', style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.statusRejected)),
                            ),
                          ),
                        ])
                      else if (st == 'approved')
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: () => _suspend(c),
                            child: Text('إيقاف الحساب', style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.statusRejected)),
                          ),
                        )
                      else
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: () => _setStatus(c, 'approved', 'تم تفعيل $name'),
                            child: Text('تفعيل الحساب', style: GoogleFonts.tajawal(fontSize: 12)),
                          ),
                        ),
                    ]),
                  );
                },
              ),
      ),
    ]);
  }

  // ---------- المبتكرون ----------
  Widget _innovatorsTab() {
    final list = adminStore.innovators.where((u) => _match(u['name'])).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _header('إدارة المبتكرين'),
      _searchBar(),
      Expanded(
        child: list.isEmpty
            ? _empty('لا يوجد مبتكرون مسجّلون بعد')
            : ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final u = list[i];
                  final name = (u['name'] ?? '') as String;
                  final suspended = u['status'] == 'suspended';
                  final points = (u['points'] as num?)?.toInt() ?? 0;
                  final interests = List<String>.from(u['interests'] ?? const []);
                  return _card(
                    onTap: () => showInfoSheet(context, title: name, rows: [
                      ('البريد', (u['email'] ?? '—') as String),
                      ('الاهتمامات', interests.isEmpty ? '—' : interests.join('، ')),
                      ('النقاط', '$points'),
                      ('الحالة', suspended ? 'موقوف' : 'مفعّل'),
                    ]),
                    child: Row(children: [
                      CircleAvatar(
                        backgroundColor: AppColors.primaryLight,
                        child: Text(name.isEmpty ? '?' : name[0], style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(name, style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold)),
                          Text('$points نقطة', style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textMuted)),
                        ]),
                      ),
                      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        _statusChip(suspended ? 'suspended' : 'approved'),
                        TextButton(
                          onPressed: () => suspended ? _setStatus(u, 'approved', 'تم تفعيل $name') : _suspend(u),
                          child: Text(suspended ? 'تفعيل' : 'إيقاف', style: GoogleFonts.tajawal(fontSize: 11)),
                        ),
                      ]),
                    ]),
                  );
                },
              ),
      ),
    ]);
  }

  // ---------- التحديات ----------
  Widget _challengesTab() {
    final list = adminStore.challenges.where((c) => _match(c['title']) || _match(c['company'])).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _header('مراجعة التحديات'),
      _searchBar(),
      Expanded(
        child: list.isEmpty
            ? _empty('لا توجد تحديات')
            : ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final c = list[i];
                  final id = c['id'] as String;
                  final title = (c['title'] ?? '') as String;
                  final company = (c['company'] ?? '') as String;
                  final count = adminStore.solutionsOf(id);
                  final hidden = c['isHidden'] == true;
                  final reports = adminStore.reportsOf(id);
                  final open = reports.where((r) => (r['status'] ?? 'open') == 'open').toList();
                  return _card(
                    onTap: () => showInfoSheet(context, title: title, rows: [
                      ('الشركة', company),
                      ('عدد الحلول', '$count'),
                      ('التصنيف', (c['category'] ?? '—') as String),
                      ('الحالة', hidden ? 'مخفي بانتظار المراجعة' : 'ظاهر'),
                      ('عدد البلاغات', '${open.length}'),
                      for (final r in open) ('بلاغ من ${r['reporterName'] ?? ''}', (r['reason'] ?? '') as String),
                    ]),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(title, style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 2),
                            Text('$company · $count حل', style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textMuted)),
                          ]),
                        ),
                        if (hidden)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(color: AppColors.statusRejected.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
                            child: Text('مخفي', style: GoogleFonts.tajawal(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.statusRejected)),
                          )
                        else if (open.isNotEmpty)
                          Text('${open.length} بلاغ', style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.statusRejected)),
                      ]),
                      if (hidden || open.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Row(children: [
                          TextButton(
                            onPressed: () async {
                              final err = await adminStore.restoreChallenge(id, companyId: (c['companyId'] ?? '') as String, title: title);
                              _toast(err ?? 'تم رفض البلاغ');
                            },
                            child: const Text('رفض البلاغ'),
                          ),
                          TextButton(
                            onPressed: () async {
                              final owner = adminStore.users.where((u) => u['id'] == c['companyId']).toList();
                              if (owner.isEmpty) {
                                _toast('تعذّر العثور على حساب الشركة');
                                return;
                              }
                              final err = await adminStore.confirmViolation(id, (c['companyId'] ?? '') as String, title);
                              if (err != null) {
                                _toast(err);
                                return;
                              }
                              _suspend(owner.first);
                            },
                            child: Text('تأكيد المخالفة وإيقاف الشركة', style: TextStyle(color: AppColors.statusRejected)),
                          ),
                        ]),
                      ],
                    ]),
                  );
                },
              ),
      ),
    ]);
  }

  // ---------- السجلات ----------
  /// سجل الوصول: طلبات الوصول والشراء مرتّبة من الأحدث
  List<Map<String, String>> _accessLogRows() {
    final rows = <({DateTime? t, Map<String, String> row})>[];
    String res(String st) => st == 'approved' ? 'موافق' : st == 'rejected' ? 'مرفوض' : 'معلّق';
    String purchaseRes(String st) {
      switch (st) {
        case 'reserved':
          return 'محجوزة';
        case 'held':
          return 'تم الدفع';
        case 'delivered':
          return 'تم التسليم';
        case 'transferred':
        case 'approved':
          return 'مكتملة';
        case 'rejected':
          return 'مرفوض';
        case 'cancelled':
          return 'ملغاة';
        case 'no_agreement':
          return 'لا اتفاق';
      }
      return 'معلّق';
    }
    for (final r in adminStore.accessRequests) {
      final t = AdminStore.time(r);
      rows.add((t: t, row: {
        'who': (r['companyName'] ?? '') as String,
        'what': 'طلب الوصول إلى «${r['solutionTitle'] ?? ''}»',
        'time': fullDateTimeText(t),
        'result': res((r['status'] ?? 'pending') as String),
      }));
    }
    for (final a in adminStore.accessLogs) {
      final t = AdminStore.time(a);
      rows.add((t: t, row: {
        'who': (a['companyName'] ?? '') as String,
        'what': 'فتح التفاصيل الخاصة لـ «${a['title'] ?? ''}»',
        'time': fullDateTimeText(t),
        'result': 'تم الوصول',
      }));
    }
    for (final p in adminStore.purchases) {
      final t = AdminStore.time(p);
      rows.add((t: t, row: {
        'who': (p['companyName'] ?? '') as String,
        'what': 'طلب شراء «${p['ideaTitle'] ?? ''}» بسعر ${formatPrice((p['price'] as num?)?.toInt() ?? 0)}',
        'time': fullDateTimeText(t),
        'result': purchaseRes((p['status'] ?? 'pending') as String),
      }));
    }
    rows.sort((a, b) => (b.t ?? DateTime.now()).compareTo(a.t ?? DateTime.now()));
    return [for (final r in rows) r.row];
  }

  // ---------- خدمة العملاء ----------
  Future<void> _replyTo(SupportRequest r) async {
    final ctrl = TextEditingController(text: r.reply);
    final text = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text('الرد على ${r.userName}', style: GoogleFonts.tajawal(fontWeight: FontWeight.bold, fontSize: 15)),
        content: TextField(
          controller: ctrl,
          maxLines: 5,
          maxLength: 600,
          style: GoogleFonts.tajawal(fontSize: 13),
          decoration: InputDecoration(hintText: 'اكتب ردّك على المستخدم', hintStyle: GoogleFonts.tajawal(fontSize: 12)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(d, ctrl.text), child: const Text('إرسال الرد')),
        ],
      ),
    );
    ctrl.dispose();
    if (text == null) return;
    final err = await supportStore.reply(r, text);
    _toast(err ?? 'تم إرسال الرد');
  }

  Widget _supportTab() {
    final list = supportStore.all;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _header('خدمة العملاء'),
      Expanded(
        child: list.isEmpty
            ? _empty('لا توجد طلبات دعم')
            : ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final r = list[i];
                  final who = r.role == 'company' ? 'شركة' : 'مبتكر';
                  return _card(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(child: Text('${r.userName} · $who', style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold))),
                        r.isClosed
                            ? _chip('مغلق', AppColors.textMuted, AppColors.background)
                            : r.isReplied
                                ? _chip('تم الرد', AppColors.statusApproved, AppColors.statusApprovedBg)
                                : _chip('مفتوح', AppColors.statusPending, AppColors.statusPendingBg),
                      ]),
                      const SizedBox(height: 2),
                      Text('${r.type} · ${fullDateTimeText(r.createdAt)}', style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textMuted)),
                      const SizedBox(height: 8),
                      Text(r.message, style: GoogleFonts.tajawal(fontSize: 12, height: 1.6, color: AppColors.textSecondary)),
                      if (r.reply.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
                          child: Text('ردّك: ${r.reply}', style: GoogleFonts.tajawal(fontSize: 12, height: 1.6)),
                        ),
                      ],
                      if (!r.isClosed) ...[
                        const SizedBox(height: 6),
                        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                          TextButton(
                            onPressed: () async {
                              final err = await supportStore.close(r);
                              _toast(err ?? 'تم إغلاق الطلب');
                            },
                            child: Text('إغلاق', style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
                          ),
                          TextButton(
                            onPressed: () => _replyTo(r),
                            child: Text(r.reply.isEmpty ? 'رد' : 'تعديل الرد', style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
                          ),
                        ]),
                      ],
                    ]),
                  );
                },
              ),
      ),
    ]);
  }

  Widget _logsTab() {
    final log = _accessLogRows();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      children: [
        _header('السجلات والتنبيهات'),
        Text('تنبيهات المحتوى والبلاغات', style: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        if (adminStore.adminAlerts.isEmpty)
          _card(
            child: Row(children: [
              const Icon(Icons.shield_outlined, size: 18, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text('لا توجد تنبيهات. يظهر هنا المحتوى المحظور الذي مُنع، والتحديات المخفية، والبلاغات الجديدة.',
                    style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary, height: 1.6)),
              ),
            ]),
          ),
        ...adminStore.adminAlerts.take(20).map((a) {
          final t = AdminStore.time(a);
          return _card(
            onTap: () => showInfoSheet(context, title: (a['title'] ?? '') as String, rows: [
              ('التفاصيل', (a['body'] ?? '') as String),
              ('الوقت', fullDateTimeText(t)),
            ]),
            child: Row(children: [
              const Icon(Icons.flag_outlined, size: 18, color: AppColors.statusRejected),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text((a['title'] ?? '') as String, style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
                  Text((a['body'] ?? '') as String, maxLines: 2, overflow: TextOverflow.ellipsis, style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textSecondary)),
                  Text(fullDateTimeText(t), style: GoogleFonts.tajawal(fontSize: 10, color: AppColors.textMuted)),
                ]),
              ),
            ]),
          );
        }),
        const SizedBox(height: 10),
        Text('سجل الوصول (Access Log)', style: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        if (log.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text('لا توجد عمليات وصول أو شراء بعد', style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textMuted)),
          ),
        ...log.map((l) => _card(
              onTap: () => showInfoSheet(context, title: l['who']!, rows: [('الإجراء', l['what']!), ('الوقت', l['time']!), ('النتيجة', l['result']!)]),
              child: Row(children: [
                const Icon(Icons.lock_outline, size: 18, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(l['who']!, style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
                    Text(l['what']!, style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textSecondary)),
                    Text(l['time']!, style: GoogleFonts.tajawal(fontSize: 10, color: AppColors.textMuted)),
                  ]),
                ),
                _chip(
                  l['result']!,
                  (l['result'] == 'موافق' || l['result'] == 'تم الوصول' || l['result'] == 'مكتملة' || l['result'] == 'تم الدفع' || l['result'] == 'تم التسليم')
                      ? AppColors.statusApproved
                      : (l['result'] == 'مرفوض' || l['result'] == 'ملغاة' || l['result'] == 'لا اتفاق')
                          ? AppColors.statusRejected
                          : AppColors.statusPending,
                  (l['result'] == 'موافق' || l['result'] == 'تم الوصول' || l['result'] == 'مكتملة' || l['result'] == 'تم الدفع' || l['result'] == 'تم التسليم')
                      ? AppColors.statusApprovedBg
                      : (l['result'] == 'مرفوض' || l['result'] == 'ملغاة' || l['result'] == 'لا اتفاق')
                          ? AppColors.statusRejectedBg
                          : AppColors.statusPendingBg,
                ),
              ]),
            )),
        const SizedBox(height: 10),
        Text('تنبيهات التشابه (الذكاء الاصطناعي)', style: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        if (adminStore.similarityAlerts.isEmpty)
          _card(
            child: Row(children: [
              const Icon(Icons.bolt, size: 18, color: AppColors.warningAccent),
              const SizedBox(width: 10),
              Expanded(
                child: Text('لا توجد تنبيهات تشابه حتى الآن. يظهر التنبيه هنا عندما يتجاوز التشابه بين فكرتين 70%.',
                    style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary, height: 1.6)),
              ),
            ]),
          ),
        ...adminStore.similarityAlerts.map((a) {
          final kind = a['kind'] == 'idea' ? 'فكرة' : 'حل';
          final t = AdminStore.time(a);
          return _card(
            onTap: () => showInfoSheet(context, title: 'تنبيه تشابه', rows: [
              ('النوع', kind),
              ('العنوان', (a['title'] ?? '') as String),
              ('المبتكر', (a['ownerName'] ?? '') as String),
              ('الرقم المرجعي', (a['referenceNo'] ?? '') as String),
              ('يشبه الرقم المرجعي', (a['matchedReference'] ?? '') as String),
              ('نسبة التشابه', '${a['score'] ?? 0}%'),
              ('طريقة التحليل', a['method'] == 'semantic' ? 'دلالي (نموذج Gemini)' : 'مطابقة نصية'),
              ('الوقت', fullDateTimeText(t)),
            ]),
            child: Row(children: [
              const Icon(Icons.bolt, size: 18, color: AppColors.warningAccent),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('$kind «${a['title'] ?? ''}» يشبه فكرة سابقة',
                      style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
                  Text('${a['ownerName'] ?? ''} · ${fullDateTimeText(t)}',
                      style: GoogleFonts.tajawal(fontSize: 10, color: AppColors.textMuted)),
                ]),
              ),
              _chip('${a['score'] ?? 0}%', AppColors.warningAccent, AppColors.warningBg),
            ]),
          );
        }),
      ],
    );
  }
}

class MulhimLogoWhiteBox extends StatelessWidget {
  const MulhimLogoWhiteBox({super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
        child: const MulhimLogo(size: 26),
      );
}