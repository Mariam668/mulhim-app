import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'app_data.dart' show timeAgoText;

enum RequestStatus { pending, approved, rejected }

/// طلب وصول شركة إلى ملفات حل مبتكر (يُحفظ في Firestore: accessRequests)
class AccessRequest {
  final String id, solutionId, solutionTitle, challengeTitle;
  final String companyId, companyName, innovatorId, innovatorName, message;
  final DateTime? createdAt;
  RequestStatus status;

  AccessRequest({
    required this.id,
    required this.solutionId,
    required this.solutionTitle,
    required this.challengeTitle,
    required this.companyId,
    required this.companyName,
    required this.innovatorId,
    required this.innovatorName,
    required this.message,
    required this.status,
    this.createdAt,
  });

  factory AccessRequest.fromMap(String id, Map<String, dynamic> d) {
    final ts = d['createdAt'];
    final st = (d['status'] ?? 'pending') as String;
    return AccessRequest(
      id: id,
      solutionId: (d['solutionId'] ?? '') as String,
      solutionTitle: (d['solutionTitle'] ?? '') as String,
      challengeTitle: (d['challengeTitle'] ?? '') as String,
      companyId: (d['companyId'] ?? '') as String,
      companyName: (d['companyName'] ?? '') as String,
      innovatorId: (d['innovatorId'] ?? '') as String,
      innovatorName: (d['innovatorName'] ?? '') as String,
      message: (d['message'] ?? '') as String,
      status: st == 'approved'
          ? RequestStatus.approved
          : st == 'rejected'
              ? RequestStatus.rejected
              : RequestStatus.pending,
      createdAt: ts is Timestamp ? ts.toDate() : null,
    );
  }

  String get submittedAgo => timeAgoText(createdAt);
  String get companyInitials => _initials(companyName);
  String get innovatorInitials => _initials(innovatorName);

  static String _initials(String s) {
    final r = s.trim().runes.toList();
    if (r.isEmpty) return '?';
    return String.fromCharCodes(r.length >= 2 ? r.sublist(0, 2) : r);
  }
}
