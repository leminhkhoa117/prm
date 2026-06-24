import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/cart_provider.dart';
import '../../../providers/notification_provider.dart';
import '../../../providers/order_provider.dart';
import '../../../providers/wishlist_provider.dart';
import '../wishlist/wishlist_screen.dart';
import '../orders/order_list_screen.dart';
import '../notifications/notifications_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final userName = auth.userFullName;
    final userEmail = auth.user?.email ?? '';
    final orderProvider = context.watch<OrderProvider>();
    final notifProvider = context.watch<NotificationProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text('Hồ Sơ', style: AppTextStyles.headlineMedium),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // ── Avatar & Info ──
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1F1F1F), Color(0xFF2A2110)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderGold.withValues(alpha: 0.5)),
              ),
              child: Row(
                children: [
                  Stack(
                    children: [
                      // Avatar circle
                      GestureDetector(
                        onTap: () => _showAvatarOptions(context, auth),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            CircleAvatar(
                              radius: 34,
                              backgroundColor: AppColors.primarySurface,
                              backgroundImage: auth.avatarUrl != null
                                  ? NetworkImage(auth.avatarUrl!)
                                  : null,
                              child: auth.avatarUrl == null
                                  ? Text(
                                      userName.isNotEmpty
                                          ? userName[0].toUpperCase()
                                          : '?',
                                      style: AppTextStyles.displayMedium
                                          .copyWith(
                                              color: AppColors.primary,
                                              fontSize: 30),
                                    )
                                  : null,
                            ),
                            // Loading overlay khi đang upload
                            if (auth.isUploadingAvatar)
                              Container(
                                width: 68,
                                height: 68,
                                decoration: const BoxDecoration(
                                  color: Colors.black54,
                                  shape: BoxShape.circle,
                                ),
                                child: const Center(
                                  child: SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      // Nút bút chì
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: () => _showAvatarOptions(context, auth),
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: auth.isUploadingAvatar
                                  ? AppColors.textMuted
                                  : AppColors.primary,
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: const Color(0xFF1F1F1F), width: 2),
                            ),
                            child: const Icon(Icons.camera_alt_rounded,
                                size: 12, color: Colors.black),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(userName, style: AppTextStyles.headlineSmall),
                        const SizedBox(height: 4),
                        Text(userEmail, style: AppTextStyles.bodyMedium),
                        if (auth.userPhoneNumber?.isNotEmpty == true) ...[
                          const SizedBox(height: 2),
                          Text(
                            auth.userPhoneNumber!,
                            style: AppTextStyles.bodySmall
                                .copyWith(color: AppColors.textSecondary),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primarySurface,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: AppColors.borderGold.withValues(alpha: 0.5)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.star_rounded,
                                  size: 12, color: AppColors.primary),
                              const SizedBox(width: 4),
                              Text(
                                'Khách hàng thân thiết',
                                style: AppTextStyles.labelSmall
                                    .copyWith(color: AppColors.primary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ── Quick Stats ──
            Row(
              children: [
                _buildStatCard(
                  context,
                  label: 'Đơn hàng',
                  icon: Icons.receipt_long_outlined,
                  value: orderProvider.orders.isEmpty
                      ? null
                      : orderProvider.orders.length.toString(),
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const OrderListScreen())),
                ),
                const SizedBox(width: 12),
                _buildStatCard(
                  context,
                  label: 'Yêu thích',
                  icon: Icons.favorite_outline_rounded,
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const WishlistScreen())),
                ),
                const SizedBox(width: 12),
                _buildStatCard(
                  context,
                  label: 'Thông báo',
                  icon: Icons.notifications_outlined,
                  value: notifProvider.unreadCount > 0
                      ? notifProvider.unreadCount.toString()
                      : null,
                  valueColor: AppColors.primary,
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const NotificationsScreen())),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // ── Address Card ──
            if (auth.userAddress?.isNotEmpty == true)
              GestureDetector(
                onTap: () => _showEditAddressDialog(context, auth),
                child: Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceCard,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          color: AppColors.primary, size: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Địa chỉ giao hàng',
                                style: AppTextStyles.labelMedium),
                            const SizedBox(height: 2),
                            Text(auth.userAddress!,
                                style: AppTextStyles.bodyMedium,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded,
                          color: AppColors.textMuted, size: 16),
                    ],
                  ),
                ),
              ),

            // ── Menu Items ──
            _buildMenuSection('Tài khoản', [
              _buildMenuItem(
                context,
                Icons.person_outline_rounded,
                'Chỉnh sửa hồ sơ',
                () => _showEditProfileDialog(context, auth),
              ),
              _buildMenuItem(
                context,
                Icons.location_on_outlined,
                'Địa chỉ giao hàng',
                () => _showEditAddressDialog(context, auth),
              ),
              _buildMenuItem(
                context,
                Icons.lock_outline_rounded,
                'Đổi mật khẩu',
                () => _showChangePasswordDialog(context),
              ),
            ]),
            const SizedBox(height: 12),
            _buildMenuSection('Mua sắm', [
              _buildMenuItem(
                context,
                Icons.favorite_outline_rounded,
                'Danh sách yêu thích',
                () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const WishlistScreen())),
              ),
              _buildMenuItem(
                context,
                Icons.receipt_long_outlined,
                'Lịch sử đơn hàng',
                () => Navigator.push(context,
                    MaterialPageRoute(
                        builder: (_) => const OrderListScreen())),
              ),
              _buildMenuItem(
                context,
                Icons.card_giftcard_outlined,
                'Mã khuyến mãi của tôi',
                () => _showPromoCodes(context),
              ),
            ]),
            const SizedBox(height: 12),
            _buildMenuSection('Hỗ trợ', [
              _buildMenuItem(
                context,
                Icons.help_outline_rounded,
                'Trung tâm hỗ trợ',
                () => _showSupportCenter(context),
              ),
              _buildMenuItem(
                context,
                Icons.policy_outlined,
                'Chính sách & Điều khoản',
                () => _showPrivacyPolicy(context),
              ),
              _buildMenuItem(
                context,
                Icons.star_outline_rounded,
                'Đánh giá ứng dụng',
                () => _showRateApp(context),
              ),
            ]),
            const SizedBox(height: 24),

            // ── Logout Button ──
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _confirmLogout(context),
                icon: const Icon(Icons.logout_rounded, color: AppColors.danger),
                label: Text(
                  'Đăng Xuất',
                  style: AppTextStyles.buttonMedium
                      .copyWith(color: AppColors.danger),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.danger),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text('Mona Fashion v1.0.0', style: AppTextStyles.labelSmall),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────
  // WIDGET BUILDERS
  // ─────────────────────────────────────────────────────────

  Widget _buildStatCard(
    BuildContext context, {
    required String label,
    required IconData icon,
    String? value,
    Color? valueColor,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              Icon(icon, color: AppColors.primary, size: 22),
              const SizedBox(height: 5),
              if (value != null)
                Text(
                  value,
                  style: AppTextStyles.titleLarge.copyWith(
                    color: valueColor ?? AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              Text(
                label,
                style: AppTextStyles.labelSmall
                    .copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuSection(String title, List<Widget> items) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(title, style: AppTextStyles.titleSmall),
          ),
          ...items,
        ],
      ),
    );
  }

  Widget _buildMenuItem(
    BuildContext context,
    IconData icon,
    String title,
    VoidCallback? onTap, {
    Color? trailingColor,
    Widget? trailing,
  }) {
    return InkWell(
      onTap: onTap ?? () {},
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Icon(icon, color: AppColors.textSecondary, size: 20),
            const SizedBox(width: 14),
            Expanded(child: Text(title, style: AppTextStyles.titleMedium)),
            trailing ??
                Icon(Icons.chevron_right_rounded,
                    color: trailingColor ?? AppColors.textMuted, size: 18),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────
  // DIALOGS & SHEETS
  // ─────────────────────────────────────────────────────────

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Đăng xuất?', style: AppTextStyles.headlineMedium),
        content: Text(
          'Bạn có chắc chắn muốn đăng xuất khỏi tài khoản?',
          style: AppTextStyles.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Hủy',
                style: AppTextStyles.buttonMedium
                    .copyWith(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.read<NotificationProvider>().stopListening();
              context.read<CartProvider>().stopListening();
              context.read<WishlistProvider>().clearLocal();
              context.read<AuthProvider>().signOut();
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.danger, foregroundColor: Colors.white),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
  }

  void _showEditProfileDialog(BuildContext context, AuthProvider auth) {
    final nameController = TextEditingController(text: auth.userFullName);
    final phoneController = TextEditingController(text: auth.userPhoneNumber);
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Chỉnh sửa hồ sơ', style: AppTextStyles.headlineSmall),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                style: AppTextStyles.bodyLarge,
                decoration: const InputDecoration(
                  labelText: 'Họ và tên',
                  prefixIcon: Icon(Icons.person_outline_rounded,
                      color: AppColors.textMuted, size: 20),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneController,
                style: AppTextStyles.bodyLarge,
                decoration: const InputDecoration(
                  labelText: 'Số điện thoại',
                  prefixIcon: Icon(Icons.phone_outlined,
                      color: AppColors.textMuted, size: 20),
                ),
                keyboardType: TextInputType.phone,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      setDialogState(() => isSaving = true);
                      final success = await auth.updateProfile(
                        fullName: nameController.text.trim(),
                        phoneNumber: phoneController.text.trim(),
                      );
                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          _snackBar(
                            success ? 'Cập nhật thành công! ✓' : 'Cập nhật thất bại',
                            success ? AppColors.accent : AppColors.danger,
                          ),
                        );
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.black))
                  : const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditAddressDialog(BuildContext context, AuthProvider auth) {
    final addressController = TextEditingController(text: auth.userAddress);
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Địa chỉ giao hàng', style: AppTextStyles.headlineSmall),
          content: TextField(
            controller: addressController,
            maxLines: 3,
            style: AppTextStyles.bodyLarge,
            decoration: const InputDecoration(
              labelText: 'Địa chỉ chi tiết',
              hintText: 'Số nhà, đường, phường, quận, TP...',
              prefixIcon: Padding(
                padding: EdgeInsets.only(bottom: 40),
                child: Icon(Icons.location_on_outlined,
                    color: AppColors.textMuted, size: 20),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      setDialogState(() => isSaving = true);
                      final success = await auth.updateProfile(
                        address: addressController.text.trim(),
                      );
                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          _snackBar(
                            success ? 'Địa chỉ đã cập nhật! ✓' : 'Cập nhật thất bại',
                            success ? AppColors.accent : AppColors.danger,
                          ),
                        );
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.black))
                  : const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
  }

  void _showChangePasswordDialog(BuildContext context) {
    final currentPassCtrl = TextEditingController();
    final newPassCtrl = TextEditingController();
    final confirmPassCtrl = TextEditingController();
    bool obscureCurrent = true;
    bool obscureNew = true;
    bool obscureConfirm = true;
    bool isSaving = false;
    String? errorText;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Đổi mật khẩu', style: AppTextStyles.headlineSmall),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (errorText != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: AppColors.danger.withValues(alpha: 0.3)),
                  ),
                  child: Text(errorText!,
                      style: AppTextStyles.bodySmall
                          .copyWith(color: AppColors.danger)),
                ),
              TextField(
                controller: currentPassCtrl,
                obscureText: obscureCurrent,
                style: AppTextStyles.bodyLarge,
                decoration: InputDecoration(
                  labelText: 'Mật khẩu hiện tại',
                  prefixIcon: const Icon(Icons.lock_outline_rounded,
                      color: AppColors.textMuted, size: 20),
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscureCurrent
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: AppColors.textMuted,
                      size: 20,
                    ),
                    onPressed: () =>
                        setDialogState(() => obscureCurrent = !obscureCurrent),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: newPassCtrl,
                obscureText: obscureNew,
                style: AppTextStyles.bodyLarge,
                decoration: InputDecoration(
                  labelText: 'Mật khẩu mới',
                  prefixIcon: const Icon(Icons.lock_person_outlined,
                      color: AppColors.textMuted, size: 20),
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscureNew
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: AppColors.textMuted,
                      size: 20,
                    ),
                    onPressed: () =>
                        setDialogState(() => obscureNew = !obscureNew),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: confirmPassCtrl,
                obscureText: obscureConfirm,
                style: AppTextStyles.bodyLarge,
                decoration: InputDecoration(
                  labelText: 'Xác nhận mật khẩu mới',
                  prefixIcon: const Icon(Icons.lock_reset_outlined,
                      color: AppColors.textMuted, size: 20),
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscureConfirm
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: AppColors.textMuted,
                      size: 20,
                    ),
                    onPressed: () =>
                        setDialogState(() => obscureConfirm = !obscureConfirm),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      // Validate
                      if (newPassCtrl.text.length < 6) {
                        setDialogState(() =>
                            errorText = 'Mật khẩu mới phải có ít nhất 6 ký tự');
                        return;
                      }
                      if (newPassCtrl.text != confirmPassCtrl.text) {
                        setDialogState(
                            () => errorText = 'Mật khẩu xác nhận không khớp');
                        return;
                      }

                      setDialogState(() {
                        isSaving = true;
                        errorText = null;
                      });

                      try {
                        final user = FirebaseAuth.instance.currentUser;
                        if (user == null || user.email == null) throw Exception();

                        // Re-authenticate trước khi đổi mật khẩu
                        final credential = EmailAuthProvider.credential(
                          email: user.email!,
                          password: currentPassCtrl.text,
                        );
                        await user.reauthenticateWithCredential(credential);
                        await user.updatePassword(newPassCtrl.text);

                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            _snackBar(
                                'Đổi mật khẩu thành công! ✓', AppColors.accent),
                          );
                        }
                      } on FirebaseAuthException catch (e) {
                        String msg = 'Đổi mật khẩu thất bại';
                        if (e.code == 'wrong-password') {
                          msg = 'Mật khẩu hiện tại không đúng';
                        } else if (e.code == 'weak-password') {
                          msg = 'Mật khẩu mới quá yếu';
                        } else if (e.code == 'requires-recent-login') {
                          msg = 'Phiên đăng nhập hết hạn, vui lòng đăng nhập lại';
                        }
                        setDialogState(() {
                          errorText = msg;
                          isSaving = false;
                        });
                      } catch (_) {
                        setDialogState(() {
                          errorText = 'Mật khẩu hiện tại không đúng';
                          isSaving = false;
                        });
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.black))
                  : const Text('Đổi mật khẩu'),
            ),
          ],
        ),
      ),
    );
  }

  void _showPromoCodes(BuildContext context) {
    final codes = [
      {
        'code': 'WELCOME20',
        'desc': 'Giảm 20% cho đơn hàng đầu tiên',
        'discount': '20%',
        'color': AppColors.primary,
        'icon': Icons.celebration_outlined,
      },
      {
        'code': 'MONA10',
        'desc': 'Giảm 10% cho tất cả sản phẩm',
        'discount': '10%',
        'color': AppColors.accent,
        'icon': Icons.local_offer_outlined,
      },
      {
        'code': 'FASHION15',
        'desc': 'Giảm 15% – Áp dụng mọi đơn hàng',
        'discount': '15%',
        'color': AppColors.info,
        'icon': Icons.style_outlined,
      },
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
            Row(
              children: [
                const Icon(Icons.card_giftcard_outlined,
                    color: AppColors.primary),
                const SizedBox(width: 10),
                Text('Mã khuyến mãi của tôi',
                    style: AppTextStyles.headlineSmall),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Nhấn vào mã để sao chép và dùng khi thanh toán',
              style: AppTextStyles.bodySmall,
            ),
            const SizedBox(height: 16),
            ...codes.map((c) => _buildPromoCard(context, c)),
          ],
        ),
      ),
    );
  }

  Widget _buildPromoCard(BuildContext context, Map<String, dynamic> c) {
    return GestureDetector(
      onTap: () {
        Clipboard.setData(ClipboardData(text: c['code'] as String));
        ScaffoldMessenger.of(context).showSnackBar(
          _snackBar('Đã sao chép mã ${c['code']}! ✓', AppColors.accent),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            // Discount badge
            Container(
              width: 70,
              height: 72,
              decoration: BoxDecoration(
                color: (c['color'] as Color).withValues(alpha: 0.12),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(14),
                  bottomLeft: Radius.circular(14),
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(c['icon'] as IconData,
                      color: c['color'] as Color, size: 20),
                  const SizedBox(height: 4),
                  Text(
                    c['discount'] as String,
                    style: AppTextStyles.headlineSmall
                        .copyWith(color: c['color'] as Color, fontSize: 18),
                  ),
                ],
              ),
            ),
            // Dashed divider
            Container(
              width: 1,
              height: 50,
              margin: const EdgeInsets.symmetric(horizontal: 12),
              color: AppColors.border,
            ),
            // Code & desc
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c['code'] as String,
                    style: AppTextStyles.titleLarge.copyWith(
                      color: AppColors.primary,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(c['desc'] as String, style: AppTextStyles.bodySmall),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(right: 14),
              child: Icon(Icons.copy_outlined,
                  color: AppColors.textMuted, size: 18),
            ),
          ],
        ),
      ),
    );
  }

  void _showSupportCenter(BuildContext context) {
    const faqs = [
      {
        'q': 'Làm sao để theo dõi đơn hàng?',
        'a':
            'Vào mục "Lịch sử đơn hàng" trong Hồ Sơ để xem trạng thái đơn hàng của bạn theo thời gian thực.',
      },
      {
        'q': 'Chính sách đổi trả hàng?',
        'a':
            'Mona Fashion hỗ trợ đổi trả trong vòng 7 ngày kể từ ngày nhận hàng nếu sản phẩm có lỗi từ nhà sản xuất.',
      },
      {
        'q': 'Phí vận chuyển được tính như thế nào?',
        'a':
            'Hiện tại Mona Fashion miễn phí vận chuyển cho tất cả đơn hàng trên toàn quốc.',
      },
      {
        'q': 'Làm sao để dùng mã giảm giá?',
        'a':
            'Nhập mã khuyến mãi tại bước thanh toán trong phần "Mã giảm giá". Mỗi đơn chỉ áp dụng 1 mã.',
      },
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.4,
        maxChildSize: 0.92,
        expand: false,
        builder: (_, scrollController) => SingleChildScrollView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
              Row(
                children: [
                  const Icon(Icons.help_outline_rounded,
                      color: AppColors.primary),
                  const SizedBox(width: 10),
                  Text('Trung tâm hỗ trợ',
                      style: AppTextStyles.headlineSmall),
                ],
              ),
              const SizedBox(height: 20),
              // Contact cards
              Row(
                children: [
                  _buildContactCard(
                    Icons.phone_outlined,
                    'Hotline',
                    '1800 1234',
                    AppColors.accent,
                    () => launchUrl(Uri.parse('tel:18001234')),
                  ),
                  const SizedBox(width: 12),
                  _buildContactCard(
                    Icons.email_outlined,
                    'Email',
                    'support@mona.vn',
                    AppColors.info,
                    () => launchUrl(
                        Uri.parse('mailto:support@mona.vn')),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text('Câu hỏi thường gặp', style: AppTextStyles.headlineSmall),
              const SizedBox(height: 12),
              ...faqs.map((faq) => _buildFaqItem(
                    faq['q'] as String,
                    faq['a'] as String,
                  )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContactCard(
    IconData icon,
    String label,
    String value,
    Color color,
    VoidCallback onTap,
  ) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: 0.25)),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 6),
              Text(label, style: AppTextStyles.labelMedium),
              const SizedBox(height: 2),
              Text(value,
                  style: AppTextStyles.bodySmall
                      .copyWith(color: AppColors.textPrimary),
                  textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFaqItem(String question, String answer) {
    return Theme(
      data: ThemeData(
        dividerColor: Colors.transparent,
        splashColor: AppColors.primarySurface,
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: ExpansionTile(
          tilePadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          iconColor: AppColors.primary,
          collapsedIconColor: AppColors.textMuted,
          title: Text(question, style: AppTextStyles.titleMedium),
          children: [
            Padding(
              padding:
                  const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Text(answer,
                  style: AppTextStyles.bodyMedium
                      .copyWith(height: 1.6)),
            ),
          ],
        ),
      ),
    );
  }

  void _showPrivacyPolicy(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.75,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        expand: false,
        builder: (_, scrollController) => SingleChildScrollView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
              Row(
                children: [
                  const Icon(Icons.policy_outlined, color: AppColors.primary),
                  const SizedBox(width: 10),
                  Text('Chính sách & Điều khoản',
                      style: AppTextStyles.headlineSmall),
                ],
              ),
              const SizedBox(height: 20),
              ...[
                (
                  '1. Điều khoản sử dụng',
                  'Bằng cách sử dụng ứng dụng Mona Fashion, bạn đồng ý tuân theo các điều khoản và điều kiện này. Chúng tôi có quyền thay đổi điều khoản bất cứ lúc nào mà không cần thông báo trước.'
                ),
                (
                  '2. Chính sách bảo mật',
                  'Mona Fashion cam kết bảo mật thông tin cá nhân của bạn. Chúng tôi không bán hoặc chia sẻ thông tin cá nhân với bên thứ ba nếu không có sự đồng ý của bạn.'
                ),
                (
                  '3. Chính sách đổi trả',
                  'Sản phẩm được đổi trả trong vòng 7 ngày kể từ ngày nhận hàng nếu có lỗi từ nhà sản xuất. Sản phẩm phải còn nguyên vẹn, chưa qua sử dụng và có đầy đủ nhãn mác.'
                ),
                (
                  '4. Thanh toán & Bảo mật',
                  'Tất cả giao dịch thanh toán được mã hóa và bảo mật. Mona Fashion không lưu trữ thông tin thẻ ngân hàng của bạn.'
                ),
                (
                  '5. Quyền sở hữu trí tuệ',
                  'Toàn bộ nội dung, hình ảnh và thương hiệu trên ứng dụng thuộc về Mona Fashion. Nghiêm cấm sao chép hoặc sử dụng thương mại mà không có sự cho phép.'
                ),
              ].map((section) => _buildPolicySection(section.$1, section.$2)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPolicySection(String title, String content) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: AppTextStyles.titleMedium
                  .copyWith(color: AppColors.primary)),
          const SizedBox(height: 8),
          Text(content,
              style:
                  AppTextStyles.bodyMedium.copyWith(height: 1.6)),
        ],
      ),
    );
  }

  void _showRateApp(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                gradient: AppColors.goldGradient,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.star_rounded,
                  color: Colors.black, size: 40),
            ),
            const SizedBox(height: 16),
            Text('Bạn thấy Mona Fashion thế nào?',
                style: AppTextStyles.headlineSmall,
                textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              'Đánh giá 5 sao giúp chúng tôi cải thiện ứng dụng và phục vụ bạn tốt hơn! ❤️',
              style: AppTextStyles.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Để sau',
                style: AppTextStyles.buttonMedium
                    .copyWith(color: AppColors.textSecondary)),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              Navigator.pop(ctx);
              // Mở Play Store / App Store
              final uri = Uri.parse(
                  'https://play.google.com/store/apps/details?id=com.monafashion.app');
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri,
                    mode: LaunchMode.externalApplication);
              }
            },
            icon: const Icon(Icons.star_rounded, size: 18),
            label: const Text('Đánh giá ngay'),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────
  // AVATAR UPLOAD
  // ─────────────────────────────────────────────────────────

  void _showAvatarOptions(BuildContext context, AuthProvider auth) {
    if (auth.isUploadingAvatar) return; // Đang upload thì không cho mở

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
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
              // Preview avatar hiện tại
              Center(
                child: CircleAvatar(
                  radius: 44,
                  backgroundColor: AppColors.primarySurface,
                  backgroundImage: auth.avatarUrl != null
                      ? NetworkImage(auth.avatarUrl!)
                      : null,
                  child: auth.avatarUrl == null
                      ? Text(
                          auth.userFullName.isNotEmpty
                              ? auth.userFullName[0].toUpperCase()
                              : '?',
                          style: AppTextStyles.displayMedium.copyWith(
                              color: AppColors.primary, fontSize: 36),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 8),
              Text('Ảnh đại diện', style: AppTextStyles.headlineSmall),
              const SizedBox(height: 4),
              Text(
                'Chọn ảnh từ thư viện hoặc chụp ảnh mới',
                style: AppTextStyles.bodySmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              // Option: Chụp ảnh
              _buildAvatarOption(
                icon: Icons.camera_alt_outlined,
                label: 'Chụp ảnh mới',
                color: AppColors.primary,
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAndUploadImage(context, auth, ImageSource.camera);
                },
              ),
              const SizedBox(height: 10),
              // Option: Chọn từ thư viện
              _buildAvatarOption(
                icon: Icons.photo_library_outlined,
                label: 'Chọn từ thư viện',
                color: AppColors.info,
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAndUploadImage(context, auth, ImageSource.gallery);
                },
              ),
              // Option: Xóa ảnh (chỉ hiện khi đã có ảnh)
              if (auth.avatarUrl != null) ...[
                const SizedBox(height: 10),
                _buildAvatarOption(
                  icon: Icons.delete_outline_rounded,
                  label: 'Xóa ảnh đại diện',
                  color: AppColors.danger,
                  onTap: () async {
                    Navigator.pop(ctx);
                    final messenger = ScaffoldMessenger.of(context);
                    final success = await auth.removeAvatar();
                    if (success) {
                      messenger.showSnackBar(
                        _snackBar('Đã xóa ảnh đại diện', AppColors.textSecondary),
                      );
                    }
                  },
                ),
              ],
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarOption({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 14),
            Text(label,
                style: AppTextStyles.titleMedium.copyWith(color: color)),
            const Spacer(),
            Icon(Icons.chevron_right_rounded, color: color.withValues(alpha: 0.5), size: 18),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAndUploadImage(
      BuildContext context, AuthProvider auth, ImageSource source) async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );

      if (pickedFile == null) return; // Người dùng hủy

      final imageFile = File(pickedFile.path);
      // ignore: use_build_context_synchronously
      final messenger = ScaffoldMessenger.of(context);

      // Upload lên Firebase Storage
      final success = await auth.uploadAvatar(imageFile);

      if (success) {
        messenger.showSnackBar(
          _snackBar('Cập nhật ảnh đại diện thành công! ✓', AppColors.accent),
        );
      } else {
        messenger.showSnackBar(
          _snackBar('Upload ảnh thất bại, vui lòng thử lại', AppColors.danger),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          _snackBar('Lỗi: ${e.toString()}', AppColors.danger),
        );
      }
    }
  }

  // ─────────────────────────────────────────────────────────
  // HELPERS
  // ─────────────────────────────────────────────────────────

  SnackBar _snackBar(String message, Color color) {
    return SnackBar(
      content: Text(message,
          style: AppTextStyles.bodyMedium
              .copyWith(color: AppColors.textPrimary)),
      backgroundColor: AppColors.surfaceCard,
      behavior: SnackBarBehavior.floating,
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      duration: const Duration(seconds: 2),
    );
  }
}
