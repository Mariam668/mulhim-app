import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/access_request.dart';
import '../models/app_data.dart';
import '../models/app_state.dart';
import 'current_user.dart';

/// طلبات الوصول لملفات الحلول (Firestore: accessRequests).
/// - الشركة: ترى الطلبات اللي أرسلتها
/// - المبتكر: يرى الطلبات الواردة على حلوله ويقبل أو يرفض
class AccessStore extends ChangeNotifier {
  StreamSubscription<User?>? _authSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _dataSub;
  int _token = 0;
  List<AccessRequest> _items = [];

  List<AccessRequest> get items => _items;
  int get pendingCount => _items.where((r) => r.status == RequestStatus.pending).length;

  /// آخر طلب أرسلته الشركة الحالية على هذا الحل (إن وجد)
  AccessRequest? latestForSolution(String solutionId) {
    for (final r in _items) {
      if (r.solutionId == solutionId) return r;
    }
    return null;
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
      _items = [];
      notifyListeners();
      return;
    }
    final db = FirebaseFirestore.instance;
    String role = 'innovator';
    try {
      final doc = await db.collection('users').doc(user.uid).get();
      role = (doc.data()?['role'] ?? 'innovator') as String;
    } catch (e) {
      debugPrint('access store role error: $e');
    }
    if (my != _token) return;
    final field = role == 'company' ? 'companyId' : 'innovatorId';
    _dataSub = db.collection('accessRequests').where(field, isEqualTo: user.uid).snapshots().listen(
      (snap) {
        final list = <AccessRequest>[];
        for (final d in snap.docs) {
          try {
            list.add(AccessRequest.fromMap(d.id, d.data()));
          } catch (e) {
            debugPrint('access request parse error: $e');
          }
        }
        list.sort((a, b) => (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
        _items = list;
        notifyListeners();
      },
      onError: (e) => debugPrint('access stream error: $e'),
    );
  }

  /// الشركة تطلب الوصول لملفات حل. يرجّع رسالة خطأ أو null عند النجاح.
  Future<String?> request(SolutionItem s) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return 'انتهت الجلسة، سجّل الدخول من جديد';
    final existing = latestForSolution(s.id);
    if (existing != null && existing.status != RequestStatus.rejected) {
      return 'أرسلت طلبًا لهذا الحل من قبل';
    }
    try {
      // معرّف ثابت (الحل_الشركة) تعتمد عليه قواعد الأمان لفتح التفاصيل الخاصة
      await FirebaseFirestore.instance.collection('accessRequests').doc('${s.id}_${user.uid}').set({
        'solutionId': s.id,
        'solutionTitle': s.title,
        'challengeTitle': s.challengeTitle,
        'companyId': user.uid,
        'companyName': CurrentUser.name,
        'innovatorId': s.innovatorId,
        'innovatorName': s.name,
        'message': 'ترغب الشركة بالاطلاع على ملفات حلك «${s.title}» لتقييم إمكانية التعاون.',
        // إقرار التنفيذ والسرية: يُسجَّل قبل إرسال الطلب
        'acknowledgment': true,
        'acknowledgedAt': FieldValue.serverTimestamp(),
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
      await AppState.send(
        toUid: s.innovatorId,
        title: 'طلب وصول جديد',
        body: 'طلبت ${CurrentUser.name} الوصول إلى ملفات حلك «${s.title}».',
        type: NotifType.request,
      );
      return null;
    } catch (e) {
      return 'تعذّر إرسال الطلب: $e';
    }
  }

  /// الشركة تطلب الوصول لتفاصيل فكرة في السوق.
  Future<String?> requestIdea(IdeaItem idea) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return 'انتهت الجلسة، سجّل الدخول من جديد';
    final existing = latestForSolution(idea.id);
    if (existing != null && existing.status != RequestStatus.rejected) {
      return 'أرسلت طلبًا لهذه الفكرة من قبل';
    }
    try {
      await FirebaseFirestore.instance.collection('accessRequests').doc('${idea.id}_${user.uid}').set({
        'solutionId': idea.id,
        'solutionTitle': idea.title,
        'challengeTitle': '',
        'companyId': user.uid,
        'companyName': CurrentUser.name,
        'innovatorId': idea.authorId,
        'innovatorName': idea.author,
        'message': 'ترغب الشركة بالاطلاع على تفاصيل فكرتك «${idea.title}» لتقييم إمكانية التعاون.',
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
      await AppState.send(
        toUid: idea.authorId,
        title: 'طلب وصول جديد',
        body: 'طلبت ${CurrentUser.name} الوصول إلى فكرتك «${idea.title}».',
        type: NotifType.request,
      );
      return null;
    } catch (e) {
      return 'تعذّر إرسال الطلب: $e';
    }
  }

  /// المبتكر يقبل أو يرفض طلب شركة. يرجّع رسالة خطأ أو null.
  Future<String?> respond(AccessRequest r, bool accept) async {
    try {
      await FirebaseFirestore.instance.collection('accessRequests').doc(r.id).update({
        'status': accept ? 'approved' : 'rejected',
        'respondedAt': FieldValue.serverTimestamp(),
      });
      await AppState.send(
        toUid: r.companyId,
        title: accept ? 'تم قبول طلب الوصول' : 'تم رفض طلب الوصول',
        body: accept
            ? 'وافق ${r.innovatorName} على طلب وصولكم إلى حله «${r.solutionTitle}».'
            : 'رفض ${r.innovatorName} طلب وصولكم إلى حله «${r.solutionTitle}».',
        type: accept ? NotifType.accepted : NotifType.rejected,
      );
      return null;
    } catch (e) {
      return 'تعذّر تحديث الطلب: $e';
    }
  }
}

final AccessStore accessStore = AccessStore();
