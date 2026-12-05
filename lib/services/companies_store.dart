import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/app_data.dart';

/// الشركات المعتمدة داخل المنصة (users: role == company && status == approved)
class CompaniesStore extends ChangeNotifier {
  StreamSubscription<User?>? _authSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _dataSub;
  int _token = 0;
  List<CompanyData> _all = [];

  List<CompanyData> get all => _all;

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
        .collection('users')
        .where('role', isEqualTo: 'company')
        .snapshots()
        .listen(
      (snap) {
        final list = <CompanyData>[];
        for (final d in snap.docs) {
          final m = d.data();
          if ((m['status'] ?? 'pending') != 'approved') continue;
          final name = ((m['name'] ?? '') as String).trim();
          if (name.isEmpty) continue;
          final runes = name.runes.toList();
          final tag = String.fromCharCodes(runes.length > 5 ? runes.sublist(0, 5) : runes);
          final bio = ((m['bio'] ?? '') as String).trim();
          list.add(CompanyData(name, tag, bio.isNotEmpty ? bio : 'شركة موثّقة داخل منصة مُلهم تبحث عن ابتكارات المبتكرين.'));
        }
        list.sort((a, b) => a.name.compareTo(b.name));
        _all = list;
        notifyListeners();
      },
      onError: (e) => debugPrint('companies stream error: $e'),
    );
  }
}

final CompaniesStore companiesStore = CompaniesStore();
