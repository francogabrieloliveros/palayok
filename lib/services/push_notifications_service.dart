import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:googleapis_auth/auth_io.dart';
// import 'package:http/http.dart' as http;
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class PushNotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  /// Call once on app start — requests permission and saves token
  static Future<void> initialize() async {
    tz.initializeTimeZones();
    try {
      final String timeZoneName =
          (await FlutterTimezone.getLocalTimezone()).identifier;
      tz.setLocalLocation(tz.getLocation(timeZoneName));
      debugPrint('Detected and set local timezone: $timeZoneName');
    } catch (e) {
      debugPrint('Could not get local timezone: $e');
    }

    // Request permission (required for iOS, recommended for Android 13+)
    await _messaging.requestPermission(alert: true, badge: true, sound: true);

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const initSettings = InitializationSettings(android: androidSettings);
    await _localNotifications.initialize(initSettings);

    // const channel = AndroidNotificationChannel(
    //   'default_channel',
    //   'General Notifications',
    //   importance: Importance.high,
    // );

    // Save token to Firestore
    await _saveToken();

    // Refresh token if it changes
    _messaging.onTokenRefresh.listen(_updateToken);

    // Handle foreground messages (app is open)
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final notification = message.notification;
      if (notification == null) return;

      _localNotifications.show(
        notification.hashCode,
        notification.title,
        notification.body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'default_channel',
            'General Notifications',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
      );
    });
  }

  static Future<void> _saveToken() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final token = await _messaging.getToken();
    if (token == null) return;

    await _db.collection('users').doc(uid).update({'fcmToken': token});
    debugPrint('FCM token saved for user $uid');
  }

  static Future<void> _updateToken(String token) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    await _db.collection('users').doc(uid).update({'fcmToken': token});
    debugPrint('FCM token refreshed for user $uid');
  }

  static Future<void> schedulePickupReminder(
    String itemName,
    DateTime meetupTime,
  ) async {
    var scheduledTime = meetupTime.subtract(const Duration(hours: 1));
    var notificationBody = 'You have a pickup for "$itemName" in 1 hour!';

    // If the 1-hour-prior scheduled time is in the past, but the meetup itself is still in the future:
    if (scheduledTime.isBefore(DateTime.now())) {
      if (meetupTime.isBefore(DateTime.now())) return; // Meetup is already in the past
      // Less than 1 hour away: schedule for 2 seconds in the future
      scheduledTime = DateTime.now().add(const Duration(seconds: 2));
      notificationBody = 'You have an upcoming pickup for "$itemName" soon!';
    }

    final tzDateTime = tz.TZDateTime.from(scheduledTime, tz.local);

    await _localNotifications.zonedSchedule(
      itemName.hashCode, // Unique ID per item
      'Pickup Reminder',
      notificationBody,
      tzDateTime,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'pickup_channel',
          'Pickup Reminders',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
    debugPrint('Scheduled pickup reminder for $tzDateTime');
  }

  /// Sends a push notification to a specific FCM token
  static Future<void> sendPushNotification({
    required String targetFcmToken,
    required String title,
    required String body,
  }) async {
    try {
      // Load the service account from assets
      final serviceAccountJson = await rootBundle.loadString(
        'assets/service_account.json',
      );
      final credentials = ServiceAccountCredentials.fromJson(
        serviceAccountJson,
      );

      // Request authorization scopes for FCM
      final scopes = ['https://www.googleapis.com/auth/firebase.messaging'];
      final client = await clientViaServiceAccount(credentials, scopes);

      final projectId = credentials.projectId;
      final url =
          'https://fcm.googleapis.com/v1/projects/$projectId/messages:send';

      // FCM HTTP v1 API payload
      final payload = {
        'message': {
          'token': targetFcmToken,
          'notification': {'title': title, 'body': body},
        },
      };

      final response = await client.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      if (response.statusCode == 200) {
        debugPrint('Push notification sent successfully to $targetFcmToken');
      } else {
        debugPrint('Failed to send push notification: ${response.body}');

        // Automatically clean up dead tokens
        if (response.body.contains('UNREGISTERED')) {
          final snapshot = await _db
              .collection('users')
              .where('fcmToken', isEqualTo: targetFcmToken)
              .get();

          for (var doc in snapshot.docs) {
            await doc.reference.update({'fcmToken': FieldValue.delete()});
          }
          debugPrint('Successfully removed unregistered token from Firestore.');
        }
      }

      client.close();
    } catch (e) {
      debugPrint('Error sending push notification: $e');
    }
  }
}
