import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';
import '../data/models/order_model.dart';

class OrderProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<OrderModel> _orders = [];
  bool _isLoading = false;
  String? _error;

  List<OrderModel> get orders => _orders;
  bool get isLoading => _isLoading;
  String? get error => _error;

  List<OrderModel> get pendingOrders => _orders.where((o) => o.status == AppConstants.statusPending || o.status == AppConstants.statusProcessing).toList();
  List<OrderModel> get shippingOrders => _orders.where((o) => o.status == AppConstants.statusShipping).toList();
  List<OrderModel> get deliveredOrders => _orders.where((o) => o.status == AppConstants.statusDelivered).toList();
  List<OrderModel> get cancelledOrders => _orders.where((o) => o.status == AppConstants.statusCancelled).toList();

  Future<void> fetchUserOrders(String userId) async {
    _isLoading = true;
    notifyListeners();
    try {
      final snapshot = await _firestore
          .collection(AppConstants.colOrders)
          .where('userId', isEqualTo: userId)
          .orderBy('date', descending: true)
          .get();
      _orders = snapshot.docs.map((doc) => OrderModel.fromFirestore(doc)).toList();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> placeOrder(OrderModel order) async {
    try {
      final docRef = await _firestore
          .collection(AppConstants.colOrders)
          .add(order.toFirestore());
      await fetchUserOrders(order.userId);
      return docRef.id;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return null;
    }
  }

  Future<void> cancelOrder(String orderId, String userId) async {
    try {
      await _firestore.collection(AppConstants.colOrders).doc(orderId).update(
        {'status': AppConstants.statusCancelled},
      );
      await fetchUserOrders(userId);
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Admin only
  Future<void> fetchAllOrders() async {
    _isLoading = true;
    notifyListeners();
    try {
      final snapshot = await _firestore
          .collection(AppConstants.colOrders)
          .orderBy('date', descending: true)
          .limit(100)
          .get();
      _orders = snapshot.docs.map((doc) => OrderModel.fromFirestore(doc)).toList();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateOrderStatus(String orderId, String status) async {
    try {
      await _firestore.collection(AppConstants.colOrders).doc(orderId).update({'status': status});
      final idx = _orders.indexWhere((o) => o.id == orderId);
      if (idx >= 0) {
        // refresh
        if (_orders[idx].userId.isNotEmpty) {
          await fetchAllOrders();
        }
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }
}
