import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/app_data.dart';
import '../services/ideas_store.dart';
import '../services/purchases_store.dart';
import '../theme/app_theme.dart';
import '../widgets/info_sheet.dart';
import 'idea_creation_screen.dart';

/// أفكاري في السوق (المبتكر): نشر فكرة جديدة + إدارة طلبات الشراء ومراحل الصفقة
class MyIdeasScreen extends StatelessWidget {
  const MyIdeasScreen({super.key});

  Future<void> _respond(BuildContext context, PurchaseRequest p, bool accept) async {
    final err = await purchasesStore.respond(p, accept);
    if (!context.mounted) return;
    showSnack(context, err ?? (accept ? 'تم قبول الطلب وحُجزت الفكرة للشركة 48 ساعة' : 'تم رفض الطلب'));
  }

  Future<void> _delivered(BuildContext context, PurchaseRequest p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text('تأكيد التسليم', style: GoogleFonts.tajawal(fontWeight: FontWeight.bold)),
        content: Text(
          'أكّد أنك سلّمت فكرة «${p.ideaTitle}» لـ ${p.companyName}. بعد تأكيد الشركة للاستلام يتحوّل المبلغ ${p.priceText} إليك.',
          style: GoogleFonts.tajawal(height: 1.7),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('تأكيد التسليم')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final err = await purchasesStore.markDelivered(p);
    if (!context.mounted) return;
    showSnack(context, err ?? 'تم تأكيد التسليم، بانتظار تأكيد الشركة للاستلام');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text('أفكاري في السوق', style: GoogleFonts.tajawal(fontWeight: FontWeight.w800)),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([ideasStore, purchasesStore]),
          builder: (context, _) {
            final list = ideasStore.mine;
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const IdeaCreationScreen())),
                    child: const Text('+ فكرة جديدة'),
                  ),
                ),
                const SizedBox(height: 16),
                if (list.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 20),
                    child: Text('ما نشرت أي فكرة بعد، الشركات ما تشوف إلا أفكارك المنشورة هنا.',
                        textAlign: TextAlign.center, style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textMuted)),
                  ),
                for (final idea in list)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _IdeaTile(
                      idea: idea,
                      onRespond: (p, a) => _respond(context, p, a),
                      onDelivered: (p) => _delivered(context, p),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _IdeaTile extends StatelessWidget {
  final IdeaItem idea;
  final void Function(PurchaseRequest p, bool accept) onRespond;
  final void Function(PurchaseRequest p) onDelivered;
  const _IdeaTile({required this.idea, required this.onRespond, required this.onDelivered});

  @override
  Widget build(BuildContext context) {
    final sold = idea.status == 'sold';
    final reserved = idea.status == 'reserved';
    final pending = sold ? <PurchaseRequest>[] : purchasesStore.pendingForIdea(idea.id);
    final progress = purchasesStore.progressForIdea(idea.id);
    final badgeText = sold ? 'مباعة' : reserved ? 'محجوزة' : 'معروضة';
    final badgeColor = sold ? AppColors.statusApproved : reserved ? AppColors.statusPending : AppColors.primary;
    final badgeBg = sold ? AppColors.statusApprovedBg : reserved ? AppColors.statusPendingBg : AppColors.primaryLight;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Text(idea.title, style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold))),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(8)),
              child: Text(badgeText, style: GoogleFonts.tajawal(fontSize: 10, fontWeight: FontWeight.bold, color: badgeColor)),
            ),
          ]),
          const SizedBox(height: 4),
          Text('${idea.category} · ${idea.price}', style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textMuted)),
          if (idea.referenceNo.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('المرجع: ${idea.referenceNo}', style: GoogleFonts.tajawal(fontSize: 10, color: AppColors.textMuted)),
          ],
          // الصفقة الجارية أو المكتملة
          for (final p in progress) ...[
            const Divider(height: 20),
            Text('صفقة مع ${p.companyName}', style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            Text('${p.priceText} · ${p.statusLabel}', style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textMuted)),
            if (p.status == 'reserved') ...[
              const SizedBox(height: 2),
              Text(p.deadlineText, style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.statusPending, fontWeight: FontWeight.bold)),
            ],
            if (p.status == 'held') ...[
              const SizedBox(height: 4),
              Text('دفعت الشركة والمبلغ محجوز لدى المنصة${p.cardLast4.isEmpty ? '' : ' (بطاقة تنتهي بـ ${p.cardLast4})'}.',
                  style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textSecondary, height: 1.6)),
              const SizedBox(height: 8),
              SizedBox(width: double.infinity, child: ElevatedButton(onPressed: () => onDelivered(p), child: const Text('تأكيد التسليم'))),
            ],
            if (p.isDone && p.referenceNo.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text('الرقم المرجعي: ${p.referenceNo}', style: GoogleFonts.tajawal(fontSize: 10, color: AppColors.textMuted)),
            ],
          ],
          // طلبات شراء جديدة بانتظار ردك
          for (final p in pending) ...[
            const Divider(height: 20),
            Text('طلب شراء من ${p.companyName}', style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            Text('${p.priceText} · ${p.timeAgo}', style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textMuted)),
            if (reserved) ...[
              const SizedBox(height: 4),
              Text('الفكرة محجوزة لطلب آخر، تقدر تقبل هذا الطلب إذا انتهت مهلة الحجز.',
                  style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textSecondary, height: 1.6)),
            ],
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: ElevatedButton(onPressed: reserved ? null : () => onRespond(p, true), child: const Text('قبول وحجز ✓'))),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => onRespond(p, false),
                  child: Text('رفض', style: GoogleFonts.tajawal(color: AppColors.statusRejected, fontWeight: FontWeight.bold)),
                ),
              ),
            ]),
          ],
        ],
      ),
    );
  }
}
