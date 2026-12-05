import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// أسباب جاهزة لرفض تسجيل شركة (يختارها الأدمن)
const List<String> kCompanyRejectReasons = [
  'صورة السجل التجاري غير واضحة',
  'رقم السجل لا يطابق الموقع الرسمي',
  'السجل التجاري منتهي أو غير ساري',
  'اسم الشركة لا يطابق السجل التجاري',
  'بيانات الشركة ناقصة أو غير صحيحة',
];

/// أسباب إيقاف الحساب (يختارها الأدمن)
const List<String> kInnovatorSuspendReasons = ['نشر محتوى مسيء'];
const List<String> kCompanySuspendReasons = [
  'عدم الالتزام بالدفع خلال المهلة المحددة',
  'مخالفة إقرار التنفيذ والسرية',
];

/// حالة الحساب الحالي بشكل حي (تتحدث فور قرار الأدمن).
class AccountStatusStore extends ChangeNotifier {
  StreamSubscription<User?>? _authSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _docSub;
  String role = '';
  String status = 'approved';
  List<String> rejectReasons = [];
  String logo = ''; // شعار الشركة (صورة base64)

  bool get isCompany => role == 'company';
  bool get isApproved => !isCompany || status == 'approved';
  bool get isPending => isCompany && status == 'pending';
  bool get isRejected => isCompany && status == 'rejected';

  void start() {
    if (_authSub != null) return;
    _authSub = FirebaseAuth.instance.authStateChanges().listen((user) async {
      await _docSub?.cancel();
      _docSub = null;
      if (user == null) {
        role = '';
        status = 'approved';
        rejectReasons = [];
        logo = '';
        notifyListeners();
        return;
      }
      _docSub = FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots().listen((d) {
        final m = d.data();
        role = (m?['role'] ?? '') as String;
        status = (m?['status'] ?? 'approved') as String;
        rejectReasons = List<String>.from(m?['rejectReasons'] ?? const []);
        logo = (m?['logo'] ?? '') as String;
        notifyListeners();
      }, onError: (e) => debugPrint('account status error: $e'));
    });
  }
}

final AccountStatusStore accountStatus = AccountStatusStore()..start();