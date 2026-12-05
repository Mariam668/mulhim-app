# مُلهم | Mulhim

منصة ابتكار ذكية تربط الشركات بالمبتكرين: تحديات حقيقية، وسوق للأفكار المستقلة، وتوثيق للمشاركات، وإفصاح مضبوط عن التفاصيل الخاصة، واكتشاف تشابه بالذكاء الاصطناعي.
مشروع تخرج - قسم نظم المعلومات، جامعة الأمير سطام بن عبدالعزيز.

A smart innovation platform that connects companies with innovators: real challenges, an independent-idea marketplace, documented submissions, controlled disclosure of private details, and AI-based similarity detection. Graduation project, Information Systems, Prince Sattam Bin Abdulaziz University.

## التقنيات | Tech stack
- Flutter (Dart) - واجهة عربية RTL | Arabic RTL UI
- Firebase Authentication + Cloud Firestore + Firebase Hosting
- Google Gemini Embeddings (gemini-embedding-001) - لاكتشاف التشابه والتوصيات | similarity and recommendations

## التشغيل | Run
```
flutter pub get
flutter run -d chrome --dart-define=GEMINI_API_KEY=YOUR_KEY --dart-define=ADMIN_PASSWORD=YOUR_ADMIN_PASSWORD
```
- بدون مفتاح Gemini يعمل النظام بمطابقة النصوص فقط | Without a Gemini key the app uses text matching only.
- حساب الأدمن (admin@mulhim.com) يُنشأ في أول دخول بكلمة المرور المحددة في ADMIN_PASSWORD | The admin account is created on first sign-in using ADMIN_PASSWORD.
- استبدلي إعدادات Firebase في `lib/firebase_options.dart` بمشروعك | Replace the Firebase settings with your own project.

## الأدوار | Roles
مبتكر | Innovator - شركة | Company - مسؤول | Admin

## ملاحظات | Notes
- الدفع محاكى ولا تُحوَّل أي أموال حقيقية | Payments are simulated; no real money is moved.
- لا ترفعي المفاتيح أو كلمات المرور إلى المستودع | Never commit keys or passwords.
