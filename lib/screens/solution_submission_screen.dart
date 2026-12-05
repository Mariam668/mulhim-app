import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../models/app_data.dart';
import '../models/app_state.dart';
import '../widgets/clarity_widgets.dart';
import '../widgets/info_sheet.dart';
import '../services/auth_service.dart';
import '../services/challenges_store.dart';
import '../services/current_user.dart';
import '../services/ideas_store.dart';
import '../services/ai_config.dart';
import '../services/content_screening.dart';
import '../services/embedding_service.dart';
import '../services/private_details.dart';
import '../services/similarity_service.dart';
import '../services/solutions_store.dart';

/// شاشة "إضافة حل" — تحتوي صندوق "تحليل الذكاء الاصطناعي: كشف التكرار".
/// ملاحظة: النص هنا محايد تمامًا (نسبة تشابه فقط)، بدون أي إشارة لحماية
/// الملكية الفكرية أو "حقوق قانونية" زي النسخة الأصلية المحذوفة.
/// تنبيه توعوي للمبتكر: المشاركة في أي تحدٍّ مفتوحة للجميع (للعلم فقط، بدون موافقة)
const String kOpenParticipationNotice =
    'تنبيه: المشاركة في مُلهم مفتوحة لجميع الخلفيات والتخصصات، وليست محصورة في الطلاب أو في فئات مهنية معينة. وقد يقدّم عدة مبتكرين حلولًا لنفس التحدي، وهذا لا يقلل من قيمة حلك، فكل حل يُقيَّم وفق معايير التحدي.';

class SolutionSubmissionScreen extends StatefulWidget {
  final ChallengeData? challenge;

  /// يفتح الشاشة مباشرة على وضع "فكرة حرة" (من تلميح الصفحة الرئيسية)
  final bool startWithIdea;

  /// عند إعادة تقديم حل مرفوض (المحاولة الثانية والأخيرة)
  final SolutionItem? resubmitOf;
  const SolutionSubmissionScreen({super.key, this.challenge, this.resubmitOf, this.startWithIdea = false});

  @override
  State<SolutionSubmissionScreen> createState() => _SolutionSubmissionScreenState();
}

class _SolutionSubmissionScreenState extends State<SolutionSubmissionScreen> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();

  final _priceController = TextEditingController();
  final _privateController = TextEditingController();

  ChallengeData? _selected;
  bool _sending = false;

  /// 0 = حل لتحدي منشور، 1 = فكرة حرة تُعرض للشركات في السوق
  int _mode = 0;
  String? _category;

  // نتيجة كشف التكرار الحقيقية (تُحدَّث تلقائيًا أثناء الكتابة)
  SimilarityResult? _sim;
  bool _checking = false;
  Timer? _debounce;
  int _checkId = 0;

  @override
  void initState() {
    super.initState();
    _selected = widget.challenge;
    if (widget.startWithIdea && widget.challenge == null) _mode = 1;
    if (widget.resubmitOf != null) {
      _titleController.text = widget.resubmitOf!.title;
      _descController.text = widget.resubmitOf!.desc;
    }
    _titleController.addListener(_scheduleCheck);
    _descController.addListener(_scheduleCheck);
  }

  void _scheduleCheck() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 700), _runCheck);
  }

  Future<void> _runCheck() async {
    final id = ++_checkId;
    if (mounted) setState(() => _checking = true);
    final isIdea = _mode == 1 && widget.challenge == null;
    final r = await similarityService.check(
      _titleController.text,
      _descController.text,
      kind: isIdea ? 'idea' : 'solution',
      challengeId: isIdea ? null : _selected?.id,
    );
    if (!mounted || id != _checkId) return;
    setState(() {
      _sim = r;
      _checking = false;
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _titleController.dispose();
    _descController.dispose();
    _priceController.dispose();
    _privateController.dispose();
    super.dispose();
  }

  /// رقم مرجعي فريد للحل، مثال: MLH-20261016-K7P2X
  String _newReference() {
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random.secure();
    final tail = List.generate(5, (_) => chars[r.nextInt(chars.length)]).join();
    return 'MLH-${now.year}${two(now.month)}${two(now.day)}-$tail';
  }

  /// نشر فكرة حرة في السوق (الشركات فقط تشوفها)
  Future<void> _submitIdea() async {
    if (_sending) return;
    final title = _titleController.text.trim();
    final desc = _descController.text.trim();
    final price = int.tryParse(_priceController.text.replaceAll(RegExp(r'[^0-9]'), ''));
    if (title.isEmpty || desc.isEmpty) {
      showSnack(context, 'اكتب عنوان الفكرة ووصفها أولًا');
      return;
    }
    if (_category == null) {
      showSnack(context, 'اختر تصنيف الفكرة');
      return;
    }
    if (price == null || price <= 0) {
      showSnack(context, 'اكتب سعرًا صحيحًا للفكرة');
      return;
    }
    // فحص الكلمات المحظورة قبل النشر (يمنع النشر عند وجود كلمة مطابقة)
    if (await ContentScreening.blocked(context, title: title, desc: desc, kind: 'idea')) return;
    if (!mounted) return;
    setState(() => _sending = true);
    try {
      final ref = await ideasStore.create(title: title, desc: desc, category: _category!, price: price, privateDetails: _privateController.text);
      if (!mounted) return;
      _titleController.clear();
      _descController.clear();
      _priceController.clear();
      _privateController.clear();
      setState(() {
        _sending = false;
        _category = null;
      });
      await showDialog<void>(
        context: context,
        builder: (d) => AlertDialog(
          title: Text('تم نشر فكرتك ✓', style: GoogleFonts.tajawal(fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('الرقم المرجعي للنشر:', style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary)),
              const SizedBox(height: 4),
              SelectableText(ref, style: GoogleFonts.tajawal(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.primary)),
              const SizedBox(height: 10),
              Text('وقت النشر مسجّل تلقائيًا، وتظهر فكرتك للشركات في سوق الابتكار.', style: GoogleFonts.tajawal(fontSize: 12, height: 1.7)),
            ],
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('تمام'))],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      showSnack(context, 'تعذّر النشر: $e');
    }
  }

  Future<void> _submit() async {
    if (_mode == 1 && widget.challenge == null) return _submitIdea();
    if (_sending) return;
    final ch = _selected;
    if (ch == null) {
      showSnack(context, 'اختر التحدي اللي تقدّم له الحل');
      return;
    }
    final title = _titleController.text.trim();
    final desc = _descController.text.trim();
    if (title.isEmpty || desc.isEmpty) {
      showSnack(context, 'اكتب عنوان الحل ووصفه أولًا');
      return;
    }
    final prev = widget.resubmitOf;
    if (prev != null && !solutionsStore.canResubmit(prev)) {
      showSnack(context, 'لا يمكن إعادة تقديم هذا الحل');
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      showSnack(context, 'انتهت الجلسة، سجّل الدخول من جديد');
      return;
    }
    // فحص الكلمات المحظورة قبل التقديم (يمنع التقديم عند وجود كلمة مطابقة)
    if (await ContentScreening.blocked(context, title: title, desc: desc, kind: 'solution')) return;
    if (!mounted) return;

    setState(() => _sending = true);
    final ref = _newReference();
    try {
      final docRef = await FirebaseFirestore.instance.collection('solutions').add({
        'challengeId': ch.id,
        'challengeTitle': ch.title,
        'companyId': ch.companyId,
        'innovatorId': user.uid,
        'innovatorName': CurrentUser.name,
        'title': title,
        'desc': desc,
        'referenceNo': ref,
        'status': 'pending',
        'attempt': prev == null ? 1 : 2,
        if (prev != null) 'parentId': prev.id,
        // وقت الاستلام يسجّله الخادم، فما يقدر أحد يغيّره
        'createdAt': FieldValue.serverTimestamp(),
      });
      // التفاصيل الخاصة (تظهر للشركة بعد موافقة المبتكر فقط)
      final privateOk = await PrivateDetails.save('solutions', docRef.id, _privateController.text);
      // بصمة الحل لكشف التكرار (تنبيه للأدمن لو التشابه عالي)
      await similarityService.register(kind: 'solution', referenceNo: ref, title: title, desc: desc, challengeId: ch.id);
      // إشعار للشركة صاحبة التحدي
      await AppState.send(
        toUid: ch.companyId,
        title: 'وصل حل جديد',
        body: 'قدّم ${CurrentUser.name} حلًا جديدًا لتحدي «${ch.title}».',
        type: NotifType.newSolution,
      );
      if (!mounted) return;
      _titleController.clear();
      _descController.clear();
      _privateController.clear();
      setState(() {
        _sending = false;
        if (widget.challenge == null) _selected = null;
      });
      if (!privateOk && mounted) showSnack(context, 'أُرسل الحل، لكن تعذّر حفظ التفاصيل الخاصة');
      await showDialog<void>(
        context: context,
        builder: (d) => AlertDialog(
          title: Text('تم إرسال حلّك ✓', style: GoogleFonts.tajawal(fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('الرقم المرجعي لحلك:', style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary)),
              const SizedBox(height: 4),
              SelectableText(ref, style: GoogleFonts.tajawal(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.primary)),
              const SizedBox(height: 10),
              Text('وقت الاستلام مسجّل تلقائيًا، وستحصل على ${ch.points} نقطة عند قبول حلّك.',
                  style: GoogleFonts.tajawal(fontSize: 12, height: 1.7)),
            ],
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('تمام'))],
        ),
      );
      if (!mounted) return;
      // تقييم مجهول لوضوح التحدي (مرة واحدة لكل مبتكر، وقبل قرار الشركة)
      await showClarityDialog(context, challengeId: ch.id);
      if (!mounted) return;
      if (widget.challenge != null && Navigator.of(context).canPop()) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      showSnack(context, AuthService.messageFor(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text(widget.resubmitOf != null ? 'إعادة تقديم الحل' : (widget.challenge == null ? 'إضافة حل أو فكرة' : 'إضافة حل'), style: GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.resubmitOf != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.warningBg, borderRadius: BorderRadius.circular(12)),
                child: Text('هذه محاولتك الثانية والأخيرة لهذا الحل. إذا رُفض مرة أخرى فالرفض نهائي بدون نقاط.',
                    style: GoogleFonts.tajawal(fontSize: 11, color: const Color(0xFF7A4A08), height: 1.6)),
              ),
            if (widget.challenge == null) _buildModeSwitch(),
            if (widget.challenge == null && _mode == 0) _buildChallengePicker(),
            if (widget.challenge == null && _mode == 1)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
                child: Text('فكرة حرة: تُعرض للشركات في سوق الابتكار، وتقدر الشركة تطلب الوصول لها أو شراءها بالسعر اللي تحدده.',
                    style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.primaryDark, height: 1.6)),
              ),
            if (_selected != null && (_mode == 0 || widget.challenge != null))
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
                child: Row(
                  children: [
                    Container(width: 34, height: 34, decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(8))),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_selected!.title, style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 2),
                          Text('${_selected!.price} · ${_selected!.daysLeft} · ${_selected!.points} نقطة', style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            if (_selected != null && (_mode == 0 || widget.challenge != null)) _ChallengeBrief(c: _selected!),
            const SizedBox(height: 18),
            Text(_mode == 1 && widget.challenge == null ? 'عنوان الفكرة *' : 'عنوان الحل *', style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            TextField(
              controller: _titleController,
              style: GoogleFonts.tajawal(fontSize: 13),
              decoration: InputDecoration(hintText: 'مثال: نظام ذكي لتحليل مشاعر العملاء تلقائيًا'),
            ),
            const SizedBox(height: 16),
            Text(_mode == 1 && widget.challenge == null ? 'وصف الفكرة *' : 'وصف الحل *', style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            TextField(
              controller: _descController,
              maxLines: 4,
              style: GoogleFonts.tajawal(fontSize: 13),
              decoration: InputDecoration(hintText: 'اشرح فكرة الحل والخطوات المقترحة لتنفيذه...'),
            ),
            const SizedBox(height: 16),
            Text('التفاصيل الخاصة (اختياري)', style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            TextField(
              controller: _privateController,
              maxLines: 3,
              style: GoogleFonts.tajawal(fontSize: 13),
              decoration: const InputDecoration(hintText: 'تفاصيل التنفيذ والروابط... لا تظهر للشركة إلا بعد موافقتك'),
            ),
            if (_mode == 1 && widget.challenge == null) ..._buildIdeaFields(),
            const SizedBox(height: 18),
            _buildSimilaritySection(),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _sending ? null : _submit,
                icon: _sending
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.send, size: 16),
                label: Text(_mode == 1 && widget.challenge == null ? 'نشر الفكرة في السوق' : 'إرسال الحل'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// التبديل بين: حل لتحدي / فكرة حرة للسوق
  Widget _buildModeSwitch() {
    Widget chip(int value, String label, IconData icon) {
      final sel = _mode == value;
      return Expanded(
        child: GestureDetector(
          onTap: () {
            setState(() {
              _mode = value;
              _sim = null;
            });
            _scheduleCheck();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: sel ? AppColors.primary : AppColors.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, size: 16, color: sel ? Colors.white : AppColors.textSecondary),
              const SizedBox(width: 6),
              Text(label, style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold, color: sel ? Colors.white : AppColors.textSecondary)),
            ]),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(children: [
        chip(0, 'حل لتحدي', Icons.flag_outlined),
        const SizedBox(width: 8),
        chip(1, 'فكرة حرة للسوق', Icons.storefront_outlined),
      ]),
    );
  }

  /// حقول الفكرة الحرة: التصنيف والسعر
  List<Widget> _buildIdeaFields() {
    final cats = kIdeaCategories.where((c) => c != 'الكل').toList();
    return [
      const SizedBox(height: 16),
      Text('التصنيف *', style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final c in cats)
          ChoiceChip(
            label: Text(c),
            selected: _category == c,
            showCheckmark: false,
            onSelected: (_) => setState(() => _category = c),
            labelStyle: GoogleFonts.tajawal(fontSize: 12, color: _category == c ? Colors.white : AppColors.textSecondary),
            selectedColor: AppColors.primary,
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide.none),
          ),
      ]),
      const SizedBox(height: 16),
      Text('السعر (ريال) *', style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      TextField(
        controller: _priceController,
        keyboardType: TextInputType.number,
        style: GoogleFonts.tajawal(fontSize: 13),
        decoration: const InputDecoration(hintText: 'مثال: 15000'),
      ),
    ];
  }

  /// اختيار التحدي (يظهر لما يفتح المبتكر "إضافة حل" من الشريط السفلي)
  Widget _buildChallengePicker() {
    return ListenableBuilder(
      listenable: challengesStore,
      builder: (context, _) {
        final list = challengesStore.all;
        if (list.isEmpty) {
          return Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
            child: Text('لا توجد تحديات منشورة حاليًا، تقدرين تقدّمين حل بعد ما تنشر الشركات تحدياتها.',
                style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textMuted, height: 1.6)),
          );
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('اختر التحدي *', style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: _selected?.id,
                isExpanded: true,
                hint: Text('اختر التحدي اللي تقدّم له الحل', style: GoogleFonts.tajawal(fontSize: 12)),
                items: [
                  for (final c in list)
                    DropdownMenuItem(value: c.id, child: Text('${c.title} — ${c.company}', overflow: TextOverflow.ellipsis, style: GoogleFonts.tajawal(fontSize: 12))),
                ],
                onChanged: (id) {
                  setState(() => _selected = list.firstWhere((c) => c.id == id));
                  _scheduleCheck();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  /// صندوق كشف التكرار: ينتظر نص كافي، ثم يعرض النتيجة الحقيقية
  Widget _buildSimilaritySection() {
    final r = _sim;
    if (r == null || r.score < SimilarityService.showThreshold) {
      final ok = r != null;
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: ok ? AppColors.statusApprovedBg : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(children: [
          if (_checking)
            const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
          else
            Icon(ok ? Icons.verified_outlined : Icons.bolt, size: 16, color: ok ? AppColors.statusApproved : AppColors.textMuted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              ok
                  ? 'تحليل الذكاء الاصطناعي${r!.semantic ? ' (دلالي)' : ''}: لا يوجد تشابه ملحوظ مع أفكار سابقة'
                      '${r.semantic ? '' : aiEnabled ? '\n(مطابقة نصية فقط — تعذّر الاتصال بنموذج Gemini: ${embeddingService.lastError ?? 'غير معروف'})' : '\n(مطابقة نصية فقط — مفتاح Gemini غير مضبوط)'}'
                  : 'تحليل الذكاء الاصطناعي: اكتب العنوان والوصف ليفحص النظام التشابه تلقائيًا',
              style: GoogleFonts.tajawal(fontSize: 12, color: ok ? AppColors.statusApproved : AppColors.textMuted, height: 1.5),
            ),
          ),
        ]),
      );
    }
    return _buildSimilarityBox(r);
  }

  Widget _buildSimilarityBox(SimilarityResult r) {
    final score = r.score;
    final percent = (score * 100).round();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.warningBg, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.bolt, size: 16, color: AppColors.warningAccent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  (_mode == 1 && widget.challenge == null) ? 'تحليل الذكاء الاصطناعي: تشابه مع أفكار مستقلة سابقة' : 'تحليل الذكاء الاصطناعي: تشابه مع حلول سابقة لنفس التحدي',
                  style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF7A4A08)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(r.semantic ? 'نسبة التشابه (تحليل دلالي بنموذج Gemini)' : 'نسبة التشابه (مطابقة نصية)',
              style: GoogleFonts.tajawal(fontSize: 11, color: const Color(0xFF8A6A1E))),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: score.clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: const Color(0xFFF3E1B5),
              valueColor: const AlwaysStoppedAnimation(AppColors.warningAccent),
            ),
          ),
          const SizedBox(height: 6),
          Text('$percent%', style: GoogleFonts.tajawal(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.warningAccent)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.warningAccent, minimumSize: const Size.fromHeight(38), padding: EdgeInsets.zero),
                  onPressed: () => showSnack(context, 'عدّل العنوان أو الوصف لتقليل نسبة التشابه'),
                  child: Text('تعديل الفكرة', style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(38), side: const BorderSide(color: AppColors.warningAccent)),
                  onPressed: () => showInfoSheet(
                    context,
                    title: 'أفكار مشابهة',
                    rows: [
                      for (var i = 0; i < r.percents.length; i++) ('فكرة مشابهة ${i + 1}', 'تشابه ${r.percents[i]}%'),
                    ],
                    note: 'تُعرض نسب التشابه فقط بدون كشف التفاصيل أو أصحابها. النسبة تنبيه ولا تمنع الإرسال.',
                  ),
                  child: Text('عرض الأفكار المشابهة', style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.warningAccent)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// تفاصيل التحدي الكاملة داخل شاشة تقديم الحل (تُعرض عند اختيار التحدي)
class _ChallengeBrief extends StatelessWidget {
  final ChallengeData c;
  const _ChallengeBrief({required this.c});

  Widget _sec(String title, String body) {
    if (body.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
        const SizedBox(height: 3),
        Text(body, style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary, height: 1.7)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Container(
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            initiallyExpanded: true,
            tilePadding: const EdgeInsets.symmetric(horizontal: 14),
            childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            title: Text('تفاصيل التحدي الكاملة', style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold)),
            children: [
              _sec('وصف التحدي', c.desc),
              _sec('المتطلبات', c.requirements.map((e) => '• $e').join('\n')),
              _sec('المخرجات المتوقعة', c.expectedOutput),
              _sec('معايير التقييم', c.evaluationCriteria),
              _sec('الحقوق وشروط الاستخدام', c.rightsTerms),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(10)),
                child: Text(kOpenParticipationNotice, style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.primaryDark, height: 1.6)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}