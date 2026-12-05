import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/app_data.dart';
import '../theme/app_theme.dart';

/// شاشة "ما يميز مُلهم": العناصر الابتكارية الثلاثة في المنصة.
class InnovationsScreen extends StatelessWidget {
  const InnovationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text('ما يميز مُلهم', style: GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('ثلاثة عناصر ابتكارية في المنصة', style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(height: 14),
          _card(
            icon: Icons.fingerprint,
            title: 'كشف التشابه بالذكاء الاصطناعي',
            body: 'قبل إرسال حلك أو فكرتك يحلل النظام معناها ويعرض لك نسبة التشابه. يقارن الحل بحلول نفس التحدي فقط، والفكرة المستقلة بالأفكار المستقلة فقط. النسبة تنبيه ولا تمنع الإرسال، وتصل الأدمن تنبيهات التشابه المرتفع.',
          ),
          _card(
            icon: Icons.recommend_outlined,
            title: 'توصيات تحديات مخصصة',
            body: 'يقارن النظام معنى اهتماماتك بمعنى كل تحدٍّ، ويرتب لك التحديات الأكثر توافقًا مع ملفك ويعرض نسبة التوافق.',
          ),
          _card(
            icon: Icons.emoji_events_outlined,
            title: 'تقدير على ثلاث مراحل',
            body: 'يعترف النظام بمساهمتك في كل مرحلة، وتحصل على النقاط تلقائيًا:',
            extra: Column(children: [
              _stage('الرفض', '$kRecognitionPoints نقطة'),
              _stage('القبول', '$kAcceptPoints نقطة وشارة رقمية'),
              _stage('التنفيذ', '$kImplementPoints نقطة وشهادة تنفيذ'),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _card({required IconData icon, required String title, required String body, Widget? extra}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, size: 20, color: AppColors.primary),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(title, style: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.bold))),
          ]),
          const SizedBox(height: 10),
          Text(body, style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary, height: 1.8)),
          if (extra != null) ...[const SizedBox(height: 10), extra],
        ],
      ),
    );
  }

  Widget _stage(String name, String reward) => Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(10)),
        child: Row(children: [
          Expanded(child: Text(name, style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primaryDark))),
          Text(reward, style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.primary)),
        ]),
      );
}
