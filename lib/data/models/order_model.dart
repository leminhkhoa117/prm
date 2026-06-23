import 'package:cloud_firestore/cloud_firestore.dart';

class OrderItemSnapshot {
  final String productId;
  final String productName;
  final String imageUrl;
  final String size;
  final String color;
  final double price;
  final int quantity;

  OrderItemSnapshot({
    required this.productId,
    required this.productName,
    required this.imageUrl,
    required this.size,
    required this.color,
    required this.price,
    required this.quantity,
  });

  Map<String, dynamic> toMap() => {
    'productId': productId, 'productName': productName, 'imageUrl': imageUrl,
    'size': size, 'color': color, 'price': price, 'quantity': quantity,
  };

  factory OrderItemSnapshot.fromMap(Map<String, dynamic> map) {
    return OrderItemSnapshot(
      productId: map['productId'] as String,
      productName: map['productName'] as String,
      imageUrl: map['imageUrl'] as String? ?? '',
      size: map['size'] as String,
      color: map['color'] as String,
      price: (map['price'] as num).toDouble(),
      quantity: map['quantity'] as int,
    );
  }
}

class OrderModel {
  final String id;
  final String userId;
  final String userEmail;
  final DateTime date;
  final String status;
  final double subtotal;
  final double discount;
  final double vatTax;
  final double shippingFee;
  final double total;
  final String shippingAddress;
  final String paymentMethod;
  final String? promoCode;
  final int? payosOrderCode;
  final List<OrderItemSnapshot> items;

  OrderModel({
    required this.id,
    required this.userId,
    required this.userEmail,
    required this.date,
    required this.status,
    required this.subtotal,
    this.discount = 0,
    required this.vatTax,
    this.shippingFee = 0,
    required this.total,
    required this.shippingAddress,
    required this.paymentMethod,
    this.promoCode,
    this.payosOrderCode,
    required this.items,
  });

  factory OrderModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final rawItems = data['items'] as List? ?? [];
    return OrderModel(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      userEmail: data['userEmail'] as String? ?? '',
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      status: data['status'] as String? ?? 'pending',
      subtotal: (data['subtotal'] as num?)?.toDouble() ?? 0.0,
      discount: (data['discount'] as num?)?.toDouble() ?? 0.0,
      vatTax: (data['vatTax'] as num?)?.toDouble() ?? 0.0,
      shippingFee: (data['shippingFee'] as num?)?.toDouble() ?? 0.0,
      total: (data['total'] as num?)?.toDouble() ?? 0.0,
      shippingAddress: data['shippingAddress'] as String? ?? '',
      paymentMethod: data['paymentMethod'] as String? ?? 'cod',
      promoCode: data['promoCode'] as String?,
      payosOrderCode: data['payosOrderCode'] as int?,
      items: rawItems.map((e) => OrderItemSnapshot.fromMap(e as Map<String, dynamic>)).toList(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'userEmail': userEmail,
      'date': Timestamp.fromDate(date),
      'status': status,
      'subtotal': subtotal,
      'discount': discount,
      'vatTax': vatTax,
      'shippingFee': shippingFee,
      'total': total,
      'shippingAddress': shippingAddress,
      'paymentMethod': paymentMethod,
      'promoCode': promoCode,
      'payosOrderCode': payosOrderCode,
      'items': items.map((e) => e.toMap()).toList(),
    };
  }
}
