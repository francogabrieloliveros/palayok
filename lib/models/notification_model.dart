import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationModel {
  final String id;
  final String
  type; // Kind of notification: ("suggestion", "request", "pickup")
  final String title;
  final String body;
  final String itemId;
  final bool isRead;
  final DateTime createdAt;

  NotificationModel({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.itemId,
    this.isRead = false,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'type': type,
      'title': title,
      'body': body,
      'itemId': itemId,
      'isRead': isRead,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory NotificationModel.fromMap(
    Map<String, dynamic> map,
    String documentId,
  ) {
    return NotificationModel(
      id: documentId,
      type: map['type'] ?? 'suggestion',
      title: map['title'] ?? '',
      body: map['body'] ?? '',
      itemId: map['itemId'] ?? '',
      isRead: map['isRead'] ?? false,
      createdAt: (map['createdAt'] as Timestamp).toDate(),
    );
  }

  /// Return copy of notification with updated fields.
  NotificationModel copyWith({bool? isRead}) {
    return NotificationModel(
      id: id,
      type: type,
      title: title,
      body: body,
      itemId: itemId,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }
}
