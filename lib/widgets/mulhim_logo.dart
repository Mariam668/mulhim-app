import 'package:flutter/material.dart';

/// شعار مُلهم — الآن يستخدم الصورة الحقيقية المستخرجة من التقرير
/// الأصلي (assets/images/mulhim_logo.png)، مو تقريب نصي.
class MulhimLogo extends StatelessWidget {
  final double size;
  final bool light; // true = نسخة فاتحة فوق خلفية بنفسجية غامقة (مو مستخدمة حاليًا)

  const MulhimLogo({super.key, this.size = 40, this.light = false});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/mulhim_logo.png',
      height: size,
      fit: BoxFit.contain,
    );
  }
}
