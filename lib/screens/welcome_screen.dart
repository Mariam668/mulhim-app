import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../widgets/mulhim_logo.dart';
import 'registration_screen.dart';
import 'login_screen.dart';

enum AccountType { company, innovator }

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  bool _showAccountTypeSheet = false;
  int _logoTaps = 0; // دخول الأدمن سري: 5 ضغطات متتالية على الشعار

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Stack(
          children: [
            if (!_showAccountTypeSheet)
              Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Spacer(flex: 2),
                  GestureDetector(
                    onTap: () {
                      _logoTaps++;
                      if (_logoTaps >= 5) {
                        _logoTaps = 0;
                        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LoginScreen(initialRole: LoginRole.admin)));
                      }
                    },
                    child: const MulhimLogo(size: 42),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'منصة مُلهم لربط المبتكرين بالشركات',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.tajawal(fontSize: 13, color: AppColors.textSecondary),
                  ),
                  const Spacer(flex: 1),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(3, (i) => Container(
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == 0 ? 20 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: i == 0 ? AppColors.primary : AppColors.primary.withOpacity(0.25),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    )),
                  ),
                  const SizedBox(height: 8),
                  Text('إبداع بلا حدود', style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textMuted)),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => setState(() => _showAccountTypeSheet = true),
                      child: const Text('ابدأ الآن ←'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LoginScreen())),
                      child: Text('تسجيل الدخول', style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary)),
                    ),
                  ),
                ],
              ),
            ),
            if (_showAccountTypeSheet) _buildAccountTypeSheet(context),
          ],
        ),
      ),
    );
  }

  Widget _buildAccountTypeSheet(BuildContext context) {
    AccountType selected = AccountType.innovator;
    return StatefulBuilder(
      builder: (context, setSheetState) {
        return Positioned.fill(
          child: GestureDetector(
            onTap: () => setState(() => _showAccountTypeSheet = false),
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFF6F1FD), Color(0xFFD9C8F7)],
                ),
              ),
              child: Column(
                children: [
                  // الشعار الوحيد: فوق الشيت داخل بطاقة بيضاء
                  Expanded(
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 22),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(32),
                          boxShadow: [
                            BoxShadow(color: AppColors.primary.withOpacity(0.22), blurRadius: 30, offset: const Offset(0, 12)),
                          ],
                        ),
                        child: const MulhimLogo(size: 62),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {},
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                      decoration: const BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                      ),
                      child: SafeArea(
                        top: false,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Center(
                              child: Container(
                                width: 44,
                                height: 4,
                                decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(2)),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('اختر نوع الحساب', style: GoogleFonts.tajawal(fontSize: 20, fontWeight: FontWeight.w800)),
                                GestureDetector(
                                  onTap: () => setState(() => _showAccountTypeSheet = false),
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: const BoxDecoration(color: AppColors.background, shape: BoxShape.circle),
                                    child: const Icon(Icons.close, size: 18, color: AppColors.textSecondary),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'ابدأ رحلتك الإبداعية في مُلهم من خلال تحديد هويتك',
                              style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary),
                            ),
                            const SizedBox(height: 20),
                            _AccountTypeOption(
                              icon: Icons.business_center_outlined,
                              title: 'شركة',
                              subtitle: 'اطرح تحدياتك، اكتشف المواهب، وحل مشكلاتك بابتكار',
                              selected: selected == AccountType.company,
                              onTap: () => setSheetState(() => selected = AccountType.company),
                            ),
                            const SizedBox(height: 12),
                            _AccountTypeOption(
                              icon: Icons.person_outline,
                              title: 'مبتكر',
                              subtitle: 'ابحث عن تحديات، شارك أفكارك، وابنِ مستقبلك المهني',
                              selected: selected == AccountType.innovator,
                              onTap: () => setSheetState(() => selected = AccountType.innovator),
                            ),
                            const SizedBox(height: 22),
                            SizedBox(
                              width: double.infinity,
                              height: 52,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(color: AppColors.primary.withOpacity(0.35), blurRadius: 16, offset: const Offset(0, 6)),
                                  ],
                                ),
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                  ),
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(builder: (_) => RegistrationScreen(accountType: selected)),
                                    );
                                  },
                                  child: const Text('متابعة ←'),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Center(
                              child: GestureDetector(
                                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LoginScreen())),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(20)),
                                  child: Text('لديك حساب؟ تسجيل الدخول',
                                      style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AccountTypeOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _AccountTypeOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryLight : AppColors.background,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: selected ? AppColors.primary : Colors.transparent, width: 1.6),
          boxShadow: selected
              ? [BoxShadow(color: AppColors.primary.withOpacity(0.15), blurRadius: 14, offset: const Offset(0, 5))]
              : [],
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : AppColors.surface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, size: 22, color: selected ? Colors.white : AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: GoogleFonts.tajawal(fontSize: 15, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textSecondary, height: 1.5)),
                ],
              ),
            ),
            Icon(
              selected ? Icons.check_circle : Icons.circle_outlined,
              color: selected ? AppColors.primary : AppColors.textMuted,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}
