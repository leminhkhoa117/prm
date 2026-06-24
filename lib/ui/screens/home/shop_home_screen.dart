import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:badges/badges.dart' as badges;
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/product_provider.dart';
import '../../../providers/notification_provider.dart';
import '../../../providers/wishlist_provider.dart';
import '../../../data/models/product_model.dart';
import '../product/product_list_screen.dart';
import '../product/product_detail_screen.dart';
import '../notifications/notifications_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _bannerIndex = 0;

  // Banner data (dùng URL hình ảnh thời trang Unsplash)
  final List<Map<String, String>> _banners = [
    {
      'image': 'https://images.unsplash.com/photo-1490481651871-ab68de25d43d?w=800',
      'title': 'BST Hè 2025',
      'subtitle': 'Phong cách mới – Đẳng cấp mới',
      'category': '',
    },
    {
      'image': 'https://images.unsplash.com/photo-1469334031218-e382a71b716b?w=800',
      'title': 'Ưu đãi lên đến 30%',
      'subtitle': 'Hàng ngàn sản phẩm thời trang',
      'category': 'ao',
    },
    {
      'image': 'https://images.unsplash.com/photo-1558769132-cb1aea458c5e?w=800',
      'title': 'Phụ Kiện Trendy',
      'subtitle': 'Tô điểm phong cách của bạn',
      'category': 'phu_kien',
    },
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProductProvider>().fetchProducts();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final productProvider = context.watch<ProductProvider>();
    final firstName = auth.userFullName.split(' ').last;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          // ── App Bar ──
          SliverAppBar(
            expandedHeight: 0,
            floating: true,
            snap: true,
            backgroundColor: AppColors.background,
            elevation: 0,
            title: Row(
              children: [
                Text('MONA', style: AppTextStyles.brandNameSmall),
                const Spacer(),
                // Search Icon
                IconButton(
                  icon: const Icon(Icons.search_rounded, color: AppColors.textPrimary),
                  onPressed: () {
                    Navigator.push(context, MaterialPageRoute(
                      builder: (_) => const ProductListScreen(autoFocusSearch: true),
                    ));
                  },
                ),
                // Notification Icon
                Consumer<NotificationProvider>(
                  builder: (context, notifProvider, child) {
                    final count = notifProvider.unreadCount;
                    return IconButton(
                      icon: badges.Badge(
                        showBadge: count > 0,
                        badgeContent: Text(
                          count > 99 ? '99+' : count.toString(),
                          style: const TextStyle(
                              color: Colors.black, fontSize: 9, fontWeight: FontWeight.bold),
                        ),
                        badgeStyle: const badges.BadgeStyle(
                          badgeColor: AppColors.primary,
                          padding: EdgeInsets.all(4),
                        ),
                        child: const Icon(Icons.notifications_outlined, color: AppColors.textPrimary),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const NotificationsScreen(),
                          ),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),

          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Greeting ──
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Xin chào, $firstName 👋', style: AppTextStyles.headlineMedium),
                      const SizedBox(height: 4),
                      if (productProvider.error != null)
                        Container(
                          padding: const EdgeInsets.all(8),
                          margin: const EdgeInsets.only(top: 8),
                          decoration: BoxDecoration(color: AppColors.danger.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                          child: Text('⚠️ Lưu ý: ${productProvider.error}', style: AppTextStyles.bodySmall.copyWith(color: AppColors.danger)),
                        )
                      else
                        Text('Khám phá thời trang mới nhất hôm nay', style: AppTextStyles.bodyMedium),
                    ],
                  ),
                ),

                // ── Banner Slider ──
                _buildBannerSlider(),
                const SizedBox(height: 28),

                // ── Danh mục ──
                _buildSectionHeader('Danh Mục', null),
                const SizedBox(height: 12),
                _buildCategoryGrid(),
                const SizedBox(height: 28),

                // ── Sản phẩm nổi bật ──
                _buildSectionHeader('Nổi Bật', () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const ProductListScreen()));
                }),
                const SizedBox(height: 12),
                if (productProvider.isLoading)
                  _buildProductShimmer()
                else
                  _buildProductHScroll(productProvider.featuredProducts),
                const SizedBox(height: 28),

                // ── Sản phẩm mới nhất ──
                _buildSectionHeader('Mới Nhất 🔥', () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const ProductListScreen()));
                }),
                const SizedBox(height: 12),
                if (productProvider.isLoading)
                  _buildProductShimmer()
                else
                  _buildProductHScroll(productProvider.newProducts),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Banner Slider ──
  Widget _buildBannerSlider() {
    return Column(
      children: [
        CarouselSlider(
          options: CarouselOptions(
            height: 200,
            viewportFraction: 0.88,
            enlargeCenterPage: true,
            autoPlay: true,
            autoPlayInterval: const Duration(seconds: 4),
            autoPlayAnimationDuration: const Duration(milliseconds: 600),
            enlargeFactor: 0.15,
            onPageChanged: (index, _) => setState(() => _bannerIndex = index),
          ),
          items: _banners.map((banner) {
            return GestureDetector(
              onTap: () {
                if (banner['category']!.isNotEmpty) {
                  Navigator.push(context, MaterialPageRoute(
                    builder: (_) => ProductListScreen(initialCategory: banner['category']!),
                  ));
                }
              },
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.15),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CachedNetworkImage(
                        imageUrl: banner['image']!,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Container(color: AppColors.surfaceLight),
                        errorWidget: (_, __, ___) => Container(
                          color: AppColors.surfaceLight,
                          child: const Icon(Icons.image_outlined, color: AppColors.textMuted, size: 40),
                        ),
                      ),
                      // Gradient overlay
                      Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Colors.transparent, Color(0xCC000000)],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                      ),
                      // Banner text
                      Positioned(
                        bottom: 16,
                        left: 16,
                        right: 16,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(banner['title']!, style: AppTextStyles.headlineSmall.copyWith(fontSize: 18)),
                            const SizedBox(height: 2),
                            Text(banner['subtitle']!, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.primaryLight)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
        // Dot indicators
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_banners.length, (i) {
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == _bannerIndex ? 20 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: i == _bannerIndex ? AppColors.primary : AppColors.border,
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }),
        ),
      ],
    );
  }

  // ── Section Header ──
  Widget _buildSectionHeader(String title, VoidCallback? onSeeAll) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: AppTextStyles.headlineSmall),
          if (onSeeAll != null)
            GestureDetector(
              onTap: onSeeAll,
              child: Text('Xem tất cả', style: AppTextStyles.labelMedium.copyWith(color: AppColors.primary)),
            ),
        ],
      ),
    );
  }

  // ── Category Grid ──
  Widget _buildCategoryGrid() {
    return SizedBox(
      height: 100,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: AppConstants.categories.length,
        itemBuilder: (context, index) {
          final cat = AppConstants.categories[index];
          return GestureDetector(
            onTap: () {
              Navigator.push(context, MaterialPageRoute(
                builder: (_) => ProductListScreen(initialCategory: cat['id']!),
              ));
            },
            child: Container(
              width: 76,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border, width: 0.5),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    AppConstants.getCategoryIcon(cat['id']),
                    color: AppColors.primary,
                    size: 28,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    cat['name']!,
                    style: AppTextStyles.labelSmall.copyWith(color: AppColors.textSecondary),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ── Product Horizontal Scroll ──
  Widget _buildProductHScroll(List<ProductModel> products) {
    if (products.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Text('Chưa có sản phẩm', style: AppTextStyles.bodyMedium),
      );
    }
    return SizedBox(
      height: 240,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: products.length,
        itemBuilder: (context, index) {
          return _buildProductCard(products[index]);
        },
      ),
    );
  }

  Widget _buildProductCard(ProductModel product) {
    return GestureDetector(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(
          builder: (_) => ProductDetailScreen(product: product),
        ));
      },
      child: Container(
        width: 160,
        margin: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border, width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CachedNetworkImage(
                      imageUrl: product.images.isNotEmpty ? product.images.first : '',
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(color: AppColors.surfaceLight),
                      errorWidget: (_, __, ___) => Container(
                        color: AppColors.surfaceLight,
                        child: const Icon(Icons.image_outlined, color: AppColors.textMuted),
                      ),
                    ),
                    if (product.isOnSale)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.danger,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '-${product.discountPercent.toInt()}%',
                            style: AppTextStyles.labelSmall.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    if (product.isNew)
                      Positioned(
                        top: product.isOnSale ? 30 : 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text('MỚI', style: AppTextStyles.labelSmall.copyWith(color: Colors.black, fontWeight: FontWeight.w700)),
                        ),
                      ),
                    // Favorite button
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Consumer<WishlistProvider>(
                        builder: (context, wishlistProvider, _) {
                          final isFav = wishlistProvider.isFavorite(product.id);
                          final userId = context.read<AuthProvider>().user?.uid;
                          return GestureDetector(
                            onTap: () {
                              if (userId != null) {
                                wishlistProvider.toggleFavorite(product.id, userId);
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                                  content: Text('Vui lòng đăng nhập để lưu sản phẩm yêu thích'),
                                ));
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.4),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                color: isFav ? AppColors.danger : Colors.white,
                                size: 16,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Info
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name, style: AppTextStyles.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        Text(
                          '${_formatPrice(product.displayPrice)}đ',
                          style: AppTextStyles.labelLarge.copyWith(color: AppColors.primary),
                        ),
                        if (product.isOnSale) ...[
                          const SizedBox(width: 4),
                          Text(
                            '${_formatPrice(product.price)}đ',
                            style: AppTextStyles.priceStrikethrough,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded, color: AppColors.primary, size: 12),
                      const SizedBox(width: 2),
                      Text(product.rating.toStringAsFixed(1), style: AppTextStyles.labelSmall.copyWith(color: AppColors.textSecondary)),
                      Text(' (${product.reviewCount})', style: AppTextStyles.labelSmall),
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

  Widget _buildProductShimmer() {
    return SizedBox(
      height: 240,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: 4,
        itemBuilder: (_, __) => Container(
          width: 160,
          margin: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(14),
          ),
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
