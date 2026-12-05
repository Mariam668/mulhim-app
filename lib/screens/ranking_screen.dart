import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/ranking_store.dart';
import '../theme/app_theme.dart';
import 'search_screen.dart' show InnovatorPublicProfileScreen;

/// ترتيب المبتكرين حسب النقاط المتراكمة (ترتيب عادي بدون ذكاء اصطناعي).
class RankingScreen extends StatefulWidget {
  const RankingScreen({super.key});

  @override
  State<RankingScreen> createState() => _RankingScreenState();
}

class _RankingScreenState extends State<RankingScreen> {
  String _medal(int rank) => rank == 1 ? '🥇' : rank == 2 ? '🥈' : rank == 3 ? '🥉' : '$rank';

  Widget _row(int i, String name, bool isMe, String trailing, {String? sub, VoidCallback? onTap}) {
    final box = Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isMe ? AppColors.primaryLight : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isMe ? AppColors.primary : Colors.transparent),
      ),
      child: Row(children: [
        SizedBox(
          width: 36,
          child: Text(_medal(i + 1), textAlign: TextAlign.center, style: GoogleFonts.tajawal(fontSize: i < 3 ? 22 : 15, fontWeight: FontWeight.w800, color: AppColors.primary)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(isMe ? '$name (أنت)' : name, style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold)),
            if (sub != null) Text(sub, style: GoogleFonts.tajawal(fontSize: 10, color: AppColors.textMuted)),
          ]),
        ),
        Text(trailing, style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.primary)),
      ]),
    );
    if (onTap == null) return box;
    return InkWell(borderRadius: BorderRadius.circular(16), onTap: onTap, child: box);
  }

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser?.uid;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AppColors.primary, AppColors.primaryDark]),
        ),
        child: SafeArea(
          child: ListenableBuilder(
            listenable: rankingStore,
            builder: (context, _) {
              final list = rankingStore.all;
              final count = list.length;
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 4, 20, 16),
                    child: Row(children: [
                      IconButton(icon: const Icon(Icons.arrow_forward, color: Colors.white), onPressed: () => Navigator.pop(context)),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('ترتيب المبتكرين', style: GoogleFonts.tajawal(fontSize: 19, fontWeight: FontWeight.w800, color: Colors.white)),
                          Text(
                            'مرتبون حسب النقاط المتراكمة وأدائهم السابق',
                            style: GoogleFonts.tajawal(fontSize: 11, color: Colors.white.withOpacity(0.85)),
                          ),
                        ]),
                      ),
                    ]),
                  ),
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.only(topLeft: Radius.circular(28), topRight: Radius.circular(28)),
                      ),
                      child: Column(children: [
                        Expanded(
                          child: count == 0
                              ? Center(child: Text('لا يوجد مبتكرون بعد', style: GoogleFonts.tajawal(color: AppColors.textMuted)))
                              : ListView.separated(
                                      padding: const EdgeInsets.all(20),
                                      itemCount: count,
                                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                                      itemBuilder: (context, i) {
                                        final r = list[i];
                                        return _row(i, r.name, r.uid == me, '${r.points} نقطة',
                                            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => InnovatorPublicProfileScreen(innovator: r))));
                                      },
                                    ),
                        ),
                      ]),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}