import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'app_data.dart' show timeAgoText;

enum NotifType { accepted, rejected, newSolution, request, purchase, info, message }

NotifType _typeFrom(String? s) =>
    NotifType.values.firstWhere((t) => t.name == s, orElse: () => NotifType.info);

class AppNotification {
  final String id, title, body;
  final DateTime? createdAt;
  final NotifType type;
  bool read;
  AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    this.createdAt,
    this.read = false,
  });

  String get time => timeAgoText(createdAt);
}

/// الإشعارات الحقيقية من Firestore (مجموعة notifications).
/// كل إشعار له toUid، وكل مستخدم يرى إشعاراته فقط.
class AppState extends ChangeNotifier {
  StreamSubscription<User?>? _authSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _dataSub;
  int _token = 0;
  List<AppNotification> _items = [];

  List<AppNotification> get items => _items;
  int get unread => _items.where((n) => !n.read).length;
  int get companyUnread => unread;
  int get innovatorUnread => unread;

  List<AppNotification> listFor(bool isCompany) => _items;

  void start() {
    _onUser(FirebaseAuth.instance.currentUser);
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
    if (my != _token) return;
    _dataSub = FirebaseFirestore.instance
        .collection('notifications')
        .where('toUid', isEqualTo: user.uid)
        .snapshots()
        .listen(
      (snap) {
        final list = <AppNotification>[];
        for (final d in snap.docs) {
          final m = d.data();
          final ts = m['createdAt'];
          list.add(AppNotification(
            id: d.id,
            title: (m['title'] ?? '') as String,
            body: (m['body'] ?? '') as String,
            type: _typeFrom(m['type'] as String?),
            createdAt: ts is Timestamp ? ts.toDate() : DateTime.now(),
            read: (m['read'] ?? false) as bool,
          ));
        }
        list.sort((a, b) => (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
        _items = list;
        notifyListeners();
      },
      onError: (e) => debugPrint('notifications stream error: $e'),
    );
  }

  /// يرسل إشعارًا لمستخدم محدد
  static Future<void> send({
    required String toUid,
    required String title,
    required String body,
    required NotifType type,
  }) async {
    if (toUid.isEmpty) return;
    try {
      await FirebaseFirestore.instance.collection('notifications').add({
        'toUid': toUid,
        'title': title,
        'body': body,
        'type': type.name,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('send notification error: $e');
    }
  }

  Future<void> markRead(AppNotification n) async {
    if (n.read) return;
    n.read = true;
    notifyListeners();
    try {
      await FirebaseFirestore.instance.collection('notifications').doc(n.id).update({'read': true});
    } catch (e) {
      debugPrint('markRead error: $e');
    }
  }

  Future<void> markAllRead(bool isCompany) async {
    final unreadItems = _items.where((n) => !n.read).toList();
    if (unreadItems.isEmpty) return;
    for (final n in unreadItems) {
      n.read = true;
    }
    notifyListeners();
    try {
      final batch = FirebaseFirestore.instance.batch();
      for (final n in unreadItems) {
        batch.update(FirebaseFirestore.instance.collection('notifications').doc(n.id), {'read': true});
      }
      await batch.commit();
    } catch (e) {
      debugPrint('markAllRead error: $e');
    }
  }
}

final AppState appState = AppState();
