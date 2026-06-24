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

class _NotificationsScreenState extends State<NotificationsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  static const _filters = [
    {'key': 'all', 'label': 'Tất cả', 'icon': Icons.notifications_outlined},
    {'key': 'order', 'label': 'Đơn hàng', 'icon': Icons.receipt_long_outlined},
    {'key': 'promo', 'label': 'Khuyến mãi', 'icon': Icons.local_offer_outlined},
    {'key': 'system', 'label': 'Hệ thống', 'icon': Icons.info_outline_rounded},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _filters.length, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) return;
      final key = _filters[_tabController.index]['key'] as String;
      context.read<NotificationProvider>().setFilter(key);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final userId = context.read<AuthProvider>().user?.uid;
      if (userId != null) {
        context.read<NotificationProvider>().listenToNotifications(userId);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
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
            builder: (_, provider, __) {
              final hasAny = provider.notifications.isNotEmpty;
              if (!hasAny) return const SizedBox();
              return PopupMenuButton<String>(
                color: AppColors.surfaceCard,
                icon: const Icon(Icons.more_vert_rounded, color: AppColors.textSecondary),
                onSelected: (value) async {
                  final userId = context.read<AuthProvider>().user?.uid;
                  if (userId == null) return;
                  final messenger = ScaffoldMessenger.of(context);
                  if (value == 'read_all') {
                    await provider.markAllAsRead(userId);
                    if (mounted) {
                      messenger.showSnackBar(
                        _snackBar('Đã đánh dấu đọc tất cả', Icons.done_all_rounded),
                      );
                    }
                  } else if (value == 'delete_read') {
                    await provider.deleteAllRead(userId);
                    if (mounted) {
                      messenger.showSnackBar(
                        _snackBar('Đã xóa các thông báo đã đọc', Icons.delete_sweep_rounded),
                      );
                    }
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'read_all',
                    child: Row(
                      children: [
                        const Icon(Icons.done_all_rounded, color: AppColors.primary, size: 18),
                        const SizedBox(width: 10),
                        Text('Đọc tất cả', style: AppTextStyles.bodyLarge),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete_read',
                    child: Row(
                      children: [
                        const Icon(Icons.delete_sweep_rounded, color: AppColors.danger, size: 18),
                        const SizedBox(width: 10),
                        Text('Xóa đã đọc', style: AppTextStyles.bodyLarge),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Consumer<NotificationProvider>(
            builder: (_, provider, __) => TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              indicatorColor: AppColors.primary,
              indicatorWeight: 2,
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.textMuted,
              dividerColor: AppColors.border,
              tabs: _filters.map((f) {
                final key = f['key'] as String;
                final label = f['label'] as String;
                final icon = f['icon'] as IconData;
                final count = key == 'all'
                    ? provider.notifications.where((n) => !n.isRead).length
                    : provider.notifications
                        .where((n) => n.type == key && !n.isRead)
                        .length;

                return Tab(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 16),
                      const SizedBox(width: 6),
                      Text(label, style: AppTextStyles.labelMedium),
                      if (count > 0) ...[
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            count > 99 ? '99+' : count.toString(),
                            style: const TextStyle(
                              color: Colors.black,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ),
      body: Consumer<NotificationProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          final filtered = provider.filteredNotifications;

          if (filtered.isEmpty) {
            return _buildEmptyState();
          }

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async {
              final userId = context.read<AuthProvider>().user?.uid;
              if (userId != null) {
                await provider.fetchNotifications(userId);
              }
            },
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              itemCount: filtered.length,
              itemBuilder: (_, i) =>
                  _buildDismissibleCard(context, provider, filtered[i]),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(
              Icons.notifications_none_rounded,
              color: AppColors.textMuted,
              size: 44,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Chưa có thông báo nào',
            style: AppTextStyles.titleMedium.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: 8),
          Text(
            'Các thông báo về đơn hàng và ưu đãi\nsẽ xuất hiện ở đây.',
            style: AppTextStyles.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildDismissibleCard(
      BuildContext context, NotificationProvider provider, NotificationModel notif) {
    return Dismissible(
      key: Key(notif.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: AppColors.danger.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(14),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.delete_outline_rounded, color: AppColors.danger, size: 26),
            const SizedBox(height: 4),
            Text('Xóa', style: AppTextStyles.labelSmall.copyWith(color: AppColors.danger)),
          ],
        ),
      ),
      confirmDismiss: (_) async {
        return await _confirmDelete(context);
      },
      onDismissed: (_) async {
        final messenger = ScaffoldMessenger.of(context);
        await provider.deleteNotification(notif.id);
        if (mounted) {
          messenger.showSnackBar(
            _snackBar('Đã xóa thông báo', Icons.delete_outline_rounded),
          );
        }
      },
      child: _buildNotificationCard(context, provider, notif),
    );
  }

  Future<bool?> _confirmDelete(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Xóa thông báo?', style: AppTextStyles.headlineSmall),
        content: Text(
          'Thông báo này sẽ bị xóa vĩnh viễn.',
          style: AppTextStyles.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Hủy',
                style: AppTextStyles.buttonMedium
                    .copyWith(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationCard(
      BuildContext context, NotificationProvider provider, NotificationModel notif) {
    final typeInfo = _getTypeInfo(notif.type);

    return GestureDetector(
      onTap: () async {
        if (!notif.isRead) {
          final userId = context.read<AuthProvider>().user?.uid;
          if (userId != null) await provider.markAsRead(notif.id, userId);
        }
        // ignore: use_build_context_synchronously
        if (mounted) _showNotificationDetail(context, notif, typeInfo);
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
            // Icon loại thông báo
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: typeInfo.color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(typeInfo.icon, color: typeInfo.color, size: 22),
            ),
            const SizedBox(width: 12),
            // Nội dung
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          notif.title,
                          style: AppTextStyles.titleMedium.copyWith(
                            fontWeight:
                                notif.isRead ? FontWeight.w500 : FontWeight.w700,
                          ),
                        ),
                      ),
                      if (!notif.isRead)
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    notif.body,
                    style: AppTextStyles.bodyMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.access_time_rounded,
                          size: 11, color: AppColors.textMuted),
                      const SizedBox(width: 4),
                      Text(_formatDate(notif.timestamp),
                          style: AppTextStyles.bodySmall),
                      const Spacer(),
                      Container(
                        padding:
                            const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: typeInfo.color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          _getTypeLabel(notif.type),
                          style: AppTextStyles.labelSmall
                              .copyWith(color: typeInfo.color, fontSize: 9),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showNotificationDetail(
      BuildContext context, NotificationModel notif, _TypeInfo typeInfo) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            // Icon & type
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: typeInfo.color.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(typeInfo.icon, color: typeInfo.color, size: 24),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: typeInfo.color.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        _getTypeLabel(notif.type),
                        style: AppTextStyles.labelSmall
                            .copyWith(color: typeInfo.color),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(_formatDate(notif.timestamp),
                        style: AppTextStyles.bodySmall),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(notif.title, style: AppTextStyles.headlineSmall),
            const SizedBox(height: 10),
            Text(notif.body,
                style: AppTextStyles.bodyMedium.copyWith(height: 1.6)),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  SnackBar _snackBar(String message, IconData icon) {
    return SnackBar(
      content: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 18),
          const SizedBox(width: 10),
          Text(message, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textPrimary)),
        ],
      ),
      backgroundColor: AppColors.surfaceCard,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      duration: const Duration(seconds: 2),
    );
  }

  _TypeInfo _getTypeInfo(String type) {
    switch (type) {
      case 'order':
        return _TypeInfo(Icons.receipt_long_outlined, AppColors.accent);
      case 'promo':
        return _TypeInfo(Icons.local_offer_outlined, AppColors.primary);
      case 'system':
        return _TypeInfo(Icons.info_outline_rounded, AppColors.info);
      default:
        return _TypeInfo(Icons.notifications_outlined, AppColors.info);
    }
  }

  String _getTypeLabel(String type) {
    switch (type) {
      case 'order':
        return 'Đơn hàng';
      case 'promo':
        return 'Khuyến mãi';
      case 'system':
        return 'Hệ thống';
      default:
        return 'Thông báo';
    }
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'Vừa xong';
    if (diff.inMinutes < 60) return '${diff.inMinutes} phút trước';
    if (diff.inHours < 24) return '${diff.inHours} giờ trước';
    if (diff.inDays < 7) return '${diff.inDays} ngày trước';
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}

class _TypeInfo {
  final IconData icon;
  final Color color;
  const _TypeInfo(this.icon, this.color);
}
