import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/info_sheet.dart';
import 'home_screen.dart';

class InterestSelectionScreen extends StatefulWidget {
  const InterestSelectionScreen({super.key});

  @override
  State<InterestSelectionScreen> createState() => _InterestSelectionScreenState();
}

class _InterestSelectionScreenState extends State<InterestSelectionScreen> {
  final _interests = const [
    (icon: Icons.business_center_outlined, label: 'الأعمال والريادة'),
    (icon: Icons.computer_outlined, label: 'التقنية والرقمنة'),
    (icon: Icons.favorite_border, label: 'العلوم والصحة'),
    (icon: Icons.bolt_outlined, label: 'التصميم والإبداع'),
    (icon: Icons.menu_book_outlined, label: 'التعليم والمعرفة'),
    (icon: Icons.eco_outlined, label: 'البيئة والاستدامة'),
  ];

  final _skills = const [
    'البرمجة وتطوير التطبيقات',
    'تحليل البيانات',
    'الذكاء الاصطناعي',
    'التصميم الجرافيكي',
    'تصميم تجربة المستخدم',
    'إدارة المشاريع',
    'التسويق',
    'الكتابة والتواصل',
    'البحث العلمي',
    'الأمن السيبراني',
    'الهندسة',
    'ريادة الأعمال',
  ];

  final Set<int> _selected = {};
  final Set<int> _skillSel = {};
  bool _saving = false;

  /// يحفظ الاهتمامات المختارة في مستند المستخدم (users/{uid}) ثم يدخل التطبيق
  Future<void> _saveAndContinue() async {
    if (_selected.isEmpty) {
      showSnack(context, 'اختر اهتمامًا واحدًا على الأقل');
      return;
    }
    if (_skillSel.isEmpty) {
      showSnack(context, 'اختر مهارة واحدة على الأقل');
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      showSnack(context, 'انتهت الجلسة، سجّل الدخول من جديد');
      return;
    }
    setState(() => _saving = true);
    try {
      final chosen = _selected.toList()..sort();
      final chosenSkills = _skillSel.toList()..sort();
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set(
        {
          'interests': [for (final i in chosen) _interests[i].label],
          'skills': [for (final i in chosenSkills) _skills[i]],
        },
        SetOptions(merge: true),
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeScreen(isCompany: false)),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showSnack(context, AuthService.messageFor(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Icon(Icons.close, color: AppColors.textMuted, size: 20),
              ),
              const SizedBox(height: 8),
              Text('اختر اهتماماتك', style: GoogleFonts.tajawal(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                'ساعدنا في تخصيص التحديات والتوصيات المناسبة لك',
                style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
                  child: Text('${_selected.length} اهتمامات مختارة ✓', style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.primary)),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView(
                  children: [
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _interests.length,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 1.5,
                      ),
                      itemBuilder: (context, i) {
                        final isSel = _selected.contains(i);
                        return GestureDetector(
                          onTap: () => setState(() => isSel ? _selected.remove(i) : _selected.add(i)),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: isSel ? AppColors.primary : Colors.transparent, width: 1.4),
                            ),
                            child: Stack(
                              children: [
                                if (isSel)
                                  const Positioned(top: 0, left: 0, child: Icon(Icons.check_circle, size: 16, color: AppColors.primary)),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Icon(_interests[i].icon, color: AppColors.primary),
                                    const SizedBox(height: 10),
                                    Text(_interests[i].label, style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 24),
                    Text('حدد مهاراتك', style: GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(
                      'تظهر المهارات في ملفك الشخصي، أما التحديات فتُرشَّح حسب اهتماماتك',
                      style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
                        child: Text('${_skillSel.length} مهارات مختارة ✓', style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.primary)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (var i = 0; i < _skills.length; i++)
                          FilterChip(
                            label: Text(_skills[i], style: GoogleFonts.tajawal(fontSize: 12)),
                            selected: _skillSel.contains(i),
                            showCheckmark: false,
                            selectedColor: AppColors.primaryLight,
                            backgroundColor: AppColors.surface,
                            side: BorderSide(color: _skillSel.contains(i) ? AppColors.primary : Colors.transparent),
                            onSelected: (v) => setState(() => v ? _skillSel.add(i) : _skillSel.remove(i)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(vertical: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(14)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Icon(Icons.bolt, size: 14, color: AppColors.primary),
                      const SizedBox(width: 6),
                      Text('تخصيص ذكي بواسطة AI', style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary)),
                    ]),
                    const SizedBox(height: 4),
                    Text(
                      'سيستخدم النظام اهتماماتك لتخصيص التحديات المناسبة والتوصيات الذكية',
                      style: GoogleFonts.tajawal(fontSize: 10.5, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saving ? null : _saveAndContinue,
                  child: _saving
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('متابعة →'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}