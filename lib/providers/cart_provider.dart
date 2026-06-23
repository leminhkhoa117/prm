import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';
import '../data/database/database_helper.dart';
import '../data/models/cart_item_model.dart';

class CartProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper.instance;

  List<CartItemModel> _items = [];
  bool _isLoading = false;
  String? _promoCode;
  double _discountRate = 0;

  List<CartItemModel> get items => _items;
  bool get isLoading => _isLoading;
  int get totalCount => _items.fold(0, (sum, item) => sum + item.quantity);
  String? get promoCode => _promoCode;
  double get discountRate => _discountRate;

  double get subtotal => _items.fold(0, (sum, item) => sum + item.subtotal);
  double get discount => subtotal * _discountRate;
  double get vatTax => (subtotal - discount) * AppConstants.vatRate;
  double get shippingFee => AppConstants.shippingFee;
  double get total => subtotal - discount + vatTax + shippingFee;

  Future<void> loadCart(String userId) async {
    _isLoading = true;
    notifyListeners();
    try {
      final maps = await _db.getCartItems(userId);
      _items = maps.map(CartItemModel.fromMap).toList();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addItem(CartItemModel item) async {
    await _db.upsertCartItem(item.toMap());
    await loadCart(item.userId);
  }

  Future<void> updateQuantity(CartItemModel item, int newQty, String userId) async {
    if (newQty <= 0) {
      await removeItem(item, userId);
      return;
    }
    if (item.id != null) {
      await _db.updateCartItemQty(item.id!, newQty);
      await loadCart(userId);
    }
  }

  Future<void> removeItem(CartItemModel item, String userId) async {
    if (item.id != null) {
      await _db.removeCartItem(item.id!);
      await loadCart(userId);
    }
  }

  Future<void> clearCart(String userId) async {
    await _db.clearCart(userId);
    _items = [];
    _promoCode = null;
    _discountRate = 0;
    notifyListeners();
  }

  bool applyPromoCode(String code) {
    final rate = AppConstants.promoCodes[code.toUpperCase()];
    if (rate != null) {
      _promoCode = code.toUpperCase();
      _discountRate = rate;
      notifyListeners();
      return true;
    }
    return false;
  }

  void removePromoCode() {
    _promoCode = null;
    _discountRate = 0;
    notifyListeners();
  }
}
