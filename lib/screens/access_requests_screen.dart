import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../models/access_request.dart';
import '../services/access_store.dart';
import '../widgets/info_sheet.dart';

/// شاشة "طلبات الوصول" — فيها نسختين مختلفتين حسب نوع الحساب:
/// - المبتكر (isCompany = false): شركات تطلب الوصول لفكرته (قبول/رفض/تفاصيل)
/// - الشركة (isCompany = true): مبتكرون قدّموا طلب وصول، تراجعين طلبهم
/// الفلتر (تبويبات الحالة) شغال فعليًا بالاثنين.
class AccessRequestsScreen extends StatefulWidget {
  final bool isCompany;
  final bool showBack;
  const AccessRequestsScreen({super.key, this.isCompany = false, this.showBack = false});

  @override
  State<AccessRequestsScreen> createState() => _AccessRequestsScreenState();
}

class _AccessRequestsScreenState extends State<AccessRequestsScreen> {
  RequestStatus? _selectedFilter; // null = الكل

  List<AccessRequest> get _all => accessStore.items;

  List<AccessRequest> get _filtered {
    if (_selectedFilter == null) return _all;
    return _all.where((r) => r.status == _selectedFilter).toList();
  }

  int _countFor(RequestStatus? status) {
    if (status == null) return _all.length;
    return _all.where((r) => r.status == status).length;
  }

  // المبتكر يرد على طلب شركة
  Future<void> _respondInnovator(AccessRequest r, bool accept) async {
    final err = await accessStore.respond(r, accept);
    if (!mounted) return;
    showSnack(context, err ?? (accept ? 'تمت الموافقة على طلب ${r.companyName}' : 'تم رفض طلب ${r.companyName}'));
  }

  void _detailsInnovator(AccessRequest r) {
    final label = r.status == RequestStatus.pending ? 'معلّق' : r.status == RequestStatus.approved ? 'موافقة' : 'مرفوض';
    showInfoSheet(
      context,
      title: r.companyName,
      rows: [
        ('الشركة', r.companyName),
        ('الحل المطلوب', r.solutionTitle),
        if (r.challengeTitle.isNotEmpty) ('التحدي', r.challengeTitle),
        ('وقت الطلب', r.submittedAgo),
        ('الحالة', label),
      ],
      note: r.message,
      actionsBuilder: (sc) => r.status == RequestStatus.pending
          ? [
              Row(children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(sc);
                      _respondInnovator(r, true);
                    },
                    child: const Text('قبول'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(sc);
                      _respondInnovator(r, false);
                    },
                    child: Text('رفض', style: GoogleFonts.tajawal(color: AppColors.statusRejected, fontWeight: FontWeight.bold)),
                  ),
                ),
              ]),
            ]
          : [SizedBox(width: double.infinity, child: ElevatedButton(onPressed: () => Navigator.pop(sc), child: const Text('إغلاق')))],
    );
  }

  // الشركة تشوف حالة طلب أرسلته
  void _viewCompanySide(AccessRequest r) {
    final label = r.status == RequestStatus.pending ? 'بانتظار رد المبتكر' : r.status == RequestStatus.approved ? 'موافقة' : 'مرفوض';
    showInfoSheet(
      context,
      title: r.innovatorName,
      rows: [
        ('الحل', r.solutionTitle),
        if (r.challengeTitle.isNotEmpty) ('التحدي', r.challengeTitle),
        ('وقت الطلب', r.submittedAgo),
        ('الحالة', label),
      ],
      actionsBuilder: (sc) => [SizedBox(width: double.infinity, child: ElevatedButton(onPressed: () => Navigator.pop(sc), child: const Text('إغلاق')))],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(listenable: accessStore, builder: (context, _) => _buildScaffold(context));
  }

  Widget _buildScaffold(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.primary, AppColors.primaryDark],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.showBack)
                      IconButton(
                        padding: EdgeInsets.zero,
                        alignment: Alignment.centerRight,
                        icon: const Icon(Icons.arrow_forward, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                    Text(
                      'طلبات الوصول',
                      style: GoogleFonts.tajawal(fontSize: 19, fontWeight: FontWeight.w800, color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.isCompany
                          ? 'تابع طلبات الوصول اللي أرسلتها لملفات الحلول وحالة كل طلب'
                          : 'راجع طلبات الشركات للوصول إلى أفكارك وحلولك',
                      style: GoogleFonts.tajawal(fontSize: 12, color: Colors.white.withOpacity(0.85)),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.only(topLeft: Radius.circular(28), topRight: Radius.circular(28)),
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 16),
                      _buildFilterTabs(),
                      if (widget.isCompany) ...[
                        const SizedBox(height: 4),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              '${_filtered.length} من ${_all.length}',
                              style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textMuted),
                            ),
                          ),
                        ),
                      ],
                      Expanded(
                        child: widget.isCompany ? _buildCompanyList() : _buildInnovatorList(),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterTabs() {
    final tabs = <({String label, RequestStatus? value})>[
      (label: 'الكل', value: null),
      (label: widget.isCompany ? 'قيد الانتظار' : 'معلّق', value: RequestStatus.pending),
      (label: 'موافقة', value: RequestStatus.approved),
      (label: 'مرفوض', value: RequestStatus.rejected),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: tabs.map((tab) {
          final isSelected = _selectedFilter == tab.value;
          return Padding(
            padding: const EdgeInsets.only(left: 8),
            child: ChoiceChip(
              label: Text('${tab.label} ${_countFor(tab.value)}'),
              selected: isSelected,
              onSelected: (_) => setState(() => _selectedFilter = tab.value),
              labelStyle: GoogleFonts.tajawal(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.white : AppColors.textSecondary,
              ),
              selectedColor: AppColors.primary,
              backgroundColor: AppColors.surface,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide.none),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildInnovatorList() {
    final items = _filtered;
    if (items.isEmpty) return _buildEmptyState();
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, i) => _CompanyRequestCard(
        request: items[i],
        onAccept: () => _respondInnovator(items[i], true),
        onReject: () => _respondInnovator(items[i], false),
        onDetails: () => _detailsInnovator(items[i]),
      ),
    );
  }

  Widget _buildCompanyList() {
    final items = _filtered;
    if (items.isEmpty) return _buildEmptyState();
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, i) => _SentRequestCard(request: items[i], onView: () => _viewCompanySide(items[i])),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Text('ما فيه طلبات بهذي الحالة حاليًا', style: GoogleFonts.tajawal(fontSize: 13, color: AppColors.textMuted)),
    );
  }
}

// بطاقة طلب من شركة (تظهر بجهة المبتكر)
class _CompanyRequestCard extends StatelessWidget {
  final AccessRequest request;
  final VoidCallback onAccept, onReject, onDetails;
  const _CompanyRequestCard({required this.request, required this.onAccept, required this.onReject, required this.onDetails});

  (Color, Color, String) get _statusStyle {
    switch (request.status) {
      case RequestStatus.pending:
        return (AppColors.statusPendingBg, AppColors.statusPending, 'معلّق');
      case RequestStatus.approved:
        return (AppColors.statusApprovedBg, AppColors.statusApproved, 'موافقة');
      case RequestStatus.rejected:
        return (AppColors.statusRejectedBg, AppColors.statusRejected, 'مرفوض');
    }
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg, label) = _statusStyle;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.06), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(children: [
                Container(
                  width: 32, height: 32,
                  decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(8)),
                  alignment: Alignment.center,
                  child: Text(request.companyInitials, style: GoogleFonts.tajawal(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.primary)),
                ),
                const SizedBox(width: 8),
                Text(request.companyName, style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
              ]),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
                child: Text(label, style: GoogleFonts.tajawal(fontSize: 10, color: fg, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(request.message, style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary, height: 1.7)),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(request.submittedAgo, style: GoogleFonts.tajawal(fontSize: 10, color: AppColors.textMuted)),
          ),
          if (request.status == RequestStatus.pending) ...[
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: ElevatedButton(
                style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(38), padding: EdgeInsets.zero),
                onPressed: onAccept, child: const Text('قبول ✓', style: TextStyle(fontSize: 12)),
              )),
              const SizedBox(width: 8),
              Expanded(child: OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(38)),
                onPressed: onDetails, child: Text('التفاصيل', style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary)),
              )),
              const SizedBox(width: 8),
              Expanded(child: OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(38), side: const BorderSide(color: AppColors.statusRejected)),
                onPressed: onReject, child: Text('رفض', style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.statusRejected)),
              )),
            ]),
          ],
        ],
      ),
    );
  }
}

// بطاقة طلب أرسلته الشركة (تظهر بجهة الشركة مع حالته)
class _SentRequestCard extends StatelessWidget {
  final AccessRequest request;
  final VoidCallback onView;
  const _SentRequestCard({required this.request, required this.onView});

  (Color, Color, String) get _statusStyle {
    switch (request.status) {
      case RequestStatus.pending:
        return (AppColors.statusPendingBg, AppColors.statusPending, 'معلّق');
      case RequestStatus.approved:
        return (AppColors.statusApprovedBg, AppColors.statusApproved, 'موافقة');
      case RequestStatus.rejected:
        return (AppColors.statusRejectedBg, AppColors.statusRejected, 'مرفوض');
    }
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg, label) = _statusStyle;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.06), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(children: [
                  CircleAvatar(radius: 16, backgroundColor: AppColors.primaryLight, child: Text(request.innovatorInitials, style: const TextStyle(fontSize: 11, color: AppColors.primary))),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(request.innovatorName, style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
                      Text(request.solutionTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.tajawal(fontSize: 10, color: AppColors.textMuted)),
                    ]),
                  ),
                ]),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
                child: Text(label, style: GoogleFonts.tajawal(fontSize: 10, color: fg, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(8)),
              child: Text('وصول لملفات الحل', style: GoogleFonts.tajawal(fontSize: 10, color: AppColors.primary)),
            ),
            const Spacer(),
            Text(request.submittedAgo, style: GoogleFonts.tajawal(fontSize: 10, color: AppColors.textMuted)),
          ]),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(onPressed: onView, child: Text('عرض الطلب', style: GoogleFonts.tajawal(fontSize: 12))),
          ),
        ],
      ),
    );
  }
}
