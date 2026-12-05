import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/app_data.dart';
import '../services/ideas_store.dart';
import '../services/purchases_store.dart';
import '../services/ranking_store.dart';
import '../theme/app_theme.dart';
import '../widgets/info_sheet.dart';
import 'detail_screens.dart';

/// سوق الابتكار (للشركات فقط) — فلاتر الفئات والبحث شغّالة.
class MarketplaceScreen extends StatefulWidget {
  final bool showBack;
  const MarketplaceScreen({super.key, this.showBack = false});

  @override
  State<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends State<MarketplaceScreen> {
  String _category = 'الكل';
  String _query = '';

  List<IdeaItem> get _filtered => ideasStore.available.where((i) {
        final okCat = _category == 'الكل' || i.category == _category;
        final q = _query.trim();
        final okQ = q.isEmpty || i.title.contains(q) || i.desc.contains(q) || i.author.contains(q);
        return okCat && okQ;
      }).toList();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([ideasStore, purchasesStore, rankingStore]),
      builder: (context, _) => _content(context),
    );
  }

  Widget _content(BuildContext context) {
    final ideas = _filtered;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    if (widget.showBack)
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: const Icon(Icons.arrow_forward),
                        onPressed: () => Navigator.pop(context),
                      ),
                    if (widget.showBack) const SizedBox(width: 10),
                    Text('سوق الابتكار', style: GoogleFonts.tajawal(fontSize: 20, fontWeight: FontWeight.w800)),
                  ]),
                  Text('اكتشف أفضل الأفكار الإبداعية من المبتكرين', style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: _statBox('${purchasesStore.completed.length}', 'صفقاتي المكتملة')),
                      const SizedBox(width: 8),
                      Expanded(child: _statBox('${rankingStore.all.length}', 'مبتكر في المنصة')),
                      const SizedBox(width: 8),
                      Expanded(child: _statBox('${ideasStore.available.length}', 'فكرة متاحة')),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  style: GoogleFonts.tajawal(fontSize: 12),
                  decoration: InputDecoration(
                    isCollapsed: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    filled: false,
                    hintText: 'ابحث عن أفكار مشاريع...',
                    hintStyle: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textPlaceholder),
                    prefixIcon: const Icon(Icons.search, size: 16, color: AppColors.textMuted),
                    border: InputBorder.none,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: kIdeaCategories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final cat = kIdeaCategories[i];
                  final sel = _category == cat;
                  return ChoiceChip(
                    label: Text(cat),
                    selected: sel,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _category = cat),
                    labelStyle: GoogleFonts.tajawal(fontSize: 12, color: sel ? Colors.white : AppColors.textSecondary),
                    selectedColor: AppColors.primary,
                    backgroundColor: AppColors.surface,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide.none),
                  );
                },
              ),
            ),
            Expanded(
              child: ideas.isEmpty
                  ? Center(child: Text('لا توجد أفكار معروضة حاليًا', style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textMuted)))
                  : ListView.separated(
                      padding: const EdgeInsets.all(20),
                      itemCount: ideas.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 14),
                      itemBuilder: (context, i) => _IdeaCard(idea: ideas[i]),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statBox(String value, String label) {
    return GestureDetector(
      onTap: () => showInfoSheet(context, title: label, rows: [(label, value)], note: 'إحصائية محسوبة من بيانات المنصة الفعلية.'),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
        child: Column(children: [
          Text(value, style: GoogleFonts.tajawal(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.primary)),
          Text(label, style: GoogleFonts.tajawal(fontSize: 9, color: AppColors.textMuted), textAlign: TextAlign.center),
        ]),
      ),
    );
  }
}

class _IdeaCard extends StatelessWidget {
  final IdeaItem idea;
  const _IdeaCard({required this.idea});

  void _open(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => IdeaDetailsScreen(idea: idea)));
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 90,
              color: idea.color,
              padding: const EdgeInsets.all(10),
              alignment: Alignment.topRight,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.25), borderRadius: BorderRadius.circular(8)),
                child: Text(idea.category, style: GoogleFonts.tajawal(fontSize: 10, color: Colors.white)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(idea.author, style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textMuted)),
                  const SizedBox(height: 4),
                  Text(idea.title, style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(idea.desc, style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textSecondary, height: 1.6), maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      OutlinedButton(onPressed: () => _open(context), child: Text('عرض التفاصيل', style: GoogleFonts.tajawal(fontSize: 11))),
                      Text(idea.price, style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
