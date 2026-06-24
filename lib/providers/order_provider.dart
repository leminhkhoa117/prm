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

  Future<bool> updateOrderStatus(String orderId, String status) async {
    try {
      await _firestore.collection(AppConstants.colOrders).doc(orderId).update({'status': status});
      
      final idx = _orders.indexWhere((o) => o.id == orderId);
      if (idx >= 0) {
        final oldOrder = _orders[idx];
        _orders[idx] = OrderModel(
          id: oldOrder.id,
          userId: oldOrder.userId,
          userEmail: oldOrder.userEmail,
          date: oldOrder.date,
          status: status,
          subtotal: oldOrder.subtotal,
          discount: oldOrder.discount,
          vatTax: oldOrder.vatTax,
          shippingFee: oldOrder.shippingFee,
          total: oldOrder.total,
          shippingAddress: oldOrder.shippingAddress,
          paymentMethod: oldOrder.paymentMethod,
          items: oldOrder.items,
          promoCode: oldOrder.promoCode,
          payosOrderCode: oldOrder.payosOrderCode,
        );

        // Tự động tạo thông báo gửi tới khách hàng
        final orderTitle = 'Cập nhật Đơn hàng #${orderId.length > 8 ? orderId.substring(0, 8).toUpperCase() : orderId.toUpperCase()}';
        String orderBody = '';
        switch (status) {
          case 'processing':
            orderBody = 'Đơn hàng của bạn đã được xác nhận và đang được chuẩn bị hàng.';
            break;
          case 'shipping':
            orderBody = 'Đơn hàng của bạn đã được bàn giao cho bên vận chuyển và đang được giao tới bạn.';
            break;
          case 'delivered':
            orderBody = 'Đơn hàng của bạn đã được giao thành công. Cảm ơn bạn đã mua sắm!';
            break;
          case 'cancelled':
            orderBody = 'Đơn hàng của bạn đã bị hủy trên hệ thống.';
            break;
          default:
            orderBody = 'Trạng thái đơn hàng của bạn đã thay đổi thành: ${AppConstants.statusLabels[status] ?? status}.';
        }

        await _firestore.collection(AppConstants.colNotifications).add({
          'userId': oldOrder.userId,
          'title': orderTitle,
          'body': orderBody,
          'type': 'order',
          'isRead': false,
          'createdAt': Timestamp.now(),
        });

        notifyListeners();
      }
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }
}
