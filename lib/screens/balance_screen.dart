import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/app_data.dart';
import '../services/purchases_store.dart';
import '../services/solutions_store.dart';
import '../theme/app_theme.dart';

/// رصيد المبتكر: ما وصله فعلًا (مبيعات أفكار مكتملة + مكافآت مالية) وما هو قيد التحويل.
class BalanceScreen extends StatelessWidget {
  const BalanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([purchasesStore, solutionsStore]),
      builder: (context, _) {
        final sales = purchasesStore.items.where((p) => p.isDone).toList();
        final rewards = solutionsStore.items.where((s) => s.rewardAmount > 0).toList();
        final inProgress = purchasesStore.items.where((p) => p.status == 'held' || p.status == 'delivered').toList();
        final salesTotal = sales.fold<int>(0, (a, p) => a + p.price);
        final rewardsTotal = rewards.fold<int>(0, (a, s) => a + s.rewardAmount);
        final pendingTotal = inProgress.fold<int>(0, (a, p) => a + p.price);
        final balance = salesTotal + rewardsTotal;

        Widget row(IconData icon, AccentPair a, String title, String sub, String amount) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
              child: Row(children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(color: a.bg, borderRadius: BorderRadius.circular(10)),
                  child: Icon(icon, size: 17, color: a.fg),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
                    Text(sub, style: GoogleFonts.tajawal(fontSize: 10, color: AppColors.textMuted)),
                  ]),
                ),
                Text(amount, style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.w800, color: a.fg)),
              ]),
            );

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.background,
            elevation: 0,
            title: Text('الرصيد', style: GoogleFonts.tajawal(fontWeight: FontWeight.w800)),
          ),
          body: SafeArea(
            child: ListView(padding: const EdgeInsets.all(20), children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [AppColors.primary, AppColors.primaryDark]),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('رصيدك المتاح', style: GoogleFonts.tajawal(fontSize: 12, color: Colors.white70)),
                  const SizedBox(height: 4),
                  Text(formatPrice(balance), style: GoogleFonts.tajawal(fontSize: 28, fontWeight: FontWeight.w800, color: Colors.white)),
                  if (pendingTotal > 0) ...[
                    const SizedBox(height: 6),
                    Text('${formatPrice(pendingTotal)} قيد التحويل (محتجزة لدى المنصة حتى تأكيد الاستلام)',
                        style: GoogleFonts.tajawal(fontSize: 11, color: Colors.white70)),
                  ],
                ]),
              ),
              const SizedBox(height: 18),
              Text('العمليات', style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              if (sales.isEmpty && rewards.isEmpty && inProgress.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text('لا توجد عمليات بعد. تظهر هنا مبيعات أفكارك والمكافآت المالية على حلولك.',
                      textAlign: TextAlign.center, style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textMuted, height: 1.6)),
                ),
              for (final p in inProgress)
                row(Icons.hourglass_top, AppColors.accentAmber, 'بيع فكرة: ${p.ideaTitle}', 'قيد التحويل · ${p.statusLabel}', formatPrice(p.price)),
              for (final p in sales)
                row(Icons.lightbulb_outline, AppColors.accentTeal, 'بيع فكرة: ${p.ideaTitle}', 'وصلك المبلغ · ${p.companyName}', '+ ${formatPrice(p.price)}'),
              for (final s in rewards)
                row(Icons.card_giftcard, AppColors.accentBlue, 'مكافأة على حل: ${s.title}', 'مكافأة مالية من الشركة', '+ ${formatPrice(s.rewardAmount)}'),
            ]),
          ),
        );
      },
    );
  }
}