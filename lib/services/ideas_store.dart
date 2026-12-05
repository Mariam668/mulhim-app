import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/app_data.dart';
import 'current_user.dart';
import 'private_details.dart';
import 'similarity_service.dart';

/// الأفكار المعروضة في السوق (Firestore: ideas).
/// الشركة تشوف المتاحة، والمبتكر يدير أفكاره.
class IdeasStore extends ChangeNotifier {
  StreamSubscription<User?>? _authSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _dataSub;
  int _token = 0;
  List<IdeaItem> _all = [];

  List<IdeaItem> get all => _all;
  List<IdeaItem> get available => _all.where((i) => i.status == 'available').toList();
  List<IdeaItem> get mine {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return _all.where((i) => i.authorId == uid).toList();
  }

  void start() {
    _onUser(FirebaseAuth.instance.currentUser);
    if (_authSub != null) return;
    _authSub = FirebaseAuth.instance.authStateChanges().listen(_onUser);
  }

  Future<void> _onUser(User? user) async {
    final my = ++_token;
    await _dataSub?.cancel();
    _dataSub = null;
    if (user == null) {
      _all = [];
      notifyListeners();
      return;
    }
    if (my != _token) return;
    _dataSub = FirebaseFirestore.instance.collection('ideas').snapshots().listen(
      (snap) {
        final list = <IdeaItem>[];
        for (final d in snap.docs) {
          try {
            list.add(IdeaItem.fromMap(d.id, d.data()));
          } catch (e) {
            debugPrint('idea parse error: $e');
          }
        }
        list.sort((a, b) => (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
        _all = list;
        notifyListeners();
      },
      onError: (e) => debugPrint('ideas stream error: $e'),
    );
  }

  String _newReference() {
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random.secure();
    final code = List.generate(5, (_) => chars[r.nextInt(chars.length)]).join();
    return 'MLH-I-${now.year}${two(now.month)}${two(now.day)}-$code';
  }

  /// المبتكر ينشر فكرة في السوق. يرجّع الرقم المرجعي أو يرمي خطأ.
  Future<String> create({
    required String title,
    required String desc,
    required String category,
    required int price,
    String privateDetails = '',
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw 'انتهت الجلسة، سجّل الدخول من جديد';
    final ref = _newReference();
    final docRef = await FirebaseFirestore.instance.collection('ideas').add({
      'innovatorId': user.uid,
      'author': CurrentUser.name,
      'title': title,
      'desc': desc,
      'category': category,
      'price': price,
      'status': 'available',
      'referenceNo': ref,
      'createdAt': FieldValue.serverTimestamp(),
    });
    // التفاصيل الخاصة (تظهر للشركة بعد موافقة المبتكر فقط)
    await PrivateDetails.save('ideas', docRef.id, privateDetails);
    // بصمة الفكرة لكشف التكرار (لا ترمي أخطاء)
    await similarityService.register(kind: 'idea', referenceNo: ref, title: title, desc: desc);
    return ref;
  }
}

final IdeasStore ideasStore = IdeasStore();
