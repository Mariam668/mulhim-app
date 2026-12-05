import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// ملخص تقييمات وضوح تحدي (يراه صاحب التحدي فقط، وبعد وصول 3 تقييمات على الأقل)
class ClaritySummary {
  final int count, descClear, criteriaClear;
  const ClaritySummary(this.count, this.descClear, this.criteriaClear);

  bool get ready => count >= ClarityService.minRatings;
  int get descPercent => count == 0 ? 0 : (descClear * 100 / count).round();
  int get criteriaPercent => count == 0 ? 0 : (criteriaClear * 100 / count).round();
}

/// تقييم المبتكر لوضوح التحدي بشكل مجهول.
/// - جانبان: (الوصف والمتطلبات) و(معايير التقييم)، وكل جانب "واضح" أو "غير واضح".
/// - مستند التقييم لا يحمل هوية المبتكر ولا وقتًا، حتى لا تعرف الشركة من قيّم.
/// - منع التكرار يتم بمستند منفصل (clarityVoters) لا تقرأه إلا صاحبه.
class ClarityService {
  static const int minRatings = 3;

  static String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  static Future<bool> hasRated(String challengeId) async {
    final uid = _uid;
    if (uid == null) return true;
    try {
      final d = await FirebaseFirestore.instance.collection('clarityVoters').doc('${challengeId}_$uid').get();
      return d.exists;
    } catch (e) {
      debugPrint('clarity hasRated error: $e');
      return true; // عند الشك لا نزعج المستخدم بالتقييم
    }
  }

  /// يرسل التقييم. يرجّع رسالة خطأ أو null عند النجاح.
  static Future<String?> submit({
    required String challengeId,
    required bool descClear,
    required bool criteriaClear,
  }) async {
    final uid = _uid;
    if (uid == null) return 'انتهت الجلسة، سجّل الدخول من جديد';
    try {
      final db = FirebaseFirestore.instance;
      final ch = await db.collection('challenges').doc(challengeId).get();
      final companyId = (ch.data()?['companyId'] ?? '') as String;
      if (companyId.isEmpty) return 'تعذّر العثور على التحدي';
      final batch = db.batch();
      batch.set(db.collection('clarityRatings').doc(), {
        'challengeId': challengeId,
        'companyId': companyId,
        'descClear': descClear,
        'criteriaClear': criteriaClear,
      });
      batch.set(db.collection('clarityVoters').doc('${challengeId}_$uid'), {
        'voterId': uid,
        'challengeId': challengeId,
      });
      await batch.commit();
      return null;
    } catch (e) {
      return 'تعذّر إرسال التقييم: $e';
    }
  }

  /// ملخص تقييمات تحدي تملكه الشركة الحالية.
  static Future<ClaritySummary> summaryFor(String challengeId) async {
    final uid = _uid;
    if (uid == null) return const ClaritySummary(0, 0, 0);
    try {
      final snap = await FirebaseFirestore.instance
          .collection('clarityRatings')
          .where('challengeId', isEqualTo: challengeId)
          .where('companyId', isEqualTo: uid)
          .get();
      var d = 0, c = 0;
      for (final doc in snap.docs) {
        if (doc.data()['descClear'] == true) d++;
        if (doc.data()['criteriaClear'] == true) c++;
      }
      return ClaritySummary(snap.docs.length, d, c);
    } catch (e) {
      debugPrint('clarity summary error: $e');
      return const ClaritySummary(0, 0, 0);
    }
  }
}
