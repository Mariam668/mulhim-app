import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/app_state.dart';
import '../theme/app_theme.dart';
import 'access_requests_screen.dart';
import 'detail_screens.dart';
import 'messages_screen.dart';
import 'my_ideas_screen.dart';

/// شاشة الإشعارات — نسخة للشركة ونسخة للمبتكر.
class NotificationsScreen extends StatelessWidget {
  final bool isCompany;
  const NotificationsScreen({super.key, required this.isCompany});

  (IconData, Color, Color) _style(NotifType t) {
    switch (t) {
      case NotifType.accepted:
        return (Icons.check_circle_outline, AppColors.statusApproved, AppColors.statusApprovedBg);
      case NotifType.rejected:
        return (Icons.cancel_outlined, AppColors.statusRejected, AppColors.statusRejectedBg);
      case NotifType.newSolution:
        return (Icons.lightbulb_outline, AppColors.primary, AppColors.primaryLight);
      case NotifType.request:
        return (Icons.lock_open_outlined, AppColors.statusPending, AppColors.statusPendingBg);
      case NotifType.purchase:
        return (Icons.shopping_bag_outlined, AppColors.primary, AppColors.primaryLight);
      case NotifType.info:
        return (Icons.bolt, AppColors.primary, AppColors.primaryLight);
      case NotifType.message:
        return (Icons.chat_bubble_outline, AppColors.primary, AppColors.primaryLight);
    }
  }

  void _open(BuildContext context, AppNotification n) {
    appState.markRead(n);
    Widget? target;
    if (n.type == NotifType.message) {
      target = const MessagesScreen();
    } else if (isCompany) {
      if (n.type == NotifType.newSolution) {
        target = const SolutionsListScreen();
      } else {
        target = const AccessRequestsScreen(isCompany: true, showBack: true);
      }
    } else {
      if (n.type == NotifType.purchase) {
        target = const MyIdeasScreen();
      } else if (n.type == NotifType.request) {
        target = const AccessRequestsScreen(isCompany: false, showBack: true);
      } else if (n.type == NotifType.info) {
        target = const ChallengesListScreen();
      }
    }
    if (target != null) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => target!));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AppColors.primary, AppColors.primaryDark]),
        ),
        child: SafeArea(
          child: ListenableBuilder(
            listenable: appState,
            builder: (context, _) {
              final items = appState.listFor(isCompany);
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 4, 12, 16),
                    child: Row(children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_forward, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Expanded(
                        child: Text('الإشعارات', style: GoogleFonts.tajawal(fontSize: 19, fontWeight: FontWeight.w800, color: Colors.white)),
                      ),
                      TextButton(
                        onPressed: () => appState.markAllRead(isCompany),
                        child: Text('تحديد الكل كمقروء', style: GoogleFonts.tajawal(fontSize: 11, color: Colors.white)),
                      ),
                    ]),
                  ),
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.only(topLeft: Radius.circular(28), topRight: Radius.circular(28)),
                      ),
                      child: items.isEmpty
                          ? Center(child: Text('لا توجد إشعارات', style: GoogleFonts.tajawal(color: AppColors.textMuted)))
                          : ListView.separated(
                              padding: const EdgeInsets.all(20),
                              itemCount: items.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 10),
                              itemBuilder: (context, i) {
                                final n = items[i];
                                final (icon, fg, bg) = _style(n.type);
                                return Material(
                                  color: n.read ? AppColors.surface : Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: () => _open(context, n),
                                    child: Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(color: n.read ? Colors.transparent : AppColors.primary.withOpacity(0.35)),
                                      ),
                                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                        Container(
                                          width: 40,
                                          height: 40,
                                          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
                                          child: Icon(icon, size: 20, color: fg),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                            Row(children: [
                                              Expanded(
                                                child: Text(n.title, style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold)),
                                              ),
                                              if (!n.read)
                                                Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle)),
                                            ]),
                                            const SizedBox(height: 3),
                                            Text(n.body, style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary, height: 1.6)),
                                            const SizedBox(height: 4),
                                            Text(n.time, style: GoogleFonts.tajawal(fontSize: 10, color: AppColors.textMuted)),
                                          ]),
                                        ),
                                      ]),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
