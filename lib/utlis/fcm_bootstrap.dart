import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:whippy_bois/firebase_options.dart';

/// Top-level background handler — must be a top-level function.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint(
    'FCM background: ${message.messageId} '
    'title=${message.notification?.title} data=${message.data}',
  );
}

/// Shared FCM bootstrap for customer + driver apps.
class FcmBootstrap {
  static bool _initialized = false;

  /// Same slug rules as admin notification sender.
  static String areaTopic(String area) {
    final slug = area.trim().toLowerCase().replaceAll(' ', '_');
    return 'area_$slug';
  }

  static Future<void> ensureInitialized() async {
    if (_initialized) return;
    _initialized = true;

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    final messaging = FirebaseMessaging.instance;

    // iOS + Android 13+ permission
    final settings = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
      announcement: false,
      carPlay: false,
      criticalAlert: false,
    );
    debugPrint('FCM permission: ${settings.authorizationStatus}');

    await messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    // On iOS, FCM token requires APNs token first
    final isIos = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    if (isIos) {
      await _waitForApnsToken(messaging);
    }

    try {
      final token = await messaging.getToken();
      debugPrint(
        'FCM token: ${token != null ? '${token.substring(0, 12)}…' : 'null'}',
      );
      await _saveToken(token);
    } catch (e) {
      debugPrint('FCM getToken error: $e');
      // Retry once after short delay (common on iOS cold start)
      try {
        await Future<void>.delayed(const Duration(seconds: 2));
        if (isIos) {
          await _waitForApnsToken(messaging);
        }
        final token = await messaging.getToken();
        debugPrint(
          'FCM token retry: ${token != null ? '${token.substring(0, 12)}…' : 'null'}',
        );
        await _saveToken(token);
      } catch (e2) {
        debugPrint('FCM getToken retry error: $e2');
      }
    }

    messaging.onTokenRefresh.listen(_saveToken);
  }

  static Future<void> _waitForApnsToken(FirebaseMessaging messaging) async {
    for (var i = 0; i < 10; i++) {
      final apns = await messaging.getAPNSToken();
      if (apns != null) {
        debugPrint('APNs token ready');
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    debugPrint('APNs token not ready yet — getToken may fail until registered');
  }

  static Future<void> _saveToken(String? token) async {
    if (token == null || token.isEmpty) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final db = FirebaseFirestore.instance;
    final payload = {
      'fcmToken': token,
      'fcmUpdatedAt': FieldValue.serverTimestamp(),
      'fcmPlatform': defaultTargetPlatform.name,
    };

    try {
      final customer = db.collection('customers').doc(uid);
      if ((await customer.get()).exists) {
        await customer.set(payload, SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint('Save customer fcmToken error: $e');
    }

    try {
      final driver = db.collection('drivers').doc(uid);
      if ((await driver.get()).exists) {
        await driver.set(payload, SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint('Save driver fcmToken error: $e');
    }
  }

  /// Subscribe customer to area + street topics (matches admin send topics).
  static Future<void> subscribeCustomerTopics({
    String? area,
    List<String> streetIds = const [],
    String? streetName,
  }) async {
    final messaging = FirebaseMessaging.instance;

    if (area != null && area.trim().isNotEmpty) {
      final topic = areaTopic(area);
      try {
        await messaging.subscribeToTopic(topic);
        debugPrint('Subscribed to $topic');
      } catch (e) {
        debugPrint('Area subscribe error ($topic): $e');
      }
    }

    for (final id in streetIds) {
      if (id.trim().isEmpty) continue;
      try {
        await messaging.subscribeToTopic('street_$id');
        await messaging.subscribeToTopic('street_${id}_proximity');
        debugPrint('Subscribed to street_$id');
      } catch (e) {
        debugPrint('Street subscribe error ($id): $e');
      }
    }

    if (streetIds.isEmpty &&
        streetName != null &&
        streetName.trim().isNotEmpty) {
      try {
        final snap = await FirebaseFirestore.instance
            .collection('streets')
            .where('name', isEqualTo: streetName.trim())
            .get();
        for (final doc in snap.docs) {
          await messaging.subscribeToTopic('street_${doc.id}');
          await messaging.subscribeToTopic('street_${doc.id}_proximity');
          debugPrint('Subscribed to street_${doc.id} (by name)');
        }
      } catch (e) {
        debugPrint('Street-by-name subscribe error: $e');
      }
    }
  }

  static Future<void> subscribeDriverTopics() async {
    try {
      await FirebaseMessaging.instance.subscribeToTopic('all_drivers');
      debugPrint('Subscribed to all_drivers');
    } catch (e) {
      debugPrint('Driver topic subscribe error: $e');
    }
  }
}
