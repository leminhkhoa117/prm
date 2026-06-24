import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../data/models/order_model.dart';
import '../../../data/models/notification_model.dart';
import '../../../data/services/payos_service.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/cart_provider.dart';
import '../../../providers/order_provider.dart';
import '../../../providers/notification_provider.dart';
import '../../../providers/product_provider.dart';
import '../../../data/models/product_model.dart';
import 'payos_dialog.dart';
import 'order_confirmation_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _noteController = TextEditingController();

  String _paymentMethod = AppConstants.paymentCOD;
  bool _isPlacingOrder = false;

  @override
  void initState() {
    super.initState();
    // Điền sẵn thông tin từ tài khoản user
    final auth = context.read<AuthProvider>();
    _nameController.text = auth.userFullName;
    _phoneController.text = auth.userPhoneNumber ?? auth.user?.phoneNumber ?? '';
    _addressController.text = auth.userAddress ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  // ============================================================
  // Xử lý đặt hàng
  // ============================================================
  Future<void> _placeOrder() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isPlacingOrder = true);

    final auth = context.read<AuthProvider>();
    final cart = context.read<CartProvider>();
    final orderProvider = context.read<OrderProvider>();
    final notifProvider = context.read<NotificationProvider>();
    final userId = auth.user?.uid ?? '';
    final userEmail = auth.user?.email ?? '';

    final shippingAddress =
        '${_nameController.text.trim()} – ${_phoneController.text.trim()} – ${_addressController.text.trim()}';

    try {
      if (_paymentMethod == AppConstants.paymentPayOS) {
        await _handlePayOSPayment(
          userId: userId,
          userEmail: userEmail,
          cart: cart,
          orderProvider: orderProvider,
          notifProvider: notifProvider,
          shippingAddress: shippingAddress,
        );
      } else {
        await _handleCODPayment(
          userId: userId,
          userEmail: userEmail,
          cart: cart,
          orderProvider: orderProvider,
          notifProvider: notifProvider,
          shippingAddress: shippingAddress,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isPlacingOrder = false);
        _showError('Đã xảy ra lỗi. Vui lòng thử lại.');
      }
    }
  }

  // ── COD Payment ──
  Future<void> _handleCODPayment({
    required String userId,
    required String userEmail,
    required CartProvider cart,
    required OrderProvider orderProvider,
    required NotificationProvider notifProvider,
    required String shippingAddress,
  }) async {
    final orderId = await _saveOrder(
      userId: userId,
      userEmail: userEmail,
      cart: cart,
      orderProvider: orderProvider,
      shippingAddress: shippingAddress,
      paymentMethod: AppConstants.paymentCOD,
    );

    if (orderId == null) {
      if (mounted) _showError('Không thể tạo đơn hàng. Vui lòng thử lại.');
      setState(() => _isPlacingOrder = false);
      return;
    }

    // Gửi thông báo
    await _sendOrderNotification(notifProvider, userId, orderId);

    // Xóa giỏ hàng
    await cart.clearCart(userId);

    if (mounted) {
      setState(() => _isPlacingOrder = false);
      _navigateToConfirmation(orderId, cart.total, AppConstants.paymentCOD);
    }
  }

  // ── PayOS Payment ──
  Future<void> _handlePayOSPayment({
    required String userId,
    required String userEmail,
    required CartProvider cart,
    required OrderProvider orderProvider,
    required NotificationProvider notifProvider,
    required String shippingAddress,
  }) async {
    setState(() => _isPlacingOrder = true);

    final orderCode = PayOSService.generateOrderCode();
    final amount = cart.total.round();
    final description = 'MonaShop #${orderCode.toString().substring(orderCode.toString().length - 6)}';

    // Tạo items cho PayOS
    final payosItems = cart.items.map((item) => PayOSItem(
      name: '${item.productName} (${item.size}/${item.color})',
      quantity: item.quantity,
      price: item.price.round(),
    )).toList();

    // Gọi PayOS API
    final payosResponse = await PayOSService.createPaymentRequest(
      orderCode: orderCode,
      amount: amount,
      description: description,
      items: payosItems,
    );

    if (!payosResponse.success) {
      if (mounted) {
        setState(() => _isPlacingOrder = false);
        _showError(payosResponse.errorMessage ?? 'Không thể tạo liên kết thanh toán.');
      }
      return;
    }

    if (!mounted) return;
    setState(() => _isPlacingOrder = false);

    // Hiển thị PayOS Dialog
    final isPaid = await PayOSDialog.show(
      context,
      orderCode: orderCode,
      checkoutUrl: payosResponse.checkoutUrl ?? '',
      qrCodeUrl: payosResponse.qrCodeUrl ?? '',
      amount: amount,
      description: description,
    );

    if (!mounted) return;

    if (isPaid) {
      // Thanh toán thành công → Lưu đơn
      final orderId = await _saveOrder(
        userId: userId,
        userEmail: userEmail,
        cart: cart,
        orderProvider: orderProvider,
        shippingAddress: shippingAddress,
        paymentMethod: AppConstants.paymentPayOS,
        payosOrderCode: orderCode,
      );

      if (orderId == null) {
        _showError('Thanh toán thành công nhưng lưu đơn thất bại. Liên hệ hỗ trợ.');
        return;
      }

      await _sendOrderNotification(notifProvider, userId, orderId, isPaid: true);
      await cart.clearCart(userId);

      if (mounted) {
        _navigateToConfirmation(orderId, cart.total, AppConstants.paymentPayOS);
      }
    } else {
      // Người dùng hủy PayOS
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Đã hủy thanh toán. Đơn hàng chưa được tạo.'),
          backgroundColor: AppColors.surface,
        ));
      }
    }
  }

  // ── Lưu đơn hàng lên Firestore ──
  Future<String?> _saveOrder({
    required String userId,
    required String userEmail,
    required CartProvider cart,
    required OrderProvider orderProvider,
    required String shippingAddress,
    required String paymentMethod,
    int? payosOrderCode,
  }) async {
    final orderItems = cart.items.map((item) => OrderItemSnapshot(
      productId: item.productId,
      productName: item.productName,
      imageUrl: item.imageUrl,
      size: item.size,
      color: item.color,
      price: item.price,
      quantity: item.quantity,
    )).toList();

    final order = OrderModel(
      id: '',
      userId: userId,
      userEmail: userEmail,
      date: DateTime.now(),
      status: AppConstants.statusPending,
      subtotal: cart.subtotal,
      discount: cart.discount,
      vatTax: cart.vatTax,
      shippingFee: cart.shippingFee,
      total: cart.total,
      shippingAddress: shippingAddress,
      paymentMethod: paymentMethod,
      promoCode: cart.promoCode,
      payosOrderCode: payosOrderCode,
      items: orderItems,
    );

    final productProvider = context.read<ProductProvider>();
    final orderId = await orderProvider.placeOrder(order);

    // Trừ tồn kho sản phẩm khi đặt đơn thành công
    if (orderId != null) {
      for (final item in cart.items) {
        final product = productProvider.getProductById(item.productId);
        if (product != null) {
          final newStock = (product.stock - item.quantity).clamp(0, 99999);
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
    }

    return orderId;
  }

  // ── Gửi thông báo ──
  Future<void> _sendOrderNotification(
    NotificationProvider notifProvider,
    String userId,
    String orderId, {
    bool isPaid = false,
  }) async {
    final shortId = orderId.length > 8 ? orderId.substring(0, 8).toUpperCase() : orderId.toUpperCase();
    await notifProvider.addNotification(NotificationModel(
      id: '',
      userId: userId,
      title: '🛍️ Đặt hàng thành công!',
      body: isPaid
          ? 'Đơn hàng #$shortId đã được thanh toán qua PayOS và đang được xử lý.'
          : 'Đơn hàng #$shortId của bạn đang được xử lý. Chúng tôi sẽ liên hệ sớm!',
      type: 'order',
      timestamp: DateTime.now(),
    ));
  }

  void _navigateToConfirmation(String orderId, double total, String paymentMethod) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => OrderConfirmationScreen(
        orderId: orderId,
        totalAmount: total,
        paymentMethod: paymentMethod,
      )),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: AppColors.danger,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text('Thanh Toán', style: AppTextStyles.headlineMedium),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Địa chỉ giao hàng ──
                    _buildSectionTitle('📦 Địa Chỉ Giao Hàng'),
                    const SizedBox(height: 12),
                    _buildTextField(
                      controller: _nameController,
                      label: 'Họ và tên người nhận',
                      icon: Icons.person_outline_rounded,
                      validator: (v) => v == null || v.trim().isEmpty ? 'Vui lòng nhập họ tên' : null,
                    ),
                    const SizedBox(height: 10),
                    _buildTextField(
                      controller: _phoneController,
                      label: 'Số điện thoại',
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Vui lòng nhập số điện thoại';
                        if (v.trim().length < 9) return 'Số điện thoại không hợp lệ';
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    _buildTextField(
                      controller: _addressController,
                      label: 'Địa chỉ chi tiết (số nhà, đường, phường, quận, thành phố)',
                      icon: Icons.location_on_outlined,
                      maxLines: 2,
                      validator: (v) => v == null || v.trim().isEmpty ? 'Vui lòng nhập địa chỉ' : null,
                    ),
                    const SizedBox(height: 10),
                    _buildTextField(
                      controller: _noteController,
                      label: 'Ghi chú cho đơn hàng (tùy chọn)',
                      icon: Icons.note_outlined,
                      maxLines: 2,
                    ),
                    const SizedBox(height: 20),

                    // ── Phương thức thanh toán ──
                    _buildSectionTitle('💳 Phương Thức Thanh Toán'),
                    const SizedBox(height: 12),
                    _buildPaymentOptions(),
                    const SizedBox(height: 20),

                    // ── Tóm tắt đơn hàng ──
                    _buildSectionTitle('🛒 Tóm Tắt Đơn Hàng'),
                    const SizedBox(height: 12),
                    _buildOrderSummary(cart),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),

            // ── Bottom Bar ──
            _buildBottomBar(cart),
          ],
        ),
      ),
    );
  }

  // ── Section Title ──
  Widget _buildSectionTitle(String title) {
    return Text(title, style: AppTextStyles.headlineSmall);
  }

  // ── Text Field ──
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      style: AppTextStyles.bodyLarge,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: AppColors.textMuted, size: 20),
      ),
      validator: validator,
    );
  }

  // ── Payment Options ──
  Widget _buildPaymentOptions() {
    return Column(
      children: [
        _buildPaymentOption(
          value: AppConstants.paymentCOD,
          icon: Icons.local_shipping_outlined,
          title: 'Thanh toán khi nhận hàng (COD)',
          subtitle: 'Trả tiền mặt khi nhận được hàng',
          isRecommended: true,
        ),
        const SizedBox(height: 8),
        _buildPaymentOption(
          value: AppConstants.paymentPayOS,
          icon: Icons.qr_code_2_rounded,
          title: 'PayOS / VietQR',
          subtitle: 'Chuyển khoản ngân hàng qua mã QR – xác nhận tức thì',
          badgeText: 'Nhanh nhất',
        ),
      ],
    );
  }

  Widget _buildPaymentOption({
    required String value,
    required IconData icon,
    required String title,
    required String subtitle,
    bool isRecommended = false,
    String? badgeText,
  }) {
    final isSelected = _paymentMethod == value;
    return GestureDetector(
      onTap: () => setState(() => _paymentMethod = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primarySurface : AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary.withValues(alpha: 0.2) : AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: isSelected ? AppColors.primary : AppColors.textMuted, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(title, style: AppTextStyles.titleMedium.copyWith(
                          color: isSelected ? AppColors.primary : AppColors.textPrimary,
                        )),
                      ),
                      if (badgeText != null) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.accent.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(badgeText, style: AppTextStyles.labelSmall.copyWith(color: AppColors.accent)),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: AppTextStyles.bodySmall),
                ],
              ),
            ),
            Radio<String>(
              value: value,
              groupValue: _paymentMethod,
              onChanged: (v) => setState(() => _paymentMethod = v!),
              activeColor: AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }

  // ── Order Summary ──
  Widget _buildOrderSummary(CartProvider cart) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          // Items list (thu gọn)
          ...cart.items.take(3).map((item) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Text('x${item.quantity}', style: AppTextStyles.labelMedium.copyWith(color: AppColors.primary)),
                const SizedBox(width: 8),
                Expanded(child: Text(
                  '${item.productName} (${item.size}/${item.color})',
                  style: AppTextStyles.bodyMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                )),
                Text('${_formatPrice(item.subtotal)}đ', style: AppTextStyles.labelMedium),
              ],
            ),
          )),
          if (cart.items.length > 3)
            Text('...và ${cart.items.length - 3} sản phẩm khác', style: AppTextStyles.bodySmall),
          const Divider(color: AppColors.border, height: 20),
          _buildSummaryRow('Tạm tính', '${_formatPrice(cart.subtotal)}đ'),
          if (cart.discount > 0)
            _buildSummaryRow('Giảm giá (${cart.promoCode})', '-${_formatPrice(cart.discount)}đ', AppColors.accent),
          _buildSummaryRow('Thuế VAT (10%)', '${_formatPrice(cart.vatTax)}đ'),
          _buildSummaryRow('Vận chuyển', 'Miễn phí', AppColors.accent),
          const Divider(color: AppColors.border, height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Tổng cộng', style: AppTextStyles.headlineSmall),
              Text('${_formatPrice(cart.total)}đ', style: AppTextStyles.priceTag),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, [Color? valueColor]) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTextStyles.bodyMedium),
          Text(value, style: AppTextStyles.labelMedium.copyWith(color: valueColor ?? AppColors.textPrimary)),
        ],
      ),
    );
  }

  // ── Bottom Bar ──
  Widget _buildBottomBar(CartProvider cart) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border, width: 0.5)),
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Tổng thanh toán', style: AppTextStyles.bodySmall),
              Text('${_formatPrice(cart.total)}đ', style: AppTextStyles.priceTag),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: ElevatedButton(
              onPressed: _isPlacingOrder ? null : _placeOrder,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _isPlacingOrder
                  ? const SizedBox(
                      width: 20, height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _paymentMethod == AppConstants.paymentPayOS
                              ? Icons.qr_code_2_rounded
                              : Icons.check_circle_outline_rounded,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _paymentMethod == AppConstants.paymentPayOS
                              ? 'Thanh toán PayOS'
                              : 'Đặt hàng COD',
                          style: AppTextStyles.buttonLarge,
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatPrice(double price) {
    return price.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]}.',
    );
  }
}
