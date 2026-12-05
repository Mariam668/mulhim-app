import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'ai_config.dart';
import 'current_user.dart';
import 'embedding_service.dart';

class SimilarityResult {

  final double score;

  final List<int> percents;

  final String? topReference;

  final bool semantic;

  final List<double>? embedding;

  const SimilarityResult({
    required this.score,
    required this.percents,
    this.topReference,
    this.semantic = false,
    this.embedding,
  });
}

class _Fingerprint {
  final String ownerId, referenceNo, kind, challengeId;
  final Set<int> grams;
  final List<double>? emb;
  _Fingerprint(this.ownerId, this.referenceNo, this.kind, this.challengeId, this.grams, this.emb);
}

class SimilarityService {

  static const double showThreshold = 0.30;

  static const double alertThreshold = 0.70;

  static const double semanticFloor = 0.80;

  static double calibrate(double cos) => ((cos - semanticFloor) / (1 - semanticFloor)).clamp(0.0, 1.0);

  List<_Fingerprint> _cache = [];
  DateTime? _cacheTime;

  static const _stop = {
    'في', 'من', 'على', 'الى', 'إلى', 'عن', 'مع', 'هذا', 'هذه', 'ذلك', 'التي', 'الذي', 'الذين',
    'او', 'أو', 'ان', 'أن', 'إن', 'كل', 'بين', 'ما', 'لا', 'هو', 'هي', 'تم', 'قد', 'ثم', 'كما',
    'the', 'and', 'for', 'with', 'that', 'this', 'from', 'are', 'was',
  };

  static String _normalize(String s) {
    var t = s.toLowerCase();
    t = t.replaceAll(RegExp('[ً-ٟـ]'), '');
    t = t.replaceAll(RegExp('[أإآ]'), 'ا').replaceAll('ة', 'ه').replaceAll('ى', 'ي');
    return t;
  }

  static List<String> _tokens(String text) {
    final raw = _normalize(text).split(RegExp('[^ء-يa-z0-9]+'));
    final out = <String>[];
    for (var w in raw) {
      if (w.length < 2) continue;
      if (w.length > 4 && w.startsWith('ال')) w = w.substring(2);
      if (_stop.contains(w)) continue;
      out.add(w);
    }
    return out;
  }

  static int _hash(String s) {
    var h = 5381;
    for (final c in s.codeUnits) {
      h = (h * 33 + c) & 0x7FFFFFFF;
    }
    return h;
  }

  static Set<int> fingerprint(String title, String desc) {
    final words = _tokens('$title $title $desc');
    final set = <int>{};
    for (var i = 0; i < words.length; i++) {
      set.add(_hash(words[i]));
      if (i + 1 < words.length) set.add(_hash('${words[i]} ${words[i + 1]}'));
      if (set.length >= 400) break;
    }
    return set;
  }

  static double _dice(Set<int> a, Set<int> b) {
    if (a.isEmpty || b.isEmpty) return 0;
    final small = a.length < b.length ? a : b;
    final big = identical(small, a) ? b : a;
    var inter = 0;
    for (final x in small) {
      if (big.contains(x)) inter++;
    }
    return 2 * inter / (a.length + b.length);
  }

  Future<void> _load({bool force = false}) async {
    final fresh = _cacheTime != null && DateTime.now().difference(_cacheTime!).inSeconds < 30;
    if (!force && fresh) return;
    final snap = await FirebaseFirestore.instance.collection('fingerprints').get();
    final list = <_Fingerprint>[];
    for (final d in snap.docs) {
      final m = d.data();
      final g = m['grams'];
      if (g is! List) continue;
      list.add(_Fingerprint(
        (m['ownerId'] ?? '') as String,
        (m['referenceNo'] ?? '') as String,
        (m['kind'] ?? '') as String,
        (m['challengeId'] ?? '') as String,
        {for (final x in g) (x as num).toInt()},
        (m['emb'] is List) ? [for (final x in (m['emb'] as List)) (x as num).toDouble()] : null,
      ));
    }
    _cache = list;
    _cacheTime = DateTime.now();
  }

  Future<SimilarityResult?> check(String title, String desc,
      {required String kind, String? challengeId, bool force = false}) async {
    try {
      if (kind == 'solution' && (challengeId == null || challengeId.isEmpty)) return null;
      final mine = fingerprint(title, desc);
      if (mine.length < 6) return null;
      await _load(force: force);

      final emb = aiEnabled ? await embeddingService.embed('$title\n$desc') : null;
      final uid = FirebaseAuth.instance.currentUser?.uid;
      final scored = <(double, String)>[];
      for (final f in _cache) {
        if (f.ownerId == uid) continue;
        if (f.kind != kind) continue;
        if (kind == 'solution' && f.challengeId != challengeId) continue;
        var s = _dice(mine, f.grams);
        if (emb != null && f.emb != null) {
          final sem = calibrate(EmbeddingService.cosine(emb, f.emb!));
          if (sem > s) s = sem;
        }
        if (s > 0) scored.add((s, f.referenceNo));
      }
      scored.sort((a, b) => b.$1.compareTo(a.$1));
      final shown = scored.where((e) => e.$1 >= showThreshold).toList();
      return SimilarityResult(
        score: scored.isEmpty ? 0 : scored.first.$1,
        percents: [for (final e in shown.take(5)) (e.$1 * 100).round()],
        topReference: scored.isEmpty ? null : scored.first.$2,
        semantic: emb != null,
        embedding: emb,
      );
    } catch (e) {
      debugPrint('similarity check error: $e');
      return null;
    }
  }

  Future<void> register({
    required String kind,
    required String referenceNo,
    required String title,
    required String desc,
    String? challengeId,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;
      final mine = fingerprint(title, desc);
      if (mine.isEmpty) return;

      final res = await check(title, desc, kind: kind, challengeId: challengeId, force: true);
      final db = FirebaseFirestore.instance;
      await db.collection('fingerprints').add({
        'ownerId': user.uid,
        'kind': kind,
        'challengeId': challengeId ?? '',
        'referenceNo': referenceNo,
        'grams': mine.toList(),
        if (res?.embedding != null) 'emb': res!.embedding,
        if (res?.embedding != null) 'model': kEmbeddingModel,
        'createdAt': FieldValue.serverTimestamp(),
      });
      _cacheTime = null;

      if (res != null && res.score >= alertThreshold) {
        await db.collection('similarityAlerts').add({
          'ownerId': user.uid,
          'ownerName': CurrentUser.name,
          'kind': kind,
          'challengeId': challengeId ?? '',
          'title': title,
          'referenceNo': referenceNo,
          'matchedReference': res.topReference ?? '',
          'score': (res.score * 100).round(),
          'method': res.semantic ? 'semantic' : 'lexical',
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      debugPrint('similarity register error: $e');
    }
  }
}

final SimilarityService similarityService = SimilarityService();
