import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/app_state.dart';
import 'current_user.dart';

class ChatMessage {
  final String id, threadId, fromUid, fromName, toUid, toName, text;
  final DateTime? createdAt;

  final String? fileName, fileData;
  bool get hasFile => fileName != null && fileData != null;
  Uint8List? get fileBytes => hasFile ? base64Decode(fileData!) : null;
  ChatMessage({
    required this.id,
    required this.threadId,
    required this.fromUid,
    required this.fromName,
    required this.toUid,
    required this.toName,
    required this.text,
    this.createdAt,
    this.fileName,
    this.fileData,
  });

  factory ChatMessage.fromMap(String id, Map<String, dynamic> d) {
    final ts = d['createdAt'];
    return ChatMessage(
      id: id,
      threadId: (d['threadId'] ?? '') as String,
      fromUid: (d['fromUid'] ?? '') as String,
      fromName: (d['fromName'] ?? '') as String,
      toUid: (d['toUid'] ?? '') as String,
      toName: (d['toName'] ?? '') as String,
      text: (d['text'] ?? '') as String,
      createdAt: ts is Timestamp ? ts.toDate() : null,
      fileName: d['fileName'] as String?,
      fileData: d['fileData'] as String?,
    );
  }
}

class ChatThread {
  final String threadId, otherUid, otherName;
  final ChatMessage last;
  ChatThread(this.threadId, this.otherUid, this.otherName, this.last);
}

class MessagesStore extends ChangeNotifier {
  StreamSubscription<User?>? _authSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _dataSub;
  int _token = 0;
  List<ChatMessage> _all = [];

  static String threadIdFor(String a, String b) {
    final l = [a, b]..sort();
    return l.join('_');
  }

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
      _all = [];
      notifyListeners();
      return;
    }
    if (my != _token) return;
    _dataSub = FirebaseFirestore.instance
        .collection('messages')
        .where('participants', arrayContains: user.uid)
        .snapshots()
        .listen(
      (snap) {
        final list = <ChatMessage>[];
        for (final d in snap.docs) {
          try {
            list.add(ChatMessage.fromMap(d.id, d.data()));
          } catch (e) {
            debugPrint('message parse error: $e');
          }
        }
        list.sort((a, b) => (a.createdAt ?? DateTime.now()).compareTo(b.createdAt ?? DateTime.now()));
        _all = list;
        notifyListeners();
      },
      onError: (e) => debugPrint('messages stream error: $e'),
    );
  }

  List<ChatMessage> withUser(String otherUid) {
    final me = FirebaseAuth.instance.currentUser?.uid;
    if (me == null) return [];
    final id = threadIdFor(me, otherUid);
    return _all.where((m) => m.threadId == id).toList();
  }

  List<ChatThread> get threads {
    final me = FirebaseAuth.instance.currentUser?.uid;
    if (me == null) return [];
    final last = <String, ChatMessage>{};
    for (final m in _all) {
      last[m.threadId] = m;
    }
    final out = [
      for (final m in last.values)
        ChatThread(
          m.threadId,
          m.fromUid == me ? m.toUid : m.fromUid,
          m.fromUid == me ? m.toName : m.fromName,
          m,
        ),
    ];
    out.sort((a, b) => (b.last.createdAt ?? DateTime.now()).compareTo(a.last.createdAt ?? DateTime.now()));
    return out;
  }

  static const int maxFileBytes = 600 * 1024;

  Future<String?> send({
    required String toUid,
    required String toName,
    required String text,
    String? fileName,
    Uint8List? fileBytes,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    var t = text.trim();
    if (user == null) return 'انتهت الجلسة، سجّل الدخول من جديد';
    final withFile = fileName != null && fileBytes != null;
    if (withFile && fileBytes.length > maxFileBytes) return 'حجم المستند كبير، الحد الأقصى 600 كيلوبايت';
    if (t.isEmpty && withFile) t = 'مستند: $fileName';
    if (t.isEmpty) return null;
    if (user.uid == toUid) return 'لا يمكن مراسلة نفسك';
    try {
      await FirebaseFirestore.instance.collection('messages').add({
        'participants': [user.uid, toUid],
        'threadId': threadIdFor(user.uid, toUid),
        'fromUid': user.uid,
        'fromName': CurrentUser.name,
        'toUid': toUid,
        'toName': toName,
        'text': t,
        if (withFile) 'fileName': fileName,
        if (withFile) 'fileData': base64Encode(fileBytes),
        'createdAt': FieldValue.serverTimestamp(),
      });
      await AppState.send(
        toUid: toUid,
        title: 'رسالة جديدة من ${CurrentUser.name}',
        body: t.length > 80 ? '${t.substring(0, 80)}…' : t,
        type: NotifType.message,
      );
      return null;
    } catch (e) {
      return 'تعذّر إرسال الرسالة: $e';
    }
  }
}

final MessagesStore messagesStore = MessagesStore();
