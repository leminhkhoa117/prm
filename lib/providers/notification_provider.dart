import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';
import '../data/models/notification_model.dart';

class NotificationProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<NotificationModel> _notifications = [];
  bool _isLoading = false;

  List<NotificationModel> get notifications => _notifications;
  bool get isLoading => _isLoading;
  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  Future<void> fetchNotifications(String userId) async {
    _isLoading = true;
    notifyListeners();
    try {
      final snapshot = await _firestore
          .collection(AppConstants.colNotifications)
          .where('userId', isEqualTo: userId)
          .orderBy('timestamp', descending: true)
          .get();
      _notifications = snapshot.docs.map(NotificationModel.fromFirestore).toList();
    } catch (e) {
      // ignore errors for demo
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> markAsRead(String notifId, String userId) async {
    try {
      await _firestore.collection(AppConstants.colNotifications).doc(notifId).update({'isRead': true});
      final idx = _notifications.indexWhere((n) => n.id == notifId);
      if (idx >= 0) {
        _notifications[idx] = _notifications[idx].copyWith(isRead: true);
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> markAllAsRead(String userId) async {
    try {
      final batch = _firestore.batch();
      for (final n in _notifications.where((n) => !n.isRead)) {
        batch.update(_firestore.collection(AppConstants.colNotifications).doc(n.id), {'isRead': true});
      }
      await batch.commit();
      _notifications = _notifications.map((n) => n.copyWith(isRead: true)).toList();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> addNotification(NotificationModel notif) async {
    try {
      await _firestore.collection(AppConstants.colNotifications).add(notif.toFirestore());
      await fetchNotifications(notif.userId);
    } catch (_) {}
  }

  Future<void> seedWelcomeNotifications(String userId) async {
    final now = DateTime.now();
    final notifications = [
      NotificationModel(
        id: '', userId: userId, type: 'promo',
        title: 'Chào mừng đến với Mona Fashion! 🎉',
        body: 'Dùng mã WELCOME20 để được giảm 20% cho đơn hàng đầu tiên!',
        timestamp: now,
      ),
      NotificationModel(
        id: '', userId: userId, type: 'promo',
        title: 'Ưu đãi độc quyền cho bạn 💎',
        body: 'Dùng mã MONA10 để giảm ngay 10% cho tất cả sản phẩm!',
        timestamp: now.subtract(const Duration(minutes: 1)),
      ),
    ];
    for (final n in notifications) {
      await addNotification(n);
    }
  }
}
