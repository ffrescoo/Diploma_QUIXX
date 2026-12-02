import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class PushNotificationService {
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;

  Future<void> init() async {
    try {
      final settings = await _fcm.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      debugPrint(
        'Push permission: ${settings.authorizationStatus}',
      );

      if (settings.authorizationStatus !=
          AuthorizationStatus.authorized &&
          settings.authorizationStatus !=
              AuthorizationStatus.provisional) {
        debugPrint('Push permission not granted.');
        return;
      }

      debugPrint('Push permission granted.');

      try {
        final token = await _fcm.getToken();

        if (token != null) {
          debugPrint('FCM Token received: $token');
          await _saveTokenToDatabase(token);
        } else {
          debugPrint('FCM token is null.');
        }
      } catch (e, stack) {
        debugPrint('FCM TOKEN ERROR: $e');
        debugPrintStack(stackTrace: stack);
      }

      _fcm.onTokenRefresh.listen(
            (token) async {
          debugPrint('FCM token refreshed.');
          await _saveTokenToDatabase(token);
        },
        onError: (e) {
          debugPrint('FCM refresh error: $e');
        },
      );

      FirebaseMessaging.onMessage.listen((message) {
        debugPrint(
          'Foreground message: ${message.notification?.title}',
        );
      });
    } catch (e, stack) {
      debugPrint('Push initialization error: $e');
      debugPrintStack(stackTrace: stack);
    }
  }

  Future<void> _saveTokenToDatabase(String token) async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;

      if (userId == null) {
        debugPrint('No logged-in user. Token not saved.');
        return;
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .set({
        'fcmTokens': FieldValue.arrayUnion([token]),
      }, SetOptions(merge: true));

      debugPrint('FCM token saved to Firestore.');
    } catch (e) {
      debugPrint('Firestore token save error: $e');
    }
  }
}