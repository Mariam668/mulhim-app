import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/app_data.dart';
import '../models/app_state.dart';
import '../services/content_screening.dart';
import '../services/auth_service.dart';
import '../services/current_user.dart';
import '../services/report_store.dart';
import '../theme/app_theme.dart';
import '../widgets/account_status_banner.dart';
import '../widgets/info_sheet.dart';

class ChallengeCreationScreen extends StatefulWidget {
  const ChallengeCreationScreen({super.key});

  @override
  State<ChallengeCreationScreen> createState() => _ChallengeCreationScreenState();
}

class _ChallengeCreationScreenState extends State<ChallengeCreationScreen> {
  // الحافز اختياري: 0 بدون حافز مالي، 1 مكافأة مالية (دفع تجريبي)، 2 شراكة عمل (عبر الرسائل)
  int _rewardIndex = 0;
  static const _rewardKeys = ['none', 'money', 'partnership'];
  static const _rewardLabels = ['بدون حافز مالي', 'مكافأة مالية', 'شراكة عمل'];

  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _requirements = TextEditingController();
  final _amount = TextEditingController();
  final _expectedOutput = TextEditingController();
  final _criteria = TextEditingController();
  final _rights = TextEditingController();
  final _deadlineText = TextEditingController();

  String? _category;
  DateTime? _deadline;
  bool _publishing = false;

  List<String> get _categories => kIdeaCategories.where((c) => c != 'الكل').toList();

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _requirements.dispose();
    _amount.dispose();
    _expectedOutput.dispose();
    _criteria.dispose();
    _rights.dispose();
    _deadlineText.dispose();
    super.dispose();
  }

  /// يقبل الأرقام العربية والإنجليزية ويتجاهل الفواصل
  int _toInt(String s) {
    const ar = '٠١٢٣٤٥٦٧٨٩';
    final buf = StringBuffer();
    for (final ch in s.runes.map(String.fromCharCode)) {
      final i = ar.indexOf(ch);
      if (i >= 0) {
        buf.write(i);
      } else if (RegExp(r'\d').hasMatch(ch)) {
        buf.write(ch);
      }
    }
    return int.tryParse(buf.toString()) ?? 0;
  }

  String _fmt(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _deadline ?? now.add(const Duration(days: 14)),
      firstDate: now.add(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (d == null) return;
    setState(() {
      _deadline = DateTime(d.year, d.month, d.day, 23, 59);
      _deadlineText.text = '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';
    });
  }

  Future<void> _publish() async {
    if (!ensureApprovedCompany(context)) return;
    final title = _title.text.trim();
    final desc = _desc.text.trim();
    final amount = _toInt(_amount.text);

    if (title.isEmpty || desc.isEmpty) {
      showSnack(context, 'اكتب عنوان التحدي ووصفه');
      return;
    }
    if (_category == null) {
      showSnack(context, 'اختر تصنيف التحدي');
      return;
    }
    if (_rewardIndex == 1 && amount <= 0) {
      showSnack(context, 'اكتب قيمة المكافأة المالية');
      return;
    }
    if (_expectedOutput.text.trim().isEmpty || _criteria.text.trim().isEmpty || _rights.text.trim().isEmpty) {
      showSnack(context, 'اكتب المخرجات المتوقعة ومعايير التقييم والحقوق وشروط الاستخدام');
      return;
    }
    if (_deadline == null) {
      showSnack(context, 'اختر الموعد النهائي للتحدي');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      showSnack(context, 'انتهت الجلسة، سجّل الدخول من جديد');
      return;
    }

    final reqs = _requirements.text.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();


    if (await ContentScreening.blocked(
      context,
      title: title,
      desc: '$desc\n${_expectedOutput.text}\n${_criteria.text}\n${_rights.text}\n${reqs.join('\n')}',
      kind: 'challenge',
    )) return;

    setState(() => _publishing = true);
    try {
      await FirebaseFirestore.instance.collection('challenges').add({
        'isHidden': false,
        'reportCount': 0,
        'companyId': user.uid,
        'company': CurrentUser.name,
        'tag': CurrentUser.firstName,
        'title': title,
        'desc': desc,
        'category': _category,
        'rewardType': _rewardKeys[_rewardIndex],
        'price': _rewardIndex == 1 ? '${_fmt(amount)} ريال' : (_rewardIndex == 2 ? 'شراكة عمل' : 'بدون حافز مالي'),
        'expectedOutput': _expectedOutput.text.trim(),
        'evaluationCriteria': _criteria.text.trim(),
        'rightsTerms': _rights.text.trim(),
        'requirements': reqs.isEmpty
            ? ['وصف واضح للحل وآلية عمله', 'توضيح الأدوات والتقنيات المقترحة', 'خطة تنفيذ مختصرة']
            : reqs,
        'deadline': Timestamp.fromDate(_deadline!),
        'status': 'open',
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      showSnack(context, 'تم نشر التحدي بنجاح');
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _publishing = false);
      showSnack(context, AuthService.messageFor(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text('تحدي جديد', style: GoogleFonts.tajawal(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('إضافة تحدي جديد', style: GoogleFonts.tajawal(fontSize: 18, fontWeight: FontWeight.w800)),
            Text('أليم الآخرين من خلال خلق تحدٍ جديد يبقي بمهارات', style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textSecondary)),
            const SizedBox(height: 14),
            const SizedBox(height: 16),
            _label('عنوان التحدي *'),
            TextField(controller: _title, decoration: const InputDecoration(hintText: 'مثال: تصميم تجربة مستخدم مبتكرة')),
            const SizedBox(height: 14),
            _label('وصف التحدي *'),
            TextField(controller: _desc, maxLines: 3, decoration: const InputDecoration(hintText: 'اشرح تفاصيل التحدي، المعايير، والهدف المطلوب...')),
            const SizedBox(height: 14),
            _label('تصنيف التحدي *'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in _categories)
                  ChoiceChip(
                    label: Text(c),
                    selected: _category == c,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _category = c),
                    labelStyle: GoogleFonts.tajawal(fontSize: 11, color: _category == c ? Colors.white : AppColors.textSecondary),
                    selectedColor: AppColors.primary,
                    backgroundColor: AppColors.surface,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide.none),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            _label('المتطلبات (كل سطر متطلب)'),
            TextField(controller: _requirements, maxLines: 3, decoration: const InputDecoration(hintText: 'مثال:\nوصف واضح للحل\nخطة تنفيذ مختصرة')),
            const SizedBox(height: 14),
            _label('المخرجات المتوقعة *'),
            TextField(controller: _expectedOutput, maxLines: 3, decoration: const InputDecoration(hintText: 'ما الذي تتوقع أن يسلّمه المبتكر؟ مثال: نموذج أولي مع وثيقة شرح')),
            const SizedBox(height: 14),
            _label('معايير التقييم *'),
            TextField(controller: _criteria, maxLines: 3, decoration: const InputDecoration(hintText: 'على أي أساس ستقيّم الحلول؟ مثال: الابتكار، قابلية التنفيذ، الأثر')),
            const SizedBox(height: 14),
            _label('الحقوق وشروط الاستخدام *'),
            TextField(controller: _rights, maxLines: 3, decoration: const InputDecoration(hintText: 'اكتب شروط استخدام الحلول المقدمة وحقوق المبتكر')),
            const SizedBox(height: 14),
            _label('الحافز (اختياري)'),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 2.2,
              children: [
                _rewardOption(0, Icons.block_outlined, 'بدون حافز مالي'),
                _rewardOption(1, Icons.emoji_events_outlined, 'مكافأة مالية'),
                _rewardOption(2, Icons.group_outlined, 'شراكة عمل'),
              ],
            ),
            if (_rewardIndex == 1) ...[
              const SizedBox(height: 14),
              _label('قيمة المكافأة (ريال) *'),
              TextField(controller: _amount, keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: 'مثال: 5000')),
            ],
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
              child: Text('نقاط الاعتراف يمنحها النظام تلقائيًا: $kAcceptPoints نقطة عند قبول الحل و$kRecognitionPoints نقطة عند الرفض، إضافة إلى الشارة الرقمية وشهادة التنفيذ.',
                  style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.primary, height: 1.6)),
            ),
            const SizedBox(height: 14),
            _label('مدة التحدي *'),
            TextField(
              controller: _deadlineText,
              readOnly: true,
              onTap: _pickDeadline,
              decoration: const InputDecoration(hintText: 'اختر الموعد النهائي', suffixIcon: Icon(Icons.calendar_today_outlined, size: 16)),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _publishing ? null : _publish,
                child: _publishing
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('نشر التحدي'),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(onPressed: () => showSnack(context, 'تم حفظ التحدي كمسودة'), child: Text('حفظ كمسودة', style: GoogleFonts.tajawal(fontSize: 13, color: AppColors.textSecondary))),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text, style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
      );

  Widget _rewardOption(int index, IconData icon, String label) {
    final selected = _rewardIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _rewardIndex = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryLight : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? AppColors.primary : Colors.transparent, width: 1.3),
        ),
        child: Row(children: [
          Icon(icon, size: 16, color: selected ? AppColors.primary : AppColors.textSecondary),
          const SizedBox(width: 8),
          Text(label, style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.bold, color: selected ? AppColors.primary : AppColors.textPrimary)),
        ]),
      ),
    );
  }
}
