import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/app_state.dart';
import 'current_user.dart';

/// طلب دعم واحد من مستخدم (مبتكر أو شركة)
class SupportRequest {
  final String id, uid, userName, role, type, message, reply, status, adminId;
  final DateTime? createdAt, repliedAt;
  SupportRequest({
    required this.id,
    required this.uid,
    required this.userName,
    required this.role,
    required this.type,
    required this.message,
    required this.reply,
    required this.status,
    required this.adminId,
    this.createdAt,
    this.repliedAt,
  });

  bool get isOpen => status == 'open';
  bool get isReplied => status == 'replied';
  bool get isClosed => status == 'closed';

  factory SupportRequest.fromMap(String id, Map<String, dynamic> d) {
    DateTime? t(dynamic v) => v is Timestamp ? v.toDate() : null;
    return SupportRequest(
      id: id,
      uid: (d['uid'] ?? '') as String,
      userName: (d['userName'] ?? '') as String,
      role: (d['role'] ?? '') as String,
      type: (d['type'] ?? '') as String,
      message: (d['message'] ?? '') as String,
      reply: (d['reply'] ?? '') as String,
      status: (d['status'] ?? 'open') as String,
      adminId: (d['adminId'] ?? '') as String,
      createdAt: t(d['createdAt']),
      repliedAt: t(d['repliedAt']),
    );
  }
}

/// خدمة العملاء (Firestore: supportRequests).
/// الحالات: open (مفتوح) ← replied (تم الرد) ← closed (مغلق).
/// المستخدم يرى طلباته فقط، والأدمن يرى كل الطلبات.
class SupportStore extends ChangeNotifier {
  /// أنواع الطلبات الجاهزة
  static const List<String> types = [
    'مشكلة في الحساب',
    'مشكلة في الدفع أو الرصيد',
    'مشكلة في تحدٍّ أو حل',
    'مشكلة في فكرة أو عملية شراء',
    'طلب مراجعة إيقاف الحساب',
    'اقتراح أو استفسار',
    'أخرى',
  ];

  StreamSubscription<User?>? _authSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _mineSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _allSub;
  int _token = 0;

  List<SupportRequest> mine = [];
  List<SupportRequest> all = [];

  int get openCount => all.where((r) => r.isOpen).length;

  static void _sort(List<SupportRequest> l) =>
      l.sort((a, b) => (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));

  List<SupportRequest> _parse(QuerySnapshot<Map<String, dynamic>> snap) {
    final list = <SupportRequest>[];
    for (final d in snap.docs) {
      try {
        list.add(SupportRequest.fromMap(d.id, d.data()));
      } catch (e) {
        debugPrint('support parse error: $e');
      }
    }
    _sort(list);
    return list;
  }

  /// طلبات المستخدم الحالي (لشاشة خدمة العملاء عند المبتكر والشركة)
  void start() {
    _onUser(FirebaseAuth.instance.currentUser);
    if (_authSub != null) return;
    _authSub = FirebaseAuth.instance.authStateChanges().listen(_onUser);
  }

  Future<void> _onUser(User? user) async {
    final my = ++_token;
    await _mineSub?.cancel();
    _mineSub = null;
    if (user == null) {
      mine = [];
      notifyListeners();
      return;
    }
    if (my != _token) return;
    _mineSub = FirebaseFirestore.instance
        .collection('supportRequests')
        .where('uid', isEqualTo: user.uid)
        .snapshots()
        .listen(
      (snap) {
        mine = _parse(snap);
        notifyListeners();
      },
      onError: (e) {
        debugPrint('support stream error: $e');
        Future.delayed(const Duration(seconds: 3), () {
          if (my == _token) _onUser(FirebaseAuth.instance.currentUser);
        });
      },
    );
  }

  /// تحديث فوري لطلبات المستخدم الحالي
  Future<void> refreshMine() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('supportRequests')
          .where('uid', isEqualTo: user.uid)
          .get();
      mine = _parse(snap);
      notifyListeners();
    } catch (e) {
      debugPrint('support refresh error: $e');
    }
  }

  /// كل الطلبات (للأدمن فقط)
  void startAll() {
    if (_allSub != null) return;
    _allSub = FirebaseFirestore.instance.collection('supportRequests').snapshots().listen(
      (snap) {
        all = _parse(snap);
        notifyListeners();
      },
      onError: (e) => debugPrint('support all stream error: $e'),
    );
  }

  Future<void> stopAll() async {
    await _allSub?.cancel();
    _allSub = null;
    all = [];
  }

  /// يرسل طلب دعم. يرجّع رسالة خطأ أو null عند النجاح.
  /// يعمل حتى للحساب الموقوف (ليطلب مراجعة الإيقاف).
  Future<String?> submit({required String role, required String type, required String message}) async {
    final user = FirebaseAuth.instance.currentUser;
    final m = message.trim();
    if (user == null) return 'انتهت الجلسة، سجّل الدخول من جديد';
    if (m.length < 10) return 'اكتب تفاصيل المشكلة (10 أحرف على الأقل)';
    try {
      await FirebaseFirestore.instance.collection('supportRequests').add({
        'uid': user.uid,
        'userName': CurrentUser.name,
        'role': role,
        'type': type,
        'message': m,
        'reply': '',
        'adminId': '',
        'status': 'open',
        'createdAt': FieldValue.serverTimestamp(),
      });
      await refreshMine();
      return null;
    } catch (e) {
      return 'تعذّر إرسال الطلب: $e';
    }
  }

  /// رد الأدمن على طلب (نص) + إشعار لصاحب الطلب
  Future<String?> reply(SupportRequest r, String text) async {
    final admin = FirebaseAuth.instance.currentUser;
    final t = text.trim();
    if (t.isEmpty) return 'اكتب الرد أولًا';
    try {
      await FirebaseFirestore.instance.collection('supportRequests').doc(r.id).update({
        'reply': t,
        'adminId': admin?.uid ?? '',
        'status': 'replied',
        'repliedAt': FieldValue.serverTimestamp(),
      });
      await AppState.send(
        toUid: r.uid,
        title: 'ردّ على طلب الدعم',
        body: t.length > 80 ? '${t.substring(0, 80)}…' : t,
        type: NotifType.info,
      );
      return null;
    } catch (e) {
      return 'تعذّر إرسال الرد: $e';
    }
  }

  /// إغلاق الطلب (الأدمن أو صاحب الطلب)
  Future<String?> close(SupportRequest r) async {
    try {
      await FirebaseFirestore.instance.collection('supportRequests').doc(r.id).update({'status': 'closed'});
      await refreshMine();
      return null;
    } catch (e) {
      return 'تعذّر إغلاق الطلب: $e';
    }
  }
}

final SupportStore supportStore = SupportStore();