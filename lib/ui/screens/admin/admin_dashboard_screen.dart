import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../data/models/order_model.dart';
import '../../../data/models/product_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/order_provider.dart';
import '../../../providers/product_provider.dart';
import '../orders/order_detail_screen.dart';
import 'product_form_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchProductController = TextEditingController();
  String _productSearchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<OrderProvider>().fetchAllOrders();
      context.read<ProductProvider>().fetchProducts();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchProductController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text('Mona Admin Console', style: AppTextStyles.headlineMedium.copyWith(color: AppColors.primary)),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: AppColors.danger),
            tooltip: 'Đăng xuất',
            onPressed: () => _confirmLogout(context),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primary,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textMuted,
          labelStyle: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.bold),
          tabs: const [
            Tab(icon: Icon(Icons.dashboard_outlined), text: 'Tổng quan'),
            Tab(icon: Icon(Icons.local_mall_outlined), text: 'Sản phẩm'),
            Tab(icon: Icon(Icons.receipt_long_outlined), text: 'Đơn hàng'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildOverviewTab(),
          _buildProductsTab(),
          _buildOrdersTab(),
        ],
      ),
    );
  }

  // ============================================================
  // TAB 1: TỔNG QUAN
  // ============================================================
  Widget _buildOverviewTab() {
    return Consumer2<OrderProvider, ProductProvider>(
      builder: (ctx, orderProvider, productProvider, _) {
        if (orderProvider.isLoading || productProvider.isLoading) {
          return const Center(child: CircularProgressIndicator(color: AppColors.primary));
        }

        final orders = orderProvider.orders;
        final products = productProvider.products;

        // Tính toán các chỉ số
        final double totalRevenue = orders
            .where((o) => o.status == 'delivered')
            .fold(0, (sum, o) => sum + o.total);

        final totalOrdersCount = orders.length;
        final pendingOrdersCount = orders
            .where((o) => o.status == 'pending' || o.status == 'processing')
            .length;
        final totalProductsCount = products.length;

        // Custom chart data (doanh thu 7 ngày gần nhất)
        final dailyRevenue = _calculateLast7DaysRevenue(orders);

        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async {
            await orderProvider.fetchAllOrders();
            await productProvider.fetchProducts();
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Cards statistics
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.5,
                  children: [
                    _buildStatCard(
                      'Doanh thu',
                      '${_formatPrice(totalRevenue)}đ',
                      Icons.monetization_on_outlined,
                      AppColors.primary,
                    ),
                    _buildStatCard(
                      'Đơn hàng',
                      totalOrdersCount.toString(),
                      Icons.receipt_outlined,
                      AppColors.info,
                    ),
                    _buildStatCard(
                      'Chờ xử lý',
                      pendingOrdersCount.toString(),
                      Icons.hourglass_empty_outlined,
                      AppColors.warning,
                    ),
                    _buildStatCard(
                      'Sản phẩm',
                      totalProductsCount.toString(),
                      Icons.inventory_2_outlined,
                      AppColors.accent,
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Biểu đồ doanh thu
                Text('Doanh thu 7 ngày gần nhất', style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                _buildRevenueChart(dailyRevenue),
                const SizedBox(height: 24),

                // 5 Đơn hàng mới nhất
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Đơn hàng mới nhất', style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.bold)),
                    TextButton(
                      onPressed: () => _tabController.animateTo(2),
                      child: Text('Xem tất cả', style: TextStyle(color: AppColors.primary)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _buildRecentOrdersList(orders.take(5).toList()),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: AppTextStyles.bodySmall.copyWith(color: AppColors.textMuted)),
              Icon(icon, color: color, size: 20),
            ],
          ),
          Text(
            value,
            style: AppTextStyles.headlineSmall.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: value.length > 10 ? 16 : 20,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Map<String, double> _calculateLast7DaysRevenue(List<OrderModel> orders) {
    final Map<String, double> result = {};
    final now = DateTime.now();
    
    for (int i = 6; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final label = '${date.day}/${date.month}';
      result[label] = 0.0;
    }

    for (final order in orders) {
      if (order.status == 'delivered') {
        final label = '${order.date.day}/${order.date.month}';
        if (result.containsKey(label)) {
          result[label] = result[label]! + order.total;
        }
      }
    }
    return result;
  }

  Widget _buildRevenueChart(Map<String, double> dailyRevenue) {
    final values = dailyRevenue.values.toList();
    final keys = dailyRevenue.keys.toList();
    final double maxVal = values.fold(1.0, (max, val) => val > max ? val : max);

    return Container(
      height: 200,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(values.length, (idx) {
          final val = values[idx];
          final label = keys[idx];
          final double ratio = maxVal > 0 ? (val / maxVal) : 0.0;
          final double height = ratio * 120; // max height is 120px

          return Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                val > 0 ? '${(val / 1000).toStringAsFixed(0)}k' : '',
                style: AppTextStyles.labelSmall.copyWith(color: AppColors.primary, fontSize: 8),
              ),
              const SizedBox(height: 4),
              Container(
                width: 24,
                height: height > 4 ? height : 4,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryLight],
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                  ),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              const SizedBox(height: 8),
              Text(label, style: AppTextStyles.labelSmall.copyWith(color: AppColors.textMuted, fontSize: 10)),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildRecentOrdersList(List<OrderModel> recentOrders) {
    if (recentOrders.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Text('Không có đơn hàng nào.', style: TextStyle(color: AppColors.textMuted)),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: recentOrders.length,
      itemBuilder: (_, idx) {
        final order = recentOrders[idx];
        final shortId = order.id.length > 8 ? order.id.substring(0, 8).toUpperCase() : order.id.toUpperCase();
        final statusInfo = _getStatusInfo(order.status);
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          color: AppColors.surfaceCard,
          child: ListTile(
            title: Text('#$shortId - ${_formatPrice(order.total)}đ', style: AppTextStyles.titleSmall),
            subtitle: Text(
              '${order.userEmail} | ${_formatDate(order.date)}',
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.textMuted),
            ),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: statusInfo.color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                statusInfo.label,
                style: TextStyle(color: statusInfo.color, fontSize: 10, fontWeight: FontWeight.bold),
              ),
            ),
            onTap: () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => OrderDetailScreen(order: order),
            )),
          ),
        );
      },
    );
  }

  // ============================================================
  // TAB 2: QUẢN LÝ SẢN PHẨM
  // ============================================================
  Widget _buildProductsTab() {
    return Consumer<ProductProvider>(
      builder: (ctx, productProvider, _) {
        final allProducts = productProvider.products;
        final filtered = allProducts.where((p) => p.name.toLowerCase().contains(_productSearchQuery.toLowerCase())).toList();

        return Column(
          children: [
            // Search & Add Section
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchProductController,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        hintText: 'Tìm kiếm sản phẩm...',
                        prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
                        contentPadding: const EdgeInsets.symmetric(vertical: 0),
                        suffixIcon: _productSearchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  setState(() {
                                    _searchProductController.clear();
                                    _productSearchQuery = '';
                                  });
                                },
                              )
                            : null,
                      ),
                      onChanged: (val) {
                        setState(() => _productSearchQuery = val);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => const ProductFormScreen(),
                    )),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                    icon: const Icon(Icons.add, color: Colors.black, size: 20),
                    label: const Text('Thêm', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),

            // Products list
            Expanded(
              child: productProvider.isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : filtered.isEmpty
                      ? Center(child: Text('Không tìm thấy sản phẩm nào.', style: TextStyle(color: AppColors.textMuted)))
                      : RefreshIndicator(
                          color: AppColors.primary,
                          onRefresh: () => productProvider.fetchProducts(),
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: filtered.length,
                            itemBuilder: (_, idx) {
                              final p = filtered[idx];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 12),
                                color: AppColors.surfaceCard,
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Row(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: CachedNetworkImage(
                                          imageUrl: p.images.isNotEmpty ? p.images[0] : '',
                                          width: 60,
                                          height: 60,
                                          fit: BoxFit.cover,
                                          errorWidget: (_, __, ___) => Container(color: AppColors.border, width: 60, height: 60, child: const Icon(Icons.image)),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(p.name, style: AppTextStyles.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                                            const SizedBox(height: 4),
                                            Text(
                                              'Giá: ${_formatPrice(p.displayPrice)}đ' + (p.isOnSale ? ' (Khuyến mãi)' : ''),
                                              style: AppTextStyles.bodySmall.copyWith(color: AppColors.primary),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'Kho: ${p.stock} | Size: ${p.sizes.join(",")}',
                                              style: AppTextStyles.bodySmall.copyWith(color: AppColors.textMuted, fontSize: 10),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          IconButton(
                                            icon: const Icon(Icons.edit_outlined, color: AppColors.info, size: 20),
                                            onPressed: () => Navigator.push(context, MaterialPageRoute(
                                              builder: (_) => ProductFormScreen(product: p),
                                            )),
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger, size: 20),
                                            onPressed: () => _confirmDeleteProduct(context, p),
                                          ),
                                        ],
                                      ),
                                    ],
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
    );
  }

  void _confirmDeleteProduct(BuildContext context, ProductModel p) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        title: Text('Xóa sản phẩm?', style: AppTextStyles.titleLarge),
        content: Text('Bạn có chắc chắn muốn xóa sản phẩm "${p.name}"? Hành động này không thể hoàn tác.', style: AppTextStyles.bodyMedium),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Hủy', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () async {
              Navigator.pop(ctx);
              final success = await context.read<ProductProvider>().deleteProduct(p.id);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(success ? 'Xóa sản phẩm thành công!' : 'Xóa thất bại.')),
                );
              }
            },
            child: const Text('Xóa', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // TAB 3: QUẢN LÝ ĐƠN HÀNG (Order Management Screen nhúng)
  // ============================================================
  Widget _buildOrdersTab() {
    return Consumer<OrderProvider>(
      builder: (ctx, orderProvider, _) {
        if (orderProvider.isLoading) {
          return const Center(child: CircularProgressIndicator(color: AppColors.primary));
        }

        final orders = orderProvider.orders;

        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => orderProvider.fetchAllOrders(),
          child: orders.isEmpty
              ? Center(child: Text('Không có đơn hàng nào của hệ thống.', style: TextStyle(color: AppColors.textMuted)))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: orders.length,
                  itemBuilder: (_, idx) {
                    final order = orders[idx];
                    final shortId = order.id.length > 8 ? order.id.substring(0, 8).toUpperCase() : order.id.toUpperCase();
                    final statusInfo = _getStatusInfo(order.status);
                    final itemCount = order.items.fold(0, (sum, i) => sum + i.quantity);

                    return Container(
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
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('#$shortId', style: AppTextStyles.titleMedium.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold)),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: statusInfo.color.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(statusInfo.label, style: TextStyle(color: statusInfo.color, fontSize: 10, fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text('Khách: ${order.userEmail}', style: AppTextStyles.bodyMedium),
                          const SizedBox(height: 4),
                          Text(
                            'Ngày đặt: ${_formatDate(order.date)} | $itemCount món | ${_formatPrice(order.total)}đ',
                            style: AppTextStyles.bodySmall.copyWith(color: AppColors.textMuted),
                          ),
                          const Divider(color: AppColors.border, height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              ElevatedButton(
                                onPressed: () => Navigator.push(context, MaterialPageRoute(
                                  builder: (_) => OrderDetailScreen(order: order),
                                )),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.surface,
                                  foregroundColor: AppColors.textPrimary,
                                  side: const BorderSide(color: AppColors.border),
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                ),
                                child: const Text('Xem chi tiết', style: TextStyle(fontSize: 12)),
                              ),
                              if (order.status != 'cancelled' && order.status != 'delivered')
                                DropdownButton<String>(
                                  value: order.status,
                                  dropdownColor: AppColors.surfaceCard,
                                  underline: const SizedBox.shrink(),
                                  style: AppTextStyles.bodyMedium.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold),
                                  icon: const Icon(Icons.arrow_drop_down, color: AppColors.primary),
                                  items: const [
                                    DropdownMenuItem(value: 'pending', child: Text('Chờ xử lý')),
                                    DropdownMenuItem(value: 'processing', child: Text('Đang xử lý')),
                                    DropdownMenuItem(value: 'shipping', child: Text('Đang giao')),
                                    DropdownMenuItem(value: 'delivered', child: Text('Đã giao')),
                                    DropdownMenuItem(value: 'cancelled', child: Text('Hủy đơn')),
                                  ],
                                  onChanged: (newStatus) async {
                                    if (newStatus != null && newStatus != order.status) {
                                      await orderProvider.updateOrderStatus(order.id, newStatus);
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('Cập nhật trạng thái đơn hàng thành công!')),
                                        );
                                      }
                                    }
                                  },
                                ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        );
      },
    );
  }

  // ============================================================
  // HELPERS
  // ============================================================
  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        title: Text('Đăng xuất?', style: AppTextStyles.titleLarge),
        content: const Text('Bạn có chắc chắn muốn đăng xuất khỏi tài khoản admin?', style: TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Hủy', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () {
              Navigator.pop(ctx);
              context.read<AuthProvider>().signOut();
            },
            child: const Text('Đăng xuất', style: TextStyle(color: Colors.white)),
          ),
        ],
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
