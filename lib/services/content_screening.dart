import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/app_state.dart';
import 'current_user.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ContentScreening {
  ContentScreening._();

  static const List<String> words = [

    'غبي', 'احمق', 'تافه', 'حقير', 'قذر', 'لعين', 'ملعون', 'وقح', 'سافل',
    'منحط',
    'يا حمار', 'يا كلب', 'يا غبي',

    'اربح مليون', 'ضاعف اموالك', 'ربح مضمون', 'ربح سريع', 'ارسل بطاقتك',
    'ارسل رمز التحقق',
    'حول المبلغ', 'استثمر واربح', 'رابط التسجيل المجاني', 'نصب', 'احتيال مضمون',

    'scam', 'fuck', 'shit', 'idiot', 'stupid', 'bitch',
  ];

  static String _norm(String s) {
    var t = s.toLowerCase();
    t = t.replaceAll(RegExp('[ً-ٟـ]'), '');
    t = t
        .replaceAll(RegExp('[أإآ]'), 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه');
    return t;
  }

  static List<String> find(String text) {
    final n = _norm(text);
    final tokens =
        n.split(RegExp(r'[^a-zء-ي0-9]+')).where((e) => e.isNotEmpty).toSet();
    final padded = ' ${tokens.join(' ')} ';
    final found = <String>[];
    for (final raw in words) {
      final w = _norm(raw);
      final hit = w.contains(' ')
          ? n.contains(w)
          : (tokens.contains(w) ||
              tokens.contains('ال$w') ||
              padded.contains(' $w '));
      if (hit) found.add(raw);
    }
    return found;
  }

  static Future<bool> blocked(BuildContext context,
      {required String title,
      required String desc,
      required String kind}) async {
    final hits = find('$title\n$desc');
    if (hits.isEmpty) return false;
    final label =
        kind == 'idea' ? 'الفكرة' : (kind == 'challenge' ? 'التحدي' : 'الحل');
    final noun =
        kind == 'idea' ? 'فكرة' : (kind == 'challenge' ? 'تحديًا' : 'حل');
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    await AppState.send(
      toUid: uid,
      title: kind == 'challenge' ? 'تعذّر نشر التحدي' : 'تعذّر تقديم $label',
      body: kind == 'challenge'
          ? 'منعنا نشر التحدي لأن العنوان أو الوصف أو المتطلبات تحتوي كلمة غير مسموحة. عدّل النص وأعد المحاولة.'
          : 'منعنا التقديم لأن العنوان أو الملخص يحتوي كلمة غير مسموحة. عدّل النص وأعد المحاولة.',
      type: NotifType.rejected,
    );

    await AppState.send(
      toUid: 'admin',
      title: 'محتوى محظور تم منعه',
      body:
          'حاول ${CurrentUser.name} ${kind == 'challenge' ? 'نشر' : 'تقديم'} $noun فيه: ${hits.join('، ')}',
      type: NotifType.info,
    );
    if (!context.mounted) return true;
    await showDialog<void>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(
            kind == 'challenge' ? 'لا يمكن نشر التحدي' : 'لا يمكن تقديم $label',
            style: GoogleFonts.tajawal(fontWeight: FontWeight.bold)),
        content: Text(
          kind == 'challenge'
              ? 'يحتوي العنوان أو الوصف أو المتطلبات على كلمة غير مسموحة بحسب سياسة المنصة. عدّل النص ثم أعد النشر. لم يُنشر التحدي، وتم إشعار الإدارة.'
              : 'يحتوي العنوان أو الملخص على كلمة غير مسموحة بحسب سياسة المنصة. عدّل النص ثم أعد التقديم. لم يُحفظ شيء، وتم إشعار الإدارة.',
          style: GoogleFonts.tajawal(fontSize: 13, height: 1.7),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(d),
              child: const Text('تعديل النص'))
        ],
      ),
    );
    return true;
  }
}
