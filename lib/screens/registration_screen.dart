import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../widgets/account_status_banner.dart';
import '../services/auth_service.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../widgets/mulhim_logo.dart';
import 'welcome_screen.dart';
import 'interest_selection_screen.dart';
import 'home_screen.dart';

/// الشروط والأحكام الكاملة لحساب الشركة (تظهر عند الضغط على زر عرض الشروط).
const String kCompanyTermsText = '''1. صحة البيانات
تلتزم الشركة بتقديم بيانات صحيحة ومحدّثة عن الشركة وسجلها التجاري، وتتحمل مسؤولية أي بيانات غير صحيحة.

2. احترام الأفكار المطروحة
تلتزم الشركة بعدم سرقة أو اقتباس الأفكار والحلول المطروحة من المبتكرين، أو استخدامها دون اتفاق واضح مع صاحبها.

3. المكافآت
تلتزم الشركة بتقديم المكافآت المعلنة في كل تحدي للمبتكرين في موعدها.

4. الوصول إلى تفاصيل الحلول
تظهر للشركة في البداية ملخصات عامة فقط للحلول المقدّمة. لا يحق للشركة الاطلاع على التفاصيل الكاملة أو الملفات المرفقة إلا بعد موافقة المبتكر، ويتم تسجيل كل عملية وصول في سجل الوصول.

5. محتوى التحديات
تلتزم الشركة بنشر تحديات حقيقية وواضحة، وعدم نشر أي محتوى مخالف للأنظمة المعمول بها في المملكة العربية السعودية.

6. سوق الأفكار
عند شراء فكرة من سوق الابتكار، يلتزم الطرفان بما يتم الاتفاق عليه عبر المنصة.

7. خصوصية البيانات
تلتزم الشركة بعدم مشاركة بيانات المبتكرين مع أي جهة خارجية دون موافقتهم.

8. إيقاف الحساب
يحق لإدارة منصة مُلهم تعليق أو إيقاف حساب الشركة عند مخالفة أي بند من هذه الشروط.''';

class RegistrationScreen extends StatefulWidget {
  final AccountType accountType;
  const RegistrationScreen({super.key, required this.accountType});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _nameController = TextEditingController();
  final _idController = TextEditingController(); // رقم السجل التجاري (للشركة) — رقم الهوية لا يُحفظ
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController(); // جوال المبتكر
  final _companyPhoneController = TextEditingController();
  bool _termsAccepted = false;
  Uint8List? _crBytes; // صورة السجل التجاري (للشركة)
  bool _loading = false;
  String? _phoneError;

  bool get isCompany => widget.accountType == AccountType.company;

  @override
  void dispose() {
    _nameController.dispose();
    _idController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    _companyPhoneController.dispose();
    super.dispose();
  }

  // رقم جوال الشركة: لازم يبدأ بـ 011 ويكون 10 أرقام
  String? _validateCompanyPhone(String v) {
    if (v.isEmpty) return 'أدخل رقم جوال الشركة';
    if (!v.startsWith('011')) return 'رقم جوال الشركة لازم يبدأ بـ 011';
    if (v.length != 10) return 'الرقم لازم يكون 10 أرقام (011XXXXXXX)';
    return null;
  }

  void _onPhoneChanged(String v) {
    setState(() {
      if (v.isEmpty || '011'.startsWith(v) || (v.startsWith('011') && v.length < 10)) {
        _phoneError = null;
      } else {
        _phoneError = _validateCompanyPhone(v);
      }
    });
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg, style: GoogleFonts.tajawal())),
    );
  }

  Future<void> _submit() async {
    if (_loading) return;
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      _snack('عبّي الاسم والبريد وكلمة المرور');
      return;
    }
    if (password.length < 6) {
      _snack('كلمة المرور لازم تكون 6 خانات على الأقل');
      return;
    }
    if (isCompany) {
      final err = _validateCompanyPhone(_companyPhoneController.text);
      if (err != null) {
        setState(() => _phoneError = err);
        _snack(err);
        return;
      }
      if (_idController.text.trim().isEmpty) {
        _snack('أدخل رقم السجل التجاري');
        return;
      }
      if (_crBytes == null) {
        _snack('ارفع صورة السجل التجاري');
        return;
      }
      if (!_termsAccepted) {
        _snack('اعرض الشروط والأحكام كاملة ثم اضغط موافقة قبل إنشاء الحساب');
        return;
      }
    }
    setState(() => _loading = true);
    try {
      await AuthService.register(
        email: email,
        password: password,
        name: name,
        role: isCompany ? 'company' : 'innovator',
        phone: isCompany ? _companyPhoneController.text : _phoneController.text.trim(),
        commercialReg: isCompany ? _idController.text.trim() : null,
        crImage: isCompany ? _crBytes : null,
      );
      if (!mounted) return;
      if (isCompany) {
        // الشركة تدخل بصلاحيات محدودة حتى تعتمد الإدارة السجل التجاري
        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (d) => AlertDialog(
            title: Text('تم إرسال طلب الانضمام ✓', style: GoogleFonts.tajawal(fontWeight: FontWeight.bold)),
            content: Text('حساب شركتكم بانتظار المراجعة، وتستغرق عادةً يوم عمل واحد. يمكنكم تصفح المنصة الآن، وتُتاح بقية الصلاحيات بعد اعتماد السجل التجاري.',
                style: GoogleFonts.tajawal(height: 1.7)),
            actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('تمام'))],
          ),
        );
        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const HomeScreen(isCompany: true)), (r) => false);
        return;
      }
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => InterestSelectionScreen()),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        _snack(AuthService.messageFor(e));
      }
    }
  }

  void _showTerms() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.85,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('الشروط والأحكام',
                  style: GoogleFonts.tajawal(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Expanded(
                child: SingleChildScrollView(
                  child: Text(
                    kCompanyTermsText,
                    style: GoogleFonts.tajawal(fontSize: 13, height: 1.9, color: AppColors.textPrimary),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                      onPressed: () => Navigator.pop(ctx),
                      child: Text('رجوع', style: GoogleFonts.tajawal(color: AppColors.textSecondary)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() => _termsAccepted = true);
                        Navigator.pop(ctx);
                      },
                      child: const Text('موافقة'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text(
          isCompany ? 'إنشاء حساب شركة' : 'أنشئ حسابك كمبتكر',
          style: GoogleFonts.tajawal(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(child: MulhimLogo(size: 64)),
            const SizedBox(height: 14),
            Text(
              isCompany ? 'ابدأ رحلة الابتكار والتحوّل الرقمي لشركتك' : 'ابدأ رحلتك الابتكارية وشارك أفكارك مع الشركات',
              style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 18),
            _field(isCompany ? 'اسم الشركة' : 'الاسم الكامل', 'أدخل الاسم الكامل', controller: _nameController),
            _field(isCompany ? 'رقم سجل الشركة' : 'رقم الهوية الوطنية', '1XXXXXXXXXX', controller: _idController, keyboardType: TextInputType.number),
            if (isCompany) _crUpload(),
            _field('البريد الإلكتروني', 'example@email.com', controller: _emailController, keyboardType: TextInputType.emailAddress),
            _field('كلمة المرور', '••••••••', obscure: true, controller: _passwordController),
            if (isCompany)
              _field(
                'رقم جوال الشركة',
                '011XXXXXXX',
                controller: _companyPhoneController,
                keyboardType: TextInputType.phone,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(10),
                ],
                errorText: _phoneError,
                onChanged: _onPhoneChanged,
              )
            else
              _field('رقم الجوال', '05XXXXXXXX', controller: _phoneController, keyboardType: TextInputType.phone),
            const SizedBox(height: 8),
            if (isCompany)
              _companyTerms()
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.check_circle, size: 16, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'أوافق على الشروط والأحكام وسياسة الخصوصية الخاصة بمنصة مُلهم',
                      style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _loading ? null : _submit,
                child: _loading
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(isCompany ? 'إنشاء حساب' : 'إنشاء الحساب'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _crUpload() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _crBytes != null ? AppColors.statusApproved : Colors.transparent, width: 1.2),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('صورة السجل التجاري *', style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(
            'التسجيل متاح حاليًا للشركات التي لديها سجل تجاري. تراجع الإدارة الصورة يدويًا وتطابقها مع الموقع الرسمي (الحجم الأقصى 700 كيلوبايت).',
            style: GoogleFonts.tajawal(fontSize: 11, height: 1.6, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 10),
          if (_crBytes != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.memory(_crBytes!, height: 120, width: double.infinity, fit: BoxFit.cover),
              ),
            ),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () async {
                final b = await pickCommercialRegImage(context);
                if (b != null) setState(() => _crBytes = b);
              },
              icon: const Icon(Icons.upload_file, size: 16),
              label: Text(_crBytes == null ? 'رفع صورة السجل التجاري' : 'تغيير الصورة', style: GoogleFonts.tajawal(fontSize: 12)),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _companyTerms() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _termsAccepted ? AppColors.statusApproved : Colors.transparent,
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _termsAccepted ? Icons.check_circle : Icons.radio_button_unchecked,
                size: 18,
                color: _termsAccepted ? AppColors.statusApproved : AppColors.textMuted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _termsAccepted
                      ? 'تمت الموافقة على الشروط والأحكام'
                      : 'اعرض الشروط والأحكام كاملة ثم وافق عليها قبل إنشاء الحساب',
                  style: GoogleFonts.tajawal(
                    fontSize: 11.5,
                    color: _termsAccepted ? AppColors.statusApproved : AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _showTerms,
              icon: const Icon(Icons.description_outlined, size: 16),
              label: Text('عرض الشروط والأحكام كاملة', style: GoogleFonts.tajawal(fontSize: 12)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(
    String label,
    String hint, {
    bool obscure = false,
    int maxLines = 1,
    TextEditingController? controller,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? errorText,
    ValueChanged<String>? onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label *', style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            obscureText: obscure,
            maxLines: maxLines,
            keyboardType: keyboardType,
            inputFormatters: inputFormatters,
            onChanged: onChanged,
            style: GoogleFonts.tajawal(fontSize: 13),
            decoration: InputDecoration(hintText: hint, errorText: errorText),
          ),
        ],
      ),
    );
  }
}