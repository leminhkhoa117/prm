import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../providers/auth_provider.dart';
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
                color: AppColors.surfaceCard,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: AppColors.primarySurface,
                    child: Text(
                      userName.isNotEmpty ? userName[0].toUpperCase() : '?',
                      style: AppTextStyles.displayMedium.copyWith(color: AppColors.primary, fontSize: 28),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(userName, style: AppTextStyles.headlineSmall),
                        const SizedBox(height: 4),
                        Text(userEmail, style: AppTextStyles.bodyMedium),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primarySurface,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text('Khách hàng thân thiết', style: AppTextStyles.labelSmall.copyWith(color: AppColors.primary)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── Quick Stats ──
            Row(
              children: [
                _buildStatCard(context, 'Đơn hàng', Icons.receipt_long_outlined, () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const OrderListScreen()));
                }),
                const SizedBox(width: 12),
                _buildStatCard(context, 'Yêu thích', Icons.favorite_outline_rounded, () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const WishlistScreen()));
                }),
                const SizedBox(width: 12),
                _buildStatCard(context, 'Thông báo', Icons.notifications_outlined, () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen()));
                }),
              ],
            ),
            const SizedBox(height: 24),

            // ── Menu Items ──
            _buildMenuSection('Tài khoản', [
              _buildMenuItem(context, Icons.person_outline_rounded, 'Chỉnh sửa hồ sơ', null),
              _buildMenuItem(context, Icons.location_on_outlined, 'Địa chỉ giao hàng', null),
              _buildMenuItem(context, Icons.lock_outline_rounded, 'Đổi mật khẩu', null),
            ]),
            const SizedBox(height: 12),
            _buildMenuSection('Mua sắm', [
              _buildMenuItem(context, Icons.favorite_outline_rounded, 'Danh sách yêu thích', () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const WishlistScreen()));
              }),
              _buildMenuItem(context, Icons.receipt_long_outlined, 'Lịch sử đơn hàng', () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const OrderListScreen()));
              }),
              _buildMenuItem(context, Icons.card_giftcard_outlined, 'Mã khuyến mãi của tôi', null),
            ]),
            const SizedBox(height: 12),
            _buildMenuSection('Hỗ trợ', [
              _buildMenuItem(context, Icons.help_outline_rounded, 'Trung tâm hỗ trợ', null),
              _buildMenuItem(context, Icons.policy_outlined, 'Chính sách & Điều khoản', null),
              _buildMenuItem(context, Icons.star_outline_rounded, 'Đánh giá ứng dụng', null),
            ]),
            const SizedBox(height: 24),

            // ── Logout Button ──
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _confirmLogout(context),
                icon: const Icon(Icons.logout_rounded, color: AppColors.danger),
                label: Text('Đăng Xuất', style: AppTextStyles.buttonMedium.copyWith(color: AppColors.danger)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.danger),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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

  Widget _buildStatCard(BuildContext context, String label, IconData icon, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              Icon(icon, color: AppColors.primary, size: 24),
              const SizedBox(height: 6),
              Text(label, style: AppTextStyles.labelSmall.copyWith(color: AppColors.textSecondary)),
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

  Widget _buildMenuItem(BuildContext context, IconData icon, String title, VoidCallback? onTap) {
    return InkWell(
      onTap: onTap ?? () {},
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(icon, color: AppColors.textSecondary, size: 20),
            const SizedBox(width: 14),
            Expanded(child: Text(title, style: AppTextStyles.titleMedium)),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted, size: 18),
          ],
        ),
      ),
    );
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Đăng xuất?', style: AppTextStyles.headlineMedium),
        content: Text('Bạn có chắc chắn muốn đăng xuất khỏi tài khoản?', style: AppTextStyles.bodyMedium),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Hủy', style: AppTextStyles.buttonMedium.copyWith(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.read<AuthProvider>().signOut();
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger, foregroundColor: Colors.white),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
  }
}
