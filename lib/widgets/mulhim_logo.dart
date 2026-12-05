import 'package:flutter/material.dart';

class MulhimLogo extends StatelessWidget {
  final double size;
  final bool light;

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
