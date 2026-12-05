import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/app_data.dart';
import '../services/content_screening.dart';
import '../services/ideas_store.dart';
import '../theme/app_theme.dart';
import '../widgets/info_sheet.dart';

/// المبتكر ينشر فكرة في السوق (تظهر للشركات فقط)
class IdeaCreationScreen extends StatefulWidget {
  const IdeaCreationScreen({super.key});

  @override
  State<IdeaCreationScreen> createState() => _IdeaCreationScreenState();
}

class _IdeaCreationScreenState extends State<IdeaCreationScreen> {
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _price = TextEditingController();
  final _private = TextEditingController();
  String? _category;
  bool _sending = false;

  List<String> get _categories => kIdeaCategories.where((c) => c != 'الكل').toList();

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _price.dispose();
    _private.dispose();
    super.dispose();
  }

  Future<void> _publish() async {
    final title = _title.text.trim();
    final desc = _desc.text.trim();
    final price = int.tryParse(_price.text.replaceAll(RegExp(r'[^0-9]'), ''));
    if (title.isEmpty || desc.isEmpty) {
      showSnack(context, 'اكتب عنوان الفكرة ووصفها');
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
      final ref = await ideasStore.create(title: title, desc: desc, category: _category!, price: price, privateDetails: _private.text);
      if (!mounted) return;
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
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      showSnack(context, 'تعذّر النشر: $e');
    }
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 6),
        child: Text(t, style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text('فكرة جديدة', style: GoogleFonts.tajawal(fontWeight: FontWeight.w800)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _label('عنوان الفكرة *'),
            TextField(controller: _title, decoration: const InputDecoration(hintText: 'مثال: منصة الزراعة الذكية')),
            _label('وصف الفكرة (ملخص عام يراه الجميع) *'),
            TextField(controller: _desc, maxLines: 4, decoration: const InputDecoration(hintText: 'اشرح الفكرة وما الذي تقدّمه للشركة...')),
            _label('التفاصيل الخاصة (اختياري)'),
            TextField(
              controller: _private,
              maxLines: 4,
              decoration: const InputDecoration(hintText: 'تفاصيل التنفيذ والروابط... لا تظهر للشركة إلا بعد موافقتك'),
            ),
            _label('التصنيف *'),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final c in _categories)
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
            _label('السعر (ريال) *'),
            TextField(controller: _price, keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: 'مثال: 15000')),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _sending ? null : _publish,
                child: Text(_sending ? 'جاري النشر...' : 'نشر في السوق'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}