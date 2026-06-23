import 'package:cloud_firestore/cloud_firestore.dart';

class ProductModel {
  final String id;
  final String name;
  final String categoryId;
  final double price;
  final double? salePrice;
  final List<String> images;
  final List<String> sizes;
  final List<String> colors;
  final String material;
  final String description;
  final String careGuide;
  final double rating;
  final int reviewCount;
  final List<String> tags;
  final bool isNew;
  final bool isFeatured;
  final int stock;
  final DateTime createdAt;

  ProductModel({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.price,
    this.salePrice,
    required this.images,
    required this.sizes,
    required this.colors,
    this.material = '',
    this.description = '',
    this.careGuide = '',
    this.rating = 0.0,
    this.reviewCount = 0,
    this.tags = const [],
    this.isNew = false,
    this.isFeatured = false,
    this.stock = 0,
    required this.createdAt,
  });

  double get displayPrice => salePrice ?? price;
  bool get isOnSale => salePrice != null && salePrice! < price;
  double get discountPercent => isOnSale ? ((price - salePrice!) / price * 100).roundToDouble() : 0;

  factory ProductModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ProductModel(
      id: doc.id,
      name: data['name'] as String? ?? '',
      categoryId: data['categoryId'] as String? ?? '',
      price: (data['price'] as num?)?.toDouble() ?? 0.0,
      salePrice: (data['salePrice'] as num?)?.toDouble(),
      images: List<String>.from(data['images'] as List? ?? []),
      sizes: List<String>.from(data['sizes'] as List? ?? []),
      colors: List<String>.from(data['colors'] as List? ?? []),
      material: data['material'] as String? ?? '',
      description: data['description'] as String? ?? '',
      careGuide: data['careGuide'] as String? ?? '',
      rating: (data['rating'] as num?)?.toDouble() ?? 0.0,
      reviewCount: data['reviewCount'] as int? ?? 0,
      tags: List<String>.from(data['tags'] as List? ?? []),
      isNew: data['isNew'] as bool? ?? false,
      isFeatured: data['isFeatured'] as bool? ?? false,
      stock: data['stock'] as int? ?? 0,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'categoryId': categoryId,
      'price': price,
      'salePrice': salePrice,
      'images': images,
      'sizes': sizes,
      'colors': colors,
      'material': material,
      'description': description,
      'careGuide': careGuide,
      'rating': rating,
      'reviewCount': reviewCount,
      'tags': tags,
      'isNew': isNew,
      'isFeatured': isFeatured,
      'stock': stock,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
