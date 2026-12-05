# Mulhim

Mulhim is a mobile and web app that connects companies with innovators. Companies post real challenges, innovators submit solutions or list their own ideas, and private details stay hidden until the innovator approves access.

This is a graduation project for the Information Systems department at Prince Sattam Bin Abdulaziz University.

## Features

- Three roles: innovator, company, and admin
- Company challenges with clear requirements and evaluation criteria
- Solutions with a timestamp and a reference number
- Similarity check between submissions, using text matching and Gemini embeddings
- Private details shown only after approval, with a watermark and an access log
- Points, badges, and implementation certificates
- Idea marketplace with a simulated payment (no real money is moved)
- Messages between companies and innovators
- Admin dashboard with reports, alerts, and account suspension

## Built with

- Flutter (Arabic, right-to-left interface)
- Firebase Authentication, Cloud Firestore, and Firebase Hosting
- Google Gemini embeddings (gemini-embedding-001)

## Run it

```
flutter pub get
flutter run -d chrome --dart-define=GEMINI_API_KEY=YOUR_KEY
```
