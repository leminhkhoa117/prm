import 'package:flutter/material.dart';
import '../data/database/database_helper.dart';

class WishlistProvider extends ChangeNotifier {
  List<String> _wishlistProductIds = [];
  bool _isLoading = false;

  List<String> get wishlistProductIds => _wishlistProductIds;
  bool get isLoading => _isLoading;

  /// Tải danh sách ID sản phẩm yêu thích từ SQLite
  Future<void> loadWishlist(String userId) async {
    _isLoading = true;
    notifyListeners();
    try {
      _wishlistProductIds = await DatabaseHelper.instance.getWishlistProductIds(userId);
    } catch (_) {}
    _isLoading = false;
    notifyListeners();
  }

  /// Kiểm tra xem sản phẩm có nằm trong danh sách yêu thích không
  bool isFavorite(String productId) {
    return _wishlistProductIds.contains(productId);
  }

  /// Bật/Tắt trạng thái yêu thích của sản phẩm
  Future<void> toggleFavorite(String productId, String userId) async {
    if (isFavorite(productId)) {
      _wishlistProductIds.remove(productId);
      notifyListeners();
      await DatabaseHelper.instance.removeFromWishlist(userId, productId);
    } else {
      _wishlistProductIds.add(productId);
      notifyListeners();
      await DatabaseHelper.instance.addToWishlist(userId, productId);
    }
  }

  /// Xóa danh sách yêu thích cục bộ khi đăng xuất
  void clearLocal() {
    _wishlistProductIds = [];
    notifyListeners();
  }
}
