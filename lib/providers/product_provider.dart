import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';
import '../data/models/product_model.dart';
import '../data/models/review_model.dart';

class ProductProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<ProductModel> _allProducts = [];
  List<ProductModel> _filteredProducts = [];
  bool _isLoading = false;
  String? _error;

  // Filter & Search state
  String _searchQuery = '';
  String _selectedCategory = '';
  String _sortBy = AppConstants.sortNewest;
  double _minPrice = 0;
  double _maxPrice = 10000000;
  List<String> _selectedSizes = [];
  List<String> _selectedColors = [];

  // Getters
  List<ProductModel> get products => _filteredProducts;
  List<ProductModel> get featuredProducts => _allProducts.where((p) => p.isFeatured).toList();
  List<ProductModel> get newProducts => _allProducts.where((p) => p.isNew).toList();
  bool get isLoading => _isLoading;
  String? get error => _error;
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;
  String get sortBy => _sortBy;
  double get minPrice => _minPrice;
  double get maxPrice => _maxPrice;
  List<String> get selectedSizes => _selectedSizes;
  List<String> get selectedColors => _selectedColors;

  List<ProductModel> getProductsByCategory(String categoryId) {
    return _allProducts.where((p) => p.categoryId == categoryId).toList();
  }

  List<ProductModel> getRelatedProducts(String productId, String categoryId) {
    return _allProducts
        .where((p) => p.categoryId == categoryId && p.id != productId)
        .take(8)
        .toList();
  }

  ProductModel? getProductById(String id) {
    try {
      return _allProducts.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  // Tải sản phẩm từ Firestore
  Future<void> fetchProducts() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final snapshot = await _firestore
          .collection(AppConstants.colProducts)
          .orderBy('createdAt', descending: true)
          .get();

      final docs = snapshot.docs;
      
      if (docs.isEmpty) {
        // Nếu Firestore trống, dùng dữ liệu mẫu
        _allProducts = _getSampleProducts();
      } else {
        _allProducts = docs
            .map((doc) => ProductModel.fromFirestore(doc))
            .toList();
      }

      _applyFilters();
    } catch (e) {
      _error = 'Lỗi tải sản phẩm: $e';
      // Nếu lỗi (vừa thiếu index), dùng sản phẩm mẫu để app không bị trắng
      _allProducts = _getSampleProducts();
      _applyFilters();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Lấy reviews của sản phẩm
  Future<List<ReviewModel>> getProductReviews(String productId) async {
    try {
      final snapshot = await _firestore
          .collection(AppConstants.colReviews)
          .where('productId', isEqualTo: productId)
          .orderBy('createdAt', descending: true)
          .get();
      return snapshot.docs.map((doc) => ReviewModel.fromFirestore(doc)).toList();
    } catch (e) {
      return _getSampleReviews(productId);
    }
  }

  // ============================================================
  // Filter & Search
  // ============================================================

  void setSearchQuery(String query) {
    _searchQuery = query.toLowerCase();
    _applyFilters();
    notifyListeners();
  }

  void setCategory(String categoryId) {
    _selectedCategory = categoryId;
    _applyFilters();
    notifyListeners();
  }

  void setSortBy(String sortBy) {
    _sortBy = sortBy;
    _applyFilters();
    notifyListeners();
  }

  void setPriceRange(double min, double max) {
    _minPrice = min;
    _maxPrice = max;
    _applyFilters();
    notifyListeners();
  }

  void toggleSize(String size) {
    if (_selectedSizes.contains(size)) {
      _selectedSizes.remove(size);
    } else {
      _selectedSizes.add(size);
    }
    _applyFilters();
    notifyListeners();
  }

  void toggleColor(String color) {
    if (_selectedColors.contains(color)) {
      _selectedColors.remove(color);
    } else {
      _selectedColors.add(color);
    }
    _applyFilters();
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _selectedCategory = '';
    _sortBy = AppConstants.sortNewest;
    _minPrice = 0;
    _maxPrice = 10000000;
    _selectedSizes = [];
    _selectedColors = [];
    _applyFilters();
    notifyListeners();
  }

  void _applyFilters() {
    List<ProductModel> result = List.from(_allProducts);

    // Search
    if (_searchQuery.isNotEmpty) {
      result = result.where((p) {
        return p.name.toLowerCase().contains(_searchQuery) ||
               p.description.toLowerCase().contains(_searchQuery) ||
               p.tags.any((t) => t.toLowerCase().contains(_searchQuery));
      }).toList();
    }

    // Category
    if (_selectedCategory.isNotEmpty) {
      result = result.where((p) => p.categoryId == _selectedCategory).toList();
    }

    // Price
    result = result.where((p) {
      final price = p.displayPrice;
      return price >= _minPrice && price <= _maxPrice;
    }).toList();

    // Sizes
    if (_selectedSizes.isNotEmpty) {
      result = result.where((p) {
        return _selectedSizes.any((s) => p.sizes.contains(s));
      }).toList();
    }

    // Colors
    if (_selectedColors.isNotEmpty) {
      result = result.where((p) {
        return _selectedColors.any((c) => p.colors.contains(c));
      }).toList();
    }

    // Sort
    switch (_sortBy) {
      case AppConstants.sortPopular:
        result.sort((a, b) => b.rating.compareTo(a.rating));
        break;
      case AppConstants.sortNewest:
        result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case AppConstants.sortPriceLow:
        result.sort((a, b) => a.displayPrice.compareTo(b.displayPrice));
        break;
      case AppConstants.sortPriceHigh:
        result.sort((a, b) => b.displayPrice.compareTo(a.displayPrice));
        break;
    }

    _filteredProducts = result;
  }

  // ============================================================
  // Admin Operations (Thêm/Sửa/Xóa sản phẩm trên Firestore)
  // ============================================================

  Future<bool> addProduct(ProductModel product) async {
    try {
      final docRef = await _firestore.collection(AppConstants.colProducts).add(product.toFirestore());
      final newProd = ProductModel(
        id: docRef.id,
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
        stock: product.stock,
        createdAt: product.createdAt,
      );
      _allProducts.insert(0, newProd);
      _applyFilters();
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateProduct(ProductModel product) async {
    try {
      await _firestore.collection(AppConstants.colProducts).doc(product.id).update(product.toFirestore());
      final idx = _allProducts.indexWhere((p) => p.id == product.id);
      if (idx >= 0) {
        _allProducts[idx] = product;
        _applyFilters();
        notifyListeners();
      }
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteProduct(String id) async {
    try {
      await _firestore.collection(AppConstants.colProducts).doc(id).delete();
      _allProducts.removeWhere((p) => p.id == id);
      _applyFilters();
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> seedSampleProducts() async {
    try {
      final samples = _getSampleProducts();
      for (var product in samples) {
        // Sử dụng document ID cố định là product.id để tránh lặp dữ liệu
        await _firestore
            .collection(AppConstants.colProducts)
            .doc(product.id)
            .set(product.toFirestore());
      }
      _error = null;
      await fetchProducts(); // Tải lại danh sách từ Firestore
      return true;
    } catch (e) {
      _error = 'Lỗi seed dữ liệu: $e';
      notifyListeners();
      return false;
    }
  }

  // ============================================================
  // Sample Data (dùng khi Firestore chưa có data)
  // ============================================================
  List<ProductModel> _getSampleProducts() {
    return [
      ProductModel(
        id: 'p001', name: 'Áo Sơ Mi Lụa Cao Cấp', categoryId: 'ao',
        price: 890000, salePrice: 690000,
        images: ['https://images.unsplash.com/photo-1602810316498-ab67cf68c8e1?w=600'],
        sizes: ['S', 'M', 'L', 'XL'], colors: ['Trắng', 'Đen', 'Xanh'],
        material: '100% Lụa tự nhiên', description: 'Áo sơ mi lụa cao cấp, mềm mại, sang trọng.',
        careGuide: 'Giặt tay nhẹ. Phơi bóng râm. Không vắt mạnh.',
        rating: 4.8, reviewCount: 124, tags: ['somi', 'lua', 'cao cap'],
        isNew: false, isFeatured: true, stock: 50, createdAt: DateTime.now().subtract(const Duration(days: 5)),
      ),
      ProductModel(
        id: 'p002', name: 'Quần Palazzo Dạ Nhung', categoryId: 'quan',
        price: 1200000, salePrice: null,
        images: ['https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcQCNQIGNrIYZWwE9sqcDUMA46NixstgNviNwQ&s'],
        sizes: ['S', 'M', 'L'], colors: ['Đen', 'Nâu', 'Xám'],
        material: 'Da nhung cao cấp', description: 'Quần palazzo dáng suông, phong cách Âu.',
        careGuide: 'Giặt khô. Ủi nhiệt thấp.',
        rating: 4.6, reviewCount: 89, tags: ['quan', 'palazzo', 'nhung'],
        isNew: true, isFeatured: true, stock: 30, createdAt: DateTime.now().subtract(const Duration(days: 1)),
      ),
      ProductModel(
        id: 'p003', name: 'Váy Maxi Floral Bohemian', categoryId: 'vay',
        price: 950000, salePrice: 750000,
        images: ['https://images.unsplash.com/photo-1572804013309-59a88b7e92f1?w=600'],
        sizes: ['XS', 'S', 'M', 'L', 'XL'], colors: ['Hoa văn xanh', 'Hoa văn đỏ'],
        material: 'Chiffon mềm mịn', description: 'Váy maxi dài, họa tiết hoa bohemian thanh lịch.',
        careGuide: 'Giặt tay. Phơi bóng râm.',
        rating: 4.9, reviewCount: 213, tags: ['vay', 'maxi', 'floral'],
        isNew: true, isFeatured: false, stock: 25, createdAt: DateTime.now().subtract(const Duration(hours: 12)),
      ),
      ProductModel(
        id: 'p004', name: 'Áo Khoác Denim Vintage', categoryId: 'ao_khoac',
        price: 1500000, salePrice: 1200000,
        images: ['https://images.unsplash.com/photo-1551537482-f2075a1d41f2?w=600'],
        sizes: ['S', 'M', 'L', 'XL', 'XXL'], colors: ['Xanh đậm', 'Xanh nhạt'],
        material: 'Denim cotton 100%', description: 'Áo khoác denim phong cách vintage Mỹ.',
        careGuide: 'Giặt máy nước lạnh. Không sấy.',
        rating: 4.7, reviewCount: 156, tags: ['khoac', 'denim', 'vintage'],
        isNew: false, isFeatured: true, stock: 40, createdAt: DateTime.now().subtract(const Duration(days: 10)),
      ),
      ProductModel(
        id: 'p005', name: 'Giày Sandal Đế Xuồng', categoryId: 'giay',
        price: 680000, salePrice: null,
        images: ['https://images.unsplash.com/photo-1543163521-1bf539c55dd2?w=600'],
        sizes: ['36', '37', '38', '39', '40'], colors: ['Nâu caramel', 'Đen'],
        material: 'Da tổng hợp cao cấp', description: 'Sandal đế xuồng thời trang, êm ái.',
        careGuide: 'Lau sạch bằng vải ẩm. Không ngâm nước.',
        rating: 4.5, reviewCount: 78, tags: ['giay', 'sandal', 'xuong'],
        isNew: true, isFeatured: false, stock: 60, createdAt: DateTime.now().subtract(const Duration(days: 2)),
      ),
      ProductModel(
        id: 'p006', name: 'Túi Xách Tote Canvas', categoryId: 'phu_kien',
        price: 450000, salePrice: 350000,
        images: ['https://images.unsplash.com/photo-1591348278863-a8fb3887e2aa?w=600'],
        sizes: ['One Size'], colors: ['Kem', 'Đen', 'Xanh navy'],
        material: 'Canvas dày dặn', description: 'Túi tote canvas thời trang, sức chứa lớn.',
        careGuide: 'Giặt tay. Phơi nơi thoáng mát.',
        rating: 4.4, reviewCount: 302, tags: ['tui', 'tote', 'canvas'],
        isNew: false, isFeatured: true, stock: 100, createdAt: DateTime.now().subtract(const Duration(days: 15)),
      ),
      ProductModel(
        id: 'p007', name: 'Áo Crop Top Ribbed', categoryId: 'ao',
        price: 320000, salePrice: null,
        images: ['https://images.unsplash.com/photo-1564257631407-4deb1f99d992?w=600'],
        sizes: ['XS', 'S', 'M', 'L'], colors: ['Trắng', 'Đen', 'Hồng nude', 'Xanh mint'],
        material: 'Cotton ribbed co giãn 4 chiều', description: 'Áo crop top ribbed ôm body, thoáng mát.',
        careGuide: 'Giặt máy hoặc tay. Phơi bóng râm.',
        rating: 4.6, reviewCount: 445, tags: ['ao', 'croptop', 'ribbed'],
        isNew: true, isFeatured: true, stock: 80, createdAt: DateTime.now().subtract(const Duration(hours: 6)),
      ),
      ProductModel(
        id: 'p008', name: 'Quần Jean Ống Rộng Y2K', categoryId: 'quan',
        price: 780000, salePrice: 620000,
        images: ['https://images.unsplash.com/photo-1541099649105-f69ad21f3246?w=600'],
        sizes: ['25', '26', '27', '28', '29', '30'], colors: ['Xanh wash', 'Xám'],
        material: 'Denim co giãn nhẹ', description: 'Quần jean ống rộng trend Y2K phong cách retro.',
        careGuide: 'Giặt trong, phơi ngược chiều. Nước lạnh.',
        rating: 4.8, reviewCount: 189, tags: ['quan', 'jean', 'y2k'],
        isNew: true, isFeatured: false, stock: 35, createdAt: DateTime.now().subtract(const Duration(days: 3)),
      ),
    ];
  }

  List<ReviewModel> _getSampleReviews(String productId) {
    return [
      ReviewModel(
        id: 'r001', productId: productId, userId: 'u1',
        userName: 'Nguyễn Thị Mai', rating: 5.0,
        comment: 'Sản phẩm đẹp lắm, chất vải mịn, đúng như mô tả. Sẽ mua lại!',
        createdAt: DateTime.now().subtract(const Duration(days: 2)),
      ),
      ReviewModel(
        id: 'r002', productId: productId, userId: 'u2',
        userName: 'Trần Văn An', rating: 4.0,
        comment: 'Hàng đẹp, giao nhanh. Size hơi nhỏ một chút, nên lấy lên 1 size.',
        createdAt: DateTime.now().subtract(const Duration(days: 7)),
      ),
      ReviewModel(
        id: 'r003', productId: productId, userId: 'u3',
        userName: 'Lê Thị Hoa', rating: 5.0,
        comment: 'Chất lượng xuất sắc, màu sắc y hình. Đóng gói cẩn thận.',
        createdAt: DateTime.now().subtract(const Duration(days: 14)),
      ),
    ];
  }
}
