import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/clarity_service.dart';
import '../theme/app_theme.dart';
import 'info_sheet.dart';

/// نافذة تقييم وضوح التحدي (مجهولة). ترجّع true إذا أُرسل التقييم.
/// لا تظهر إذا سبق للمبتكر تقييم هذا التحدي.
Future<bool> showClarityDialog(BuildContext context, {required String challengeId}) async {
  if (await ClarityService.hasRated(challengeId)) return false;
  if (!context.mounted) return false;
  bool? desc;
  bool? criteria;
  bool sending = false;
  final sent = await showDialog<bool>(
    context: context,
    builder: (d) => StatefulBuilder(
      builder: (d, setS) {
        Widget row(String label, bool? value, void Function(bool) onPick) {
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Row(children: [
              ChoiceChip(
                label: const Text('واضح'),
                selected: value == true,
                onSelected: (_) => setS(() => onPick(true)),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('غير واضح'),
                selected: value == false,
                onSelected: (_) => setS(() => onPick(false)),
              ),
            ]),
            const SizedBox(height: 12),
          ]);
        }

        return AlertDialog(
          title: Text('قيّم وضوح التحدي', style: GoogleFonts.tajawal(fontWeight: FontWeight.bold, fontSize: 15)),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(10)),
                child: Text(
                  'تقييمك مجهول تمامًا: لا تعرف الشركة من قيّم، ولا ترى إلا النتائج المجمّعة بعد وصول 3 تقييمات على الأقل.',
                  style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.primaryDark, height: 1.6),
                ),
              ),
              const SizedBox(height: 12),
              row('وصف التحدي ومتطلباته', desc, (v) => desc = v),
              row('معايير التقييم', criteria, (v) => criteria = v),
            ]),
          ),
          actions: [
            TextButton(onPressed: sending ? null : () => Navigator.pop(d, false), child: const Text('لاحقًا')),
            TextButton(
              onPressed: (desc == null || criteria == null || sending)
                  ? null
                  : () async {
                      setS(() => sending = true);
                      final err = await ClarityService.submit(challengeId: challengeId, descClear: desc!, criteriaClear: criteria!);
                      if (!d.mounted) return;
                      if (err != null) {
                        setS(() => sending = false);
                        showSnack(d, err);
                      } else {
                        Navigator.pop(d, true);
                      }
                    },
              child: const Text('إرسال التقييم'),
            ),
          ],
        );
      },
    ),
  );
  if (sent == true && context.mounted) showSnack(context, 'شكرًا، وصل تقييمك المجهول');
  return sent == true;
}

/// بطاقة تذكير المبتكر بتقييم وضوح التحدي (تظهر بعد التقديم وقبل قرار الشركة).
class ClarityPrompt extends StatefulWidget {
  final String challengeId, innovatorId, status;
  const ClarityPrompt({super.key, required this.challengeId, required this.innovatorId, required this.status});

  @override
  State<ClarityPrompt> createState() => _ClarityPromptState();
}

class _ClarityPromptState extends State<ClarityPrompt> {
  bool? _rated;

  bool get _mine => FirebaseAuth.instance.currentUser?.uid == widget.innovatorId;

  @override
  void initState() {
    super.initState();
    if (_mine && widget.status == 'pending' && widget.challengeId.isNotEmpty) {
      ClarityService.hasRated(widget.challengeId).then((v) {
        if (mounted) setState(() => _rated = v);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_mine || widget.status != 'pending' || _rated != false) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('قيّم وضوح التحدي (مجهول)', style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primaryDark)),
        const SizedBox(height: 4),
        Text('يساعد تقييمك الشركات على تحسين تحدياتها، ولا تعرف الشركة من قيّم.',
            style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.primaryDark, height: 1.6)),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () async {
            final done = await showClarityDialog(context, challengeId: widget.challengeId);
            if (done && mounted) setState(() => _rated = true);
          },
          child: Text('قيّم الآن', style: GoogleFonts.tajawal(fontWeight: FontWeight.bold)),
        ),
      ]),
    );
  }
}

/// ملخص وضوح التحدي لصاحب التحدي: لا يظهر إلا بعد 3 تقييمات على الأقل.
class ClaritySummaryCard extends StatelessWidget {
  final String challengeId;
  const ClaritySummaryCard({super.key, required this.challengeId});

  Widget _line(String label, int percent) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(label, style: GoogleFonts.tajawal(fontSize: 12)),
          Text('$percent% واضح', style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ClaritySummary>(
      future: ClarityService.summaryFor(challengeId),
      builder: (context, snap) {
        if (!snap.hasData) return const SizedBox.shrink();
        final s = snap.data!;
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 14),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('وضوح التحدي من وجهة نظر المبتكرين', style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            Text('تقييمات مجهولة، تظهر نتائجها المجمّعة بعد وصول 3 تقييمات على الأقل.',
                style: GoogleFonts.tajawal(fontSize: 10, color: AppColors.textMuted)),
            if (!s.ready)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('لم يكتمل العدد الكافي من التقييمات بعد.', style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary)),
              )
            else ...[
              _line('وصف التحدي ومتطلباته', s.descPercent),
              _line('معايير التقييم', s.criteriaPercent),
            ],
          ]),
        );
      },
    );
  }
}
