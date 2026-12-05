import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/app_data.dart';
import '../screens/detail_screens.dart';
import '../theme/app_theme.dart';

/// بطاقة تحدي (قابلة للضغط) — تظهر تحتها النقاط التي سيحصل عليها المبتكر.
class ChallengeCard extends StatelessWidget {
  final ChallengeData challenge;
  final bool showMatch;
  const ChallengeCard({super.key, required this.challenge, this.showMatch = true});

  void _open(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => ChallengeDetailsScreen(challenge: challenge)));
  }

  @override
  Widget build(BuildContext context) {
    final c = challenge;
    final cc = AppColors.companyColor(c.company);
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _open(context),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: cc.bg, borderRadius: BorderRadius.circular(6)),
                  child: Text(c.tag, style: GoogleFonts.tajawal(fontSize: 10, fontWeight: FontWeight.bold, color: cc.fg)),
                ),
                const SizedBox(width: 6),
                Text(c.company, style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textMuted)),
              ]),
              const SizedBox(height: 6),
              Text(c.title, style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold)),
              if (showMatch) ...[
                const SizedBox(height: 6),
                Row(children: [
                  const Icon(Icons.bolt, size: 12, color: AppColors.statusApproved),
                  const SizedBox(width: 4),
                  Text('متوافق مع اهتماماتك ${c.matchPercent}%', style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.statusApproved)),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(color: AppColors.statusApprovedBg, borderRadius: BorderRadius.circular(6)),
                    child: Text('ذكاء اصطناعي', style: GoogleFonts.tajawal(fontSize: 9, fontWeight: FontWeight.bold, color: AppColors.statusApproved)),
                  ),
                ]),
              ],
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(10)),
                child: Row(children: [
                  const Icon(Icons.star_rounded, size: 16, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Text('يمنحك النظام ${c.points} نقطة عند القبول',
                      style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary)),
                ]),
              ),
              const SizedBox(height: 10),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(c.price, style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold)),
                  Text(c.daysLeft, style: GoogleFonts.tajawal(fontSize: 10, color: AppColors.textMuted)),
                ]),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(minimumSize: const Size(0, 34), padding: const EdgeInsets.symmetric(horizontal: 16)),
                  onPressed: () => _open(context),
                  child: Text('عرض التحدي', style: GoogleFonts.tajawal(fontSize: 11)),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}