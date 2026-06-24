import 'package:cloud_firestore/cloud_firestore.dart';

class CartItemModel {
  final String? firestoreId; // Firestore document ID (thay thế SQLite int id)
  final String userId;
  final String productId;
  final String productName;
  final double price;
  final String imageUrl;
  final String size;
  final String color;
  int quantity;

  CartItemModel({
    this.firestoreId,
    required this.userId,
    required this.productId,
    required this.productName,
    required this.price,
    required this.imageUrl,
    required this.size,
    required this.color,
    this.quantity = 1,
  });

  double get subtotal => price * quantity;

  /// Chuyển thành Map để lưu Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'productId': productId,
      'productName': productName,
      'price': price,
      'imageUrl': imageUrl,
      'size': size,
      'color': color,
      'quantity': quantity,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  /// Tạo từ Firestore document
  factory CartItemModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return CartItemModel(
      firestoreId: doc.id,
      userId: data['userId'] as String? ?? '',
      productId: data['productId'] as String? ?? '',
      productName: data['productName'] as String? ?? '',
      price: (data['price'] as num?)?.toDouble() ?? 0.0,
      imageUrl: data['imageUrl'] as String? ?? '',
      size: data['size'] as String? ?? '',
      color: data['color'] as String? ?? '',
      quantity: data['quantity'] as int? ?? 1,
    );
  }

  /// Giữ lại toMap() để tương thích với Wishlist (SQLite)
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'productId': productId,
      'productName': productName,
      'price': price,
      'imageUrl': imageUrl,
      'size': size,
      'color': color,
      'quantity': quantity,
    };
  }

  /// Giữ lại fromMap() để tương thích với Wishlist (SQLite)
  factory CartItemModel.fromMap(Map<String, dynamic> map) {
    return CartItemModel(
      firestoreId: map['firestoreId'] as String?,
      userId: map['userId'] as String,
      productId: map['productId'] as String,
      productName: map['productName'] as String,
      price: (map['price'] as num).toDouble(),
      imageUrl: map['imageUrl'] as String,
      size: map['size'] as String,
      color: map['color'] as String,
      quantity: map['quantity'] as int,
    );
  }

  CartItemModel copyWith({int? quantity}) {
    return CartItemModel(
      firestoreId: firestoreId,
      userId: userId,
      productId: productId,
      productName: productName,
      price: price,
      imageUrl: imageUrl,
      size: size,
      color: color,
      quantity: quantity ?? this.quantity,
    );
  }
}
