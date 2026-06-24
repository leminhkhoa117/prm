import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../data/models/product_model.dart';
import '../../../data/models/review_model.dart';
import '../../../data/models/cart_item_model.dart';
import '../../../providers/product_provider.dart';
import '../../../providers/cart_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/wishlist_provider.dart';

class ProductDetailScreen extends StatefulWidget {
  final ProductModel product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen>
    with SingleTickerProviderStateMixin {
  int _currentImageIndex = 0;
  String? _selectedSize;
  String? _selectedColor;
  int _quantity = 1;
  bool _addingToCart = false;
  late TabController _tabController;
  List<ReviewModel> _reviews = [];
  bool _loadingReviews = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    // Pre-select first size and color
    if (widget.product.sizes.isNotEmpty) _selectedSize = widget.product.sizes.first;
    if (widget.product.colors.isNotEmpty) _selectedColor = widget.product.colors.first;
    _loadReviews();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadReviews() async {
    setState(() => _loadingReviews = true);
    final reviews = await context.read<ProductProvider>().getProductReviews(widget.product.id);
    if (mounted) setState(() { _reviews = reviews; _loadingReviews = false; });
  }

  Future<void> _toggleWishlist() async {
    final userId = context.read<AuthProvider>().user?.uid;
    if (userId == null) return;

    final wishlistProvider = context.read<WishlistProvider>();
    final isFav = wishlistProvider.isFavorite(widget.product.id);

    await wishlistProvider.toggleFavorite(widget.product.id, userId);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Row(
          children: [
            Icon(
              !isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: !isFav ? AppColors.danger : Colors.white,
              size: 16,
            ),
            const SizedBox(width: 8),
            Text(!isFav ? 'Đã thêm vào yêu thích' : 'Đã bỏ yêu thích'),
          ],
        ),
        backgroundColor: AppColors.surface,
        duration: const Duration(seconds: 1),
      ));
    }
  }

  Future<void> _addToCart() async {
    if (_selectedSize == null || _selectedColor == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Vui lòng chọn size và màu sắc'),
        backgroundColor: AppColors.danger,
      ));
      return;
    }

    final userId = context.read<AuthProvider>().user?.uid;
    if (userId == null) return;

    setState(() => _addingToCart = true);

    final cartItem = CartItemModel(
      userId: userId,
      productId: widget.product.id,
      productName: widget.product.name,
      price: widget.product.displayPrice,
      imageUrl: widget.product.images.isNotEmpty ? widget.product.images.first : '',
      size: _selectedSize!,
      color: _selectedColor!,
      quantity: _quantity,
    );

    await context.read<CartProvider>().addItem(cartItem);
    if (mounted) {
      setState(() => _addingToCart = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('✅ Đã thêm vào giỏ hàng'),
        backgroundColor: AppColors.surface,
        action: SnackBarAction(
          label: 'Xem giỏ',
          textColor: AppColors.primary,
          onPressed: () => Navigator.pop(context),
        ),
      ));
    }
  }

  void _openGallery(int initialIndex) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text('${initialIndex + 1}/${widget.product.images.length}',
          style: const TextStyle(color: Colors.white)),
      ),
      body: PhotoViewGallery.builder(
        itemCount: widget.product.images.length,
        pageController: PageController(initialPage: initialIndex),
        builder: (_, i) => PhotoViewGalleryPageOptions(
          imageProvider: CachedNetworkImageProvider(widget.product.images[i]),
          minScale: PhotoViewComputedScale.contained,
          maxScale: PhotoViewComputedScale.covered * 3,
        ),
        backgroundDecoration: const BoxDecoration(color: Colors.black),
      ),
    )));
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final relatedProducts = context.read<ProductProvider>().getRelatedProducts(product.id, product.categoryId);

    return Scaffold(
      backgroundColor: AppColors.background,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: AppColors.overlay, shape: BoxShape.circle),
            child: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white, size: 18),
          ),
        ),
        actions: [
          Consumer<WishlistProvider>(
            builder: (context, wishlistProvider, child) {
              final isWishlisted = wishlistProvider.isFavorite(widget.product.id);
              return GestureDetector(
                onTap: _toggleWishlist,
                child: Container(
                  margin: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: AppColors.overlay, shape: BoxShape.circle),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Icon(
                      isWishlisted ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      color: isWishlisted ? AppColors.danger : Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Image Gallery ──
                  _buildImageGallery(product),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Name & Price ──
                        Text(product.name, style: AppTextStyles.headlineLarge),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Text(
                              '${_formatPrice(product.displayPrice)}đ',
                              style: AppTextStyles.priceTagLarge,
                            ),
                            if (product.isOnSale) ...[
                              const SizedBox(width: 10),
                              Text('${_formatPrice(product.price)}đ', style: AppTextStyles.priceStrikethrough),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(color: AppColors.danger.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
                                child: Text('-${product.discountPercent.toInt()}%',
                                  style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700, fontSize: 12)),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 8),

                        // ── Rating ──
                        Row(
                          children: [
                            RatingBarIndicator(
                              rating: product.rating,
                              itemBuilder: (_, __) => const Icon(Icons.star_rounded, color: AppColors.primary),
                              itemCount: 5, itemSize: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(product.rating.toStringAsFixed(1), style: AppTextStyles.titleMedium.copyWith(color: AppColors.primary)),
                            const SizedBox(width: 4),
                            Text('(${product.reviewCount} đánh giá)', style: AppTextStyles.bodyMedium),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // ── Size Selector ──
                        Text('Kích Cỡ', style: AppTextStyles.titleLarge),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8, runSpacing: 8,
                          children: product.sizes.map((size) {
                            final isSelected = _selectedSize == size;
                            return GestureDetector(
                              onTap: () => setState(() => _selectedSize = size),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                width: 52, height: 40,
                                decoration: BoxDecoration(
                                  color: isSelected ? AppColors.primary : AppColors.surfaceCard,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: isSelected ? AppColors.primary : AppColors.border,
                                    width: isSelected ? 1.5 : 1,
                                  ),
                                ),
                                child: Center(
                                  child: Text(size,
                                    style: AppTextStyles.labelMedium.copyWith(
                                      color: isSelected ? Colors.black : AppColors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 16),

                        // ── Color Selector ──
                        Row(
                          children: [
                            Text('Màu Sắc', style: AppTextStyles.titleLarge),
                            if (_selectedColor != null) ...[
                              const SizedBox(width: 8),
                              Text('– $_selectedColor', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.primary)),
                            ],
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 10, runSpacing: 8,
                          children: product.colors.map((colorName) {
                            final colorMap = AppConstants.colors.firstWhere(
                              (c) => c['name'] == colorName,
                              orElse: () => {'name': colorName, 'hex': '#888888'},
                            );
                            final hexStr = (colorMap['hex'] as String).replaceFirst('#', '');
                            final color = Color(int.parse('FF$hexStr', radix: 16));
                            final isSelected = _selectedColor == colorName;
                            final iconColor = color.computeLuminance() > 0.6 ? Colors.black : Colors.white;
                            return GestureDetector(
                              onTap: () => setState(() => _selectedColor = colorName),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                width: 36, height: 36,
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isSelected ? AppColors.primary : AppColors.border,
                                    width: isSelected ? 2.5 : 1,
                                  ),
                                  boxShadow: isSelected ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.4), blurRadius: 8)] : null,
                                ),
                                child: isSelected ? Icon(Icons.check, color: iconColor, size: 18) : null,
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 20),

                        // ── Quantity ──
                        Row(
                          children: [
                            Text('Số Lượng', style: AppTextStyles.titleLarge),
                            const Spacer(),
                            _buildQtyButton(Icons.remove, () => setState(() { if (_quantity > 1) _quantity--; })),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Text('$_quantity', style: AppTextStyles.headlineSmall),
                            ),
                            _buildQtyButton(Icons.add, () => setState(() => _quantity++)),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // ── Info Tabs ──
                        Container(
                          decoration: BoxDecoration(
                            color: AppColors.surfaceCard,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            children: [
                              TabBar(
                                controller: _tabController,
                                indicatorColor: AppColors.primary,
                                indicatorWeight: 2,
                                labelColor: AppColors.primary,
                                unselectedLabelColor: AppColors.textMuted,
                                labelStyle: AppTextStyles.titleSmall.copyWith(fontWeight: FontWeight.w600),
                                tabs: const [
                                  Tab(text: 'Mô tả'),
                                  Tab(text: 'Chất liệu'),
                                  Tab(text: 'Đánh giá'),
                                ],
                              ),
                              SizedBox(
                                height: 180,
                                child: TabBarView(
                                  controller: _tabController,
                                  children: [
                                    // Tab 1: Mô tả
                                    SingleChildScrollView(
                                      padding: const EdgeInsets.all(16),
                                      child: Text(
                                        product.description.isEmpty ? 'Chưa có mô tả cho sản phẩm này.' : product.description,
                                        style: AppTextStyles.bodyLarge,
                                      ),
                                    ),
                                    // Tab 2: Chất liệu & Bảo quản
                                    SingleChildScrollView(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          _buildInfoRow('Chất liệu', product.material.isEmpty ? 'Đang cập nhật' : product.material),
                                          const Divider(color: AppColors.border, height: 20),
                                          Text('Hướng dẫn bảo quản', style: AppTextStyles.titleMedium),
                                          const SizedBox(height: 8),
                                          Text(
                                            product.careGuide.isEmpty ? 'Đang cập nhật.' : product.careGuide,
                                            style: AppTextStyles.bodyMedium,
                                          ),
                                        ],
                                      ),
                                    ),
                                    // Tab 3: Đánh giá
                                    _loadingReviews
                                        ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                                        : _reviews.isEmpty
                                            ? Center(child: Text('Chưa có đánh giá', style: AppTextStyles.bodyMedium))
                                            : ListView.builder(
                                                padding: const EdgeInsets.all(12),
                                                itemCount: _reviews.length,
                                                itemBuilder: (_, i) => _buildReviewItem(_reviews[i]),
                                              ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // ── Related Products ──
                        if (relatedProducts.isNotEmpty) ...[
                          Text('Sản Phẩm Liên Quan', style: AppTextStyles.headlineSmall),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 200,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              itemCount: relatedProducts.length,
                              itemBuilder: (_, i) {
                                final p = relatedProducts[i];
                                return GestureDetector(
                                  onTap: () => Navigator.pushReplacement(context, MaterialPageRoute(
                                    builder: (_) => ProductDetailScreen(product: p),
                                  )),
                                  child: Container(
                                    width: 130,
                                    margin: const EdgeInsets.only(right: 10),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceCard,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: AppColors.border, width: 0.5),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: ClipRRect(
                                            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                                            child: CachedNetworkImage(
                                              imageUrl: p.images.isNotEmpty ? p.images.first : '',
                                              fit: BoxFit.cover,
                                              width: double.infinity,
                                              errorWidget: (_, __, ___) => Container(color: AppColors.surfaceLight),
                                            ),
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.all(8),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(p.name, style: AppTextStyles.titleSmall.copyWith(color: AppColors.textPrimary), maxLines: 1, overflow: TextOverflow.ellipsis),
                                              const SizedBox(height: 2),
                                              Text('${_formatPrice(p.displayPrice)}đ', style: AppTextStyles.labelMedium.copyWith(color: AppColors.primary)),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 100),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Bottom Add to Cart Bar ──
          _buildBottomBar(),
        ],
      ),
    );
  }

  Widget _buildImageGallery(ProductModel product) {
    return Stack(
      children: [
        SizedBox(
          height: 380,
          child: product.images.isEmpty
              ? Container(color: AppColors.surfaceLight, child: const Icon(Icons.image_outlined, color: AppColors.textMuted, size: 60))
              : PageView.builder(
                  itemCount: product.images.length,
                  onPageChanged: (i) => setState(() => _currentImageIndex = i),
                  itemBuilder: (_, i) => GestureDetector(
                    onTap: () => _openGallery(i),
                    child: CachedNetworkImage(
                      imageUrl: product.images[i],
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(color: AppColors.surfaceLight),
                      errorWidget: (_, __, ___) => Container(color: AppColors.surfaceLight,
                        child: const Icon(Icons.image_not_supported_outlined, color: AppColors.textMuted, size: 40)),
                    ),
                  ),
                ),
        ),
        // Image indicators
        if (product.images.length > 1)
          Positioned(
            bottom: 12,
            right: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.overlay,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${_currentImageIndex + 1}/${product.images.length}',
                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        // Thumbnail strip
        if (product.images.length > 1)
          Positioned(
            bottom: 12, left: 12,
            child: Row(
              children: List.generate(product.images.length, (i) => GestureDetector(
                onTap: () => setState(() => _currentImageIndex = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(right: 4),
                  width: i == _currentImageIndex ? 20 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: i == _currentImageIndex ? AppColors.primary : Colors.white.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              )),
            ),
          ),
      ],
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border, width: 0.5)),
      ),
      child: Row(
        children: [
          // Price
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Tổng tiền', style: AppTextStyles.bodySmall),
              Text(
                '${_formatPrice(widget.product.displayPrice * _quantity)}đ',
                style: AppTextStyles.priceTag,
              ),
            ],
          ),
          const SizedBox(width: 16),
          // Add to Cart Button
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _addingToCart ? null : _addToCart,
              icon: _addingToCart
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                  : const Icon(Icons.shopping_bag_outlined, size: 18),
              label: Text(_addingToCart ? 'Đang thêm...' : 'Thêm vào giỏ', style: AppTextStyles.buttonLarge),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQtyButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34, height: 34,
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(icon, color: AppColors.textPrimary, size: 16),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$label: ', style: AppTextStyles.titleMedium),
        Expanded(child: Text(value, style: AppTextStyles.bodyMedium)),
      ],
    );
  }

  Widget _buildReviewItem(ReviewModel review) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: AppColors.primarySurface,
            child: Text(
              review.userName.isNotEmpty ? review.userName[0] : '?',
              style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Text(review.userName, style: AppTextStyles.titleSmall.copyWith(color: AppColors.textPrimary)),
                  const Spacer(),
                  RatingBarIndicator(rating: review.rating,
                    itemBuilder: (_, __) => const Icon(Icons.star_rounded, color: AppColors.primary),
                    itemCount: 5, itemSize: 12),
                ]),
                const SizedBox(height: 2),
                Text(review.comment, style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary)),
              ],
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
