import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/app_data.dart';
import '../models/app_state.dart';
import 'current_user.dart';
import 'messages_store.dart';

/// حافز التحدي المستحق على الشركة عند أول اطلاع على التفاصيل الخاصة لحل مقبول.
class Incentive {
  final String type; // money | partnership | none
  final int amount;
  final bool fulfilled;
  const Incentive(this.type, this.amount, this.fulfilled);

  bool get due => !fulfilled && (type == 'partnership' || (type == 'money' && amount > 0));
}

class IncentiveService {
  static int _amountFrom(String text) {
    const ar = '٠١٢٣٤٥٦٧٨٩';
    final buf = StringBuffer();
    for (final ch in text.runes.map(String.fromCharCode)) {
      final i = ar.indexOf(ch);
      if (i >= 0) {
        buf.write(i);
      } else if (RegExp(r'\d').hasMatch(ch)) {
        buf.write(ch);
      }
    }
    return int.tryParse(buf.toString()) ?? 0;
  }

  /// يقرأ حافز التحدي المرتبط بالحل، وهل سبق تنفيذه.
  static Future<Incentive?> forSolution(String solutionId) async {
    try {
      final db = FirebaseFirestore.instance;
      final s = (await db.collection('solutions').doc(solutionId).get()).data();
      if (s == null) return null;
      final cid = (s['challengeId'] ?? '') as String;
      if (cid.isEmpty) return null;
      final c = (await db.collection('challenges').doc(cid).get()).data();
      if (c == null) return null;
      final type = (c['rewardType'] ?? 'none') as String;
      final amount = _amountFrom((c['price'] ?? '') as String);
      final fulfilled = s['rewardPaidAt'] != null || s['partnershipSentAt'] != null;
      return Incentive(type, amount, fulfilled);
    } catch (e) {
      debugPrint('incentive read error: $e');
      return null;
    }
  }

  /// الشركة تدفع المكافأة المالية ويصل المبتكر إشعار.
  static Future<String?> payReward({
    required String solutionId,
    required String title,
    required String innovatorId,
    required int amount,
    required String cardLast4,
  }) async {
    try {
      await FirebaseFirestore.instance.collection('solutions').doc(solutionId).update({
        'rewardPaidAt': FieldValue.serverTimestamp(),
        'rewardAmount': amount,
        'rewardCardLast4': cardLast4,
      });
      await AppState.send(
        toUid: innovatorId,
        title: 'وصلتك مكافأة مالية',
        body: 'دفعت ${CurrentUser.name} مكافأة ${formatPrice(amount)} على حلك «$title».',
        type: NotifType.accepted,
      );
      return null;
    } catch (e) {
      return 'تعذّر تسجيل الدفع: $e';
    }
  }

  /// الشركة ترسل وثيقة الشراكة للمبتكر عبر الرسائل.
  static Future<String?> sendPartnership({
    required String solutionId,
    required String title,
    required String innovatorId,
    required String innovatorName,
    required String text,
  }) async {
    final err = await messagesStore.send(
      toUid: innovatorId,
      toName: innovatorName,
      text: 'وثيقة الشراكة بخصوص حلك «$title»:\n$text',
    );
    if (err != null) return err;
    try {
      await FirebaseFirestore.instance.collection('solutions').doc(solutionId).update({
        'partnershipSentAt': FieldValue.serverTimestamp(),
      });
      return null;
    } catch (e) {
      return 'أُرسلت الرسالة لكن تعذّر تسجيل الحافز: $e';
    }
  }
}