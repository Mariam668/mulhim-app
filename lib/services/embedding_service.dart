import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'ai_config.dart';

/// خدمة التضمين الدلالي (Semantic Embeddings) عبر Gemini API.
/// تحوّل أي نص (عربي أو إنجليزي) إلى متجه، وتُقاس "قرابة المعنى" بين نصّين
/// بحساب Cosine Similarity بين متجهيهما — فتكشف التشابه حتى لو اختلفت الكلمات.
class EmbeddingService {
  final Map<String, List<double>> _cache = {};

  /// آخر خطأ (للتشخيص)
  String? lastError;

  static List<double> _normalize(List<double> v) {
    double s = 0;
    for (final x in v) {
      s += x * x;
    }
    final n = sqrt(s);
    if (n == 0) return v;
    return [for (final x in v) x / n];
  }

  /// التشابه الجيبي بين متجهين (مطبّعين) — من -1 إلى 1
  static double cosine(List<double> a, List<double> b) {
    final n = min(a.length, b.length);
    double dot = 0;
    for (var i = 0; i < n; i++) {
      dot += a[i] * b[i];
    }
    return dot;
  }

  static String _clean(String t) {
    final s = t.trim();
    return s.length > 3000 ? s.substring(0, 3000) : s;
  }

  Future<List<double>?> embed(String text) async {
    final r = await embedMany([text]);
    return r?.first;
  }

  /// يرجّع متجهًا لكل نص بنفس الترتيب، أو null لو تعذّر (لا مفتاح/لا شبكة/خطأ).
  Future<List<List<double>>?> embedMany(List<String> texts) async {
    if (!aiEnabled || texts.isEmpty) return null;
    final cleaned = [for (final t in texts) _clean(t)];
    final missing = <String>{
      for (final t in cleaned)
        if (t.isNotEmpty && !_cache.containsKey(t)) t,
    }.toList();

    for (var start = 0; start < missing.length; start += 50) {
      final chunk = missing.sublist(start, min(start + 50, missing.length));
      try {
        final uri = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/$kEmbeddingModel:batchEmbedContents',
        );
        final body = jsonEncode({
          'requests': [
            for (final t in chunk)
              {
                'model': 'models/$kEmbeddingModel',
                'content': {
                  'parts': [
                    {'text': t}
                  ]
                },
                'taskType': 'SEMANTIC_SIMILARITY',
                'outputDimensionality': kEmbeddingDims,
              }
          ]
        });
        final res = await http
            .post(uri, headers: {'Content-Type': 'application/json', 'x-goog-api-key': kGeminiApiKey}, body: body)
            .timeout(const Duration(seconds: 20));
        if (res.statusCode != 200) {
          lastError = 'HTTP ${res.statusCode}: ${res.body.length > 200 ? res.body.substring(0, 200) : res.body}';
          debugPrint('embedding error: $lastError');
          return null;
        }
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final list = data['embeddings'] as List<dynamic>;
        for (var i = 0; i < chunk.length; i++) {
          final vals = (list[i] as Map<String, dynamic>)['values'] as List<dynamic>;
          _cache[chunk[i]] = _normalize([for (final x in vals) (x as num).toDouble()]);
        }
      } catch (e) {
        lastError = '$e';
        debugPrint('embedding exception: $e');
        return null;
      }
    }
    lastError = null;
    final out = <List<double>>[];
    for (final t in cleaned) {
      final v = _cache[t];
      if (v == null) return null;
      out.add(v);
    }
    return out;
  }
}

final EmbeddingService embeddingService = EmbeddingService();
