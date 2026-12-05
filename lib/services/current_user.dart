import 'package:firebase_auth/firebase_auth.dart';

class CurrentUser {
  CurrentUser._();

  static String? dbName;

  static String get name {
    final n = FirebaseAuth.instance.currentUser?.displayName;
    if (n != null && n.trim().isNotEmpty) return n.trim();
    final d = dbName;
    if (d != null && d.trim().isNotEmpty) return d.trim();
    return 'مستخدم';
  }

  static String get firstName => name.split(' ').first;

  static String get initial => String.fromCharCode(name.runes.first);

  static String get initials {
    final r = name.runes.toList();
    final take = r.length >= 2 ? r.sublist(0, 2) : r;
    return String.fromCharCodes(take);
  }
}
