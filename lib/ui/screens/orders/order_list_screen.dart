import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../data/models/order_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/order_provider.dart';
import 'order_detail_screen.dart';

class OrderListScreen extends StatefulWidget {
  const OrderListScreen({super.key});

  @override
  State<OrderListScreen> createState() => _OrderListScreenState();
}

class _OrderListScreenState extends State<OrderListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final List<String?> _tabFilters = [null, 'pending', 'processing', 'shipping', 'delivered', 'cancelled'];
  final List<String> _tabLabels = ['Tất cả', 'Chờ xử lý', 'Đang xử lý', 'Đang giao', 'Đã giao', 'Đã hủy'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabFilters.length, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final userId = context.read<AuthProvider>().user?.uid;
      if (userId != null) {
        context.read<OrderProvider>().fetchUserOrders(userId);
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
        title: Text('Lịch sử Đơn Hàng', style: AppTextStyles.headlineMedium),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: AppColors.primary,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textMuted,
          labelStyle: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w600),
          tabAlignment: TabAlignment.start,
          tabs: _tabLabels.map((l) => Tab(text: l)).toList(),
        ),
      ),
      body: Consumer<OrderProvider>(
        builder: (ctx, orderProvider, _) {
          if (orderProvider.isLoading && orderProvider.orders.isEmpty) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primary));
          }
          if (orderProvider.error != null && orderProvider.orders.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline_rounded, color: AppColors.danger, size: 48),
                    const SizedBox(height: 16),
                    Text('Lỗi: ${orderProvider.error}', 
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodyMedium.copyWith(color: AppColors.danger)),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        final userId = context.read<AuthProvider>().user?.uid;
                        if (userId != null) orderProvider.fetchUserOrders(userId);
                      },
                      child: const Text('Thử lại'),
                    ),
                  ],
                ),
              ),
            );
          }
          return TabBarView(
            controller: _tabController,
            children: _tabFilters.map((filter) {
              final orders = filter == null
                  ? orderProvider.orders
                  : orderProvider.orders.where((o) => o.status == filter).toList();
              return _buildOrderList(ctx, orders);
            }).toList(),
          );
        },
      ),
    );
  }

  Widget _buildOrderList(BuildContext context, List<OrderModel> orders) {
    if (orders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.receipt_long_outlined, color: AppColors.textMuted, size: 64),
            const SizedBox(height: 16),
            Text('Không có đơn hàng nào', style: AppTextStyles.titleMedium.copyWith(color: AppColors.textMuted)),
          ],
        ),
      );
    }
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async {
        final userId = context.read<AuthProvider>().user?.uid;
        if (userId != null) await context.read<OrderProvider>().fetchUserOrders(userId);
      },
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: orders.length,
        itemBuilder: (_, i) => _buildOrderCard(context, orders[i]),
      ),
    );
  }

  Widget _buildOrderCard(BuildContext context, OrderModel order) {
    final statusInfo = _getStatusInfo(order.status);
    final shortId = order.id.length > 8 ? order.id.substring(0, 8).toUpperCase() : order.id.toUpperCase();
    final itemCount = order.items.fold(0, (sum, item) => sum + item.quantity);

    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(
        builder: (_) => OrderDetailScreen(order: order),
      )),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border, width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(
              children: [
                Text('#$shortId', style: AppTextStyles.titleLarge.copyWith(color: AppColors.primary)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusInfo.color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(statusInfo.label,
                    style: AppTextStyles.labelSmall.copyWith(color: statusInfo.color, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Date & items
            Row(children: [
              const Icon(Icons.calendar_today_outlined, size: 12, color: AppColors.textMuted),
              const SizedBox(width: 4),
              Text(_formatDate(order.date), style: AppTextStyles.bodySmall),
              const SizedBox(width: 12),
              const Icon(Icons.shopping_bag_outlined, size: 12, color: AppColors.textMuted),
              const SizedBox(width: 4),
              Text('$itemCount sản phẩm', style: AppTextStyles.bodySmall),
            ]),
            const SizedBox(height: 8),
            // Product preview
            if (order.items.isNotEmpty)
              Text(
                order.items.map((i) => i.productName).take(2).join(', ') +
                    (order.items.length > 2 ? ' ...' : ''),
                style: AppTextStyles.bodyMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            const Divider(color: AppColors.border, height: 16),
            // Total
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Tổng cộng', style: AppTextStyles.bodyMedium),
                Text('${_formatPrice(order.total)}đ', style: AppTextStyles.labelLarge.copyWith(color: AppColors.primary)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  _StatusInfo _getStatusInfo(String status) {
    switch (status) {
      case 'pending':     return _StatusInfo(AppConstants.statusLabels[status] ?? 'Chờ xử lý', AppColors.warning);
      case 'processing':  return _StatusInfo(AppConstants.statusLabels[status] ?? 'Đang xử lý', AppColors.info);
      case 'shipping':    return _StatusInfo(AppConstants.statusLabels[status] ?? 'Đang giao', AppColors.primary);
      case 'delivered':   return _StatusInfo(AppConstants.statusLabels[status] ?? 'Đã giao', AppColors.accent);
      case 'cancelled':   return _StatusInfo(AppConstants.statusLabels[status] ?? 'Đã hủy', AppColors.danger);
      default:            return _StatusInfo('Không xác định', AppColors.textMuted);
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  String _formatPrice(double price) {
    return price.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]}.',
    );
  }
}

class _StatusInfo {
  final String label;
  final Color color;
  const _StatusInfo(this.label, this.color);
}
