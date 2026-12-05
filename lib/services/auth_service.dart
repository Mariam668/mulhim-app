import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

const kAdminEmail = 'admin@mulhim.com';
const kAdminPassword = String.fromEnvironment('ADMIN_PASSWORD');

class AuthService {
  AuthService._();

  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static Future<void> register({
    required String email,
    required String password,
    required String name,
    required String role,
    String? phone,
    String? bio,
    String? commercialReg,
    Uint8List? crImage,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
    final user = cred.user!;
    try {
      await user.updateDisplayName(name);
      final batch = _db.batch();
      batch.set(_db.collection('users').doc(user.uid), {
        'name': name,
        'email': email.trim(),
        'role': role,

        'status': role == 'company' ? 'pending' : 'approved',
        'points': 0,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
        if (bio != null && bio.isNotEmpty) 'bio': bio,
        if (commercialReg != null && commercialReg.isNotEmpty) 'commercialReg': commercialReg,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (role == 'company' && crImage != null) {
        batch.set(_db.collection('companyDocs').doc(user.uid), {
          'name': name,
          'image': base64Encode(crImage),
          'uploadedAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    } catch (e) {

      await user.delete();
      rethrow;
    }
  }

  static String? suspendReason;

  static Future<String> login({required String email, required String password}) async {
    final cred = await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
    final doc = await _db.collection('users').doc(cred.user!.uid).get();
    if (!doc.exists) {
      await _auth.signOut();
      throw 'لا توجد بيانات لهذا الحساب';
    }
    final data = doc.data()!;
    suspendReason = null;
    if (data['status'] == 'suspended') {
      final why = ((data['suspendReason'] ?? '') as String).trim();
      suspendReason = why.isEmpty ? 'لم يُذكر سبب' : why;
    }

    return data['role'] as String;
  }

  static Future<void> resubmitCompany(Uint8List crImage) async {
    final uid = _auth.currentUser!.uid;
    final name = _auth.currentUser!.displayName ?? '';
    final batch = _db.batch();
    batch.set(_db.collection('companyDocs').doc(uid), {
      'name': name,
      'image': base64Encode(crImage),
      'uploadedAt': FieldValue.serverTimestamp(),
    });
    batch.update(_db.collection('users').doc(uid), {
      'status': 'pending',
      'rejectReasons': FieldValue.delete(),
      'crResubmittedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  static Future<void> adminLogin({required String email, required String password}) async {
    const bad = 'بيانات دخول الأدمن غير صحيحة';
    if (email.trim().toLowerCase() != kAdminEmail) throw bad;
    UserCredential cred;
    try {
      cred = await _auth.signInWithEmailAndPassword(email: kAdminEmail, password: password);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' || e.code == 'invalid-credential' || e.code == 'wrong-password') {
        if (kAdminPassword.isEmpty || password != kAdminPassword) throw bad;
        try {
          cred = await _auth.createUserWithEmailAndPassword(email: kAdminEmail, password: password);
        } on FirebaseAuthException catch (e2) {
          if (e2.code == 'email-already-in-use') throw bad;
          rethrow;
        }
      } else {
        rethrow;
      }
    }
    await _db.collection('users').doc(cred.user!.uid).set({
      'name': 'إدارة المنصة',
      'email': kAdminEmail,
      'role': 'admin',
      'status': 'approved',
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  static Future<void> signOut() => _auth.signOut();

  static String messageFor(Object e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'email-already-in-use':
          return 'هذا البريد مسجّل من قبل';
        case 'invalid-email':
          return 'صيغة البريد الإلكتروني غير صحيحة';
        case 'weak-password':
          return 'كلمة المرور ضعيفة (6 خانات على الأقل)';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'البريد أو كلمة المرور غير صحيحة';
        case 'too-many-requests':
          return 'محاولات كثيرة، حاول بعد قليل';
        case 'network-request-failed':
          return 'تعذّر الاتصال بالإنترنت';
        default:
          return 'حدث خطأ (${e.code})';
      }
    }
    if (e is FirebaseException) {
      if (e.code == 'permission-denied') return 'لا توجد صلاحية، راجع قواعد Firestore';
      return 'حدث خطأ (${e.code})';
    }
    if (e is String) return e;
    return 'حدث خطأ غير متوقع';
  }
}
