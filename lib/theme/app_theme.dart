import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// ألوان منصة مُلهم — مطابقة لنظام الألوان البنفسجي/الأبيض
/// المستخدم بكل واجهات التطبيق (شاشات المبتكر والشركة).
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF7C3AED); // البنفسجي الأساسي
  static const Color primaryDark = Color(0xFF6D28D9);
  static const Color primaryLight = Color(0xFFEDE4FB); // خلفية الأيقونات/الكروت
  static const Color background = Color(0xFFF3EEFB); // خلفية الشاشات
  static const Color surface = Color(0xFFFFFFFF);

  static const Color textPrimary = Color(0xFF1C1229);
  static const Color textSecondary = Color(0xFF6B6178);
  static const Color textMuted = Color(0xFF8A7E98);
  static const Color textPlaceholder = Color(0xFFA79CB5);

  // حالات (تستخدم بشاشة طلبات الوصول والفلتر)
  static const Color statusPending = Color(0xFFB45309); // معلّق
  static const Color statusPendingBg = Color(0xFFFDEBD3);
  static const Color statusApproved = Color(0xFF15803D); // موافقة
  static const Color statusApprovedBg = Color(0xFFDCFCE7);
  static const Color statusRejected = Color(0xFFC0392B); // مرفوض
  static const Color statusRejectedBg = Color(0xFFFEECEC);

  static const Color warningBg = Color(0xFFFFF7E6); // صندوق تحليل الذكاء الاصطناعي
  static const Color warningAccent = Color(0xFFD97706);

  // ألوان ثانوية هادئة (للأيقونات والرسوم) بجانب البنفسجي الأساسي
  static const AccentPair accentBlue = AccentPair(Color(0xFF2563EB), Color(0xFFDBEAFE));
  static const AccentPair accentTeal = AccentPair(Color(0xFF0D9488), Color(0xFFCCFBF1));
  static const AccentPair accentAmber = AccentPair(Color(0xFFD97706), Color(0xFFFEF3C7));
  static const AccentPair accentRose = AccentPair(Color(0xFFE11D48), Color(0xFFFFE4E6));
  static const AccentPair accentPurple = AccentPair(primary, primaryLight);

  /// ألوان الأيقونات بالتتابع (للبطاقات المتجاورة)
  static const List<AccentPair> accents = [accentPurple, accentBlue, accentTeal, accentAmber, accentRose];

  /// لون خاص ثابت لكل شركة (يُحسب من اسمها فيبقى نفسه دائمًا)
  static const List<AccentPair> _companyPalette = [
    AccentPair(Color(0xFF7C3AED), Color(0xFFEDE4FB)),
    AccentPair(Color(0xFF2563EB), Color(0xFFDBEAFE)),
    AccentPair(Color(0xFF0D9488), Color(0xFFCCFBF1)),
    AccentPair(Color(0xFFD97706), Color(0xFFFEF3C7)),
    AccentPair(Color(0xFFE11D48), Color(0xFFFFE4E6)),
    AccentPair(Color(0xFF0891B2), Color(0xFFCFFAFE)),
    AccentPair(Color(0xFF65A30D), Color(0xFFECFCCB)),
    AccentPair(Color(0xFFC026D3), Color(0xFFFAE8FF)),
  ];

  static AccentPair companyColor(String name) {
    var h = 0;
    for (final r in name.trim().runes) {
      h = (h * 31 + r) & 0x7fffffff;
    }
    return _companyPalette[h % _companyPalette.length];
  }
}

/// لون أساسي مع خلفية فاتحة له
class AccentPair {
  final Color fg, bg;
  const AccentPair(this.fg, this.bg);
}

/// خط التطبيق: Tajawal مؤقتًا عبر google_fonts.
/// إذا عندكم ملف الخط الأصلي المستخدم بالشعار والتصميم،
/// حطيه بـ assets/fonts/ واستبدلي GoogleFonts.tajawal بـ TextStyle(fontFamily: 'YourFont').
class AppTheme {
  AppTheme._();

  static ThemeData get light {
    final base = ThemeData.light();
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      primaryColor: AppColors.primary,
      colorScheme: base.colorScheme.copyWith(
        primary: AppColors.primary,
        secondary: AppColors.primaryDark,
      ),
      textTheme: GoogleFonts.tajawalTextTheme(base.textTheme).apply(
        bodyColor: AppColors.textPrimary,
        displayColor: AppColors.textPrimary,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: GoogleFonts.tajawal(
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.all(14),
        hintStyle: GoogleFonts.tajawal(color: AppColors.textPlaceholder, fontSize: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}