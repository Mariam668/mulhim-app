import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

/// إعدادات اتصال التطبيق بمشروع Firebase (mulhim-app).
/// حاليًا نسخة الويب فقط (للتجربة على Chrome). لاحقًا نضيف أندرويد/iOS لما يجهز الجوال.
class DefaultFirebaseOptions {
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyA_Rh_x1kEcadMYdjqHVUJ_c2BCnscpOx8',
    authDomain: 'mulhim-app-7a8b3.firebaseapp.com',
    projectId: 'mulhim-app-7a8b3',
    storageBucket: 'mulhim-app-7a8b3.firebasestorage.app',
    messagingSenderId: '265246575645',
    appId: '1:265246575645:web:b9dcd5fe265ac6fb040af4',
    measurementId: 'G-WPFYEZ2W78',
  );

  static FirebaseOptions get currentPlatform => web;
}
