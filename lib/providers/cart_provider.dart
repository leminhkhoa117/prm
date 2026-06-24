import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';
import '../data/models/cart_item_model.dart';

/// CartProvider – Sử dụng Firestore để đồng bộ giỏ hàng đa thiết bị.
///
/// Collection: `carts/{userId}/items/{itemId}`
/// Dùng subcollection để mỗi user có không gian riêng biệt, dễ quản lý
/// và bảo mật (rule chỉ cần check userId).
class CartProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<CartItemModel> _items = [];
  bool _isLoading = false;
  String? _promoCode;
  double _discountRate = 0;
  StreamSubscription<QuerySnapshot>? _cartSubscription;

  // ─── Getters ───────────────────────────────────────────────
  List<CartItemModel> get items => _items;
  bool get isLoading => _isLoading;
  int get totalCount => _items.fold(0, (acc, item) => acc + item.quantity);
  String? get promoCode => _promoCode;
  double get discountRate => _discountRate;

  double get subtotal => _items.fold(0, (acc, item) => acc + item.subtotal);
  double get discount => subtotal * _discountRate;
  double get vatTax => (subtotal - discount) * AppConstants.vatRate;
  double get shippingFee => AppConstants.shippingFee;
  double get total => subtotal - discount + vatTax + shippingFee;

  // ─── Firestore path helper ─────────────────────────────────
  CollectionReference _cartRef(String userId) =>
      _firestore.collection('carts').doc(userId).collection('items');

  // ─── Load & Real-time Stream ───────────────────────────────

  /// Bắt đầu lắng nghe giỏ hàng real-time từ Firestore.
  /// Gọi 1 lần sau khi đăng nhập (trong MainNavigation.initState).
  Future<void> loadCart(String userId) async {
    // Hủy subscription cũ nếu có
    await _cartSubscription?.cancel();

    _isLoading = true;
    notifyListeners();

    _cartSubscription = _cartRef(userId)
        .orderBy('updatedAt', descending: false)
        .snapshots()
        .listen(
      (snapshot) {
        _items = snapshot.docs
            .map((doc) => CartItemModel.fromFirestore(doc))
            .toList();
        _isLoading = false;
        notifyListeners();
      },
      onError: (e) {
        debugPrint('Lỗi lắng nghe giỏ hàng: $e');
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  /// Dừng lắng nghe (gọi khi logout)
  Future<void> stopListening() async {
    await _cartSubscription?.cancel();
    _cartSubscription = null;
    _items = [];
    _promoCode = null;
    _discountRate = 0;
    notifyListeners();
  }

  // ─── CRUD Operations ───────────────────────────────────────

  /// Thêm sản phẩm vào giỏ hàng.
  /// Nếu đã có cùng (productId + size + color) → cộng thêm số lượng.
  Future<void> addItem(CartItemModel item) async {
    try {
      final ref = _cartRef(item.userId);

      // Tìm item trùng (cùng sản phẩm + size + màu)
      final existing = await ref
          .where('productId', isEqualTo: item.productId)
          .where('size', isEqualTo: item.size)
          .where('color', isEqualTo: item.color)
          .limit(1)
          .get();

      if (existing.docs.isNotEmpty) {
        // Cộng thêm số lượng vào item đã có
        final existingDoc = existing.docs.first;
        final currentQty = (existingDoc.data() as Map<String, dynamic>)['quantity'] as int? ?? 0;
        await existingDoc.reference.update({
          'quantity': currentQty + item.quantity,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        // Thêm item mới
        await ref.add(item.toFirestore());
      }
      // Real-time listener sẽ tự cập nhật _items
    } catch (e) {
      debugPrint('Lỗi thêm vào giỏ: $e');
    }
  }

  /// Cập nhật số lượng cho một item (dùng firestoreId).
  Future<void> updateQuantity(
      CartItemModel item, int newQty, String userId) async {
    if (newQty <= 0) {
      await removeItem(item, userId);
      return;
    }
    if (item.firestoreId == null) return;
    try {
      await _cartRef(userId).doc(item.firestoreId).update({
        'quantity': newQty,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Lỗi cập nhật số lượng: $e');
    }
  }

  /// Xóa một item khỏi giỏ hàng.
  Future<void> removeItem(CartItemModel item, String userId) async {
    if (item.firestoreId == null) return;
    try {
      await _cartRef(userId).doc(item.firestoreId).delete();
    } catch (e) {
      debugPrint('Lỗi xóa item: $e');
    }
  }

  /// Xóa toàn bộ giỏ hàng (sau khi đặt hàng thành công).
  Future<void> clearCart(String userId) async {
    try {
      // Xóa batch tất cả items trong subcollection
      final snapshot = await _cartRef(userId).get();
      if (snapshot.docs.isEmpty) return;

      final batch = _firestore.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();

      // Reset promo code
      _promoCode = null;
      _discountRate = 0;
      // Real-time listener sẽ tự cập nhật _items về []
    } catch (e) {
      debugPrint('Lỗi xóa giỏ hàng: $e');
    }
  }

  // ─── Promo Code ────────────────────────────────────────────

  Future<bool> applyPromoCode(String code) async {
    try {
      final doc = await _firestore.collection('promos').doc(code.toUpperCase()).get();
      if (doc.exists) {
        final data = doc.data();
        if (data != null) {
          final isActive = data['isActive'] as bool? ?? true;
          final expiryDate = (data['expiryDate'] as Timestamp?)?.toDate();
          final isExpired = expiryDate != null && DateTime.now().isAfter(expiryDate);
          
          if (isActive && !isExpired) {
            _promoCode = code.toUpperCase();
            _discountRate = (data['discountRate'] as num?)?.toDouble() ?? 0.0;
            notifyListeners();
            return true;
          }
        }
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  void removePromoCode() {
    _promoCode = null;
    _discountRate = 0;
    notifyListeners();
  }

  // ─── Dispose ───────────────────────────────────────────────

  @override
  void dispose() {
    _cartSubscription?.cancel();
    super.dispose();
  }
}
