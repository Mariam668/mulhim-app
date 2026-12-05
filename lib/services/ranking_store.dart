import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'ai_config.dart';
import 'embedding_service.dart';

class RankedInnovator {
  final String uid, name;
  final int points;
  const RankedInnovator(this.uid, this.name, this.points);
}

/// نتيجة ملاءمة مبتكر لتحدٍّ معيّن (ذكاء اصطناعي)
class FitResult {
  final RankedInnovator who;
  final int percent; // الملاءمة النهائية 0-100
  final int expertise; // تطابق خبرته السابقة مع التحدي 0-100
  final bool hasEvidence; // هل عنده مشاركات سابقة للمقارنة؟
  const FitResult(this.who, this.percent, this.expertise, this.hasEvidence);
}

/// ترتيب المبتكرين حسب النقاط (ميزة الـAI الثالثة: Innovator Ranking).
/// يقرأ مستخدمي role == innovator ويرتّبهم تنازليًا حسب points.
class RankingStore extends ChangeNotifier {
  StreamSubscription<User?>? _authSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _dataSub;
  int _token = 0;
  List<RankedInnovator> _list = [];

  List<RankedInnovator> get all => _list;

  /// ترتيب المستخدم (يبدأ من 1)، أو null إن لم يكن مبتكرًا
  int? rankOf(String? uid) {
    if (uid == null) return null;
    final i = _list.indexWhere((r) => r.uid == uid);
    return i < 0 ? null : i + 1;
  }

  int pointsOf(String? uid) {
    if (uid == null) return 0;
    for (final r in _list) {
      if (r.uid == uid) return r.points;
    }
    return 0;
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
      _list = [];
      notifyListeners();
      return;
    }
    if (my != _token) return;
    _dataSub = FirebaseFirestore.instance
        .collection('users')
        .where('role', isEqualTo: 'innovator')
        .snapshots()
        .listen(
      (snap) {
        final list = <RankedInnovator>[];
        for (final d in snap.docs) {
          final m = d.data();
          if (m['status'] == 'suspended') continue;
          list.add(RankedInnovator(
            d.id,
            ((m['name'] ?? 'مبتكر') as String),
            (m['points'] as num?)?.toInt() ?? 0,
          ));
        }
        // الأعلى نقاطًا أولًا، وعند التساوي بالاسم لثبات الترتيب
        list.sort((a, b) {
          final c = b.points.compareTo(a.points);
          return c != 0 ? c : a.name.compareTo(b.name);
        });
        _list = list;
        notifyListeners();
      },
      onError: (e) => debugPrint('ranking stream error: $e'),
    );
  }

  /// ترتيب المبتكرين حسب ملاءمتهم لتحدٍّ معيّن — ذكاء اصطناعي (Embeddings):
  /// يُقارَن معنى وصف التحدي بمعنى مشاركات كل مبتكر السابقة (متجهاتها محفوظة في
  /// fingerprints)، ويُدمج مع النقاط: 70% تطابق الخبرة + 30% النقاط.
  /// يرجّع null لو الذكاء الاصطناعي غير متاح.
  Future<List<FitResult>?> rankForChallenge(String title, String desc) async {
    if (!aiEnabled) return null;
    final cv = await embeddingService.embed('$title\n$desc');
    if (cv == null) return null;
    final snap =
        await FirebaseFirestore.instance.collection('fingerprints').get();
    final best = <String, double>{};
    for (final d in snap.docs) {
      final m = d.data();
      final e = m['emb'];
      final owner = m['ownerId'];
      if (e is! List || owner is! String) continue;
      final cos = EmbeddingService.cosine(
          cv, [for (final x in e) (x as num).toDouble()]);
      if (cos > (best[owner] ?? -1)) best[owner] = cos;
    }
    final maxPts = _list.fold<int>(0, (a, r) => r.points > a ? r.points : a);
    const floor = 0.72;
    const ceil = 0.92; // معايرة: نصوص غير مرتبطة تقترب من هذه القيمة
    final out = <FitResult>[];
    for (final r in _list) {
      final cos = best[r.uid];
      final sem =
          cos == null ? 0.0 : ((cos - floor) / (ceil - floor)).clamp(0.0, 1.0);
      final pts = maxPts == 0 ? 0.0 : r.points / maxPts;
      out.add(FitResult(r, ((0.7 * sem + 0.3 * pts) * 100).round(),
          (sem * 100).round(), cos != null));
    }
    out.sort((a, b) {
      final c = b.percent.compareTo(a.percent);
      return c != 0 ? c : a.who.name.compareTo(b.who.name);
    });
    return out;
  }
}

final RankingStore rankingStore = RankingStore();
