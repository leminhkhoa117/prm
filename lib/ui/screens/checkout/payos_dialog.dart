import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../data/services/payos_service.dart';

/// Dialog hiển thị QR Code PayOS và tự động polling trạng thái thanh toán.
/// Trả về `true` nếu thanh toán thành công, `false` nếu hủy hoặc thất bại.
class PayOSDialog extends StatefulWidget {
  final int orderCode;
  final String checkoutUrl;
  final String qrCodeUrl;
  final int amount;
  final String description;

  const PayOSDialog({
    super.key,
    required this.orderCode,
    required this.checkoutUrl,
    required this.qrCodeUrl,
    required this.amount,
    required this.description,
  });

  /// Hiện dialog và trả về kết quả
  static Future<bool> show(
    BuildContext context, {
    required int orderCode,
    required String checkoutUrl,
    required String qrCodeUrl,
    required int amount,
    required String description,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black87,
      builder: (_) => PayOSDialog(
        orderCode: orderCode,
        checkoutUrl: checkoutUrl,
        qrCodeUrl: qrCodeUrl,
        amount: amount,
        description: description,
      ),
    );
    return result ?? false;
  }

  @override
  State<PayOSDialog> createState() => _PayOSDialogState();
}

class _PayOSDialogState extends State<PayOSDialog> with TickerProviderStateMixin {
  Timer? _pollingTimer;
  Timer? _countdownTimer;
  int _remainingSeconds = 900; // 15 phút
  bool _isPaid = false;
  bool _isCancelling = false;
  String _statusMessage = 'Đang chờ thanh toán...';
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  // QR image URL từ QRServer (fallback nếu PayOS không trả về QR URL)
  String get _qrImageUrl {
    if (widget.qrCodeUrl.isNotEmpty) {
      // Dùng QRServer API để render QR từ nội dung
      final encoded = Uri.encodeComponent(widget.qrCodeUrl);
      return 'https://api.qrserver.com/v1/create-qr-code/?size=280x280&data=$encoded&bgcolor=1A1A1A&color=C9A84C&margin=2';
    }
    final encoded = Uri.encodeComponent(widget.checkoutUrl);
    return 'https://api.qrserver.com/v1/create-qr-code/?size=280x280&data=$encoded&bgcolor=1A1A1A&color=C9A84C&margin=2';
  }

  @override
  void initState() {
    super.initState();

    // Pulse animation cho trạng thái chờ
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Bắt đầu countdown
    _startCountdown();

    // Bắt đầu polling sau 3 giây
    Future.delayed(const Duration(seconds: 3), _startPolling);
  }

  void _startCountdown() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) { timer.cancel(); return; }
      setState(() {
        if (_remainingSeconds > 0) {
          _remainingSeconds--;
        } else {
          _countdownTimer?.cancel();
          _pollingTimer?.cancel();
          Navigator.of(context).pop(false);
        }
      });
    });
  }

  void _startPolling() {
    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
      if (!mounted) return;
      final status = await PayOSService.checkPaymentStatus(widget.orderCode);

      if (!mounted) return;

      if (status.isPaid) {
        _pollingTimer?.cancel();
        _countdownTimer?.cancel();
        _pulseController.stop();
        setState(() {
          _isPaid = true;
          _statusMessage = 'Thanh toán thành công! ✅';
        });
        await Future.delayed(const Duration(milliseconds: 1500));
        if (mounted) Navigator.of(context).pop(true);
      } else if (status.isCancelled) {
        _pollingTimer?.cancel();
        _countdownTimer?.cancel();
        if (mounted) Navigator.of(context).pop(false);
      }
    });
  }

  Future<void> _cancelPayment() async {
    setState(() => _isCancelling = true);
    await PayOSService.cancelPayment(widget.orderCode);
    if (mounted) Navigator.of(context).pop(false);
  }

  Future<void> _openInBrowser() async {
    final uri = Uri.parse(widget.checkoutUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  String get _formattedCountdown {
    final minutes = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _countdownTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.15),
              blurRadius: 30,
              spreadRadius: 5,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Header ──
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                gradient: AppColors.goldGradient,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  Text('MONA', style: AppTextStyles.brandNameSmall.copyWith(color: Colors.black)),
                  const SizedBox(height: 2),
                  Text('Thanh toán qua VietQR', style: AppTextStyles.labelMedium.copyWith(color: Colors.black87)),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  // ── Amount ──
                  Text(
                    '${_formatPrice(widget.amount.toDouble())}đ',
                    style: AppTextStyles.priceTagLarge.copyWith(fontSize: 28),
                  ),
                  const SizedBox(height: 4),
                  Text(widget.description, style: AppTextStyles.bodyMedium),
                  const SizedBox(height: 16),

                  // ── QR Code ──
                  AnimatedBuilder(
                    animation: _pulseAnimation,
                    builder: (_, child) => Transform.scale(
                      scale: _isPaid ? 1.0 : _pulseAnimation.value,
                      child: child,
                    ),
                    child: Container(
                      width: 240,
                      height: 240,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceCard,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _isPaid ? AppColors.accent : AppColors.borderGold,
                          width: 2,
                        ),
                      ),
                      child: _isPaid
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.check_circle_rounded, color: AppColors.accent, size: 80),
                                const SizedBox(height: 8),
                                Text('Thanh toán thành công!',
                                  style: AppTextStyles.headlineSmall.copyWith(color: AppColors.accent)),
                              ],
                            )
                          : ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Image.network(
                                _qrImageUrl,
                                width: 240,
                                height: 240,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.qr_code_2_rounded, color: AppColors.primary, size: 60),
                                      const SizedBox(height: 8),
                                      Text('QR không tải được', style: AppTextStyles.bodyMedium),
                                      const SizedBox(height: 4),
                                      Text('Nhấn "Mở trình duyệt" để thanh toán',
                                        style: AppTextStyles.bodySmall, textAlign: TextAlign.center),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // ── Status & Countdown ──
                  if (!_isPaid) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(
                          width: 14, height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(_statusMessage, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.primary)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.timer_outlined, color: AppColors.textMuted, size: 14),
                        const SizedBox(width: 4),
                        Text('Hết hạn sau: ', style: AppTextStyles.bodySmall),
                        Text(
                          _formattedCountdown,
                          style: AppTextStyles.labelMedium.copyWith(
                            color: _remainingSeconds < 60 ? AppColors.danger : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Mã đơn: #${widget.orderCode}',
                      style: AppTextStyles.labelSmall.copyWith(color: AppColors.textMuted),
                    ),
                  ],
                  const SizedBox(height: 16),

                  // ── Action Buttons ──
                  if (!_isPaid) ...[
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _openInBrowser,
                        icon: const Icon(Icons.open_in_browser_rounded, size: 18),
                        label: const Text('Mở trình duyệt thanh toán'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: _isCancelling ? null : _cancelPayment,
                        child: _isCancelling
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                            : Text(
                                'Hủy thanh toán',
                                style: AppTextStyles.labelMedium.copyWith(color: AppColors.textMuted),
                              ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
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
