import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/cart_provider.dart';
import '../../../data/models/cart_item_model.dart';
import '../checkout/checkout_screen.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text('Giỏ Hàng', style: AppTextStyles.headlineMedium),
        actions: [
          Consumer<CartProvider>(
            builder: (_, cart, __) => cart.items.isNotEmpty
                ? TextButton(
                    onPressed: () async {
                      final userId = context.read<AuthProvider>().user?.uid;
                      if (userId != null) await context.read<CartProvider>().clearCart(userId);
                    },
                    child: Text('Xóa tất cả', style: AppTextStyles.labelMedium.copyWith(color: AppColors.danger)),
                  )
                : const SizedBox(),
          ),
        ],
      ),
      body: Consumer<CartProvider>(
        builder: (context, cart, _) {
          if (cart.isLoading) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primary));
          }
          if (cart.items.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.shopping_bag_outlined, size: 80, color: AppColors.textMuted),
                  const SizedBox(height: 16),
                  Text('Giỏ hàng trống', style: AppTextStyles.headlineSmall.copyWith(color: AppColors.textMuted)),
                  const SizedBox(height: 8),
                  Text('Thêm sản phẩm yêu thích vào giỏ hàng!', style: AppTextStyles.bodyMedium),
                ],
              ),
            );
          }
          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: cart.items.length,
                  itemBuilder: (_, i) => _buildCartItem(context, cart, cart.items[i]),
                ),
              ),
              _buildSummary(context, cart),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCartItem(BuildContext context, CartProvider cart, CartItemModel item) {
    final userId = context.read<AuthProvider>().user?.uid ?? '';
    return Dismissible(
      key: Key(item.firestoreId ?? item.productId),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.danger.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: AppColors.danger, size: 28),
      ),
      onDismissed: (_) => cart.removeItem(item, userId),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border, width: 0.5),
        ),
        child: Row(
          children: [
            // Image
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: CachedNetworkImage(
                imageUrl: item.imageUrl,
                width: 80, height: 80, fit: BoxFit.cover,
                errorWidget: (_, __, ___) => Container(
                  width: 80, height: 80,
                  color: AppColors.surfaceLight,
                  child: const Icon(Icons.image_outlined, color: AppColors.textMuted),
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.productName, style: AppTextStyles.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      _buildTag(item.size),
                      const SizedBox(width: 6),
                      _buildTag(item.color),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${_formatPrice(item.price)}đ', style: AppTextStyles.labelLarge.copyWith(color: AppColors.primary)),
                      // Qty controls
                      Row(
                        children: [
                          _buildQtyBtn(Icons.remove, () => cart.updateQuantity(item, item.quantity - 1, userId)),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Text('${item.quantity}', style: AppTextStyles.headlineSmall.copyWith(fontSize: 15)),
                          ),
                          _buildQtyBtn(Icons.add, () => cart.updateQuantity(item, item.quantity + 1, userId)),
                        ],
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

  Widget _buildTag(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(label, style: AppTextStyles.labelSmall.copyWith(color: AppColors.textSecondary)),
    );
  }

  Widget _buildQtyBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28, height: 28,
        decoration: BoxDecoration(
          color: AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(icon, size: 14, color: AppColors.textPrimary),
      ),
    );
  }

  Widget _buildSummary(BuildContext context, CartProvider cart) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Promo code input
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Nhập mã giảm giá...',
                    hintStyle: AppTextStyles.bodyMedium,
                    filled: true, fillColor: AppColors.surfaceCard,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    isDense: true,
                  ),
                  style: AppTextStyles.bodyLarge,
                  onSubmitted: (code) => _applyPromo(context, cart, code),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.surfaceLight,
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                ),
                child: Text('Áp dụng', style: AppTextStyles.buttonMedium.copyWith(color: AppColors.primary)),
              ),
            ],
          ),
          if (cart.promoCode != null) ...[
            const SizedBox(height: 8),
            Row(children: [
              const Icon(Icons.check_circle_rounded, color: AppColors.accent, size: 16),
              const SizedBox(width: 6),
              Text('Mã ${cart.promoCode} đã được áp dụng!', style: AppTextStyles.labelMedium.copyWith(color: AppColors.accent)),
              const Spacer(),
              GestureDetector(onTap: cart.removePromoCode, child: const Icon(Icons.close, color: AppColors.textMuted, size: 16)),
            ]),
          ],
          const SizedBox(height: 12),
          const Divider(color: AppColors.border),
          const SizedBox(height: 8),
          _buildSummaryRow('Tạm tính', '${_formatPrice(cart.subtotal)}đ'),
          if (cart.discount > 0) _buildSummaryRow('Giảm giá', '-${_formatPrice(cart.discount)}đ', valueColor: AppColors.accent),
          _buildSummaryRow('Thuế VAT (10%)', '${_formatPrice(cart.vatTax)}đ'),
          _buildSummaryRow('Phí vận chuyển', 'Miễn phí', valueColor: AppColors.accent),
          const Divider(color: AppColors.border, height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Tổng thanh toán', style: AppTextStyles.headlineSmall),
              Text('${_formatPrice(cart.total)}đ', style: AppTextStyles.priceTag),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CheckoutScreen()),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text('Tiến hành Thanh toán', style: AppTextStyles.buttonLarge),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTextStyles.bodyMedium),
          Text(value, style: AppTextStyles.labelMedium.copyWith(color: valueColor ?? AppColors.textPrimary)),
        ],
      ),
    );
  }

  void _applyPromo(BuildContext context, CartProvider cart, String code) async {
    final success = await cart.applyPromoCode(code);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(success ? '✅ Áp dụng mã thành công!' : '❌ Mã giảm giá không hợp lệ'),
        backgroundColor: success ? AppColors.accent : AppColors.danger,
      ));
    }
  }

  String _formatPrice(double price) {
    return price.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]}.',
    );
  }
}
