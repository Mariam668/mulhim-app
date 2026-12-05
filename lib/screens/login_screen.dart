import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/mulhim_logo.dart';
import 'admin_home_screen.dart';
import 'admin_login_screen.dart';
import 'home_screen.dart';
import 'suspended_screen.dart';

enum LoginRole { innovator, company, admin }

/// تسجيل الدخول: مبتكر / شركة / أدمن.
/// (تجريبي: أي بيانات غير فارغة تدخل المبتكر والشركة، والأدمن ببيانات ثابتة. لاحقًا Firebase Auth.)
class LoginScreen extends StatefulWidget {
  final LoginRole initialRole;
  const LoginScreen({super.key, this.initialRole = LoginRole.innovator});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late LoginRole _role = widget.initialRole;
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hide = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_loading) return;
    final email = _email.text.trim();
    final pass = _password.text;
    if (email.isEmpty || pass.isEmpty) {
      setState(() => _error = 'أدخل البريد الإلكتروني وكلمة المرور');
      return;
    }
    if (_role == LoginRole.admin) {
      setState(() {
        _loading = true;
        _error = null;
      });
      try {
        await AuthService.adminLogin(email: email, password: pass);
        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const AdminHomeScreen()), (r) => false);
      } catch (e) {
        if (mounted) {
          setState(() {
            _loading = false;
            _error = AuthService.messageFor(e);
          });
        }
      }
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final role = await AuthService.login(email: email, password: pass);
      final wanted = _role == LoginRole.company ? 'company' : 'innovator';
      if (role != wanted) {
        await AuthService.signOut();
        setState(() {
          _loading = false;
          _error = role == 'company' ? 'هذا الحساب حساب شركة، اختر "شركة" من الأعلى' : 'هذا الحساب حساب مبتكر، اختر "مبتكر" من الأعلى';
        });
        return;
      }
      if (!mounted) return;
      if (FirebaseAuth.instance.currentUser == null) {
        setState(() {
          _loading = false;
          _error = 'نجح الدخول لكن Firebase لم يحفظ الحساب (currentUser فارغ)';
        });
        return;
      }
      final why = AuthService.suspendReason;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => why != null
              ? SuspendedScreen(role: role, reason: why)
              : HomeScreen(isCompany: role == 'company'),
        ),
        (r) => false,
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = AuthService.messageFor(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // خيار الأدمن لا يظهر للمستخدمين؛ يُفتح فقط من المدخل السري في شاشة الترحيب
    final isAdminMode = widget.initialRole == LoginRole.admin;
    final roles = [
      (LoginRole.innovator, 'مبتكر', Icons.person_outline),
      (LoginRole.company, 'شركة', Icons.business_center_outlined),
    ];
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(backgroundColor: AppColors.background, elevation: 0),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(child: MulhimLogo(size: 64)),
              const SizedBox(height: 18),
              Text(isAdminMode ? 'دخول الإدارة' : 'تسجيل الدخول', style: GoogleFonts.tajawal(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(isAdminMode ? 'أدخل بيانات حساب الإدارة' : 'اختر نوع حسابك ثم أدخل بياناتك',
                  style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary)),
              const SizedBox(height: 16),
              if (!isAdminMode)
              Row(
                children: [
                  for (final r in roles)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: GestureDetector(
                          onTap: () => setState(() {
                            _role = r.$1;
                            _error = null;
                          }),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: _role == r.$1 ? AppColors.primary : AppColors.surface,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(children: [
                              Icon(r.$3, size: 20, color: _role == r.$1 ? Colors.white : AppColors.textSecondary),
                              const SizedBox(height: 4),
                              Text(r.$2,
                                  style: GoogleFonts.tajawal(
                                      fontSize: 12, fontWeight: FontWeight.bold, color: _role == r.$1 ? Colors.white : AppColors.textSecondary)),
                            ]),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Text('البريد الإلكتروني', style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(hintText: 'name@example.com'),
              ),
              const SizedBox(height: 14),
              Text('كلمة المرور', style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              TextField(
                controller: _password,
                obscureText: _hide,
                decoration: InputDecoration(
                  hintText: '••••••••',
                  suffixIcon: IconButton(
                    icon: Icon(_hide ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18),
                    onPressed: () => setState(() => _hide = !_hide),
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!, style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.statusRejected)),
              ],
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _loading ? null : _login,
                  child: _loading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('دخول'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}