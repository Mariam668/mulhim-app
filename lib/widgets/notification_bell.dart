import 'package:flutter/material.dart';
import '../models/app_state.dart';
import '../screens/notifications_screen.dart';
import '../theme/app_theme.dart';

/// جرس الإشعارات مع عدّاد غير المقروء — يفتح شاشة الإشعارات.
class NotificationBell extends StatelessWidget {
  final bool isCompany;
  const NotificationBell({super.key, required this.isCompany});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final count = isCompany ? appState.companyUnread : appState.innovatorUnread;
        return GestureDetector(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => NotificationsScreen(isCompany: isCompany)),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: const BoxDecoration(color: AppColors.surface, shape: BoxShape.circle),
                child: const Icon(Icons.notifications_outlined, size: 20, color: AppColors.textSecondary),
              ),
              if (count > 0)
                Positioned(
                  top: -3,
                  right: -3,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppColors.statusRejected,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: Text('$count', style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
