import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../data/models/order_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/order_provider.dart';
import '../../../providers/product_provider.dart';
import '../../../data/models/product_model.dart';

class OrderDetailScreen extends StatelessWidget {
  final OrderModel order;
  const OrderDetailScreen({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final shortId = order.id.length > 8 ? order.id.substring(0, 8).toUpperCase() : order.id.toUpperCase();
    final statusInfo = _getStatusInfo(order.status);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text('Đơn hàng #$shortId', style: AppTextStyles.headlineMedium),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Header
            _buildStatusHeader(statusInfo),
            const SizedBox(height: 20),

            // Order Timeline
            _buildOrderTimeline(order.status),
            const SizedBox(height: 20),

            // Shipping Info
            _buildSectionTitle('Thông tin giao hàng'),
            const SizedBox(height: 8),
            _buildShippingInfoCard(context),
            const SizedBox(height: 20),

            // Payment Method
            _buildSectionTitle('Phương thức thanh toán'),
            const SizedBox(height: 8),
            _buildPaymentMethodCard(),
            const SizedBox(height: 20),

            // Items List
            _buildSectionTitle('Sản phẩm đã chọn'),
            const SizedBox(height: 8),
            _buildItemsList(),
            const SizedBox(height: 20),

            // Invoice Summary
            _buildSectionTitle('Tóm tắt thanh toán'),
            const SizedBox(height: 8),
            _buildInvoiceSummary(),
            const SizedBox(height: 30),

            // Action Buttons
            _buildActionButtons(context),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusHeader(_StatusInfo statusInfo) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: statusInfo.color, size: 28),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Trạng thái đơn hàng', style: AppTextStyles.bodySmall.copyWith(color: AppColors.textMuted)),
              const SizedBox(height: 4),
              Text(statusInfo.label, style: AppTextStyles.titleMedium.copyWith(color: statusInfo.color, fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOrderTimeline(String currentStatus) {
    final steps = ['pending', 'processing', 'shipping', 'delivered'];
    final stepLabels = ['Đặt hàng', 'Xử lý', 'Giao hàng', 'Hoàn tất'];
    final stepIcons = [Icons.shopping_bag_outlined, Icons.sync_outlined, Icons.local_shipping_outlined, Icons.check_circle_outline];

    int currentIndex = steps.indexOf(currentStatus);
    if (currentStatus == 'cancelled') {
      currentIndex = -1; // special case
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tiến trình đơn hàng', style: AppTextStyles.titleMedium),
          const SizedBox(height: 16),
          if (currentStatus == 'cancelled')
            Row(
              children: [
                const Icon(Icons.cancel, color: AppColors.danger, size: 24),
                const SizedBox(width: 12),
                Text('Đơn hàng này đã bị hủy', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.danger, fontWeight: FontWeight.bold)),
              ],
            )
          else
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(steps.length, (index) {
                final isCompleted = index <= currentIndex;
                final isCurrent = index == currentIndex;
                final color = isCompleted
                    ? (isCurrent ? AppColors.primary : AppColors.accent)
                    : AppColors.textMuted;

                return Expanded(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Divider(
                              color: index == 0
                                  ? Colors.transparent
                                  : (index <= currentIndex ? AppColors.accent : AppColors.border),
                              thickness: 2,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: isCompleted ? color.withOpacity(0.1) : Colors.transparent,
                              shape: BoxShape.circle,
                              border: Border.all(color: color, width: 2),
                            ),
                            child: Icon(stepIcons[index], size: 16, color: color),
                          ),
                          Expanded(
                            child: Divider(
                              color: index == steps.length - 1
                                  ? Colors.transparent
                                  : (index < currentIndex ? AppColors.accent : AppColors.border),
                              thickness: 2,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        stepLabels[index],
                        style: AppTextStyles.labelSmall.copyWith(
                          color: color,
                          fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                );
              }),
            ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.bold),
    );
  }

  Widget _buildShippingInfoCard(BuildContext context) {
    final userFullName = context.read<AuthProvider>().userFullName;
    final userEmail = order.userEmail.isNotEmpty ? order.userEmail : (context.read<AuthProvider>().user?.email ?? '');

    return Container(
      width: double.infinity,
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
            children: [
              const Icon(Icons.person_outline, size: 16, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(userFullName, style: AppTextStyles.titleSmall),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.email_outlined, size: 16, color: AppColors.textMuted),
              const SizedBox(width: 8),
              Text(userEmail, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textMuted)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.location_on_outlined, size: 16, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  order.shippingAddress,
                  style: AppTextStyles.bodyMedium,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethodCard() {
    final isCod = order.paymentMethod.toLowerCase() == 'cod';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Row(
        children: [
          Icon(
            isCod ? Icons.money : Icons.qr_code_scanner,
            color: AppColors.primary,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isCod ? 'Thanh toán COD' : 'Thanh toán qua PayOS (Chuyển khoản VietQR)',
                  style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  isCod ? 'Thanh toán bằng tiền mặt khi nhận hàng' : 'Đã thanh toán điện tử',
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemsList() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: order.items.length,
        separatorBuilder: (_, __) => const Divider(color: AppColors.border, height: 1),
        itemBuilder: (_, index) {
          final item = order.items[index];
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: item.imageUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: item.imageUrl,
                          width: 60,
                          height: 60,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(color: AppColors.border, width: 60, height: 60),
                          errorWidget: (_, __, ___) => Container(
                            color: AppColors.border,
                            width: 60,
                            height: 60,
                            child: const Icon(Icons.broken_image, color: AppColors.textMuted),
                          ),
                        )
                      : Container(
                          color: AppColors.border,
                          width: 60,
                          height: 60,
                          child: const Icon(Icons.image, color: AppColors.textMuted),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.productName, style: AppTextStyles.titleSmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 4),
                      Text('Size: ${item.size}  |  Màu: ${item.color}', style: AppTextStyles.bodySmall.copyWith(color: AppColors.textMuted)),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('${_formatPrice(item.price)}đ', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.primary)),
                          Text('x${item.quantity}', style: AppTextStyles.bodyMedium),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildInvoiceSummary() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(
        children: [
          _buildSummaryRow('Tạm tính', order.subtotal),
          if (order.discount > 0)
            _buildSummaryRow('Giảm giá (${order.promoCode ?? ""})', -order.discount, textColor: AppColors.accent),
          _buildSummaryRow('Thuế VAT (10%)', order.vatTax),
          _buildSummaryRow('Phí vận chuyển', order.shippingFee),
          const Divider(color: AppColors.border, height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Tổng thanh toán', style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.bold)),
              Text('${_formatPrice(order.total)}đ', style: AppTextStyles.headlineMedium.copyWith(color: AppColors.primary)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, double amount, {Color? textColor}) {
    final displayAmount = amount < 0 ? '-${_formatPrice(-amount)}đ' : '${_formatPrice(amount)}đ';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textMuted)),
          Text(displayAmount, style: AppTextStyles.bodyMedium.copyWith(color: textColor ?? AppColors.textPrimary)),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    if (order.status == 'pending') {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.danger,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: () => _confirmCancelOrder(context),
          child: Text('Hủy Đơn Hàng', style: AppTextStyles.titleMedium.copyWith(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      );
    } else if (order.status == 'delivered') {
      return SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: AppColors.primary),
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Tính năng yêu cầu hoàn trả đang được phát triển.')),
            );
          },
          child: Text('Yêu cầu Hoàn trả', style: AppTextStyles.titleMedium.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold)),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  void _confirmCancelOrder(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        title: Text('Xác nhận hủy đơn', style: AppTextStyles.titleLarge),
        content: Text('Bạn có chắc chắn muốn hủy đơn hàng này không? Thao tác này không thể hoàn tác.', style: AppTextStyles.bodyMedium),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Bỏ qua', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () async {
              Navigator.pop(ctx);
              final userId = context.read<AuthProvider>().user?.uid;
              if (userId != null) {
                // Cộng lại tồn kho khi hủy đơn
                final productProvider = context.read<ProductProvider>();
                final orderProvider = context.read<OrderProvider>();
                for (final item in order.items) {
                  final product = productProvider.getProductById(item.productId);
                  if (product != null) {
                    final newStock = product.stock + item.quantity;
                    final updatedProduct = ProductModel(
                      id: product.id,
                      name: product.name,
                      categoryId: product.categoryId,
                      price: product.price,
                      salePrice: product.salePrice,
                      images: product.images,
                      sizes: product.sizes,
                      colors: product.colors,
                      material: product.material,
                      description: product.description,
                      careGuide: product.careGuide,
                      rating: product.rating,
                      reviewCount: product.reviewCount,
                      tags: product.tags,
                      isNew: product.isNew,
                      isFeatured: product.isFeatured,
                      stock: newStock,
                      createdAt: product.createdAt,
                    );
                    await productProvider.updateProduct(updatedProduct);
                  }
                }

                await orderProvider.cancelOrder(order.id, userId);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Hủy đơn hàng thành công.')),
                  );
                  Navigator.pop(context); // Go back to order list
                }
              }
            },
            child: Text('Đồng ý hủy', style: AppTextStyles.bodyMedium.copyWith(color: Colors.white)),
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
