import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/notification_model.dart';
import '../models/item_model.dart';
import '../services/firebase_notification_api.dart';

class NotificationProvider with ChangeNotifier {
  final FirebaseNotificationAPI _service = FirebaseNotificationAPI();

  Stream<List<NotificationModel>>? _suggestionStream;
  Stream<List<NotificationModel>>? _requestStream;
  Stream<List<NotificationModel>>? _pickupStream;
  Stream<int>? _unreadCountStream;

  Stream<List<NotificationModel>>? get suggestionStream => _suggestionStream;
  Stream<List<NotificationModel>>? get requestStream => _requestStream;
  Stream<List<NotificationModel>>? get pickupStream => _pickupStream;
  Stream<int>? get unreadCountStream => _unreadCountStream;

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  void fetchNotifications() {
    final uid = _uid;
    if (uid == null) return;

    _suggestionStream = _service.getNotifications(uid, 'suggestion');
    _requestStream = _service.getNotifications(uid, 'request');
    _pickupStream = _service.getNotifications(uid, 'pickup');
    _unreadCountStream = _service.getUnreadCount(uid);

    notifyListeners();
  }

  Future<void> onItemPosted(ItemModel item) async {
    await _service.sendSuggestionNotifications(item);
  }

  Future<void> onItemRequested({
    required String ownerUid,
    required String claimerUsername,
    required ItemModel item,
  }) async {
    await _service.sendRequestNotification(
      ownerUid: ownerUid,
      claimerusername: claimerUsername,
      item: item,
    );
  }

  Future<void> onClaimAccepted({
    required String claimerUid,
    required ItemModel item,
  }) async {
    await _service.sendAcceptedNotification(claimerUid: claimerUid, item: item);
  }

  Future<void> onClaimRejected({
    required String claimerUid,
    required ItemModel item,
  }) async {
    await _service.sendRejectedNotification(claimerUid: claimerUid, item: item);
  }

  Future<void> markAsRead(String notificationId) async {
    final uid = _uid;
    if (uid == null) return;
    await _service.markAsRead(uid, notificationId);
  }

  Future<void> markAllAsRead(String type) async {
    final uid = _uid;
    if (uid == null) return;
    await _service.markAllAsRead(uid, type);
  }
}
