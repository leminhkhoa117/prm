class CartItemModel {
  final int? id;           // SQLite auto-increment
  final String userId;
  final String productId;
  final String productName;
  final double price;
  final String imageUrl;
  final String size;
  final String color;
  int quantity;

  CartItemModel({
    this.id,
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

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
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

  factory CartItemModel.fromMap(Map<String, dynamic> map) {
    return CartItemModel(
      id: map['id'] as int?,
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
      id: id,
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
