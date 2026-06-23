import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../data/models/notification_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/notification_provider.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final userId = context.read<AuthProvider>().user?.uid;
      if (userId != null) {
        context.read<NotificationProvider>().fetchNotifications(userId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text('Thông Báo', style: AppTextStyles.headlineMedium),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        actions: [
          Consumer<NotificationProvider>(
            builder: (_, provider, __) => provider.notifications.isNotEmpty
                ? TextButton(
                    onPressed: () async {
                      final userId = context.read<AuthProvider>().user?.uid;
                      if (userId != null) {
                        await provider.markAllAsRead(userId);
                      }
                    },
                    child: Text(
                      'Đọc tất cả',
                      style: AppTextStyles.labelMedium.copyWith(color: AppColors.primary),
                    ),
                  )
                : const SizedBox(),
          ),
        ],
      ),
      body: Consumer<NotificationProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primary));
          }
          if (provider.notifications.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.notifications_none_rounded, color: AppColors.textMuted, size: 64),
                  const SizedBox(height: 16),
                  Text('Chưa có thông báo nào', style: AppTextStyles.titleMedium.copyWith(color: AppColors.textMuted)),
                  const SizedBox(height: 8),
                  Text('Các thông báo về đơn hàng và ưu đãi sẽ xuất hiện ở đây.',
                    style: AppTextStyles.bodyMedium, textAlign: TextAlign.center),
                ],
              ),
            );
          }
          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async {
              final userId = context.read<AuthProvider>().user?.uid;
              if (userId != null) await provider.fetchNotifications(userId);
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: provider.notifications.length,
              itemBuilder: (_, i) => _buildNotificationCard(context, provider, provider.notifications[i]),
            ),
          );
        },
      ),
    );
  }

  Widget _buildNotificationCard(BuildContext context, NotificationProvider provider, NotificationModel notif) {
    final typeInfo = _getTypeInfo(notif.type);

    return GestureDetector(
      onTap: () async {
        if (!notif.isRead) {
          final userId = context.read<AuthProvider>().user?.uid;
          if (userId != null) await provider.markAsRead(notif.id, userId);
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: notif.isRead ? AppColors.surfaceCard : AppColors.primarySurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: notif.isRead ? AppColors.border : AppColors.borderGold,
            width: notif.isRead ? 0.5 : 1.5,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon type
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: typeInfo.color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(typeInfo.icon, color: typeInfo.color, size: 22),
            ),
            const SizedBox(width: 12),
            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(notif.title,
                          style: AppTextStyles.titleMedium.copyWith(
                            fontWeight: notif.isRead ? FontWeight.w500 : FontWeight.w700,
                          ),
                        ),
                      ),
                      if (!notif.isRead)
                        Container(
                          width: 8, height: 8,
                          decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(notif.body, style: AppTextStyles.bodyMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 6),
                  Text(_formatDate(notif.timestamp), style: AppTextStyles.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  _TypeInfo _getTypeInfo(String type) {
    switch (type) {
      case 'order':  return _TypeInfo(Icons.receipt_long_outlined, AppColors.accent);
      case 'promo':  return _TypeInfo(Icons.local_offer_outlined, AppColors.primary);
      default:       return _TypeInfo(Icons.notifications_outlined, AppColors.info);
    }
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'Vừa xong';
    if (diff.inMinutes < 60) return '${diff.inMinutes} phút trước';
    if (diff.inHours < 24) return '${diff.inHours} giờ trước';
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}

class _TypeInfo {
  final IconData icon;
  final Color color;
  const _TypeInfo(this.icon, this.color);
}
