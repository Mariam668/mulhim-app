import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/app_data.dart';
import '../services/challenges_store.dart';
import '../services/companies_store.dart';
import '../services/ideas_store.dart';
import '../services/ranking_store.dart';
import '../theme/app_theme.dart';
import 'detail_screens.dart';

/// بحث سريع بالاسم: النتائج تظهر فور الكتابة.
/// - المبتكر: التحديات، الشركات، المبتكرون.
/// - الشركة: تحدياتها، أفكار السوق، المبتكرون.
class SearchScreen extends StatefulWidget {
  final bool isCompany;
  const SearchScreen({super.key, required this.isCompany});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String _query = '';

  /// توحيد الكتابة العربية: يتجاهل التشكيل ويوحّد الهمزات والياء والتاء المربوطة
  static String _norm(String s) {
    var t = s.toLowerCase();
    t = t.replaceAll(RegExp(r'[ً-ْـ]'), '');
    t = t.replaceAll(RegExp('[أإآ]'), 'ا').replaceAll('ى', 'ي').replaceAll('ة', 'ه');
    return t.trim();
  }

  bool _match(List<String> fields) {
    final words = _norm(_query).split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return false;
    final hay = _norm(fields.join(' '));
    return words.every(hay.contains);
  }

  Widget _section(String title, List<Widget> tiles) {
    if (tiles.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Text('$title (${tiles.length})', style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold)),
      ),
      ...tiles,
    ]);
  }

  Widget _tile(IconData icon, String title, String subtitle, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, size: 18, color: AppColors.primary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold)),
                  if (subtitle.isNotEmpty)
                    Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textMuted)),
                ]),
              ),
              const Icon(Icons.chevron_left, size: 18, color: AppColors.textMuted),
            ]),
          ),
        ),
      ),
    );
  }

  void _go(Widget screen) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text('بحث', style: GoogleFonts.tajawal(fontWeight: FontWeight.w800)),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([challengesStore, ideasStore, rankingStore, companiesStore]),
          builder: (context, _) {
            final searching = _query.trim().isNotEmpty;

            final challengeTiles = <Widget>[];
            final ideaTiles = <Widget>[];
            final companyTiles = <Widget>[];
            final innovatorTiles = <Widget>[];

            if (searching) {
              for (final c in kChallenges) {
                if (widget.isCompany && c.companyId != uid) continue;
                if (_match([c.title, c.company, c.category, c.desc])) {
                  challengeTiles.add(_tile(Icons.flag_outlined, c.title, '${c.company} · ${c.category}',
                      () => _go(ChallengeDetailsScreen(challenge: c, companyView: widget.isCompany))));
                }
              }
              if (widget.isCompany) {
                for (final i in ideasStore.available) {
                  if (_match([i.title, i.author, i.category, i.desc])) {
                    ideaTiles.add(_tile(Icons.lightbulb_outline, i.title, '${i.author} · ${i.price}', () => _go(IdeaDetailsScreen(idea: i))));
                  }
                }
              } else {
                for (final co in companiesStore.all) {
                  if (_match([co.name, co.tag])) {
                    companyTiles.add(_tile(Icons.business_outlined, co.name, 'شركة', () => _go(CompanyDetailsScreen(company: co))));
                  }
                }
              }
              for (final r in rankingStore.all) {
                if (_match([r.name])) {
                  innovatorTiles.add(_tile(Icons.person_outline, r.name, 'مبتكر · ${r.points} نقطة', () => _go(InnovatorPublicProfileScreen(innovator: r))));
                }
              }
            }

            final nothing = challengeTiles.isEmpty && ideaTiles.isEmpty && companyTiles.isEmpty && innovatorTiles.isEmpty;
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
                  child: TextField(
                    autofocus: true,
                    onChanged: (v) => setState(() => _query = v),
                    style: GoogleFonts.tajawal(fontSize: 13),
                    decoration: InputDecoration(
                      isCollapsed: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
                      filled: false,
                      hintText: widget.isCompany ? 'ابحث باسم تحدٍّ أو فكرة أو مبتكر...' : 'ابحث باسم تحدٍّ أو شركة أو مبتكر...',
                      hintStyle: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textPlaceholder),
                      prefixIcon: const Icon(Icons.search, size: 18, color: AppColors.textMuted),
                      border: InputBorder.none,
                    ),
                  ),
                ),
                if (!searching)
                  Padding(
                    padding: const EdgeInsets.only(top: 30),
                    child: Text('اكتب الاسم وتظهر النتائج فورًا', textAlign: TextAlign.center, style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textMuted)),
                  )
                else if (nothing)
                  Padding(
                    padding: const EdgeInsets.only(top: 30),
                    child: Text('لا توجد نتائج مطابقة', textAlign: TextAlign.center, style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textMuted)),
                  )
                else ...[
                  _section('التحديات', challengeTiles),
                  _section('الأفكار', ideaTiles),
                  _section('الشركات', companyTiles),
                  _section('المبتكرون', innovatorTiles),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

/// ملف مبتكر (عام): الاسم والترتيب والنقاط والإنجازات
class InnovatorPublicProfileScreen extends StatelessWidget {
  final RankedInnovator innovator;
  const InnovatorPublicProfileScreen({super.key, required this.innovator});

  @override
  Widget build(BuildContext context) {
    final rank = rankingStore.rankOf(innovator.uid);
    final initial = innovator.name.trim().isEmpty ? '?' : String.fromCharCodes(innovator.name.trim().runes.take(1));
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text('ملف المبتكر', style: GoogleFonts.tajawal(fontWeight: FontWeight.w800)),
      ),
      body: SafeArea(
        child: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          future: FirebaseFirestore.instance.collection('users').doc(innovator.uid).get(),
          builder: (context, snap) {
            final m = snap.data?.data() ?? const <String, dynamic>{};
            final accepted = (m['acceptedCount'] as num?)?.toInt() ?? 0;
            final implemented = (m['implementedCount'] as num?)?.toInt() ?? 0;
            final interests = List<String>.from(m['interests'] ?? const []);
            final skills = List<String>.from(m['skills'] ?? const []);
            return ListView(padding: const EdgeInsets.all(20), children: [
              Center(
                child: CircleAvatar(
                  radius: 36,
                  backgroundColor: AppColors.primaryLight,
                  child: Text(initial, style: GoogleFonts.tajawal(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.primary)),
                ),
              ),
              const SizedBox(height: 12),
              Center(child: Text(innovator.name, style: GoogleFonts.tajawal(fontSize: 18, fontWeight: FontWeight.w800))),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(child: _stat('${innovator.points}', 'النقاط', AppColors.accentPurple)),
                const SizedBox(width: 10),
                Expanded(child: _stat(rank == null ? '—' : '#$rank', 'الترتيب', AppColors.accentAmber)),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: _stat('$accepted', 'حلول مقبولة (شارات)', AppColors.accentTeal)),
                const SizedBox(width: 10),
                Expanded(child: _stat('$implemented', 'شهادات تنفيذ', AppColors.accentBlue)),
              ]),
              if (snap.connectionState == ConnectionState.waiting)
                const Padding(padding: EdgeInsets.only(top: 14), child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)))),
              if (skills.isNotEmpty) ...[
                const SizedBox(height: 18),
                Text('المهارات', style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [for (final s in skills) _chip(s)]),
              ],
              if (interests.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text('الاهتمامات', style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [for (final s in interests) _chip(s)]),
              ],
              const SizedBox(height: 16),
              Text('يعرض الملف العام الإنجازات والنقاط فقط. أفكار المبتكر وتفاصيله الخاصة لا تظهر إلا بموافقته.',
                  textAlign: TextAlign.center, style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textMuted, height: 1.6)),
            ]);
          },
        ),
      ),
    );
  }

  Widget _chip(String t) => Chip(
        label: Text(t, style: GoogleFonts.tajawal(fontSize: 11)),
        backgroundColor: AppColors.surface,
        side: BorderSide.none,
      );

  Widget _stat(String value, String label, AccentPair a) => Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(color: a.bg, borderRadius: BorderRadius.circular(14)),
        child: Column(children: [
          Text(value, style: GoogleFonts.tajawal(fontSize: 18, fontWeight: FontWeight.w800, color: a.fg)),
          Text(label, style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textSecondary)),
        ]),
      );
}