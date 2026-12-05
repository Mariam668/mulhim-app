import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/app_state.dart';

/// بيانات لوحة الأدمن (قراءة كل المجموعات) + إجراءات الإدارة.
/// يبدأ عند فتح لوحة الأدمن ويتوقف عند إغلاقها.
class AdminStore extends ChangeNotifier {
  final List<StreamSubscription<QuerySnapshot<Map<String, dynamic>>>> _subs = [];

  List<Map<String, dynamic>> users = [];
  List<Map<String, dynamic>> challenges = [];
  List<Map<String, dynamic>> solutions = [];
  List<Map<String, dynamic>> accessRequests = [];
  List<Map<String, dynamic>> purchases = [];
  List<Map<String, dynamic>> similarityAlerts = [];
  List<Map<String, dynamic>> accessLogs = [];
  List<Map<String, dynamic>> challengeReports = [];
  /// تنبيهات الإدارة: محتوى محظور مُنع، تحدٍ أُخفي، بلاغات جديدة (إشعارات toUid = admin)
  List<Map<String, dynamic>> adminAlerts = [];

  List<Map<String, dynamic>> get companies => users.where((u) => u['role'] == 'company').toList();
  List<Map<String, dynamic>> get innovators => users.where((u) => u['role'] == 'innovator').toList();
  int get pendingCompanies => companies.where((c) => (c['status'] ?? 'pending') == 'pending').length;

  int solutionsOf(String challengeId) => solutions.where((s) => s['challengeId'] == challengeId).length;

  static DateTime? time(Map<String, dynamic> m) {
    final v = m['createdAt'];
    return v is Timestamp ? v.toDate() : null;
  }

  void _listen(String name, void Function(List<Map<String, dynamic>>) set) {
    _subs.add(FirebaseFirestore.instance.collection(name).snapshots().listen(
      (snap) {
        final list = [for (final d in snap.docs) {...d.data(), 'id': d.id}];
        list.sort((a, b) => (time(b) ?? DateTime.now()).compareTo(time(a) ?? DateTime.now()));
        set(list);
        notifyListeners();
      },
      onError: (e) => debugPrint('admin $name stream error: $e'),
    ));
  }

  void start() {
    if (_subs.isNotEmpty) return;
    _listen('users', (l) => users = l);
    _listen('challenges', (l) => challenges = l);
    _listen('solutions', (l) => solutions = l);
    _listen('accessRequests', (l) => accessRequests = l);
    _listen('purchases', (l) => purchases = l);
    _listen('similarityAlerts', (l) => similarityAlerts = l);
    _listen('accessLogs', (l) => accessLogs = l);
    _listen('challengeReports', (l) => challengeReports = l);
    _subs.add(FirebaseFirestore.instance.collection('notifications').where('toUid', isEqualTo: 'admin').snapshots().listen(
      (snap) {
        final list = [for (final d in snap.docs) {...d.data(), 'id': d.id}];
        list.sort((a, b) => (time(b) ?? DateTime.now()).compareTo(time(a) ?? DateTime.now()));
        adminAlerts = list;
        notifyListeners();
      },
      onError: (e) => debugPrint('admin alerts stream error: $e'),
    ));
  }

  Future<void> stop() async {
    for (final s in _subs) {
      await s.cancel();
    }
    _subs.clear();
  }

  /// يغيّر حالة حساب: approved | rejected | suspended | pending
  /// reasons: أسباب الرفض (للشركة) أو سبب الإيقاف
  Future<String?> setUserStatus(Map<String, dynamic> user, String status, {List<String> reasons = const []}) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(user['id'] as String).update({
        'status': status,
        if (status == 'rejected') 'rejectReasons': reasons,
        if (status == 'suspended') 'suspendReason': reasons.join('، '),
        if (status == 'approved') 'rejectReasons': FieldValue.delete(),
        if (status == 'approved') 'suspendReason': FieldValue.delete(),
      });
      final isCompany = user['role'] == 'company';
      final reasonText = reasons.isEmpty ? '' : ' السبب: ${reasons.join('، ')}.';
      if (!isCompany && status == 'suspended') {
        await AppState.send(
          toUid: user['id'] as String,
          title: 'تم إيقاف حسابك',
          body: 'أوقفت إدارة المنصة حسابك.$reasonText',
          type: NotifType.rejected,
        );
      }
      if (isCompany) {
        final title = status == 'approved'
            ? 'تم قبول انضمام شركتكم'
            : status == 'rejected'
                ? 'تم رفض طلب انضمام شركتكم'
                : status == 'suspended'
                    ? 'تم إيقاف حساب شركتكم'
                    : 'تحديث على حساب شركتكم';
        await AppState.send(
          toUid: user['id'] as String,
          title: title,
          body: status == 'approved'
              ? 'اعتمدنا سجلكم التجاري، ويمكنكم الآن نشر التحديات واستقبال الحلول.'
              : status == 'rejected'
                  ? 'لم نتمكن من اعتماد سجلكم التجاري.$reasonText يمكنكم تعديل الصورة وإعادة الإرسال من الصفحة الرئيسية.'
                  : 'للتفاصيل تواصلوا مع إدارة المنصة.$reasonText',
          type: status == 'approved' ? NotifType.accepted : NotifType.rejected,
        );
      }
      return null;
    } catch (e) {
      return 'تعذّر تنفيذ العملية: $e';
    }
  }

  /// صورة السجل التجاري للشركة (تُقرأ عند المراجعة فقط)
  Future<Uint8List?> commercialRegImage(String uid) async {
    try {
      final d = await FirebaseFirestore.instance.collection('companyDocs').doc(uid).get();
      final s = d.data()?['image'] as String?;
      if (s == null || s.isEmpty) return null;
      return base64Decode(s);
    } catch (e) {
      debugPrint('cr image error: $e');
      return null;
    }
  }

  // ---------- إحصائيات ----------
  int countUsers(List<Map<String, dynamic>> list, String status) =>
      list.where((u) => (u['status'] ?? 'approved') == status).length;

  int registeredWithin(List<Map<String, dynamic>> list, Duration d) {
    final from = DateTime.now().subtract(d);
    return list.where((u) => (time(u) ?? DateTime(2000)).isAfter(from)).length;
  }

  int registeredToday(List<Map<String, dynamic>> list) {
    final n = DateTime.now();
    final start = DateTime(n.year, n.month, n.day);
    return list.where((u) => (time(u) ?? DateTime(2000)).isAfter(start)).length;
  }

  /// حالة عملية الشراء بعد توحيد القديم (approved = مكتملة)
  static String purchaseState(Map<String, dynamic> p) {
    final s = (p['status'] ?? 'pending') as String;
    return s == 'approved' ? 'transferred' : s;
  }

  int purchasesIn(String state) => purchases.where((p) => purchaseState(p) == state).length;

  /// بلاغات تحدٍ معيّن (الأحدث أولًا)
  List<Map<String, dynamic>> reportsOf(String challengeId) =>
      challengeReports.where((r) => r['challengeId'] == challengeId).toList();

  /// الأدمن يؤكد المخالفة: يُخفى التحدي (لا يُحذف) وتُغلق بلاغاته، وتُشعَر الشركة.
  Future<String?> confirmViolation(String id, String companyId, String title) async {
    try {
      final db = FirebaseFirestore.instance;
      final batch = db.batch();
      batch.update(db.collection('challenges').doc(id), {'isHidden': true});
      for (final r in reportsOf(id)) {
        batch.update(db.collection('challengeReports').doc(r['id'] as String), {'status': 'closed'});
      }
      await batch.commit();
      await AppState.send(
        toUid: companyId,
        title: 'أُخفي تحديك',
        body: 'أكدت إدارة المنصة مخالفة التحدي «$title» فأُخفي، ولم يُحذف.',
        type: NotifType.rejected,
      );
      return null;
    } catch (e) {
      return 'تعذّر تنفيذ العملية: $e';
    }
  }

  /// الأدمن يرفض البلاغ: يبقى التحدي ظاهرًا (أو يُستعاد لو كان مخفيًا) وتُغلق بلاغاته، وتُشعَر الشركة.
  /// لا يوجد حذف للتحديات.
  Future<String?> restoreChallenge(String id, {String companyId = '', String title = ''}) async {
    try {
      final db = FirebaseFirestore.instance;
      final batch = db.batch();
      batch.update(db.collection('challenges').doc(id), {'isHidden': false, 'reportCount': 0});
      for (final r in reportsOf(id)) {
        batch.update(db.collection('challengeReports').doc(r['id'] as String), {'status': 'closed'});
      }
      await batch.commit();
      if (companyId.isNotEmpty) {
        await AppState.send(
          toUid: companyId,
          title: 'تم رفض البلاغ عن تحديك',
          body: 'راجعت إدارة المنصة البلاغ عن التحدي «$title» ورفضته، والتحدي ظاهر.',
          type: NotifType.accepted,
        );
      }
      return null;
    } catch (e) {
      return 'تعذّرت الاستعادة: $e';
    }
  }
}

final AdminStore adminStore = AdminStore();