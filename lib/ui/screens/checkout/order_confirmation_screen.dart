import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';

/// Màn hình xác nhận đơn hàng thành công
class OrderConfirmationScreen extends StatefulWidget {
  final String orderId;
  final double totalAmount;
  final String paymentMethod;

  const OrderConfirmationScreen({
    super.key,
    required this.orderId,
    required this.totalAmount,
    required this.paymentMethod,
  });

  @override
  State<OrderConfirmationScreen> createState() => _OrderConfirmationScreenState();
}

class _OrderConfirmationScreenState extends State<OrderConfirmationScreen>
    with TickerProviderStateMixin {
  late AnimationController _checkController;
  late AnimationController _contentController;
  late Animation<double> _checkScale;
  late Animation<double> _checkOpacity;
  late Animation<Offset> _contentSlide;
  late Animation<double> _contentOpacity;

  @override
  void initState() {
    super.initState();

    // Animation cho icon check
    _checkController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _checkScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _checkController, curve: Curves.elasticOut),
    );
    _checkOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _checkController, curve: const Interval(0.0, 0.4)),
    );

    // Animation cho content
    _contentController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _contentSlide = Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(
      CurvedAnimation(parent: _contentController, curve: Curves.easeOut),
    );
    _contentOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(_contentController);

    // Phát animation tuần tự
    Future.delayed(const Duration(milliseconds: 200), () {
      _checkController.forward();
    });
    Future.delayed(const Duration(milliseconds: 700), () {
      if (mounted) _contentController.forward();
    });
  }

  @override
  void dispose() {
    _checkController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async => false, // Không cho phép back
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Spacer(flex: 2),

                // ── Success Icon ──
                AnimatedBuilder(
                  animation: _checkController,
                  builder: (_, __) => Opacity(
                    opacity: _checkOpacity.value,
                    child: Transform.scale(
                      scale: _checkScale.value,
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              AppColors.accent.withValues(alpha: 0.3),
                              AppColors.accent.withValues(alpha: 0.1),
                              Colors.transparent,
                            ],
                          ),
                        ),
                        child: Container(
                          margin: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.accent.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.accent, width: 2),
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            color: AppColors.accent,
                            size: 56,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),

                // ── Nội dung ──
                AnimatedBuilder(
                  animation: _contentController,
                  builder: (_, child) => FadeTransition(
                    opacity: _contentOpacity,
                    child: SlideTransition(
                      position: _contentSlide,
                      child: child,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text('Đặt hàng thành công!', style: AppTextStyles.displayMedium),
                      const SizedBox(height: 12),
                      Text(
                        'Cảm ơn bạn đã mua sắm tại Mona Fashion.\nĐơn hàng của bạn đang được xử lý.',
                        style: AppTextStyles.bodyLarge.copyWith(color: AppColors.textSecondary),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 28),

                      // ── Order Info Card ──
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceCard,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.borderGold),
                        ),
                        child: Column(
                          children: [
                            _buildInfoRow(
                              Icons.receipt_long_outlined,
                              'Mã đơn hàng',
                              '#${widget.orderId.length > 8 ? widget.orderId.substring(0, 8).toUpperCase() : widget.orderId.toUpperCase()}',
                            ),
                            const Divider(color: AppColors.border, height: 20),
                            _buildInfoRow(
                              Icons.payments_outlined,
                              'Tổng thanh toán',
                              '${_formatPrice(widget.totalAmount)}đ',
                              valueColor: AppColors.primary,
                            ),
                            const Divider(color: AppColors.border, height: 20),
                            _buildInfoRow(
                              widget.paymentMethod == 'payos'
                                  ? Icons.qr_code_rounded
                                  : Icons.local_shipping_outlined,
                              'Thanh toán',
                              widget.paymentMethod == 'payos'
                                  ? 'PayOS / VietQR ✅'
                                  : 'Thanh toán khi nhận hàng',
                            ),
                            const Divider(color: AppColors.border, height: 20),
                            _buildInfoRow(
                              Icons.access_time_rounded,
                              'Giao hàng dự kiến',
                              '3-5 ngày làm việc',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // ── Timeline ──
                      _buildOrderTimeline(),
                    ],
                  ),
                ),
                const Spacer(flex: 3),

                // ── Buttons ──
                AnimatedBuilder(
                  animation: _contentController,
                  builder: (_, child) => FadeTransition(
                    opacity: _contentOpacity,
                    child: child,
                  ),
                  child: Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            // Về trang chủ (pop all routes về MainNavigation)
                            Navigator.of(context).popUntil((route) => route.isFirst);
                          },
                          icon: const Icon(Icons.home_rounded),
                          label: Text('Về trang chủ', style: AppTextStyles.buttonLarge),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(context).popUntil((route) => route.isFirst);
                          },
                          icon: const Icon(Icons.receipt_long_outlined, size: 18),
                          label: const Text('Xem đơn hàng của tôi'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textSecondary,
                            side: const BorderSide(color: AppColors.border),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value, {Color? valueColor}) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary, size: 20),
        const SizedBox(width: 12),
        Text(label, style: AppTextStyles.bodyMedium),
        const Spacer(),
        Text(
          value,
          style: AppTextStyles.titleMedium.copyWith(color: valueColor ?? AppColors.textPrimary),
        ),
      ],
    );
  }

  Widget _buildOrderTimeline() {
    final steps = [
      ('Đơn hàng đã đặt', true),
      ('Đang xử lý', true),
      ('Đang giao hàng', false),
      ('Đã giao hàng', false),
    ];

    return Row(
      children: steps.asMap().entries.map((entry) {
        final i = entry.key;
        final step = entry.value;
        final isDone = step.$2;
        final isLast = i == steps.length - 1;

        return Expanded(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    Container(
                      width: 28, height: 28,
                      decoration: BoxDecoration(
                        color: isDone ? AppColors.accent : AppColors.surfaceLight,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isDone ? AppColors.accent : AppColors.border,
                        ),
                      ),
                      child: Icon(
                        isDone ? Icons.check_rounded : Icons.circle_outlined,
                        color: isDone ? Colors.white : AppColors.textMuted,
                        size: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(step.$1,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: isDone ? AppColors.textPrimary : AppColors.textMuted,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    height: 1.5,
                    margin: const EdgeInsets.only(bottom: 24),
                    color: i == 0 ? AppColors.accent : AppColors.border,
                  ),
                ),
            ],
          ),
        );
      }).toList(),
    );
  }

  String _formatPrice(double price) {
    return price.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]}.',
    );
  }
}
