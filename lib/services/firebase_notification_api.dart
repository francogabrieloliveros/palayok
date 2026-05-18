import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import '../models/notification_model.dart';
import '../models/item_model.dart';

class FirebaseNotificationAPI {
  static final FirebaseFirestore db = FirebaseFirestore.instance;

  // Stream all notifications for a user of a specific type, newest first.
  Stream<List<NotificationModel>> getNotifications(String uid, String type) {
    return db
        .collection('users')
        .doc(uid)
        .collection('notifications')
        .where('type', isEqualTo: type)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => NotificationModel.fromMap(doc.data(), doc.id))
              .toList(),
        );
  }

  // Stream unread notification count.
  Stream<int> getUnreadCount(String uid) {
    return db
        .collection('users')
        .doc(uid)
        .collection('notifications')
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  // Write a single notification to a user's subcollection.
  Future<void> _writeNotification(
    String uid,
    NotificationModel notification,
  ) async {
    await db
        .collection('users')
        .doc(uid)
        .collection('notifications')
        .add(notification.toMap());
  }

  // Notifies suggestions to applicable users
  Future<void> sendSuggestionNotifications(ItemModel item) async {
    try {
      final usersSnap = await db
          .collection('users')
          .where('notifySuggestions', isEqualTo: true)
          .get();

      for (final doc in usersSnap.docs) {
        final uid = doc.id;
        final data = doc.data();

        // Skip the item owner
        if (uid == item.ownerId) continue;

        final userPrefs = List<String>.from(data['preferences'] ?? []);
        final hasTagOverlap = item.tags.any((tag) => userPrefs.contains(tag));
        if (!hasTagOverlap) continue;

        // Check proximity
        final userLat = data['latitude']?.toDouble();
        final userLng = data['longitude']?.toDouble();
        final userRange = data['range']?.toInt() ?? 10;

        if (userLat != null && userLng != null) {
          final distanceMeters = Geolocator.distanceBetween(
            userLat,
            userLng,
            item.latitude,
            item.longitude,
          );
          final distanceKm = distanceMeters / 1000.0;
          if (distanceKm > userRange) continue;
        }

        // Write notification
        await _writeNotification(
          uid,
          NotificationModel(
            id: '',
            type: 'suggestion',
            title: 'New item near you!',
            body: '"${item.productName}" was just posted near your area.',
            itemId: item.id,
            createdAt: DateTime.now(),
          ),
        );
      }
    } catch (e,s) {
      print('[NotificationAPI] ERROR: $e');
      print('[NotificationAPI] STACK: $s');
      rethrow;
    }
  }

  // Notifies the item owner.
  Future<void> sendRequestNotification({
    required String ownerUid,
    required String claimerusername,
    required ItemModel item,
  }) async {
    try {
      // Check owner's notifyRequests preference
      final ownerDoc = await db.collection('users').doc(ownerUid).get();
      final notifyRequests = ownerDoc.data()?['notifyRequests'] ?? true;
      if (!notifyRequests) return;

      await _writeNotification(
        ownerUid,
        NotificationModel(
          id: '',
          type: 'request',
          title: 'Someone requested your item!',
          body: '@$claimerusername wants "${item.productName}".',
          itemId: item.id,
          createdAt: DateTime.now(),
        ),
      );
    } catch (e,s) {
      print('[NotificationAPI] ERROR: $e');
      print('[NotificationAPI] STACK: $s');
      rethrow;
    }
  }

  // Notifies claimer
  Future<void> sendAcceptedNotification({
    required String claimerUid,
    required ItemModel item,
  }) async {
    try {
      final claimerDoc = await db.collection('users').doc(claimerUid).get();
      if (!(claimerDoc.data()?['notifyPickup'] ?? true)) return;

      await _writeNotification(
        claimerUid,
        NotificationModel(
          id: '',
          type: 'pickup',
          title: 'Request accepted!',
          body: 'Your request for "${item.productName}" has been accepted. Coordinate with the owner for pickup.',
          itemId: item.id,
          createdAt: DateTime.now(),
        ),
      );
    } catch (e,s) {
      print('[NotificationAPI] ERROR: $e');
      print('[NotificationAPI] STACK: $s');
      rethrow;
    }
  }

  // Mark a single notification as read.
  Future<void> markAsRead(String uid, String notificationId) async {
    try {
      await db
          .collection('users')
          .doc(uid)
          .collection('notifications')
          .doc(notificationId)
          .update({'isRead': true});
    } catch (e,s) {
      print('[NotificationAPI] ERROR: $e');
      print('[NotificationAPI] STACK: $s');
      rethrow;
    }
  }

  // Mark all notifications as read
  Future<void> markAllAsRead(String uid, String type) async {
    try {
      final batch = db.batch();
      final snap = await db
          .collection('users')
          .doc(uid)
          .collection('notifications')
          .where('type', isEqualTo: type)
          .where('isRead', isEqualTo: false)
          .get();

      for (final doc in snap.docs) {
        batch.update(doc.reference, {'isRead': true});
      }
      await batch.commit();
    } catch (e,s) {
      print('[NotificationAPI] ERROR: $e');
      print('[NotificationAPI] STACK: $s');
      rethrow;
    }
  }
}