import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/app_data.dart';
import '../models/app_state.dart';
import 'current_user.dart';

/// مهلة دفع الشركة بعد موافقة المبتكر
const Duration kPaymentWindow = Duration(hours: 48);

class PurchaseRequest {
  final String id, ideaId, ideaTitle, companyId, companyName, innovatorId, innovatorName, referenceNo, cardLast4;
  final int price;

  /// pending: طلب غير ملزم بانتظار المبتكر
  /// reserved: وافق المبتكر وحُجزت الفكرة، وبانتظار الدفع خلال 48 ساعة
  /// held: دفعت الشركة والمبلغ محجوز لدى المنصة
  /// delivered: سلّم المبتكر الفكرة وبانتظار تأكيد الاستلام
  /// transferred: أكدت الشركة الاستلام وتحوّل المبلغ للمبتكر (approved قديم بنفس المعنى)
  /// rejected | cancelled (انتهت مهلة الدفع) | no_agreement (قرار الشركة بعدم المتابعة بعد النقاش، بلا دفع)
  String status;
  final DateTime? createdAt;
  final DateTime? paymentDeadline;
  PurchaseRequest({
    required this.id,
    required this.ideaId,
    required this.ideaTitle,
    required this.companyId,
    required this.companyName,
    required this.innovatorId,
    required this.innovatorName,
    required this.price,
    required this.status,
    this.referenceNo = '',
    this.cardLast4 = '',
    this.createdAt,
    this.paymentDeadline,
  });

  factory PurchaseRequest.fromMap(String id, Map<String, dynamic> d) {
    final ts = d['createdAt'];
    final dl = d['paymentDeadline'];
    return PurchaseRequest(
      id: id,
      ideaId: (d['ideaId'] ?? '') as String,
      ideaTitle: (d['ideaTitle'] ?? '') as String,
      companyId: (d['companyId'] ?? '') as String,
      companyName: (d['companyName'] ?? '') as String,
      innovatorId: (d['innovatorId'] ?? '') as String,
      innovatorName: (d['innovatorName'] ?? '') as String,
      price: (d['price'] as num?)?.toInt() ?? 0,
      status: (d['status'] ?? 'pending') as String,
      referenceNo: (d['referenceNo'] ?? '') as String,
      cardLast4: (d['cardLast4'] ?? '') as String,
      createdAt: ts is Timestamp ? ts.toDate() : null,
      paymentDeadline: dl is Timestamp ? dl.toDate() : null,
    );
  }

  String get priceText => formatPrice(price);
  String get timeAgo => timeAgoText(createdAt);

  bool get isDone => status == 'transferred' || status == 'approved';
  bool get isActive => status == 'pending' || status == 'reserved' || status == 'held' || status == 'delivered';

  String get statusLabel {
    switch (status) {
      case 'pending':
        return 'بانتظار رد المبتكر';
      case 'reserved':
        return 'محجوزة، بانتظار الدفع';
      case 'held':
        return 'تم الدفع، بانتظار التسليم';
      case 'delivered':
        return 'تم التسليم، بانتظار تأكيد الاستلام';
      case 'transferred':
      case 'approved':
        return 'مكتملة';
      case 'rejected':
        return 'مرفوضة';
      case 'cancelled':
        return 'ملغاة (انتهت مهلة الدفع)';
      case 'no_agreement':
        return 'لا اتفاق (بدون دفع)';
    }
    return status;
  }

  /// الوقت المتبقي لمهلة الدفع (فقط في حالة الحجز)
  String get deadlineText {
    final dl = paymentDeadline;
    if (status != 'reserved' || dl == null) return '';
    final diff = dl.difference(DateTime.now());
    if (diff.isNegative) return 'انتهت مهلة الدفع';
    final h = diff.inHours;
    final m = diff.inMinutes % 60;
    return 'يتبقى $h ساعة و$m دقيقة للدفع';
  }
}

/// طلبات شراء الأفكار (Firestore: purchases).
/// - الشركة: تطلب، ثم تدفع بعد الحجز، ثم تؤكد الاستلام
/// - المبتكر: يقبل طلبًا واحدًا في كل مرة ثم يؤكد التسليم بعد الدفع
class PurchasesStore extends ChangeNotifier {
  StreamSubscription<User?>? _authSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _dataSub;
  Timer? _timer;
  int _token = 0;
  List<PurchaseRequest> _items = [];
  final Set<String> _releasing = {};

  List<PurchaseRequest> get items => _items;
  List<PurchaseRequest> get completed => _items.where((p) => p.isDone).toList();

  /// الصفقات الجارية (قيد التنفيذ ولم تنتهِ)
  int get pendingCount => _items.where((p) => p.isActive).length;

  PurchaseRequest? latestForIdea(String ideaId) {
    for (final p in _items) {
      if (p.ideaId == ideaId) return p;
    }
    return null;
  }

  List<PurchaseRequest> pendingForIdea(String ideaId) =>
      _items.where((p) => p.ideaId == ideaId && p.status == 'pending').toList();

  /// الصفقات الجارية أو المكتملة لفكرة (غير الطلبات المعلّقة)
  List<PurchaseRequest> progressForIdea(String ideaId) => _items
      .where((p) => p.ideaId == ideaId && (p.status == 'reserved' || p.status == 'held' || p.status == 'delivered' || p.isDone))
      .toList();

  void start() {
    _onUser(FirebaseAuth.instance.currentUser);
    _timer ??= Timer.periodic(const Duration(minutes: 1), (_) {
      _releaseExpired();
      notifyListeners();
    });
    if (_authSub != null) return;
    _authSub = FirebaseAuth.instance.authStateChanges().listen(_onUser);
  }

  Future<void> _onUser(User? user) async {
    final my = ++_token;
    await _dataSub?.cancel();
    _dataSub = null;
    if (user == null) {
      _items = [];
      notifyListeners();
      return;
    }
    final db = FirebaseFirestore.instance;
    String role = 'innovator';
    try {
      final doc = await db.collection('users').doc(user.uid).get();
      role = (doc.data()?['role'] ?? 'innovator') as String;
    } catch (e) {
      debugPrint('purchases role error: $e');
    }
    if (my != _token) return;
    final field = role == 'company' ? 'companyId' : 'innovatorId';
    _dataSub = db.collection('purchases').where(field, isEqualTo: user.uid).snapshots().listen(
      (snap) {
        final list = <PurchaseRequest>[];
        for (final d in snap.docs) {
          try {
            list.add(PurchaseRequest.fromMap(d.id, d.data()));
          } catch (e) {
            debugPrint('purchase parse error: $e');
          }
        }
        list.sort((a, b) => (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
        _items = list;
        notifyListeners();
        _releaseExpired();
      },
      onError: (e) => debugPrint('purchases stream error: $e'),
    );
  }

  /// إلغاء الحجز تلقائيًا إذا انتهت مهلة الـ 48 ساعة دون دفع، وإرجاع الفكرة متاحة.
  /// يعمل عند أي طرف يفتح التطبيق (الشركة أو المبتكر)، ولا يلغي إلا مرة واحدة.
  Future<void> _releaseExpired() async {
    final now = DateTime.now();
    for (final p in List<PurchaseRequest>.of(_items)) {
      if (p.status != 'reserved') continue;
      final dl = p.paymentDeadline;
      if (dl == null || now.isBefore(dl) || _releasing.contains(p.id)) continue;
      _releasing.add(p.id);
      try {
        final db = FirebaseFirestore.instance;
        final batch = db.batch();
        batch.update(db.collection('purchases').doc(p.id), {
          'status': 'cancelled',
          'cancelledAt': FieldValue.serverTimestamp(),
        });
        batch.update(db.collection('ideas').doc(p.ideaId), {
          'status': 'available',
          'reservedUntil': FieldValue.delete(),
          'reservedPurchaseId': FieldValue.delete(),
        });
        await batch.commit();
        await AppState.send(
          toUid: p.companyId,
          title: 'أُلغي حجز الفكرة',
          body: 'انتهت مهلة الدفع (48 ساعة) لفكرة «${p.ideaTitle}»، فأُلغي الحجز وعادت الفكرة متاحة.',
          type: NotifType.rejected,
        );
        await AppState.send(
          toUid: p.innovatorId,
          title: 'عادت فكرتك متاحة',
          body: 'لم تدفع ${p.companyName} خلال 48 ساعة، فأُلغي الحجز وعادت فكرتك «${p.ideaTitle}» متاحة في السوق.',
          type: NotifType.purchase,
        );
      } catch (e) {
        debugPrint('release expired error: $e');
      } finally {
        _releasing.remove(p.id);
      }
    }
  }

  /// الشركة ترسل طلب شراء (غير ملزم). يرجّع رسالة خطأ أو null.
  Future<String?> request(IdeaItem idea) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return 'انتهت الجلسة، سجّل الدخول من جديد';
    final existing = latestForIdea(idea.id);
    if (existing != null && existing.isActive) return 'لديك طلب شراء جارٍ لهذه الفكرة';
    try {
      final db = FirebaseFirestore.instance;
      final fresh = await db.collection('ideas').doc(idea.id).get();
      if ((fresh.data()?['status'] ?? 'available') != 'available') return 'هذه الفكرة لم تعد متاحة';
      await db.collection('purchases').add({
        'ideaId': idea.id,
        'ideaTitle': idea.title,
        'price': idea.priceValue,
        'companyId': user.uid,
        'companyName': CurrentUser.name,
        'innovatorId': idea.authorId,
        'innovatorName': idea.author,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
      await AppState.send(
        toUid: idea.authorId,
        title: 'طلب شراء فكرتك',
        body: 'أرسلت ${CurrentUser.name} طلب شراء ملزمًا لها لفكرتك «${idea.title}» بسعر ${idea.price}. إذا وافقت تُحجز الفكرة لها وتدفع خلال 48 ساعة.',
        type: NotifType.purchase,
      );
      return null;
    } catch (e) {
      return 'تعذّر إرسال الطلب: $e';
    }
  }

  /// الشركة تسجّل قرار "لا اتفاق" بعد النقاش: لا دفع، والتفاصيل الخاصة تبقى مخفية.
  Future<String?> recordNoAgreement(IdeaItem idea) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return 'انتهت الجلسة، سجّل الدخول من جديد';
    final existing = latestForIdea(idea.id);
    if (existing != null && existing.isActive) return 'لديك طلب شراء جارٍ لهذه الفكرة';
    try {
      await FirebaseFirestore.instance.collection('purchases').add({
        'ideaId': idea.id,
        'ideaTitle': idea.title,
        'price': idea.priceValue,
        'companyId': user.uid,
        'companyName': CurrentUser.name,
        'innovatorId': idea.authorId,
        'innovatorName': idea.author,
        'status': 'no_agreement',
        'createdAt': FieldValue.serverTimestamp(),
      });
      await AppState.send(
        toUid: idea.authorId,
        title: 'لا اتفاق على فكرتك',
        body: 'قررت ${CurrentUser.name} عدم المتابعة في شراء فكرتك «${idea.title}» بعد النقاش. لم يتم أي دفع ولم تُكشف أي تفاصيل خاصة.',
        type: NotifType.info,
      );
      return null;
    } catch (e) {
      return 'تعذّر تسجيل القرار: $e';
    }
  }

  /// المبتكر يقبل أو يرفض الطلب. القبول يحجز الفكرة للشركة 48 ساعة، ولا يُقبل طلب ثانٍ أثناء الحجز.
  Future<String?> respond(PurchaseRequest p, bool accept) async {
    try {
      final db = FirebaseFirestore.instance;
      final ref = db.collection('purchases').doc(p.id);
      final fresh = await ref.get();
      if ((fresh.data()?['status'] ?? 'pending') != 'pending') return 'تم البتّ في هذا الطلب من قبل';
      final batch = db.batch();
      if (accept) {
        final ideaRef = db.collection('ideas').doc(p.ideaId);
        final idea = await ideaRef.get();
        if ((idea.data()?['status'] ?? 'available') != 'available') {
          return 'الفكرة محجوزة لطلب آخر أو مباعة، لا يمكن قبول طلب جديد الآن';
        }
        final deadline = DateTime.now().add(kPaymentWindow);
        batch.update(ref, {
          'status': 'reserved',
          'respondedAt': FieldValue.serverTimestamp(),
          'paymentDeadline': Timestamp.fromDate(deadline),
        });
        batch.update(ideaRef, {
          'status': 'reserved',
          'reservedUntil': Timestamp.fromDate(deadline),
          'reservedPurchaseId': p.id,
        });
      } else {
        batch.update(ref, {'status': 'rejected', 'respondedAt': FieldValue.serverTimestamp()});
      }
      await batch.commit();
      await AppState.send(
        toUid: p.companyId,
        title: accept ? 'وافق المبتكر وحُجزت الفكرة لك' : 'تم رفض طلب الشراء',
        body: accept
            ? 'وافق ${p.innovatorName} على طلبك لفكرة «${p.ideaTitle}». ادفع ${p.priceText} خلال 48 ساعة، وإلا يُلغى الحجز تلقائيًا.'
            : 'رفض ${p.innovatorName} طلب شراء فكرته «${p.ideaTitle}».',
        type: accept ? NotifType.accepted : NotifType.rejected,
      );
      return null;
    } catch (e) {
      return 'تعذّر تنفيذ العملية: $e';
    }
  }

  /// الشركة تدفع (بيئة تجريبية): يُحفظ آخر 4 أرقام من البطاقة فقط، والمبلغ يبقى محجوزًا لدى المنصة.
  Future<String?> pay(PurchaseRequest p, String cardLast4) async {
    try {
      final ref = FirebaseFirestore.instance.collection('purchases').doc(p.id);
      final fresh = await ref.get();
      final data = fresh.data();
      if (data == null || data['status'] != 'reserved') return 'لا يمكن الدفع في هذه الحالة';
      final dl = data['paymentDeadline'];
      if (dl is Timestamp && DateTime.now().isAfter(dl.toDate())) return 'انتهت مهلة الدفع';
      await ref.update({
        'status': 'held',
        'paidAt': FieldValue.serverTimestamp(),
        'cardLast4': cardLast4,
      });
      await AppState.send(
        toUid: p.innovatorId,
        title: 'دفعت الشركة وحُجز المبلغ',
        body: 'دفعت ${p.companyName} مبلغ ${p.priceText} لفكرتك «${p.ideaTitle}»، والمبلغ محجوز لدى المنصة. سلّم الفكرة ثم أكّد التسليم.',
        type: NotifType.purchase,
      );
      return null;
    } catch (e) {
      return 'تعذّر تنفيذ الدفع: $e';
    }
  }

  /// المبتكر يؤكد أنه سلّم الفكرة بعد دفع الشركة.
  Future<String?> markDelivered(PurchaseRequest p) async {
    try {
      final ref = FirebaseFirestore.instance.collection('purchases').doc(p.id);
      final fresh = await ref.get();
      if (fresh.data()?['status'] != 'held') return 'لا يمكن تأكيد التسليم في هذه الحالة';
      await ref.update({'status': 'delivered', 'deliveredAt': FieldValue.serverTimestamp()});
      await AppState.send(
        toUid: p.companyId,
        title: 'سلّم المبتكر الفكرة',
        body: 'أكّد ${p.innovatorName} تسليم فكرة «${p.ideaTitle}». أكّد استلامك لإتمام الصفقة وتحويل المبلغ.',
        type: NotifType.purchase,
      );
      return null;
    } catch (e) {
      return 'تعذّر تنفيذ العملية: $e';
    }
  }

  /// الشركة تؤكد الاستلام: يتحوّل المبلغ للمبتكر وتصير الفكرة مباعة وتختفي من السوق.
  Future<String?> confirmReceipt(PurchaseRequest p) async {
    try {
      final db = FirebaseFirestore.instance;
      final ref = db.collection('purchases').doc(p.id);
      final fresh = await ref.get();
      if (fresh.data()?['status'] != 'delivered') return 'لا يمكن تأكيد الاستلام في هذه الحالة';
      final now = DateTime.now();
      String two(int n) => n.toString().padLeft(2, '0');
      final refNo = 'MLH-P-${now.year}${two(now.month)}${two(now.day)}-${p.id.substring(0, 5).toUpperCase()}';
      final batch = db.batch();
      batch.update(ref, {
        'status': 'transferred',
        'transferredAt': FieldValue.serverTimestamp(),
        'referenceNo': refNo,
      });
      batch.update(db.collection('ideas').doc(p.ideaId), {
        'status': 'sold',
        'soldTo': p.companyId,
        'reservedUntil': FieldValue.delete(),
        'reservedPurchaseId': FieldValue.delete(),
      });
      await batch.commit();
      await AppState.send(
        toUid: p.innovatorId,
        title: 'اكتملت الصفقة',
        body: 'أكّدت ${p.companyName} استلام فكرتك «${p.ideaTitle}»، وتحوّل المبلغ ${p.priceText} إليك. الرقم المرجعي: $refNo',
        type: NotifType.accepted,
      );
      return null;
    } catch (e) {
      return 'تعذّر تنفيذ العملية: $e';
    }
  }
}

final PurchasesStore purchasesStore = PurchasesStore();
