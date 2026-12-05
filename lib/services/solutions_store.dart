import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/app_data.dart';
import '../models/app_state.dart';
import 'current_user.dart';

/// يسمع لمجموعة solutions في Firestore:
/// - الشركة: ترى الحلول المقدّمة لتحدياتها
/// - المبتكر: يرى الحلول اللي قدّمها هو
/// الترتيب دائمًا حسب وقت الوصول (الأول وصولًا أولًا).
class SolutionsStore extends ChangeNotifier {
  StreamSubscription<User?>? _authSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _dataSub;
  List<SolutionItem> _items = [];

  List<SolutionItem> get items => _items;

  List<SolutionItem> forChallenge(String? challengeId) {
    if (challengeId == null || challengeId.isEmpty) return _items;
    return _items.where((s) => s.challengeId == challengeId).toList();
  }

  int countFor(String challengeId) => _items.where((s) => s.challengeId == challengeId).length;

  String _code(String prefix, String id) {
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    final tail = id.padRight(5, 'X').substring(0, 5).toUpperCase();
    return '$prefix-${now.year}${two(now.month)}${two(now.day)}-$tail';
  }

  /// هل يحق للمبتكر إعادة تقديم هذا الحل؟ (بعد الرفض الأول فقط، ومرة واحدة)
  bool canResubmit(SolutionItem s) =>
      s.status == 'rejected' && s.attempt <= 1 && !_items.any((x) => x.parentId == s.id);

  /// الشركة تقبل أو ترفض حلًا.
  /// - القبول: نقاط القبول + شارة رقمية موثّقة.
  /// - الرفض: يلزم سبب جاهز واحد على الأقل. نقاط التقدير تُمنح في أول رفض فقط،
  ///   والرفض الثاني (بعد إعادة التقديم) نهائي بدون نقاط.
  /// يرجّع رسالة خطأ أو null عند النجاح.
  Future<String?> decide(SolutionItem s, bool accept, {List<String> reasons = const []}) async {
    try {
      if (!accept && reasons.isEmpty) return 'اختر سببًا واحدًا على الأقل للرفض';
      final db = FirebaseFirestore.instance;
      final ref = db.collection('solutions').doc(s.id);
      final fresh = await ref.get();
      if ((fresh.data()?['status'] ?? 'pending') != 'pending') {
        return 'تم البتّ في هذا الحل من قبل';
      }
      final bool firstAttempt = s.attempt <= 1;
      // النقاط يمنحها النظام: قبول = kAcceptPoints، أول رفض = kRecognitionPoints، رفض نهائي = 0
      final int points = accept ? kAcceptPoints : (firstAttempt ? kRecognitionPoints : 0);
      final badgeNo = accept ? _code('MLH-B', s.id) : null;
      final batch = db.batch();
      batch.update(ref, {
        'status': accept ? 'accepted' : 'rejected',
        'pointsAwarded': points,
        'decidedAt': FieldValue.serverTimestamp(),
        if (badgeNo != null) 'badgeNo': badgeNo,
        if (!accept) 'rejectReasons': reasons,
      });
      if (points > 0 && s.innovatorId.isNotEmpty) {
        batch.update(db.collection('users').doc(s.innovatorId), {
          'points': FieldValue.increment(points),
          if (accept) 'acceptedCount': FieldValue.increment(1),
        });
      }
      await batch.commit();
      final String rejectBody = 'لم تختر ${CurrentUser.name} حلك «${s.title}». الأسباب: ${reasons.join('، ')}. '
          '${firstAttempt ? 'حصلت على $points نقطة تقدير، ويمكنك تحسين الحل وإعادة تقديمه مرة واحدة.' : 'هذا الرفض نهائي.'}';
      await AppState.send(
        toUid: s.innovatorId,
        title: accept ? 'تم قبول حلك 🎉' : 'تم رفض حلك',
        body: accept
            ? 'قبلت ${CurrentUser.name} حلك «${s.title}» وحصلت على $points نقطة وشارة رقمية موثّقة.'
            : rejectBody,
        type: accept ? NotifType.accepted : NotifType.rejected,
      );
      return null;
    } catch (e) {
      return 'تعذّر تنفيذ العملية: $e';
    }
  }

  /// يُستدعى عند أول وصول للشركة إلى التفاصيل الخاصة بموافقة المبتكر:
  /// تصدر شهادة التنفيذ (إلزامية) وتُمنح نقاط التنفيذ مرة واحدة فقط.
  Future<String?> awardImplementation({
    required String solutionId,
    required String title,
    required String innovatorId,
  }) async {
    try {
      final db = FirebaseFirestore.instance;
      final ref = db.collection('solutions').doc(solutionId);
      final d = (await ref.get()).data();
      if (d == null) return null;
      if ((d['status'] ?? '') != 'accepted') return null;
      if (((d['certificateNo'] ?? '') as String).isNotEmpty) return null; // سبق منحها
      final batch = db.batch();
      batch.update(ref, {
        'implementedAt': FieldValue.serverTimestamp(),
        'certificateNo': _code('MLH-C', solutionId),
      });
      if (innovatorId.isNotEmpty) {
        batch.update(db.collection('users').doc(innovatorId), {
          'points': FieldValue.increment(kImplementPoints),
          'implementedCount': FieldValue.increment(1),
        });
      }
      await batch.commit();
      await AppState.send(
        toUid: innovatorId,
        title: 'تم تنفيذ حلك 🏆',
        body: 'اطّلعت ${CurrentUser.name} على تفاصيل حلك «$title» بموافقتك، وصدرت لك شهادة تنفيذ و$kImplementPoints نقطة.',
        type: NotifType.accepted,
      );
      return null;
    } catch (e) {
      return 'تعذّر إصدار شهادة التنفيذ: $e';
    }
  }

  void start() {
    // نقرأ الحساب الحالي فورًا (لا ننتظر أول حدث من authStateChanges)
    _onUser(FirebaseAuth.instance.currentUser);
    if (_authSub != null) return;
    _authSub = FirebaseAuth.instance.authStateChanges().listen(_onUser);
  }

  Future<void> _onUser(User? user) async {
    await _dataSub?.cancel();
    _dataSub = null;
    if (user == null) {
      _items = [];
      notifyListeners();
      return;
    }
    final db = FirebaseFirestore.instance;
    String role = 'innovator';
    try {
      final doc = await db.collection('users').doc(user.uid).get();
      role = (doc.data()?['role'] ?? 'innovator') as String;
    } catch (_) {}
    final field = role == 'company' ? 'companyId' : 'innovatorId';
    _dataSub = db.collection('solutions').where(field, isEqualTo: user.uid).snapshots().listen(
      (snap) {
        final docs = snap.docs.toList()
          ..sort((a, b) => _created(a.data()).compareTo(_created(b.data())));
        _items = [for (final d in docs) SolutionItem.fromMap(d.id, d.data())];
        notifyListeners();
      },
      onError: (e) => debugPrint('solutions stream error: $e'),
    );
  }

  DateTime _created(Map<String, dynamic> m) {
    final v = m['createdAt'];
    return v is Timestamp ? v.toDate() : DateTime.now();
  }
}

final SolutionsStore solutionsStore = SolutionsStore(); 