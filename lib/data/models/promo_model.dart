import 'package:cloud_firestore/cloud_firestore.dart';

class PromoModel {
  final String code;
  final double discountRate;
  final String description;
  final bool isActive;
  final DateTime expiryDate;

  PromoModel({
    required this.code,
    required this.discountRate,
    required this.description,
    required this.isActive,
    required this.expiryDate,
  });

  bool get isExpired => DateTime.now().isAfter(expiryDate);
  bool get isValid => isActive && !isExpired;

  factory PromoModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PromoModel(
      code: doc.id.toUpperCase(),
      discountRate: (data['discountRate'] as num?)?.toDouble() ?? 0.0,
      description: data['description'] as String? ?? '',
      isActive: data['isActive'] as bool? ?? true,
      expiryDate: (data['expiryDate'] as Timestamp?)?.toDate() ?? DateTime.now().add(const Duration(days: 30)),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'discountRate': discountRate,
      'description': description,
      'isActive': isActive,
      'expiryDate': Timestamp.fromDate(expiryDate),
    };
  }
}
