import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/app_state.dart';
import 'current_user.dart';

class PrivateDetails {
  static DocumentReference<Map<String, dynamic>> _ref(String collection, String id) =>
      FirebaseFirestore.instance.collection(collection).doc(id).collection('private').doc('details');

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

  static Future<String> read(String collection, String id) async {
    final d = await _ref(collection, id).get();
    return (d.data()?['text'] ?? '') as String;
  }

  static Future<void> logAccess({
    required String itemId,
    required String title,
    required String kind,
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
