import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:whippy_bois/firebase_options.dart';
import 'package:whippy_bois/loyalty/voucher_qr_screen.dart';
import 'package:whippy_bois/utlis/app_navigation.dart';
import 'package:whippy_bois/utlis/customer_push_service.dart';

/// Foreground me bhi system tray notification dikhane ke liye.
final FlutterLocalNotificationsPlugin _localNotifications =
    FlutterLocalNotificationsPlugin();

bool _localNotifInit = false;

Future<void> _initLocalNotifications() async {
  if (_localNotifInit) return;
  _localNotifInit = true;
  const settings = InitializationSettings(
    android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    iOS: DarwinInitializationSettings(
      // Permission is requested after login via LocationConsentService.
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    ),
  );
  try {
    await _localNotifications.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: _handleLocalNotificationTap,
    );
    // Channels — FCM payload ke channel_id se match karte hain
    const channel = AndroidNotificationChannel(
      'customer_alerts',
      'Customer Alerts',
      description: 'Driver proximity alerts',
      importance: Importance.high,
    );
    const driverChannel = AndroidNotificationChannel(
      'driver_alerts',
      'Driver Alerts',
      description: 'Customer order alerts',
      importance: Importance.high,
    );
    const highChannel = AndroidNotificationChannel(
      'high_importance_channel',
      'High Importance',
      description: 'Important notifications',
      importance: Importance.high,
    );
    // Foreground-service channels used by flutter_background_service. Custom
    // channel ids must already exist or Android O+ will not show the service
    // notification.
    const driverTrackingChannel = AndroidNotificationChannel(
      'driver_tracking',
      'Driver Tracking',
      description: 'Keeps driver proximity tracking active while online',
      importance: Importance.low,
    );
    const customerTrackingChannel = AndroidNotificationChannel(
      'customer_location_tracking',
      'Location Sharing',
      description: 'Keeps customer street updates active for nearby van alerts',
      importance: Importance.low,
    );
    final android = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.createNotificationChannel(channel);
    await android?.createNotificationChannel(driverChannel);
    await android?.createNotificationChannel(highChannel);
    await android?.createNotificationChannel(driverTrackingChannel);
    await android?.createNotificationChannel(customerTrackingChannel);
  } catch (e) {
    debugPrint('Local notifications init error: $e');
  }
}

const Set<String> _loyaltyTapTypes = {
  'reward_unlocked',
  'reward_claimed',
  'referral_bonus',
  'voucher_issued',
  'voucher_redeemed',
};

const Set<String> _driverTapTypes = {
  'driver_notification',
  'route_time_slot',
  'proximity_notification',
  'driver_coming',
};

void _routeNotificationTap(Map<String, dynamic> data) {
  final code = (data['code'] ?? '').toString().trim();
  if (code.isNotEmpty) {
    final navigator = appNavigatorKey.currentState;
    if (navigator != null) {
      navigator.push(
        MaterialPageRoute<void>(builder: (_) => VoucherQrScreen(code: code)),
      );
    }
    return;
  }
  final type = (data['type'] ?? '').toString();
  if (_loyaltyTapTypes.contains(type)) {
    requestedCustomerTab.value = 2;
    return;
  }
  // Route/driver alerts are actionable on the home tab (nearby drivers).
  if (_driverTapTypes.contains(type)) {
    requestedCustomerTab.value = 0;
  }
}

void _handleLocalNotificationTap(NotificationResponse response) {
  final payload = response.payload;
  if (payload == null || payload.isEmpty) return;
  try {
    final decoded = jsonDecode(payload);
    if (decoded is! Map) return;
    _routeNotificationTap(Map<String, dynamic>.from(decoded));
  } catch (e) {
    debugPrint('Local notification payload error: $e');
  }
}

/// Foreground FCM message aaye to system tray me notification dikhao.
///
/// iOS/macOS already render the banner themselves (foreground presentation
/// options), so showing a local notification there would duplicate it.
Future<void> showForegroundNotification(RemoteMessage message) async {
  final notif = message.notification;
  if (notif == null) return;
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  await _initLocalNotifications();
  const driverTypes = {
    'driver_notification',
    'driver_coming',
    'driver_outside',
    'new_booking',
  };
  final channelId = message.data['type'] == 'proximity_notification'
      ? 'customer_alerts'
      : driverTypes.contains(message.data['type'])
      ? 'driver_alerts'
      : 'high_importance_channel';
  try {
    await _localNotifications.show(
      id: message.hashCode,
      title: notif.title ?? 'Notification',
      body: notif.body ?? '',
      payload: jsonEncode(message.data),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelId == 'customer_alerts'
              ? 'Customer Alerts'
              : channelId == 'driver_alerts'
              ? 'Driver Alerts'
              : 'High Importance',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          enableVibration: true,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  } catch (e) {
    debugPrint('showForegroundNotification error: $e');
  }
}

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

    // NOTE: Notification permission is NOT requested here.
    // It is requested AFTER sign-in (RoleLogin / LocationConsentService).
    // Still enable iOS foreground presentation so banners show once allowed.
    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );

    await _initLocalNotifications();

    // Foreground me message aaye to system tray notification dikhao
    // (Android notification messages foreground me auto-display nahi hote).
    FirebaseMessaging.onMessage.listen((message) {
      debugPrint(
        'FCM foreground: ${message.messageId} '
        'title=${message.notification?.title}',
      );
      showForegroundNotification(message);
    });

    // Refresh listener registered up-front — safe even before login, and
    // again synced after login below.
    FirebaseMessaging.instance.onTokenRefresh.listen(_saveToken);

    // Save whatever token we can right now (may be a no-op pre-login).
    await syncToken();

    // Whenever a user logs in (any role, any entry path), persist the device
    // token onto their Firestore document. This fixes tokens never being saved
    // because ensureInitialized() runs before sign-in.
    FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) {
        syncToken();
      }
    });
  }

  /// Once per process: drop any cached sandbox token when running a
  /// Release/TestFlight build so Firestore gets a production FCM token.
  static bool _didForceProductionRefresh = false;

  /// Fetch the current FCM token and persist it to the signed-in user's
  /// `customers/{uid}` and/or `drivers/{uid}` document. Safe to call any time;
  /// does nothing if no user is signed in yet.
  static Future<void> syncToken() async {
    if (FirebaseAuth.instance.currentUser == null) {
      debugPrint('FCM syncToken skipped — no signed-in user yet');
      return;
    }

    final messaging = FirebaseMessaging.instance;
    final isIos = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

    try {
      final settings = await messaging.getNotificationSettings();
      debugPrint(
        'FCM auth status: ${settings.authorizationStatus} '
        'release=$kReleaseMode profile=$kProfileMode',
      );

      // TestFlight/App Store use production APNs. A token saved from an Xcode
      // debug/simulator run is sandbox and will NOT deliver to TestFlight.
      if (isIos &&
          (kReleaseMode || kProfileMode) &&
          !_didForceProductionRefresh) {
        _didForceProductionRefresh = true;
        try {
          await messaging.deleteToken();
          debugPrint(
            '🔄 Cleared cached FCM token — fetching production token for TestFlight',
          );
        } catch (e) {
          debugPrint('deleteToken (production refresh) error: $e');
        }
        await Future<void>.delayed(const Duration(seconds: 1));
      }

      if (isIos) {
        await _waitForApnsToken(messaging);
      }
      final token = await messaging.getToken();
      debugPrint(
        'FCM token: ${token != null ? '${token.substring(0, 20)}…' : 'null'} '
        '(${kReleaseMode || kProfileMode ? 'production' : 'development'})',
      );
      if (token == null && isIos) {
        debugPrint(
          '❌ iOS FCM token is null. Check: physical device, Push capability, '
          'and Firebase Cloud Messaging APNs Auth Key (.p8).',
        );
      }
      await _saveToken(token);
    } catch (e) {
      debugPrint('FCM getToken error: $e');
      // Retry once after short delay (common on iOS cold start)
      try {
        await Future<void>.delayed(const Duration(seconds: 3));
        if (isIos) {
          await _waitForApnsToken(messaging);
        }
        final token = await messaging.getToken();
        debugPrint(
          'FCM token retry: ${token != null ? '${token.substring(0, 20)}…' : 'null'}',
        );
        await _saveToken(token);
      } catch (e2) {
        debugPrint('FCM getToken retry error: $e2');
      }
    }
  }

  static Future<void> _waitForApnsToken(FirebaseMessaging messaging) async {
    // iOS can take longer after first permission grant
    for (var i = 0; i < 20; i++) {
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
      // Helps diagnose sandbox-vs-production delivery issues
      'fcmApsEnv': (kReleaseMode || kProfileMode)
          ? 'production'
          : 'development',
    };

    try {
      final customer = db.collection('customers').doc(uid);
      if ((await customer.get()).exists) {
        await customer.set(payload, SetOptions(merge: true));
        // Per-user topic fallback (used for booking updates etc.)
        await FirebaseMessaging.instance.subscribeToTopic('customer_$uid');
        // Admin "driver" broadcasts go to the all_drivers topic. A device that
        // previously signed in as a driver must never keep receiving them once
        // it is a customer — always drop out of that topic here.
        try {
          await FirebaseMessaging.instance.unsubscribeFromTopic('all_drivers');
        } catch (e) {
          debugPrint('Unsubscribe all_drivers (customer) error: $e');
        }
      }
    } catch (e) {
      debugPrint('Save customer fcmToken error: $e');
    }

    try {
      final driver = db.collection('drivers').doc(uid);
      if ((await driver.get()).exists) {
        await driver.set(payload, SetOptions(merge: true));
        await FirebaseMessaging.instance.subscribeToTopic('driver_$uid');
      }
    } catch (e) {
      debugPrint('Save driver fcmToken error: $e');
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

  /// Called on logout BEFORE signing out.
  ///
  /// Removes this device's FCM token from the user's Firestore document and
  /// drops all per-user topics, so a notification meant for the account that
  /// just logged out can never be delivered to this device (or to whoever logs
  /// in next on it).
  static Future<void> clearToken() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final db = FirebaseFirestore.instance;
    for (final collection in const ['customers', 'drivers']) {
      try {
        final doc = db.collection(collection).doc(uid);
        if ((await doc.get()).exists) {
          await doc.update({'fcmToken': FieldValue.delete()});
        }
      } catch (e) {
        debugPrint('clearToken $collection error: $e');
      }
    }

    final messaging = FirebaseMessaging.instance;
    for (final topic in ['all_drivers', 'customer_$uid', 'driver_$uid']) {
      try {
        await messaging.unsubscribeFromTopic(topic);
      } catch (e) {
        debugPrint('clearToken unsubscribe $topic error: $e');
      }
    }
    // Drop area_*/street_* fallback topics too, so the signed-out account's
    // street alerts never reach this device (or the next account on it).
    await CustomerPushService.clearCustomerTopics();
  }
}
