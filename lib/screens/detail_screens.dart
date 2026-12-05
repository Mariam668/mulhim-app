import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/access_request.dart';
import '../models/app_data.dart';
import '../models/app_state.dart';
import '../services/access_store.dart';
import '../services/challenges_store.dart';
import '../services/companies_store.dart';
import '../services/ideas_store.dart';
import '../services/purchases_store.dart';
import '../services/report_store.dart';
import '../services/solutions_store.dart';
import '../theme/app_theme.dart';
import '../widgets/challenge_card.dart';
import '../widgets/clarity_widgets.dart';
import '../widgets/info_sheet.dart';
import '../widgets/payment_dialog.dart';
import '../widgets/private_details_section.dart';
import 'challenge_creation_screen.dart';
import 'messages_screen.dart';
import 'solution_submission_screen.dart';

// ======================= هيكل مشترك =======================
class _DetailScaffold extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final Widget? bottom;
  const _DetailScaffold({required this.title, required this.children, this.bottom});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        centerTitle: true,
        title: Text(title, style: GoogleFonts.tajawal(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: children),
      bottomNavigationBar: bottom == null
          ? null
          : SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 14), child: bottom)),
    );
  }
}

Widget _infoBox(String label, String value, {bool highlight = false}) {
  return Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: highlight ? AppColors.primary : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(children: [
        Text(value,
            textAlign: TextAlign.center,
            style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w800, color: highlight ? Colors.white : AppColors.primaryDark)),
        const SizedBox(height: 2),
        Text(label, style: GoogleFonts.tajawal(fontSize: 10, color: highlight ? Colors.white70 : AppColors.textMuted)),
      ]),
    ),
  );
}

Widget _section(String text) => Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(text, style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold)),
    );

CompanyData? _companyFor(String challengeCompany) {
  for (final c in companiesStore.all) {
    if (c.name == challengeCompany || '${c.name} Solutions' == challengeCompany) return c;
  }
  return null;
}

// ======================= تفاصيل التحدي =======================
class ChallengeDetailsScreen extends StatelessWidget {
  final ChallengeData challenge;
  final bool companyView;
  const ChallengeDetailsScreen({super.key, required this.challenge, this.companyView = false});

  @override
  Widget build(BuildContext context) {
    final c = challenge;
    final company = _companyFor(c.company);
    return _DetailScaffold(
      title: 'تفاصيل التحدي',
      bottom: companyView
          ? ElevatedButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SolutionsListScreen(challengeId: c.id))),
              child: const Text('عرض الحلول المقدّمة'),
            )
          : ListenableBuilder(
              listenable: solutionsStore,
              builder: (context, _) {
                // المبتكر له حل واحد لكل تحدي، وإعادة التقديم تتم من تفاصيل الحل المرفوض (مرة واحدة)
                final myUid = FirebaseAuth.instance.currentUser?.uid;
                final already = solutionsStore.forChallenge(c.id).any((s) => s.innovatorId == myUid);
                return ElevatedButton(
                  onPressed: already
                      ? null
                      : () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SolutionSubmissionScreen(challenge: c))),
                  child: Text(already ? 'تم تقديم حلّك لهذا التحدي' : 'قدّم حلّك ←'),
                );
              },
            ),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(18)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            InkWell(
              onTap: (companyView || company == null)
                  ? null
                  : () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CompanyDetailsScreen(company: company))),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(8)),
                  child: Text(c.tag, style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.primary)),
                ),
                const SizedBox(width: 8),
                Text(c.company, style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary)),
                if (!companyView && company != null) ...[
                  const Spacer(),
                  Text('صفحة الشركة', style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.primary)),
                  const Icon(Icons.chevron_left, size: 16, color: AppColors.primary),
                ],
              ]),
            ),
            const SizedBox(height: 12),
            Text(c.title, style: GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(8)),
              child: Text(c.category, style: GoogleFonts.tajawal(fontSize: 10, color: AppColors.primary)),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        Row(children: [
          _infoBox('المكافأة', c.price),
          const SizedBox(width: 8),
          _infoBox('المدة', c.daysLeft.replaceAll(' متبقي', '').replaceAll(' متبقية', '').replaceAll(' متبقيان', '')),
          const SizedBox(width: 8),
          _infoBox('النقاط', '${c.points}', highlight: true),
        ]),
        _section('وصف التحدي'),
        Text(c.desc, style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary, height: 1.8)),
        _section('المتطلبات'),
        for (final r in c.requirements)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              const Icon(Icons.check_circle, size: 16, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(child: Text(r, style: GoogleFonts.tajawal(fontSize: 12))),
            ]),
          ),
        if (c.expectedOutput.isNotEmpty) ...[
          _section('المخرجات المتوقعة'),
          Text(c.expectedOutput, style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary, height: 1.8)),
        ],
        if (c.evaluationCriteria.isNotEmpty) ...[
          _section('معايير التقييم'),
          Text(c.evaluationCriteria, style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary, height: 1.8)),
        ],
        if (c.rightsTerms.isNotEmpty) ...[
          _section('الحقوق وشروط الاستخدام'),
          Text(c.rightsTerms, style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary, height: 1.8)),
        ],
        if (companyView) ClaritySummaryCard(challengeId: c.id),
        if (!companyView) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.groups_outlined, size: 18, color: AppColors.textSecondary),
              const SizedBox(width: 8),
              Expanded(child: Text(kOpenParticipationNotice, style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textSecondary, height: 1.6))),
            ]),
          ),
        ],
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
          child: Row(children: [
            const Icon(Icons.star_rounded, size: 18, color: AppColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text('تقدير على ثلاث مراحل يمنحه النظام: رفض $kRecognitionPoints نقطة، قبول $kAcceptPoints نقطة، تنفيذ $kImplementPoints نقطة.',
                  style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary)),
            ),
          ]),
        ),
        // حلول المبتكر نفسه لهذا التحدي: منها يفتح تفاصيل الحل وزر إعادة التقديم بعد الرفض الأول
        if (!companyView)
          ListenableBuilder(
            listenable: solutionsStore,
            builder: (context, _) {
              final myUid = FirebaseAuth.instance.currentUser?.uid;
              final mine = solutionsStore.forChallenge(c.id).where((s) => s.innovatorId == myUid).toList();
              if (mine.isEmpty) return const SizedBox.shrink();
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _section('حلولي لهذا التحدي'),
                for (int i = 0; i < mine.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: SolutionTile(order: i + 1, item: mine[i]),
                  ),
              ]);
            },
          ),
        if (!companyView) _ReportTile(challenge: c),
      ],
    );
  }
}

// ======================= صفحة الشركة =======================
class CompanyDetailsScreen extends StatelessWidget {
  final CompanyData company;
  const CompanyDetailsScreen({super.key, required this.company});

  @override
  Widget build(BuildContext context) {
    final list = challengesOfCompanyTile(company);
    return _DetailScaffold(
      title: company.name,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(18)),
          child: Column(children: [
            Container(
              width: 64,
              height: 64,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(18)),
              child: Text(company.tag, style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.primary)),
            ),
            const SizedBox(height: 10),
            Text(company.name, style: GoogleFonts.tajawal(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(company.about, textAlign: TextAlign.center, style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary, height: 1.7)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: AppColors.statusApprovedBg, borderRadius: BorderRadius.circular(10)),
              child: Text('شركة موثّقة ✓', style: GoogleFonts.tajawal(fontSize: 10, color: AppColors.statusApproved)),
            ),
          ]),
        ),
        _section('التحديات المتاحة (${list.length})'),
        if (list.isEmpty)
          Text('لا توجد تحديات حاليًا', style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textMuted))
        else
          for (final c in list)
            Padding(padding: const EdgeInsets.only(bottom: 12), child: ChallengeCard(challenge: c, showMatch: false)),
      ],
    );
  }
}

// ======================= قائمة كل التحديات =======================
class ChallengesListScreen extends StatefulWidget {
  const ChallengesListScreen({super.key});

  @override
  State<ChallengesListScreen> createState() => _ChallengesListScreenState();
}

class _ChallengesListScreenState extends State<ChallengesListScreen> {
  String _cat = 'الكل';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: challengesStore,
      builder: (context, _) => _content(context),
    );
  }

  Widget _content(BuildContext context) {
    final cats = ['الكل', ...{for (final c in kChallenges) c.category}];
    final list = kChallenges.where((c) => _cat == 'الكل' || c.category == _cat).toList()
      ..sort((a, b) => b.matchPercent.compareTo(a.matchPercent));
    return _DetailScaffold(
      title: 'كل التحديات',
      children: [
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: cats.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) => ChoiceChip(
              label: Text(cats[i]),
              selected: _cat == cats[i],
              showCheckmark: false,
              onSelected: (_) => setState(() => _cat = cats[i]),
              labelStyle: GoogleFonts.tajawal(fontSize: 12, color: _cat == cats[i] ? Colors.white : AppColors.textSecondary),
              selectedColor: AppColors.primary,
              backgroundColor: AppColors.surface,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide.none),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 20),
            child: Text('لا توجد تحديات منشورة حاليًا', textAlign: TextAlign.center, style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textMuted)),
          ),
        for (final c in list) Padding(padding: const EdgeInsets.only(bottom: 12), child: ChallengeCard(challenge: c)),
      ],
    );
  }
}

// ======================= تفاصيل فكرة (السوق - الشركة) =======================
class IdeaDetailsScreen extends StatefulWidget {
  final IdeaItem idea;
  const IdeaDetailsScreen({super.key, required this.idea});

  @override
  State<IdeaDetailsScreen> createState() => _IdeaDetailsScreenState();
}

class _IdeaDetailsScreenState extends State<IdeaDetailsScreen> {
  bool _busy = false;

  /// النسخة الحية من الفكرة (حالتها تتغير عند الحجز والبيع)
  IdeaItem get idea {
    for (final i in ideasStore.all) {
      if (i.id == widget.idea.id) return i;
    }
    return widget.idea;
  }

  Future<bool> _confirm(BuildContext context, String title, String body) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(title, style: GoogleFonts.tajawal(fontWeight: FontWeight.bold)),
        content: Text(body, style: GoogleFonts.tajawal()),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('تأكيد')),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _requestPurchase() async {
    if (!await _confirm(
        context,
        'طلب شراء',
        'سيُرسل طلب شراء «${idea.title}» بسعر ${idea.price}.\n\nطلب الشراء ملزم لك ولا يمكن سحبه. إذا وافق المبتكر تُحجز الفكرة لك وتدفع خلال 48 ساعة وإلا يُلغى الحجز تلقائيًا. إذا لم تتفقا فاختر "لا اتفاق" بدل إرسال الطلب، ويمكنك مراسلة المبتكر ومناقشته قبل ذلك.')) return;
    setState(() => _busy = true);
    final err = await purchasesStore.request(idea);
    if (!mounted) return;
    setState(() => _busy = false);
    showSnack(context, err ?? 'تم إرسال طلب الشراء، بانتظار رد المبتكر');
  }

  Future<void> _noAgreement() async {
    if (!await _confirm(context, 'لا اتفاق', 'سيُسجَّل قرارك بعدم المتابعة في شراء «${idea.title}»، ولن يتم أي دفع ولن تُكشف أي تفاصيل خاصة.')) return;
    setState(() => _busy = true);
    final err = await purchasesStore.recordNoAgreement(idea);
    if (!mounted) return;
    setState(() => _busy = false);
    showSnack(context, err ?? 'تم تسجيل قرار عدم الاتفاق، ولم يتم أي دفع');
  }

  Future<void> _confirmReceipt(PurchaseRequest p) async {
    if (!await _confirm(context, 'تأكيد الاستلام', 'بتأكيدك يتحوّل المبلغ ${p.priceText} إلى المبتكر وتُسجَّل الفكرة مباعة لك. تأكد أنك استلمت الفكرة فعلًا.')) return;
    setState(() => _busy = true);
    final err = await purchasesStore.confirmReceipt(p);
    if (!mounted) return;
    setState(() => _busy = false);
    showSnack(context, err ?? 'اكتملت الصفقة وتحوّل المبلغ للمبتكر');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([purchasesStore, ideasStore]),
      builder: (context, _) {
        final purchase = purchasesStore.latestForIdea(idea.id);
        // نص الزر وإجراؤه حسب مرحلة الصفقة
        String buyLabel;
        VoidCallback? buyAction;
        if (purchase != null && purchase.isDone) {
          buyLabel = 'تم الشراء ✓';
        } else if (purchase != null && purchase.status == 'pending') {
          buyLabel = 'بانتظار الرد';
        } else if (purchase != null && purchase.status == 'reserved') {
          buyLabel = 'ادفع الآن';
          buyAction = () => showPaymentDialog(context, purchase);
        } else if (purchase != null && purchase.status == 'held') {
          buyLabel = 'تم الدفع ✓';
        } else if (purchase != null && purchase.status == 'delivered') {
          buyLabel = 'تأكيد الاستلام';
          buyAction = () => _confirmReceipt(purchase);
        } else if (idea.status == 'available') {
          buyLabel = 'طلب شراء';
          buyAction = _requestPurchase;
        } else {
          buyLabel = idea.status == 'sold' ? 'مباعة' : 'محجوزة';
        }
        final canDecide = idea.status == 'available' && (purchase == null || !(purchase.isActive || purchase.isDone));
        return _DetailScaffold(
          title: 'تفاصيل الفكرة',
          bottom: Column(mainAxisSize: MainAxisSize.min, children: [
            _ChatButton(otherUid: idea.authorId, otherName: idea.author, contextTitle: idea.title, label: 'مراسلة المبتكر'),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _busy ? null : buyAction,
                child: Text(buyLabel, style: GoogleFonts.tajawal(fontWeight: FontWeight.bold)),
              ),
            ),
            if (canDecide)
              TextButton(
                onPressed: _busy ? null : _noAgreement,
                child: Text('لا اتفاق، لن أتابع الشراء', style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary)),
              ),
          ]),
          children: [
            Container(
              height: 130,
              alignment: Alignment.topRight,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: idea.color, borderRadius: BorderRadius.circular(18)),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.25), borderRadius: BorderRadius.circular(8)),
                child: Text(idea.category, style: GoogleFonts.tajawal(fontSize: 11, color: Colors.white)),
              ),
            ),
            const SizedBox(height: 14),
            Text(idea.title, style: GoogleFonts.tajawal(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Row(children: [
              CircleAvatar(radius: 12, backgroundColor: AppColors.primaryLight, child: Text(idea.author.isEmpty ? '?' : idea.author[0], style: const TextStyle(fontSize: 11, color: AppColors.primary))),
              const SizedBox(width: 6),
              Text(idea.author, style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary)),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              _infoBox('السعر', idea.price, highlight: true),
              const SizedBox(width: 8),
              _infoBox('التصنيف', idea.category),
            ]),
            if (purchase != null && (purchase.isActive || purchase.isDone)) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('حالة طلبك: ${purchase.statusLabel}', style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primaryDark)),
                  if (purchase.deadlineText.isNotEmpty)
                    Text(purchase.deadlineText, style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.primaryDark)),
                ]),
              ),
            ] else if (idea.status == 'reserved') ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.statusPendingBg, borderRadius: BorderRadius.circular(12)),
                child: Text('هذه الفكرة محجوزة لشركة أخرى حاليًا، وتعود متاحة إذا لم تُتمّ الدفع خلال 48 ساعة.',
                    style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.statusPending, height: 1.6)),
              ),
            ],
            _section('عن الفكرة'),
            Text(idea.desc, style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary, height: 1.8)),
            if (idea.referenceNo.isNotEmpty) ...[
              _section('توثيق النشر'),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
                child: Column(children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('الرقم المرجعي', style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textMuted)),
                    SelectableText(idea.referenceNo, style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.primary)),
                  ]),
                  const SizedBox(height: 8),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('وقت النشر', style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textMuted)),
                    Text(fullDateTimeText(idea.createdAt), style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
                  ]),
                ]),
              ),
            ],
            PrivateDetailsSection(
              collection: 'ideas',
              kind: 'idea',
              itemId: idea.id,
              title: idea.title,
              innovatorId: idea.authorId,
              innovatorName: idea.author,
            ),
            const SizedBox(height: 14),
          ],
        );
      },
    );
  }
}

// ======================= الحلول الواصلة للشركة =======================
class SolutionsListScreen extends StatelessWidget {
  final String? challengeId; // لو انحدد، تظهر حلول هذا التحدي فقط
  const SolutionsListScreen({super.key, this.challengeId});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: solutionsStore,
      builder: (context, _) {
        final list = solutionsStore.forChallenge(challengeId);
        return _DetailScaffold(
          title: 'الحلول المقدّمة',
          children: [
            Text('مرتبة حسب وقت الوصول: أول حل وصل يظهر أولًا. الترتيب لا يعكس جودة الحل.', style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textMuted)),
            const SizedBox(height: 12),
            if (list.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 20),
                child: Text('لم يصل أي حل بعد', textAlign: TextAlign.center, style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textMuted)),
              ),
            for (int i = 0; i < list.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SolutionTile(order: i + 1, item: list[i]),
              ),
          ],
        );
      },
    );
  }
}

class SolutionTile extends StatelessWidget {
  final int order;
  final SolutionItem item;
  const SolutionTile({super.key, required this.order, required this.item});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SolutionDetailsScreen(order: order, item: item))),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: AppColors.primaryLight, shape: BoxShape.circle),
              child: Text('$order', style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.primary)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(item.title, style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
                Text(item.challengeTitle.isEmpty ? item.name : '${item.name} · ${item.challengeTitle}',
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.tajawal(fontSize: 10, color: AppColors.textMuted)),
              ]),
            ),
            Text(item.time, style: GoogleFonts.tajawal(fontSize: 10, color: AppColors.textMuted)),
            const Icon(Icons.chevron_left, size: 18, color: AppColors.textMuted),
          ]),
        ),
      ),
    );
  }
}

class SolutionDetailsScreen extends StatelessWidget {
  final int order;
  final SolutionItem item;
  const SolutionDetailsScreen({super.key, required this.order, required this.item});

  @override
  Widget build(BuildContext context) {
    return _DetailScaffold(
      title: 'تفاصيل الحل',
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _DecisionButtons(item: item),
          _ResubmitButton(item: item),
          _ChatButton(otherUid: item.innovatorId, otherName: item.name, contextTitle: item.title, label: 'مراسلة المبتكر'),
          _AccessButton(item: item),
        ],
      ),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(18)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                child: Text('$order', style: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.w800, color: Colors.white)),
              ),
              const SizedBox(width: 10),
              Text('وصل رقم $order', style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary)),
              const Spacer(),
              Text(item.time, style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textMuted)),
            ]),
            const SizedBox(height: 8),
            _LiveStatus(item: item),
            const SizedBox(height: 4),
            Text(item.title, style: GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text('المبتكر: ${item.name}', style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary)),
          ]),
        ),
        _section('وصف الحل'),
        Text(item.desc, style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary, height: 1.8)),
        if (item.referenceNo.isNotEmpty) ...[
          _section('توثيق الاستلام'),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('الرقم المرجعي', style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textMuted)),
                SelectableText(item.referenceNo, style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.primary)),
              ]),
              const SizedBox(height: 8),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('وقت الاستلام', style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textMuted)),
                Text(fullDateTimeText(item.createdAt), style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
              ]),
              if (item.challengeTitle.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('التحدي', style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textMuted)),
                  Flexible(child: Text(item.challengeTitle, textAlign: TextAlign.end, style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold))),
                ]),
              ],
            ]),
          ),
        ],
        ClarityPrompt(challengeId: item.challengeId, innovatorId: item.innovatorId, status: _liveSolution(item).status),
        _RewardCard(item: item),
        PrivateDetailsSection(
          collection: 'solutions',
          kind: 'solution',
          itemId: item.id,
          title: item.title,
          innovatorId: item.innovatorId,
          innovatorName: item.name,
        ),
        const SizedBox(height: 14),
      ],
    );
  }
}

// ======================= تحديات الشركة =======================
class MyChallengesScreen extends StatelessWidget {
  const MyChallengesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([challengesStore, solutionsStore]),
      builder: (context, _) => _content(context),
    );
  }

  Widget _content(BuildContext context) {
    final list = challengesStore.mine;
    return _DetailScaffold(
      title: 'تحدياتي',
      bottom: ElevatedButton(
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ChallengeCreationScreen())),
        child: const Text('+ تحدي جديد'),
      ),
      children: [
        if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 20),
            child: Text('ما نشرت أي تحدي بعد، اضغط «+ تحدي جديد» للبدء', textAlign: TextAlign.center, style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textMuted)),
          ),
        for (int i = 0; i < list.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => ChallengeDetailsScreen(challenge: list[i], companyView: true)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(list[i].title, style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 3),
                        Text('${solutionsStore.countFor(list[i].id)} حل · ${list[i].daysLeft} · ${list[i].points} نقطة · ${list[i].price}',
                            style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textMuted)),
                      ]),
                    ),
                    const Icon(Icons.chevron_left, color: AppColors.textMuted),
                  ]),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ======================= مشتريات الشركة =======================
Color _purchaseColor(PurchaseRequest p) {
  if (p.isDone) return AppColors.statusApproved;
  if (p.status == 'rejected' || p.status == 'cancelled') return AppColors.statusRejected;
  if (p.status == 'no_agreement') return AppColors.textMuted;
  return AppColors.statusPending;
}

/// نافذة الدفع لشراء فكرة: يُحفظ آخر 4 أرقام من البطاقة فقط.
Future<void> showPaymentDialog(BuildContext context, PurchaseRequest p) async {
  final last4 = await showCardDialog(
    context,
    title: 'الدفع',
    amountText: p.priceText,
    extraNote: p.deadlineText,
  );
  if (last4 == null || !context.mounted) return;
  final err = await purchasesStore.pay(p, last4);
  if (!context.mounted) return;
  showSnack(context, err ?? 'تم الدفع، والمبلغ محجوز لدى المنصة حتى تؤكد الاستلام');
}

class PurchasesScreen extends StatelessWidget {
  const PurchasesScreen({super.key});

  Future<void> _confirmReceipt(BuildContext context, PurchaseRequest p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text('تأكيد الاستلام', style: GoogleFonts.tajawal(fontWeight: FontWeight.bold)),
        content: Text('بتأكيدك يتحوّل المبلغ ${p.priceText} إلى المبتكر وتُسجَّل الفكرة مباعة لك. تأكد أنك استلمت الفكرة فعلًا.', style: GoogleFonts.tajawal(height: 1.7)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('تأكيد')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final err = await purchasesStore.confirmReceipt(p);
    if (!context.mounted) return;
    showSnack(context, err ?? 'اكتملت الصفقة وتحوّل المبلغ للمبتكر');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([purchasesStore, ideasStore]),
      builder: (context, _) {
        final items = purchasesStore.items;
        return _DetailScaffold(
          title: 'المشتريات',
          children: [
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 20),
                child: Text('لا توجد مشتريات بعد', textAlign: TextAlign.center, style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textMuted)),
              ),
            for (final it in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Material(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => showInfoSheet(
                      context,
                      title: it.ideaTitle,
                      rows: [
                        ('المبتكر', it.innovatorName),
                        ('السعر', it.priceText),
                        ('وقت الطلب', it.timeAgo),
                        ('الحالة', it.statusLabel),
                        if (it.deadlineText.isNotEmpty) ('مهلة الدفع', it.deadlineText),
                        if (it.cardLast4.isNotEmpty) ('البطاقة', 'تنتهي بـ ${it.cardLast4}'),
                        if (it.referenceNo.isNotEmpty) ('الرقم المرجعي', it.referenceNo),
                      ],
                      note: it.isDone ? 'تم توثيق عملية الشراء برقم مرجعي وختم زمني رقمي.' : null,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(10)),
                            child: const Icon(Icons.shopping_bag_outlined, size: 18, color: AppColors.primary),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(it.ideaTitle, style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold)),
                              Text('${it.innovatorName} · ${it.timeAgo}', style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textMuted)),
                            ]),
                          ),
                          Text(it.priceText, style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
                        ]),
                        const SizedBox(height: 8),
                        Text(it.statusLabel, style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.bold, color: _purchaseColor(it))),
                        if (it.deadlineText.isNotEmpty)
                          Text(it.deadlineText, style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.statusPending)),
                        if (it.status == 'reserved') ...[
                          const SizedBox(height: 8),
                          SizedBox(width: double.infinity, child: ElevatedButton(onPressed: () => showPaymentDialog(context, it), child: const Text('ادفع الآن'))),
                        ],
                        if (it.status == 'delivered') ...[
                          const SizedBox(height: 8),
                          SizedBox(width: double.infinity, child: ElevatedButton(onPressed: () => _confirmReceipt(context, it), child: const Text('تأكيد الاستلام'))),
                        ],
                        if (it.status == 'pending' || it.status == 'reserved') ...[
                          const SizedBox(height: 8),
                          _ChatButton(otherUid: it.innovatorId, otherName: it.innovatorName, contextTitle: it.ideaTitle, label: 'مراسلة المبتكر'),
                        ],
                      ]),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}


/// زر "طلب الوصول للملفات" — يتغيّر حسب حالة الطلب (الشركة فقط تراه)
class _AccessButton extends StatefulWidget {
  final SolutionItem item;
  const _AccessButton({required this.item});

  @override
  State<_AccessButton> createState() => _AccessButtonState();
}

class _AccessButtonState extends State<_AccessButton> {
  bool _sending = false;

  Future<void> _send() async {
    // إقرار التنفيذ والسرية: يجب الموافقة عليه قبل إرسال الطلب
    final agreed = await showDialog<bool>(
      context: context,
      builder: (d) {
        bool checked = false;
        return StatefulBuilder(
          builder: (d, setS) => AlertDialog(
            title: Text('إقرار التنفيذ والسرية', style: GoogleFonts.tajawal(fontWeight: FontWeight.bold, fontSize: 15)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'أقرّ بأن اطلاعي على التفاصيل الخاصة بهذا الحل لغرض دراسة تنفيذه داخل الشركة فقط، وأنني لن أنسخها أو أشاركها أو أستخدمها لغير هذا الغرض. وأعلم أن وصولي إليها يُسجَّل في سجل الوصول ويصل المبتكر إشعار بذلك.',
                  style: GoogleFonts.tajawal(fontSize: 12, height: 1.8),
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: checked,
                  onChanged: (v) => setS(() => checked = v ?? false),
                  title: Text('أوافق على الإقرار', style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
                ),
                if (!checked) Text('وافق على الإقرار لإرسال الطلب', style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textMuted)),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('إلغاء')),
              TextButton(onPressed: checked ? () => Navigator.pop(d, true) : null, child: const Text('أوافق وأرسل الطلب')),
            ],
          ),
        );
      },
    );
    if (agreed != true || !mounted) return;
    setState(() => _sending = true);
    final err = await accessStore.request(widget.item);
    if (!mounted) return;
    setState(() => _sending = false);
    showSnack(context, err ?? 'تم إرسال طلب الوصول إلى ${widget.item.name}');
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    // المبتكر صاحب الحل ما يطلب الوصول لحله
    if (uid != null && uid == widget.item.innovatorId) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: Listenable.merge([accessStore, solutionsStore]),
      builder: (context, _) {
        // طلب الوصول للتفاصيل الخاصة يكون في مرحلة التنفيذ، أي بعد قبول الحل
        if (_liveSolution(widget.item).status != 'accepted') return const SizedBox.shrink();
        final r = accessStore.latestForSolution(widget.item.id);
        if (r != null && r.status != RequestStatus.rejected) {
          final approved = r.status == RequestStatus.approved;
          return ElevatedButton(
            onPressed: null,
            child: Text(approved ? 'تمت موافقة المبتكر ✓' : 'تم إرسال الطلب، بانتظار رد المبتكر'),
          );
        }
        return ElevatedButton(
          onPressed: _sending ? null : _send,
          child: Text(r != null ? 'تم الرفض، إرسال طلب جديد' : 'طلب الوصول للملفات'),
        );
      },
    );
  }
}


Widget _statusChip(String status) {
  final (bg, fg, label) = status == 'accepted'
      ? (AppColors.statusApprovedBg, AppColors.statusApproved, 'مقبول')
      : status == 'rejected'
          ? (AppColors.statusRejectedBg, AppColors.statusRejected, 'مرفوض')
          : (AppColors.statusPendingBg, AppColors.statusPending, 'قيد المراجعة');
  return Align(
    alignment: Alignment.centerRight,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      child: Text(label, style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.bold, color: fg)),
    ),
  );
}

/// أزرار قبول/رفض الحل — للشركة فقط وللحلول قيد المراجعة
class _DecisionButtons extends StatefulWidget {
  final SolutionItem item;
  const _DecisionButtons({required this.item});

  @override
  State<_DecisionButtons> createState() => _DecisionButtonsState();
}

class _DecisionButtonsState extends State<_DecisionButtons> {
  bool _busy = false;

  Future<void> _decide(bool accept) async {
    List<String> reasons = const [];
    if (!accept) {
      final picked = await showModalBottomSheet<List<String>>(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppColors.background,
        builder: (_) => _RejectReasonsSheet(finalRejection: widget.item.attempt >= 2),
      );
      if (picked == null || picked.isEmpty) return;
      reasons = picked;
    }
    setState(() => _busy = true);
    final err = await solutionsStore.decide(widget.item, accept, reasons: reasons);
    if (!mounted) return;
    setState(() => _busy = false);
    showSnack(
      context,
      err ??
          (accept
              ? 'تم قبول الحل ومنح النقاط والشارة للمبتكر'
              : widget.item.attempt <= 1
                  ? 'تم رفض الحل ومنح المبتكر $kRecognitionPoints نقطة تقدير'
                  : 'تم رفض الحل (رفض نهائي بدون نقاط)'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null && uid == widget.item.innovatorId) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: solutionsStore,
      builder: (context, _) {
        String status = widget.item.status;
        for (final s in solutionsStore.items) {
          if (s.id == widget.item.id) status = s.status;
        }
        if (status != 'pending') return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(children: [
            Expanded(
              child: ElevatedButton(onPressed: _busy ? null : () => _decide(true), child: const Text('قبول الحل ✓')),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton(
                onPressed: _busy ? null : () => _decide(false),
                child: Text('رفض', style: GoogleFonts.tajawal(color: AppColors.statusRejected, fontWeight: FontWeight.bold)),
              ),
            ),
          ]),
        );
      },
    );
  }
}

/// حالة الحل (تتحدّث مباشرة بعد قبول/رفض الشركة)
class _LiveStatus extends StatelessWidget {
  final SolutionItem item;
  const _LiveStatus({required this.item});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: solutionsStore,
      builder: (context, _) {
        String status = item.status;
        for (final s in solutionsStore.items) {
          if (s.id == item.id) status = s.status;
        }
        return _statusChip(status);
      },
    );
  }
}


/// الحل بأحدث حالة من المخزن (يتحدّث مباشرة)
SolutionItem _liveSolution(SolutionItem item) {
  for (final s in solutionsStore.items) {
    if (s.id == item.id) return s;
  }
  return item;
}

/// بطاقات المكافآت: نقاط التقدير (للمرفوض)، الشارة الرقمية (للمقبول)، شهادة التنفيذ
class _RewardCard extends StatelessWidget {
  final SolutionItem item;
  const _RewardCard({required this.item});

  Widget _reward(IconData icon, String title, String sub, String? code) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withOpacity(0.25)),
      ),
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
          child: Icon(icon, size: 20, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.primaryDark)),
            Text(sub, style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textSecondary, height: 1.5)),
            if (code != null) SelectableText(code, style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary)),
          ]),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: solutionsStore,
      builder: (context, _) {
        final s = _liveSolution(item);
        final cards = <Widget>[];
        if (s.status == 'rejected' && s.rejectReasons.isNotEmpty) {
          cards.add(_reward(Icons.feedback_outlined, 'أسباب الرفض', s.rejectReasons.map((e) => '• $e').join('\n'), null));
        }
        if (s.status == 'rejected' && s.pointsAwarded > 0) {
          cards.add(_reward(Icons.favorite_border, 'نقاط تقدير', '${s.pointsAwarded} نقطة مكافأة على المشاركة', null));
        }
        if (s.status == 'rejected' && s.attempt >= 2) {
          cards.add(_reward(Icons.block_outlined, 'رفض نهائي', 'هذه المحاولة الثانية، ولا إعادة تقديم بعدها ولا نقاط', null));
        }
        if (s.badgeNo.isNotEmpty) {
          cards.add(_reward(Icons.verified, 'شارة رقمية موثّقة', 'منحت للحل المقبول داخل المنصة', s.badgeNo));
        }
        if (s.certificateNo.isNotEmpty) {
          cards.add(_reward(Icons.workspace_premium, 'شهادة تنفيذ الحل', 'نُفّذ الحل · ${fullDateTimeText(s.implementedAt)} · $kImplementPoints نقطة', s.certificateNo));
        }
        if (s.rewardAmount > 0) {
          cards.add(_reward(Icons.payments_outlined, 'مكافأة مالية', '${formatPrice(s.rewardAmount)} دفعتها الشركة عند أول اطلاع على تفاصيل حلك (دفع تجريبي)', null));
        }
        if (s.partnershipSent) {
          cards.add(_reward(Icons.group_outlined, 'وثيقة شراكة', 'أرسلت لك الشركة وثيقة الشراكة عبر الرسائل', null));
        }
        if (cards.isEmpty) return const SizedBox.shrink();
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_section('المكافآت'), ...cards]);
      },
    );
  }
}

/// زر إعادة تقديم الحل بعد الرفض الأول — للمبتكر صاحب الحل فقط، ومرة واحدة
class _ResubmitButton extends StatelessWidget {
  final SolutionItem item;
  const _ResubmitButton({required this.item});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid != item.innovatorId) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: Listenable.merge([solutionsStore, challengesStore]),
      builder: (context, _) {
        final s = _liveSolution(item);
        if (!solutionsStore.canResubmit(s)) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                final found = kChallenges.where((c) => c.id == s.challengeId).toList();
                if (found.isEmpty) {
                  showSnack(context, 'هذا التحدي لم يعد متاحًا');
                  return;
                }
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => SolutionSubmissionScreen(challenge: found.first, resubmitOf: s)),
                );
              },
              icon: const Icon(Icons.refresh, size: 18),
              label: Text('تحسين الحل وإعادة التقديم (مرة واحدة)', style: GoogleFonts.tajawal(fontWeight: FontWeight.bold)),
            ),
          ),
        );
      },
    );
  }
}

/// ورقة اختيار أسباب الرفض الجاهزة (سبب واحد على الأقل)
class _RejectReasonsSheet extends StatefulWidget {
  final bool finalRejection;
  const _RejectReasonsSheet({required this.finalRejection});

  @override
  State<_RejectReasonsSheet> createState() => _RejectReasonsSheetState();
}

class _RejectReasonsSheetState extends State<_RejectReasonsSheet> {
  final Set<String> _picked = {};
  final _other = TextEditingController();
  String? _error;

  static const String _otherKey = 'أخرى';

  @override
  void dispose() {
    _other.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('سبب رفض الحل', style: GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(
              widget.finalRejection
                  ? 'هذه المحاولة الثانية، فالرفض نهائي ولا تُمنح نقاط. اختر سببًا واحدًا على الأقل.'
                  : 'اختر سببًا واحدًا على الأقل. سيصل المبتكر السبب، ويمكنه إعادة تقديم الحل مرة واحدة.',
              style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary, height: 1.6),
            ),
            const SizedBox(height: 10),
            for (final r in kRejectReasons)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _picked.contains(r),
                onChanged: (v) => setState(() {
                  _error = null;
                  if (v == true) {
                    _picked.add(r);
                  } else {
                    _picked.remove(r);
                  }
                }),
                title: Text(r, style: GoogleFonts.tajawal(fontSize: 13)),
              ),
            if (_picked.contains(_otherKey))
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 6),
                child: TextField(
                  controller: _other,
                  maxLength: 150,
                  maxLines: 2,
                  style: GoogleFonts.tajawal(fontSize: 13),
                  decoration: const InputDecoration(hintText: 'اكتب سبب الرفض بنفسك...'),
                  onChanged: (_) => setState(() => _error = null),
                ),
              ),
            if (_error != null) Text(_error!, style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.statusRejected)),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  if (_picked.isEmpty) {
                    setState(() => _error = 'اختر سببًا واحدًا على الأقل');
                    return;
                  }
                  final custom = _other.text.trim();
                  if (_picked.contains(_otherKey) && custom.isEmpty) {
                    setState(() => _error = 'اكتب السبب في خانة أخرى');
                    return;
                  }
                  final out = [
                    for (final r in kRejectReasons)
                      if (_picked.contains(r)) (r == _otherKey ? '$_otherKey: $custom' : r),
                  ];
                  Navigator.pop(context, out);
                },
                child: const Text('تأكيد الرفض'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


/// زر مراسلة الطرف الآخر (يُخفى لو كان المستخدم هو نفسه صاحب العنصر)
class _ChatButton extends StatelessWidget {
  final String otherUid, otherName, label;
  final String? contextTitle;
  const _ChatButton({required this.otherUid, required this.otherName, required this.label, this.contextTitle});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (otherUid.isEmpty || uid == null || uid == otherUid) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => ChatScreen(otherUid: otherUid, otherName: otherName, contextTitle: contextTitle)),
          ),
          icon: const Icon(Icons.chat_bubble_outline, size: 16),
          label: Text(label, style: GoogleFonts.tajawal(fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }
}


// ======================= بلاغ عن تحدٍ (للمبتكر فقط) =======================
class _ReportTile extends StatefulWidget {
  final ChallengeData challenge;
  const _ReportTile({required this.challenge});

  @override
  State<_ReportTile> createState() => _ReportTileState();
}

class _ReportTileState extends State<_ReportTile> {
  @override
  void initState() {
    super.initState();
    reportStore.start();
  }

  Future<void> _report() async {
    String? reason;
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('سبب البلاغ', style: GoogleFonts.tajawal(fontSize: 15, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            for (final r in ReportStore.reasons)
              ListTile(
                dense: true,
                title: Text(r, style: GoogleFonts.tajawal(fontSize: 13)),
                trailing: const Icon(Icons.chevron_left, size: 18),
                onTap: () => Navigator.pop(ctx, r),
              ),
          ]),
        ),
      ),
    );
    reason = picked;
    if (reason == null || !mounted) return;
    final err = await reportStore.submit(
      challengeId: widget.challenge.id,
      challengeTitle: widget.challenge.title,
      companyId: widget.challenge.companyId,
      reason: reason,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err ?? 'وصل بلاغك للإدارة، شكرًا لك')));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: reportStore,
      builder: (context, _) {
        final done = reportStore.hasReported(widget.challenge.id);
        return Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Center(
            child: TextButton.icon(
              onPressed: done ? null : _report,
              icon: Icon(done ? Icons.check : Icons.flag_outlined, size: 16),
              label: Text(done ? 'تم إرسال بلاغك' : 'إبلاغ عن هذا التحدي', style: GoogleFonts.tajawal(fontSize: 12)),
            ),
          ),
        );
      },
    );
  }
}