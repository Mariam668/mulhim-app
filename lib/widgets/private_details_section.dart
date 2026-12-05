import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/access_request.dart';
import '../models/app_data.dart';
import '../services/access_store.dart';
import '../services/current_user.dart';
import '../services/incentive_service.dart';
import '../services/private_details.dart';
import '../services/purchases_store.dart';
import '../services/solutions_store.dart';
import '../theme/app_theme.dart';
import 'payment_dialog.dart';

/// قسم "التفاصيل الخاصة" لحل أو فكرة.
/// - المبتكر صاحب العنصر: يرى تفاصيله دائمًا.
/// - الشركة (حل): القسم مقفل حتى يوافق المبتكر على طلب الوصول.
/// - الشركة (فكرة): القسم مقفل حتى يوافق المبتكر على طلب الشراء وتدفع الشركة.
/// - كل فتح للتفاصيل يُسجَّل في Access Log.
class PrivateDetailsSection extends StatefulWidget {
  final String collection; // solutions | ideas
  final String kind; // solution | idea
  final String itemId, title, innovatorId, innovatorName;
  const PrivateDetailsSection({
    super.key,
    required this.collection,
    required this.kind,
    required this.itemId,
    required this.title,
    required this.innovatorId,
    required this.innovatorName,
  });

  @override
  State<PrivateDetailsSection> createState() => _PrivateDetailsSectionState();
}

class _PrivateDetailsSectionState extends State<PrivateDetailsSection> {
  String? _text;
  String? _error;
  bool _loading = false;
  DateTime _openedAt = DateTime.now();

  bool get _isOwner => FirebaseAuth.instance.currentUser?.uid == widget.innovatorId;

  @override
  void initState() {
    super.initState();
    if (_isOwner) _load(log: false);
  }

  /// ينفّذ حافز التحدي المستحق عند أول اطلاع: دفع مكافأة مالية، أو إرسال وثيقة الشراكة.
  /// يرجّع null عند النجاح، و'' عند الإلغاء، أو رسالة خطأ.
  Future<String?> _fulfilIncentive(Incentive inc) async {
    if (inc.type == 'money') {
      final last4 = await showCardDialog(
        context,
        title: 'المكافأة المالية للمبتكر',
        amountText: formatPrice(inc.amount),
        extraNote: 'مستحقة عند أول اطلاع على التفاصيل الخاصة.',
        ackText: 'أقر بالتزامي بدفع المكافأة المعلنة، وبالحفاظ على سرية فكرة المبتكر وعدم استخدامها خارج ما اتفقنا عليه، وبأن حقوق الفكرة تبقى للمبتكر.',
      );
      if (last4 == null) return '';
      return IncentiveService.payReward(
        solutionId: widget.itemId,
        title: widget.title,
        innovatorId: widget.innovatorId,
        amount: inc.amount,
        cardLast4: last4,
      );
    }
    final doc = await _askPartnership();
    if (doc == null) return '';
    return IncentiveService.sendPartnership(
      solutionId: widget.itemId,
      title: widget.title,
      innovatorId: widget.innovatorId,
      innovatorName: widget.innovatorName,
      text: doc,
    );
  }

  Future<String?> _askPartnership() async {
    final c = TextEditingController();
    String? err;
    return showDialog<String>(
      context: context,
      builder: (d) => StatefulBuilder(
        builder: (d, setS) => AlertDialog(
          title: Text('وثيقة الشراكة', style: GoogleFonts.tajawal(fontWeight: FontWeight.bold, fontSize: 15)),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                'حافز هذا التحدي هو شراكة عمل. اكتب وثيقة الشراكة أو رابطها، وستُرسل إلى ${widget.innovatorName} عبر الرسائل قبل عرض التفاصيل الخاصة.',
                style: GoogleFonts.tajawal(fontSize: 12, height: 1.7),
              ),
              const SizedBox(height: 10),
              TextField(controller: c, maxLines: 5, decoration: const InputDecoration(hintText: 'نص الوثيقة أو رابطها')),
              if (err != null) ...[
                const SizedBox(height: 6),
                Text(err!, style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.statusRejected)),
              ],
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d), child: const Text('إلغاء')),
            TextButton(
              onPressed: () {
                if (c.text.trim().length < 10) {
                  setS(() => err = 'اكتب وثيقة الشراكة (10 أحرف على الأقل)');
                } else {
                  Navigator.pop(d, c.text.trim());
                }
              },
              child: const Text('إرسال ومتابعة'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _load({required bool log}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final t = await PrivateDetails.read(widget.collection, widget.itemId);
      if (log) {
        // الحافز المستحق عند أول اطلاع (قبل عرض التفاصيل)
        if (widget.kind == 'solution') {
          final inc = await IncentiveService.forSolution(widget.itemId);
          if (inc != null && inc.due) {
            final res = await _fulfilIncentive(inc);
            if (!mounted) return;
            if (res != null) {
              setState(() {
                _loading = false;
                _error = res.isEmpty ? 'لعرض التفاصيل الخاصة يجب إتمام الحافز المستحق أولًا.' : res;
              });
              return;
            }
          }
        }
        await PrivateDetails.logAccess(
          itemId: widget.itemId,
          title: widget.title,
          kind: widget.kind,
          innovatorId: widget.innovatorId,
          innovatorName: widget.innovatorName,
        );
        // أول وصول لحل مقبول: تصدر شهادة التنفيذ وتُمنح نقاط التنفيذ
        if (widget.kind == 'solution') {
          await solutionsStore.awardImplementation(
            solutionId: widget.itemId,
            title: widget.title,
            innovatorId: widget.innovatorId,
          );
        }
      }
      if (!mounted) return;
      setState(() {
        _text = t;
        _openedAt = DateTime.now();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = widget.kind == 'idea'
            ? 'تعذّر فتح التفاصيل. تأكد من إتمام الدفع بعد موافقة المبتكر على طلب الشراء.'
            : 'تعذّر فتح التفاصيل. أعد إرسال طلب الوصول وانتظر موافقة المبتكر.';
      });
    }
  }

  Widget _title(String t) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Text(t, style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold)),
      );

  Widget _box({required Widget child, Color? color}) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: color ?? AppColors.surface, borderRadius: BorderRadius.circular(14)),
        child: child,
      );

  Widget _body(String text, {String? note}) => _box(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(text.isEmpty ? 'لم يضف المبتكر تفاصيل خاصة' : text,
              style: GoogleFonts.tajawal(fontSize: 12, height: 1.8, color: text.isEmpty ? AppColors.textMuted : AppColors.textPrimary)),
          if (note != null) ...[
            const SizedBox(height: 8),
            Text(note, style: GoogleFonts.tajawal(fontSize: 10, color: AppColors.textMuted)),
          ],
        ]),
      );

  @override
  Widget build(BuildContext context) {
    if (_isOwner) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _title('تفاصيلك الخاصة'),
        if (_loading) const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(strokeWidth: 2)))
        else _body(_text ?? '', note: widget.kind == 'idea'
            ? 'لا تظهر للشركة إلا بعد موافقتك على طلب الشراء وإتمامها الدفع.'
            : 'لا تظهر للشركات إلا بعد موافقتك على طلب الوصول.'),
      ]);
    }
    return ListenableBuilder(
      listenable: Listenable.merge([accessStore, purchasesStore]),
      builder: (context, _) {
        final bool approved;
        if (widget.kind == 'idea') {
          // الفكرة: تُفتح بعد موافقة المبتكر على طلب الشراء ودفع الشركة
          approved = purchasesStore.items.any((p) =>
              p.ideaId == widget.itemId && (p.status == 'held' || p.status == 'delivered' || p.isDone));
        } else {
          final r = accessStore.latestForSolution(widget.itemId);
          approved = r != null && r.status == RequestStatus.approved;
        }
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _title('التفاصيل الخاصة'),
          if (!approved)
            _box(
              color: AppColors.primaryLight,
              child: Row(children: [
                const Icon(Icons.lock_outline, size: 18, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(widget.kind == 'idea'
                      ? 'مقفلة: تظهر التفاصيل الخاصة بعد موافقة المبتكر على طلب الشراء وإتمام الدفع.'
                      : 'مقفلة: تظهر التفاصيل الخاصة بعد موافقة المبتكر على طلب الوصول.',
                      style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.primaryDark, height: 1.6)),
                ),
              ]),
            )
          else if (_text != null)
            _Watermarked(
              label: '${CurrentUser.name} · ${fullDateTimeText(_openedAt)}',
              child: _body(_text!, note: 'سُجّل وصولكم لهذه التفاصيل في سجل الوصول، وعليها علامة مائية باسمكم ووقت الاطلاع.'),
            )
          else ...[
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(_error!, style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.statusRejected)),
              ),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _loading ? null : () => _load(log: true),
                icon: _loading
                    ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.lock_open, size: 16),
                label: Text('عرض التفاصيل الخاصة (يُسجَّل الوصول)', style: GoogleFonts.tajawal(fontWeight: FontWeight.bold, fontSize: 12)),
              ),
            ),
          ],
        ]);
      },
    );
  }
}

/// علامة مائية ديناميكية (اسم الشركة + وقت الاطلاع) فوق التفاصيل الخاصة لردع التصوير والتسريب.
class _Watermarked extends StatelessWidget {
  final Widget child;
  final String label;
  const _Watermarked({required this.child, required this.label});

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      child,
      Positioned.fill(
        child: IgnorePointer(
          child: ClipRect(
            child: LayoutBuilder(
              builder: (context, box) {
                final cols = (box.maxWidth / 190).ceil() + 4;
                final rows = (box.maxHeight / 48).ceil() + 6;
                return Transform.rotate(
                  angle: -0.35,
                  child: OverflowBox(
                    maxWidth: double.infinity,
                    maxHeight: double.infinity,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var r = 0; r < rows; r++)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (var c = 0; c < cols; c++)
                                SizedBox(
                                  width: 190,
                                  height: 48,
                                  child: Center(
                                    child: Text(
                                      label,
                                      maxLines: 1,
                                      overflow: TextOverflow.clip,
                                      style: GoogleFonts.tajawal(fontSize: 10, color: AppColors.textPrimary.withOpacity(0.10)),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    ]);
  }
}