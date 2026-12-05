import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/app_data.dart';
import 'ai_config.dart';
import 'current_user.dart';
import 'embedding_service.dart';

/// يسمع لمجموعة challenges في Firestore ويحدّث الشاشات تلقائيًا.
/// يبدأ من HomeScreen ويتوقف تلقائيًا عند تسجيل الخروج.
class ChallengesStore extends ChangeNotifier {
  StreamSubscription<User?>? _authSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _dataSub;
  List<ChallengeData> _all = [];
  List<String> _interests = [];
  List<String> _skills = [];
  String? _error;
  String _debug = 'لم يصل رد من Firestore بعد';
  int _token = 0;

  /// سطر تشخيصي مؤقت
  String get debugInfo => _debug;

  /// كل التحديات المنشورة (الأحدث أولًا)
  List<ChallengeData> get all => _all;

  List<String> get interests => _interests;

  /// مهارات المبتكر (للعرض في الملف فقط، التحديات تُرشَّح حسب الاهتمامات)
  List<String> get skills => _skills;

  /// رسالة خطأ إن فشلت قراءة التحديات (للعرض والتشخيص)
  String? get error => _error;

  /// تحديات الشركة الحالية فقط
  List<ChallengeData> get mine {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return [];
    return _all.where((c) => c.companyId == uid).toList();
  }

  void start() {
    // نقرأ الحساب الحالي فورًا (لا ننتظر أول حدث من authStateChanges)
    _onUser(FirebaseAuth.instance.currentUser);
    if (_authSub != null) return;
    _authSub = FirebaseAuth.instance.authStateChanges().listen(_onUser);
  }

  Future<void> _onUser(User? user) async {
    final my = ++_token;
    _debug = 'المستخدم: ${user?.email ?? 'لا أحد'} | بانتظار Firestore';
    await _dataSub?.cancel();
    _dataSub = null;
    _error = null;
    if (user == null) {
      _all = [];
      _interests = [];
      _skills = [];
      CurrentUser.dbName = null;
      notifyListeners();
      return;
    }
    final db = FirebaseFirestore.instance;
    try {
      final doc = await db.collection('users').doc(user.uid).get();
      final data = doc.data();
      _interests = List<String>.from(data?['interests'] ?? const []);
      _skills = List<String>.from(data?['skills'] ?? const []);
      CurrentUser.dbName = data?['name'] as String?;
    } catch (e) {
      debugPrint('user doc error: $e');
      _debug = 'خطأ قراءة المستخدم: $e';
      _interests = [];
      _skills = [];
    }
    if (my != _token) return; // وصل مستخدم أحدث، نتجاهل هذا
    notifyListeners();
    _dataSub = db.collection('challenges').snapshots().listen(
      (snap) {
        final docs = snap.docs.toList()
          ..sort((a, b) => _created(b.data()).compareTo(_created(a.data())));
        final list = <ChallengeData>[];
        for (final d in docs) {
          
          if ((d.data()['isHidden'] ?? false) == true && d.data()['companyId'] != user.uid) continue;
          try {
            list.add(ChallengeData.fromMap(d.id, d.data(), _interests));
          } catch (e) {
            debugPrint('challenge parse error (${d.id}): $e');
            _error = 'تعذّر قراءة أحد التحديات: $e';
          }
        }
        _all = list;
        _debug = 'المستخدم: ${user.email} | المستندات: ${docs.length} | المقروءة: ${list.length} | من الكاش: ${snap.metadata.isFromCache}';
        if (list.length == docs.length) _error = null;
        notifyListeners();
        _refineMatches(); // ترشيح دلالي بالذكاء الاصطناعي (يحدّث النسب لما يجهز)
      },
      onError: (e) {
        debugPrint('challenges stream error: $e');
        _error = 'تعذّر تحميل التحديات: $e';
        _debug = 'خطأ stream: $e';
        notifyListeners();
      },
    );
  }

  int _refineToken = 0;

  /// ترشيح التحديات بالذكاء الاصطناعي: نقارن معنى اهتمامات المبتكر بمعنى كل تحدي
  /// (Embeddings + Cosine Similarity) بدل الربط الثابت بالتصنيف.
  /// لو تعذّر (لا مفتاح/لا شبكة) تبقى النسب القائمة على القواعد.
  Future<void> _refineMatches() async {
    if (!aiEnabled || _interests.isEmpty || _all.isEmpty) return;
    final my = ++_refineToken;
    final base = List<ChallengeData>.from(_all);
    final texts = [
      for (final c in base) '${c.title}. ${c.category}. ${c.desc}',
      'اهتمامات المبتكر: ${_interests.join('، ')}',
    ];
    final vecs = await embeddingService.embedMany(texts);
    if (vecs == null || my != _refineToken) return;
    final interestVec = vecs.last;
    final cos = [for (var i = 0; i < base.length; i++) EmbeddingService.cosine(vecs[i], interestVec)];
    final lo = cos.reduce((a, b) => a < b ? a : b);
    final hi = cos.reduce((a, b) => a > b ? a : b);
    final refined = <ChallengeData>[];
    for (var i = 0; i < base.length; i++) {
      int pct;
      if (base.length >= 2 && hi - lo > 0.02) {
        pct = (50 + 48 * (cos[i] - lo) / (hi - lo)).round(); // نسبي بين تحديات المبتكر
      } else {
        pct = (((cos[i] - 0.45) / 0.4).clamp(0.4, 0.98) * 100).round();
      }
      refined.add(base[i].withMatch(pct));
    }
    _all = refined;
    notifyListeners();
  }

  DateTime _created(Map<String, dynamic> m) {
    final v = m['createdAt'];
    return v is Timestamp ? v.toDate() : DateTime.now();
  }
}

final ChallengesStore challengesStore = ChallengesStore();