import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../widgets/feature_card.dart';

/// شاشة "مميزات منصة مُلهم" — نسخة المبتكر.
/// ملاحظة: عنصر "حماية أفكارك IP" الأصلي استُبدل بـ"توثيق فوري للمشاركات"
/// اتساقًا مع قرار حذف موضوع الملكية الفكرية من المشروع.
class InnovatorFeaturesScreen extends StatelessWidget {
  const InnovatorFeaturesScreen({super.key});

  static const _features = [
    (icon: Icons.add_road, label: 'توثيق فوري للمشاركات'),
    (icon: Icons.emoji_events_outlined, label: 'المشاركة في التحديات'),
    (icon: Icons.bolt, label: 'تقييم ذكي بالـAI'),
    (icon: Icons.storefront_outlined, label: 'بيع أفكارك في السوق'),
    (icon: Icons.groups_outlined, label: 'تواصل مع الشركات'),
    (icon: Icons.card_giftcard_outlined, label: 'مكافآت ونقاط'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'مميزات منصة مُلهم',
                style: GoogleFonts.tajawal(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'كل ما تحتاجه كمبتكر لإطلاق أفكارك والنمو في مكان واحد',
                style: GoogleFonts.tajawal(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 22),
              Expanded(
                child: GridView.builder(
                  itemCount: _features.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    childAspectRatio: 1.35,
                  ),
                  itemBuilder: (context, i) => FeatureCard(
                    icon: _features[i].icon,
                    label: _features[i].label,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'أكثر من 1,200 مبتكر انضموا',
                textAlign: TextAlign.center,
                style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textMuted),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {},
                  child: const Text('التالي ←'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
