import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/app_state.dart';
import 'current_user.dart';

/// التفاصيل الخاصة للحلول والأفكار (مستند فرعي: <collection>/<id>/private/details).
/// قواعد Firestore تسمح بقراءتها للمبتكر صاحبها فقط، أو للشركة بعد موافقته الصريحة.
class PrivateDetails {
  static DocumentReference<Map<String, dynamic>> _ref(String collection, String id) =>
      FirebaseFirestore.instance.collection(collection).doc(id).collection('private').doc('details');

  /// يحفظ التفاصيل الخاصة. يرجّع false لو فشل الحفظ.
  static Future<bool> save(String collection, String id, String text) async {
    final t = text.trim();
    if (t.isEmpty) return true;
    try {
      await _ref(collection, id).set({'text': t, 'createdAt': FieldValue.serverTimestamp()});
      return true;
    } catch (e) {
      debugPrint('save private details error: $e');
      return false;
    }
  }

  /// يقرأ التفاصيل الخاصة (نص فارغ لو ما أضاف المبتكر شيئًا). يرمي خطأ لو ما عنده صلاحية.
  static Future<String> read(String collection, String id) async {
    final d = await _ref(collection, id).get();
    return (d.data()?['text'] ?? '') as String;
  }

  /// يسجّل في Access Log أن الشركة فتحت التفاصيل الخاصة (الهوية + الوقت).
  static Future<void> logAccess({
    required String itemId,
    required String title,
    required String kind, // solution | idea
    required String innovatorId,
    required String innovatorName,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      await FirebaseFirestore.instance.collection('accessLogs').add({
        'solutionId': itemId,
        'title': title,
        'kind': kind,
        'companyId': user.uid,
        'companyName': CurrentUser.name,
        'innovatorId': innovatorId,
        'innovatorName': innovatorName,
        'createdAt': FieldValue.serverTimestamp(),
      });
      // إشعار المبتكر عند كل اطلاع على تفاصيله الخاصة
      await AppState.send(
        toUid: innovatorId,
        title: 'اطُّلع على تفاصيلك الخاصة',
        body: kind == 'idea'
            ? 'فتحت ${CurrentUser.name} التفاصيل الخاصة لـ «$title» بعد دفعها، وسُجّل ذلك في سجل الوصول.'
            : 'فتحت ${CurrentUser.name} التفاصيل الخاصة لـ «$title» بموافقتك، وسُجّل ذلك في سجل الوصول.',
        type: NotifType.request,
      );
    } catch (e) {
      debugPrint('log access error: $e');
    }
  }
}