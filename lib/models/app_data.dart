import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:flutter/material.dart';
import '../services/challenges_store.dart';

// ============ بيانات مشتركة (التحديات من Firestore، والباقي تجريبي مؤقتًا) ============

/// نقاط الاعتراف يمنحها النظام تلقائيًا (لا تحددها الشركة)
const int kAcceptPoints = 500;
const int kRecognitionPoints = 200;

/// أسباب الرفض الجاهزة (تختار الشركة سببًا واحدًا على الأقل)
const List<String> kRejectReasons = [
  'عدم استيفاء متطلبات التحدي',
  'عدم الجدوى التقنية أو المالية حاليًا',
  'عدم كفاية التفاصيل',
  'عدم توافقه مع أولويات الشركة الحالية',
  'خارج نطاق التحدي',
  'أخرى',
];

/// نقاط التنفيذ (تُمنح عند أول وصول للتفاصيل الخاصة بموافقة المبتكر) — زيادة على نقاط القبول
const int kImplementPoints = 5000;

class ChallengeData {
  final String id, companyId, company, tag, title, desc, price, daysLeft, category;
  final String expectedOutput, evaluationCriteria, rightsTerms, rewardType;
  final int points, matchPercent;
  final List<String> requirements;
  const ChallengeData({
    required this.id,
    this.companyId = '',
    required this.company,
    required this.tag,
    required this.title,
    required this.desc,
    required this.price,
    required this.daysLeft,
    required this.category,
    required this.points,
    required this.matchPercent,
    required this.requirements,
    this.expectedOutput = '',
    this.evaluationCriteria = '',
    this.rightsTerms = '',
    this.rewardType = 'none',
  });

  ChallengeData withMatch(int m) => ChallengeData(
        id: id,
        companyId: companyId,
        company: company,
        tag: tag,
        title: title,
        desc: desc,
        price: price,
        daysLeft: daysLeft,
        category: category,
        points: points,
        matchPercent: m,
        requirements: requirements,
        expectedOutput: expectedOutput,
        evaluationCriteria: evaluationCriteria,
        rightsTerms: rightsTerms,
        rewardType: rewardType,
      );

  /// يبني التحدي من مستند Firestore (مجموعة challenges)
  factory ChallengeData.fromMap(String id, Map<String, dynamic> d, List<String> interests) {
    final ts = d['deadline'];
    final category = (d['category'] ?? '') as String;
    return ChallengeData(
      id: id,
      companyId: (d['companyId'] ?? '') as String,
      company: (d['company'] ?? '') as String,
      tag: (d['tag'] ?? '') as String,
      title: (d['title'] ?? '') as String,
      desc: (d['desc'] ?? '') as String,
      price: (d['price'] ?? '') as String,
      daysLeft: daysLeftText(ts is Timestamp ? ts.toDate() : null),
      category: category,
      points: kAcceptPoints,
      matchPercent: matchPercentFor(category, interests),
      requirements: List<String>.from(d['requirements'] ?? const []),
      expectedOutput: (d['expectedOutput'] ?? '') as String,
      evaluationCriteria: (d['evaluationCriteria'] ?? '') as String,
      rightsTerms: (d['rightsTerms'] ?? '') as String,
      rewardType: (d['rewardType'] ?? 'none') as String,
    );
  }
}

String daysLeftText(DateTime? deadline) {
  if (deadline == null) return 'بدون موعد';
  final now = DateTime.now();
  if (deadline.isBefore(now)) return 'انتهى';
  final d = deadline.difference(now).inDays;
  if (d == 0) return 'ينتهي اليوم';
  if (d == 1) return 'يوم واحد متبقي';
  if (d == 2) return 'يومان متبقيان';
  if (d <= 10) return '$d أيام متبقية';
  return '$d يوم متبقي';
}

// ربط الاهتمامات بتصنيفات التحديات (نسخة مبسطة لميزة التوصية، تُستبدل بنموذج الـ AI لاحقًا)
const Map<String, List<String>> kInterestCategories = {
  'الأعمال والريادة': ['مالية وتقنية', 'تجارة إلكترونية', 'سياحة وضيافة', 'نقل ولوجستيات'],
  'التقنية والرقمنة': ['تكنولوجيا', 'مالية وتقنية'],
  'العلوم والصحة': ['صحة'],
  'التصميم والإبداع': ['تصميم وإبداع'],
  'التعليم والمعرفة': ['تعليم'],
  'البيئة والاستدامة': ['استدامة', 'طاقة', 'زراعة'],
};

int matchPercentFor(String category, List<String> interests) {
  if (interests.isEmpty) return 70;
  for (final i in interests) {
    if ((kInterestCategories[i] ?? const <String>[]).contains(category)) return 92;
  }
  return 65;
}

/// التحديات الحية من Firestore (الأحدث أولًا)
List<ChallengeData> get kChallenges => challengesStore.all;

class CompanyData {
  final String name, tag, about;
  const CompanyData(this.name, this.tag, this.about);
  List<ChallengeData> get challenges => kChallenges.where((c) => c.company == name).toList();
}

// اسم الشركة بالتحديات قد يختلف عن اسم البطاقة (STC Solutions ↔ STC)
List<ChallengeData> challengesOfCompanyTile(CompanyData c) {
  return kChallenges.where((x) => x.company == c.name || x.company == '${c.name} Solutions').toList();
}

/// لون البطاقة حسب تصنيف الفكرة
const Map<String, Color> kCategoryColors = {
  'تكنولوجيا': Color(0xFF0E7490),
  'استدامة': Color(0xFF8B5CF6),
  'تعليم': Color(0xFFB45309),
  'صحة': Color(0xFFBE185D),
  'مالية وتقنية': Color(0xFF1D4ED8),
  'زراعة': Color(0xFF15803D),
  'طاقة': Color(0xFFCA8A04),
  'نقل ولوجستيات': Color(0xFF475569),
  'تجارة إلكترونية': Color(0xFFEA580C),
  'سياحة وضيافة': Color(0xFF0D9488),
  'تصميم وإبداع': Color(0xFF7C3AED),
};

String formatPrice(int v) {
  final s = v.toString();
  final b = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return '$b ريال';
}

/// فكرة معروضة في السوق (Firestore: ideas)
class IdeaItem {
  final String id, authorId, category, author, title, desc, referenceNo;
  final int priceValue;
  final String status; // available | reserved | sold
  final DateTime? createdAt;

  /// عند الحجز: موعد انتهاء مهلة الدفع، ومعرّف طلب الشراء المحجوز له
  final DateTime? reservedUntil;
  final String reservedPurchaseId;
  const IdeaItem({
    required this.id,
    required this.authorId,
    required this.category,
    required this.author,
    required this.title,
    required this.desc,
    required this.priceValue,
    this.referenceNo = '',
    this.status = 'available',
    this.createdAt,
    this.reservedUntil,
    this.reservedPurchaseId = '',
  });

  Color get color => kCategoryColors[category] ?? const Color(0xFF7C3AED);
  String get price => formatPrice(priceValue);

  factory IdeaItem.fromMap(String id, Map<String, dynamic> d) {
    final ts = d['createdAt'];
    return IdeaItem(
      id: id,
      authorId: (d['innovatorId'] ?? '') as String,
      category: (d['category'] ?? '') as String,
      author: (d['author'] ?? '') as String,
      title: (d['title'] ?? '') as String,
      desc: (d['desc'] ?? '') as String,
      priceValue: (d['price'] as num?)?.toInt() ?? 0,
      referenceNo: (d['referenceNo'] ?? '') as String,
      status: (d['status'] ?? 'available') as String,
      createdAt: ts is Timestamp ? ts.toDate() : null,
      reservedUntil: d['reservedUntil'] is Timestamp ? (d['reservedUntil'] as Timestamp).toDate() : null,
      reservedPurchaseId: (d['reservedPurchaseId'] ?? '') as String,
    );
  }
}

const List<String> kIdeaCategories = [
  'الكل', 'تكنولوجيا', 'استدامة', 'تعليم', 'صحة', 'مالية وتقنية',
  'زراعة', 'طاقة', 'نقل ولوجستيات', 'تجارة إلكترونية', 'سياحة وضيافة', 'تصميم وإبداع',
];

class SolutionItem {
  final String name, title, desc;
  final String time;
  final String id, referenceNo, challengeId, challengeTitle, innovatorId;
  final String status; // pending | accepted | rejected
  final DateTime? createdAt;

  /// المكافآت: نقاط ممنوحة، رقم الشارة (عند القبول)، رقم شهادة التنفيذ ووقته
  final int pointsAwarded;
  final String badgeNo, certificateNo;
  final DateTime? implementedAt;

  /// أسباب الرفض الجاهزة التي اختارتها الشركة، ورقم المحاولة (1 أو 2)، ومعرّف الحل الأصلي عند إعادة التقديم
  final List<String> rejectReasons;
  final int attempt;
  final String parentId;

  /// الحافز الذي نفّذته الشركة عند أول اطلاع: مبلغ مدفوع، أو وثيقة شراكة أُرسلت
  final int rewardAmount;
  final bool partnershipSent;
  const SolutionItem(
    this.name,
    this.title,
    this.time,
    this.desc, {
    this.id = '',
    this.referenceNo = '',
    this.challengeId = '',
    this.challengeTitle = '',
    this.innovatorId = '',
    this.status = 'pending',
    this.createdAt,
    this.pointsAwarded = 0,
    this.badgeNo = '',
    this.certificateNo = '',
    this.implementedAt,
    this.rejectReasons = const [],
    this.attempt = 1,
    this.parentId = '',
    this.rewardAmount = 0,
    this.partnershipSent = false,
  });

  /// يبني الحل من مستند Firestore (مجموعة solutions)
  factory SolutionItem.fromMap(String id, Map<String, dynamic> d) {
    final ts = d['createdAt'];
    final created = ts is Timestamp ? ts.toDate() : null;
    return SolutionItem(
      (d['innovatorName'] ?? '') as String,
      (d['title'] ?? '') as String,
      timeAgoText(created),
      (d['desc'] ?? '') as String,
      id: id,
      referenceNo: (d['referenceNo'] ?? '') as String,
      challengeId: (d['challengeId'] ?? '') as String,
      challengeTitle: (d['challengeTitle'] ?? '') as String,
      innovatorId: (d['innovatorId'] ?? '') as String,
      status: (d['status'] ?? 'pending') as String,
      createdAt: created,
      pointsAwarded: (d['pointsAwarded'] as num?)?.toInt() ?? 0,
      badgeNo: (d['badgeNo'] ?? '') as String,
      certificateNo: (d['certificateNo'] ?? '') as String,
      implementedAt: d['implementedAt'] is Timestamp ? (d['implementedAt'] as Timestamp).toDate() : null,
      rejectReasons: List<String>.from(d['rejectReasons'] ?? const []),
      attempt: (d['attempt'] as num?)?.toInt() ?? 1,
      parentId: (d['parentId'] ?? '') as String,
      rewardAmount: (d['rewardAmount'] as num?)?.toInt() ?? 0,
      partnershipSent: d['partnershipSentAt'] != null,
    );
  }
}

String timeAgoText(DateTime? t) {
  if (t == null) return 'الآن';
  final diff = DateTime.now().difference(t);
  if (diff.inMinutes < 1) return 'الآن';
  if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} دقيقة';
  if (diff.inHours < 24) return 'منذ ${diff.inHours} ساعة';
  return 'منذ ${diff.inDays} يوم';
}

/// تاريخ ووقت كامل مثل 2026/10/16 - 20:45
String fullDateTimeText(DateTime? t) {
  if (t == null) return '—';
  String two(int n) => n.toString().padLeft(2, '0');
  return '${t.year}/${two(t.month)}/${two(t.day)} - ${two(t.hour)}:${two(t.minute)}';
}
