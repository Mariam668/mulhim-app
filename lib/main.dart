import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';
import 'theme/app_theme.dart';
import 'screens/welcome_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MulhimApp());
}

class MulhimApp extends StatelessWidget {
  const MulhimApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'مُلهم',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: const Locale('ar'),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        // يحصر التطبيق بعرض جوال (430px) حتى لو شغلتيه بمتصفح أو شاشة
        // لابتوب عريضة، نفس معاينة تصميم بفيجما — يحل مشكلة الكروت الممدودة.
        child: Container(
          color: const Color(0xFFE5E5E5),
          child: Center(
            child: SizedBox(
              width: 430,
              child: ClipRect(child: child!),
            ),
          ),
        ),
      ),
      // نقطة البداية الحقيقية: شاشة الترحيب → اختيار نوع الحساب →
      // التسجيل → (المبتكر: اختيار الاهتمامات) → الصفحة الرئيسية
      home: const WelcomeScreen(),
    );
  }
}
