import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';
import '../data/models/notification_model.dart';

class NotificationProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<NotificationModel> _notifications = [];
  bool _isLoading = false;
  String _selectedFilter = 'all'; // 'all', 'order', 'promo', 'system'
  StreamSubscription<QuerySnapshot>? _notifSubscription;

  List<NotificationModel> get notifications => _notifications;
  bool get isLoading => _isLoading;
  String get selectedFilter => _selectedFilter;
  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  List<NotificationModel> get filteredNotifications {
    if (_selectedFilter == 'all') return _notifications;
    return _notifications.where((n) => n.type == _selectedFilter).toList();
  }

  /// Lắng nghe thông báo real-time từ Firestore
  void listenToNotifications(String userId) {
    // Hủy subscription cũ nếu có
    _notifSubscription?.cancel();

    _isLoading = true;
    notifyListeners();

    _notifSubscription = _firestore
        .collection(AppConstants.colNotifications)
        .where('userId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .listen(
      (snapshot) {
        _notifications = snapshot.docs
            .map(NotificationModel.fromFirestore)
            .toList();
        _isLoading = false;
        notifyListeners();
      },
      onError: (e) {
        debugPrint('Lỗi lắng nghe thông báo: $e');
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  /// Dừng lắng nghe (khi logout)
  void stopListening() {
    _notifSubscription?.cancel();
    _notifSubscription = null;
    _notifications = [];
    _isLoading = false;
    notifyListeners();
  }

  /// Fetch một lần (dùng khi cần refresh thủ công)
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
      debugPrint('Lỗi fetch thông báo: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Đổi bộ lọc
  void setFilter(String filter) {
    if (_selectedFilter == filter) return;
    _selectedFilter = filter;
    notifyListeners();
  }

  /// Đánh dấu đã đọc một thông báo
  Future<void> markAsRead(String notifId, String userId) async {
    try {
      await _firestore
          .collection(AppConstants.colNotifications)
          .doc(notifId)
          .update({'isRead': true});
      final idx = _notifications.indexWhere((n) => n.id == notifId);
      if (idx >= 0) {
        _notifications[idx] = _notifications[idx].copyWith(isRead: true);
        notifyListeners();
      }
    } catch (_) {}
  }

  /// Đánh dấu đọc tất cả
  Future<void> markAllAsRead(String userId) async {
    try {
      final batch = _firestore.batch();
      for (final n in _notifications.where((n) => !n.isRead)) {
        batch.update(
          _firestore.collection(AppConstants.colNotifications).doc(n.id),
          {'isRead': true},
        );
      }
      await batch.commit();
      _notifications = _notifications.map((n) => n.copyWith(isRead: true)).toList();
      notifyListeners();
    } catch (_) {}
  }

  /// Xóa một thông báo
  Future<void> deleteNotification(String notifId) async {
    try {
      await _firestore
          .collection(AppConstants.colNotifications)
          .doc(notifId)
          .delete();
      _notifications.removeWhere((n) => n.id == notifId);
      notifyListeners();
    } catch (e) {
      debugPrint('Lỗi xóa thông báo: $e');
    }
  }

  /// Xóa tất cả thông báo đã đọc
  Future<void> deleteAllRead(String userId) async {
    try {
      final batch = _firestore.batch();
      final readNotifs = _notifications.where((n) => n.isRead).toList();
      for (final n in readNotifs) {
        batch.delete(
          _firestore.collection(AppConstants.colNotifications).doc(n.id),
        );
      }
      await batch.commit();
      _notifications.removeWhere((n) => n.isRead);
      notifyListeners();
    } catch (e) {
      debugPrint('Lỗi xóa thông báo đã đọc: $e');
    }
  }

  /// Thêm thông báo mới vào Firestore
  Future<void> addNotification(NotificationModel notif) async {
    try {
      await _firestore
          .collection(AppConstants.colNotifications)
          .add(notif.toFirestore());
      // Real-time listener sẽ tự cập nhật danh sách
    } catch (_) {}
  }

  /// Seed thông báo chào mừng khi đăng ký lần đầu
  Future<void> seedWelcomeNotifications(String userId) async {
    final now = DateTime.now();
    final notifications = [
      NotificationModel(
        id: '',
        userId: userId,
        type: 'promo',
        title: 'Chào mừng đến với Mona Fashion! 🎉',
        body: 'Dùng mã WELCOME20 để được giảm 20% cho đơn hàng đầu tiên!',
        timestamp: now,
      ),
      NotificationModel(
        id: '',
        userId: userId,
        type: 'promo',
        title: 'Ưu đãi độc quyền cho bạn 💎',
        body: 'Dùng mã MONA10 để giảm ngay 10% cho tất cả sản phẩm!',
        timestamp: now.subtract(const Duration(minutes: 1)),
      ),
    ];
    for (final n in notifications) {
      await addNotification(n);
    }
  }

  @override
  void dispose() {
    _notifSubscription?.cancel();
    super.dispose();
  }
}
