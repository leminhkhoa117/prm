import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../data/models/promo_model.dart';

class PromoProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<PromoModel> _promos = [];
  bool _isLoading = false;
  String? _error;

  List<PromoModel> get promos => _promos;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Tải danh sách các mã khuyến mãi từ Firestore
  Future<void> fetchPromos() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final snapshot = await _firestore.collection('promos').get();
      _promos = snapshot.docs.map((doc) => PromoModel.fromFirestore(doc)).toList();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Thêm mã khuyến mãi mới vào Firestore
  Future<bool> addPromo(PromoModel promo) async {
    try {
      // Lưu với document ID chính là mã code viết hoa
      await _firestore
          .collection('promos')
          .doc(promo.code.toUpperCase())
          .set(promo.toFirestore());
      
      // Cập nhật local
      _promos.removeWhere((p) => p.code == promo.code.toUpperCase());
      _promos.add(promo);
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// Xóa mã khuyến mãi từ Firestore
  Future<bool> deletePromo(String code) async {
    try {
      await _firestore.collection('promos').doc(code.toUpperCase()).delete();
      _promos.removeWhere((p) => p.code == code.toUpperCase());
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// Kiểm tra và xác thực mã khuyến mãi động từ Firestore
  Future<PromoModel?> validatePromoCode(String code) async {
    try {
      final doc = await _firestore.collection('promos').doc(code.toUpperCase()).get();
      if (doc.exists) {
        final promo = PromoModel.fromFirestore(doc);
        if (promo.isValid) {
          return promo;
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
