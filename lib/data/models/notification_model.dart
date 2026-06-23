import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationModel {
  final String id;
  final String userId;
  final String title;
  final String body;
  final String type;  // 'order', 'promo', 'system'
  final DateTime timestamp;
  final bool isRead;

  NotificationModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.type,
    required this.timestamp,
    this.isRead = false,
  });

  factory NotificationModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return NotificationModel(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      title: data['title'] as String? ?? '',
      body: data['body'] as String? ?? '',
      type: data['type'] as String? ?? 'system',
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isRead: data['isRead'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'userId': userId, 'title': title, 'body': body,
    'type': type, 'timestamp': Timestamp.fromDate(timestamp), 'isRead': isRead,
  };

  NotificationModel copyWith({bool? isRead}) {
    return NotificationModel(
      id: id, userId: userId, title: title, body: body, type: type,
      timestamp: timestamp, isRead: isRead ?? this.isRead,
    );
  }
}
