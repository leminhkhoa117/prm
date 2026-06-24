import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../data/models/product_model.dart';
import '../../../providers/product_provider.dart';
import '../../../providers/wishlist_provider.dart';
import '../../../providers/auth_provider.dart';
import 'product_detail_screen.dart';


class ProductListScreen extends StatefulWidget {
  final String? initialCategory;
  final bool autoFocusSearch;

  const ProductListScreen({
    super.key,
    this.initialCategory,
    this.autoFocusSearch = false,
  });

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();

  // Filter state (local UI state for bottom sheet)
  double _localMinPrice = 0;
  double _localMaxPrice = 5000000;
  List<String> _localSelectedSizes = [];
  List<String> _localSelectedColors = [];

  @override
  void initState() {
    super.initState();
    final provider = context.read<ProductProvider>();

    // Set initial category nếu có
    if (widget.initialCategory != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        provider.setCategory(widget.initialCategory!);
      });
    }

    // Auto focus search nếu cần
    if (widget.autoFocusSearch) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _searchFocus.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _openFilterSheet() {
    final provider = context.read<ProductProvider>();
    _localMinPrice = provider.minPrice;
    _localMaxPrice = provider.maxPrice == 10000000 ? 5000000 : provider.maxPrice;
    _localSelectedSizes = List.from(provider.selectedSizes);
    _localSelectedColors = List.from(provider.selectedColors);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.7,
            maxChildSize: 0.92,
            builder: (_, controller) => SingleChildScrollView(
              controller: controller,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Handle
                  Center(
                    child: Container(
                      width: 40, height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                  Text('Bộ Lọc Sản Phẩm', style: AppTextStyles.headlineMedium),
                  const SizedBox(height: 20),

                  // Khoảng giá
                  Text('Khoảng Giá', style: AppTextStyles.titleLarge),
                  const SizedBox(height: 4),
                  Text(
                    '${_formatPrice(_localMinPrice)}đ – ${_formatPrice(_localMaxPrice)}đ',
                    style: AppTextStyles.labelMedium.copyWith(color: AppColors.primary),
                  ),
                  RangeSlider(
                    values: RangeValues(_localMinPrice, _localMaxPrice),
                    min: 0, max: 5000000,
                    divisions: 50,
                    activeColor: AppColors.primary,
                    inactiveColor: AppColors.border,
                    onChanged: (range) => setSheetState(() {
                      _localMinPrice = range.start;
                      _localMaxPrice = range.end;
                    }),
                  ),
                  const SizedBox(height: 16),

                  // Size
                  Text('Kích Cỡ', style: AppTextStyles.titleLarge),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8, runSpacing: 8,
                    children: AppConstants.sizes.map((size) {
                      final isSelected = _localSelectedSizes.contains(size);
                      return GestureDetector(
                        onTap: () => setSheetState(() {
                          isSelected ? _localSelectedSizes.remove(size) : _localSelectedSizes.add(size);
                        }),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.primary : AppColors.surfaceLight,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isSelected ? AppColors.primary : AppColors.border,
                            ),
                          ),
                          child: Text(
                            size,
                            style: AppTextStyles.labelMedium.copyWith(
                              color: isSelected ? Colors.black : AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),

                  // Màu sắc
                  Text('Màu Sắc', style: AppTextStyles.titleLarge),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8, runSpacing: 8,
                    children: AppConstants.colors.map((colorMap) {
                      final colorName = colorMap['name'] as String;
                      final hexStr = (colorMap['hex'] as String).replaceFirst('#', '');
                      final color = Color(int.parse('FF$hexStr', radix: 16));
                      final isSelected = _localSelectedColors.contains(colorName);
                      final iconColor = color.computeLuminance() > 0.6 ? Colors.black : Colors.white;
                      return GestureDetector(
                        onTap: () => setSheetState(() {
                          isSelected ? _localSelectedColors.remove(colorName) : _localSelectedColors.add(colorName);
                        }),
                        child: Column(
                          children: [
                            Container(
                              width: 36, height: 36,
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected ? AppColors.primary : AppColors.border,
                                  width: isSelected ? 2.5 : 1,
                                ),
                                boxShadow: isSelected ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.4), blurRadius: 6)] : null,
                              ),
                              child: isSelected ? Icon(Icons.check, color: iconColor, size: 16) : null,
                            ),
                            const SizedBox(height: 4),
                            Text(colorName, style: AppTextStyles.labelSmall),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),

                  // Buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            setSheetState(() {
                              _localMinPrice = 0;
                              _localMaxPrice = 5000000;
                              _localSelectedSizes = [];
                              _localSelectedColors = [];
                            });
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textSecondary,
                            side: const BorderSide(color: AppColors.border),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: const Text('Đặt lại'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            provider.setPriceRange(_localMinPrice, _localMaxPrice == 5000000 ? 10000000 : _localMaxPrice);
                            for (final s in _localSelectedSizes) {
                              if (!provider.selectedSizes.contains(s)) provider.toggleSize(s);
                            }
                            for (final c in _localSelectedColors) {
                              if (!provider.selectedColors.contains(c)) provider.toggleColor(c);
                            }
                            Navigator.pop(ctx);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: Text('Áp dụng', style: AppTextStyles.buttonMedium),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _openSortSheet() {
    final provider = context.read<ProductProvider>();
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        final options = [
          (AppConstants.sortPopular, 'Phổ biến nhất', Icons.trending_up_rounded),
          (AppConstants.sortNewest, 'Mới nhất', Icons.new_releases_outlined),
          (AppConstants.sortPriceLow, 'Giá: Thấp → Cao', Icons.arrow_upward_rounded),
          (AppConstants.sortPriceHigh, 'Giá: Cao → Thấp', Icons.arrow_downward_rounded),
        ];
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Text('Sắp Xếp', style: AppTextStyles.headlineMedium),
              ),
              ...options.map((opt) => ListTile(
                leading: Icon(opt.$3, color: provider.sortBy == opt.$1 ? AppColors.primary : AppColors.textMuted),
                title: Text(opt.$2, style: AppTextStyles.titleMedium.copyWith(
                  color: provider.sortBy == opt.$1 ? AppColors.primary : AppColors.textPrimary,
                )),
                trailing: provider.sortBy == opt.$1 ? const Icon(Icons.check_rounded, color: AppColors.primary) : null,
                onTap: () {
                  provider.setSortBy(opt.$1);
                  Navigator.pop(context);
                },
              )),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductProvider>();
    final products = provider.products;

    // Tìm tên danh mục đang chọn
    String appBarTitle = 'Cửa Hàng';
    if (provider.selectedCategory.isNotEmpty) {
      final cat = AppConstants.categories.firstWhere(
        (c) => c['id'] == provider.selectedCategory,
        orElse: () => {'name': 'Sản Phẩm'},
      );
      appBarTitle = cat['name'] ?? 'Sản Phẩm';
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // ── Top bar ──
            Container(
              color: AppColors.background,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                children: [
                  // Title row
                  Row(
                    children: [
                      if (Navigator.canPop(context))
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: const Icon(Icons.arrow_back_ios_rounded, color: AppColors.textPrimary, size: 20),
                        ),
                      const SizedBox(width: 8),
                      Text(appBarTitle, style: AppTextStyles.headlineMedium),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Search bar
                  Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceCard,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const SizedBox(width: 12),
                        const Icon(Icons.search_rounded, color: AppColors.textMuted, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            focusNode: _searchFocus,
                            style: AppTextStyles.bodyLarge,
                            decoration: InputDecoration(
                              hintText: 'Tìm kiếm sản phẩm...',
                              hintStyle: AppTextStyles.bodyMedium,
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                            onChanged: (val) => provider.setSearchQuery(val),
                          ),
                        ),
                        if (_searchController.text.isNotEmpty)
                          GestureDetector(
                            onTap: () {
                              _searchController.clear();
                              provider.setSearchQuery('');
                            },
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 10),
                              child: Icon(Icons.close_rounded, color: AppColors.textMuted, size: 18),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── Category Chips ──
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _buildCategoryChip('', 'Tất cả', provider),
                  ...AppConstants.categories.map((cat) => _buildCategoryChip(cat['id']!, cat['name']!, provider)),
                ],
              ),
            ),

            // ── Filter/Sort bar ──
            Container(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  Text(
                    '${products.length} sản phẩm',
                    style: AppTextStyles.bodyMedium,
                  ),
                  const Spacer(),
                  // Filter button
                  GestureDetector(
                    onTap: _openFilterSheet,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceCard,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.tune_rounded, color: AppColors.textSecondary, size: 16),
                          const SizedBox(width: 6),
                          Text('Lọc', style: AppTextStyles.labelMedium),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Sort button
                  GestureDetector(
                    onTap: _openSortSheet,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceCard,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.sort_rounded, color: AppColors.textSecondary, size: 16),
                          const SizedBox(width: 6),
                          Text('Sắp xếp', style: AppTextStyles.labelMedium),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Product Grid ──
            Expanded(
              child: provider.isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : products.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.search_off_rounded, color: AppColors.textMuted, size: 64),
                              const SizedBox(height: 12),
                              Text('Không tìm thấy sản phẩm', style: AppTextStyles.titleMedium.copyWith(color: AppColors.textMuted)),
                            ],
                          ),
                        )
                      : GridView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.65,
                          ),
                          itemCount: products.length,
                          itemBuilder: (_, i) => _buildProductGridCard(products[i]),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryChip(String id, String label, ProductProvider provider) {
    final isSelected = provider.selectedCategory == id;
    return GestureDetector(
      onTap: () => provider.setCategory(id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? AppColors.primary : AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (id.isNotEmpty) ...[
              Icon(
                AppConstants.getCategoryIcon(id),
                size: 16,
                color: isSelected ? Colors.black : AppColors.primary,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: AppTextStyles.labelMedium.copyWith(
                color: isSelected ? Colors.black : AppColors.textSecondary,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductGridCard(ProductModel product) {
    return GestureDetector(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(
          builder: (_) => ProductDetailScreen(product: product),
        ));
      },
      child: Container(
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
              flex: 3,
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
                        child: const Icon(Icons.image_not_supported_outlined, color: AppColors.textMuted),
                      ),
                    ),
                    if (product.isOnSale)
                      Positioned(
                        top: 8, left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                          decoration: BoxDecoration(color: AppColors.danger, borderRadius: BorderRadius.circular(6)),
                          child: Text('-${product.discountPercent.toInt()}%',
                            style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                        ),
                      ),
                    if (product.isNew)
                      Positioned(
                        top: product.isOnSale ? 34 : 8, left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                          decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(6)),
                          child: const Text('MỚI', style: TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.w700)),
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
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Text(product.name, style: AppTextStyles.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                    Row(
                      children: [
                        RatingBarIndicator(
                          rating: product.rating,
                          itemBuilder: (_, __) => const Icon(Icons.star, color: AppColors.primary),
                          itemCount: 5,
                          itemSize: 12,
                        ),
                        const SizedBox(width: 4),
                        Text('(${product.reviewCount})', style: AppTextStyles.labelSmall),
                      ],
                    ),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            '${_formatPrice(product.displayPrice)}đ',
                            style: AppTextStyles.labelLarge.copyWith(color: AppColors.primary),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (product.isOnSale) ...[
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              '${_formatPrice(product.price)}đ',
                              style: AppTextStyles.priceStrikethrough,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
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
