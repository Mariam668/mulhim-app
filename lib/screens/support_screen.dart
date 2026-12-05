import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/app_data.dart' show timeAgoText;
import '../services/support_store.dart';
import '../theme/app_theme.dart';

/// خدمة العملاء: متاحة للمبتكر والشركة (وللحساب الموقوف أيضًا).
/// المستخدم يرسل طلبًا بنوع جاهز + تفاصيل، والأدمن يرد برد نصي ثم يغلق الطلب.
class SupportScreen extends StatefulWidget {
  /// 'innovator' أو 'company'
  final String role;
  const SupportScreen({super.key, required this.role});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  @override
  void initState() {
    super.initState();
    supportStore.start();
  }

  void _toast(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m, style: GoogleFonts.tajawal())));

  Future<void> _newRequest() async {
    String type = SupportStore.types.first;
    final ctrl = TextEditingController();
    bool busy = false;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('طلب دعم جديد', style: GoogleFonts.tajawal(fontSize: 15, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Text('نوع الطلب', style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: type,
                isExpanded: true,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
                items: [
                  for (final t in SupportStore.types)
                    DropdownMenuItem(value: t, child: Text(t, style: GoogleFonts.tajawal(fontSize: 13))),
                ],
                onChanged: (v) => setS(() => type = v ?? type),
              ),
              const SizedBox(height: 12),
              Text('التفاصيل', style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              TextField(
                controller: ctrl,
                maxLines: 5,
                maxLength: 600,
                style: GoogleFonts.tajawal(fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'اشرح مشكلتك أو استفسارك بوضوح',
                  hintStyle: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textPlaceholder),
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: busy
                      ? null
                      : () async {
                          setS(() => busy = true);
                          final err = await supportStore.submit(role: widget.role, type: type, message: ctrl.text);
                          if (!ctx.mounted) return;
                          if (err != null) {
                            setS(() => busy = false);
                            ScaffoldMessenger.of(context)
                                .showSnackBar(SnackBar(content: Text(err, style: GoogleFonts.tajawal())));
                            return;
                          }
                          Navigator.of(ctx).pop();
                          if (mounted) _toast('تم إرسال طلبك، سيرد عليك فريق المنصة');
                        },
                  child: Text('إرسال الطلب', style: GoogleFonts.tajawal(fontWeight: FontWeight.w800)),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
    ctrl.dispose();
  }

  Future<void> _close(SupportRequest r) async {
    final err = await supportStore.close(r);
    if (!mounted) return;
    _toast(err ?? 'تم إغلاق الطلب');
  }

  ({String label, Color fg, Color bg}) _statusStyle(SupportRequest r) {
    if (r.isClosed) return (label: 'مغلق', fg: AppColors.textMuted, bg: AppColors.background);
    if (r.isReplied) return (label: 'تم الرد', fg: AppColors.statusApproved, bg: AppColors.statusApprovedBg);
    return (label: 'مفتوح', fg: AppColors.statusPending, bg: AppColors.statusPendingBg);
  }

  Widget _card(SupportRequest r) {
    final st = _statusStyle(r);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(r.type, style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w800))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(color: st.bg, borderRadius: BorderRadius.circular(20)),
            child: Text(st.label, style: GoogleFonts.tajawal(fontSize: 10, fontWeight: FontWeight.bold, color: st.fg)),
          ),
        ]),
        const SizedBox(height: 2),
        Text(timeAgoText(r.createdAt), style: GoogleFonts.tajawal(fontSize: 10, color: AppColors.textMuted)),
        const SizedBox(height: 8),
        Text(r.message, style: GoogleFonts.tajawal(fontSize: 12, height: 1.6, color: AppColors.textSecondary)),
        if (r.reply.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('رد الإدارة', style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary)),
              const SizedBox(height: 4),
              Text(r.reply, style: GoogleFonts.tajawal(fontSize: 12, height: 1.6)),
            ]),
          ),
        ],
        if (!r.isClosed) ...[
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: () => _close(r),
              child: Text('إغلاق الطلب', style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: supportStore,
      builder: (context, _) {
        final list = supportStore.mine;
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.background,
            elevation: 0,
            title: Text('خدمة العملاء', style: GoogleFonts.tajawal(fontWeight: FontWeight.w800)),
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            onPressed: _newRequest,
            icon: const Icon(Icons.add),
            label: Text('طلب جديد', style: GoogleFonts.tajawal(fontWeight: FontWeight.bold)),
          ),
          body: SafeArea(
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 90), children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(14)),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.support_agent, size: 20, color: AppColors.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'أرسل أي مشكلة أو استفسار وسيرد عليك فريق المنصة برد نصي. يمكنك أيضًا طلب مراجعة إيقاف حسابك من هنا.',
                      style: GoogleFonts.tajawal(fontSize: 12, height: 1.6, color: AppColors.textSecondary),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 16),
              if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 40),
                  child: Text('لا توجد طلبات بعد', textAlign: TextAlign.center, style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textMuted)),
                ),
              for (final r in list) _card(r),
            ]),
          ),
        );
      },
    );
  }
}