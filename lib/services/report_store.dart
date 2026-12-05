import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/app_state.dart';
import 'content_screening.dart';
import 'current_user.dart';

/// بلاغات التحديات: المبتكر فقط يبلّغ عن تحدٍ (بلاغ واحد لكل مبتكر لكل تحدٍ).
/// البلاغ لا يُخفي التحدي تلقائيًا؛ يصل للأدمن ليراجعه.
/// الكلمات المحظورة تُفحص عند نشر التحدي ويُمنع نشره لو وُجدت.
/// الأدمن يراجع البلاغات: يرفض البلاغ، أو يؤكد المخالفة فيُخفى التحدي ويُوقف حساب الشركة (لا يوجد حذف).
class ReportStore extends ChangeNotifier {
  /// أسباب جاهزة للبلاغ
  static const List<String> reasons = [
    'محتوى مسيء أو غير لائق',
    'احتيال أو طلب معلومات مالية',
    'التحدي غير واضح أو مضلل',
    'مكافأة غير حقيقية',
    'محتوى مكرر أو عشوائي',
    'سبب آخر',
  ];

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  StreamSubscription<User?>? _authSub;
  final Set<String> _mine = {};

  void start() {
    _onUser(FirebaseAuth.instance.currentUser);
    _authSub ??= FirebaseAuth.instance.authStateChanges().listen(_onUser);
  }

  Future<void> _onUser(User? user) async {
    await _sub?.cancel();
    _sub = null;
    _mine.clear();
    if (user == null) {
      notifyListeners();
      return;
    }
    _sub = FirebaseFirestore.instance
        .collection('challengeReports')
        .where('reporterUid', isEqualTo: user.uid)
        .snapshots()
        .listen((snap) {
      _mine
        ..clear()
        ..addAll(
            snap.docs.map((d) => (d.data()['challengeId'] ?? '') as String));
      notifyListeners();
    }, onError: (e) => debugPrint('reports stream error: $e'));
  }

  /// هل بلّغ المبتكر الحالي عن هذا التحدي من قبل؟
  bool hasReported(String challengeId) => _mine.contains(challengeId);

  /// يرسل البلاغ. يرجع null عند النجاح أو رسالة خطأ.
  Future<String?> submit({
    required String challengeId,
    required String challengeTitle,
    required String companyId,
    required String reason,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return 'سجّل الدخول أولًا';
    if (hasReported(challengeId)) return 'سبق أن بلّغت عن هذا التحدي';
    final db = FirebaseFirestore.instance;
    final repRef =
        db.collection('challengeReports').doc('${challengeId}_${user.uid}');
    final chRef = db.collection('challenges').doc(challengeId);
    try {
      await db.runTransaction((tx) async {
        final ch = await tx.get(chRef);
        final data = ch.data() ?? {};
        final count = ((data['reportCount'] ?? 0) as num).toInt() + 1;
        tx.set(repRef, {
          'challengeId': challengeId,
          'challengeTitle': challengeTitle,
          'companyId': companyId,
          'reporterUid': user.uid,
          'reporterName': CurrentUser.dbName ?? '',
          'reason': reason,
          'status': 'open',
          'createdAt': FieldValue.serverTimestamp(),
        });
        tx.update(chRef, {
          'reportCount': count,
        });
      });
    } catch (e) {
      debugPrint('report error: $e');
      return 'تعذّر إرسال البلاغ، حاول مرة أخرى';
    }
    await AppState.send(
      toUid: 'admin',
      title: 'بلاغ جديد عن تحدٍ',
      body: 'التحدي: $challengeTitle — السبب: $reason',
      type: NotifType.info,
    );
    return null;
  }

  /// فحص نص التحدي (يُستعمل قبل النشر).
  static List<String> flaggedWords(String title, String desc) =>
      ContentScreening.find('$title\n$desc');

  @override
  void dispose() {
    _sub?.cancel();
    _authSub?.cancel();
    super.dispose();
  }
}

final ReportStore reportStore = ReportStore();
