import 'dart:async';
import 'dart:ui';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../firebase_options.dart';
import 'background_tracking_role.dart';
import 'customer_location_processor.dart';
import 'customer_push_service.dart';
import 'fcm_bootstrap.dart';
import 'location_consent_service.dart';

const String kCustomerTrackingChannelId = 'customer_location_tracking';
const String kPrefCustomerTrackingUid = 'customer_tracking_uid';
const String kPrefCustomerTrackingActive = 'customer_tracking_active';

/// Android foreground service that keeps customer location/street updates
/// running while the app is minimized. iOS uses geolocator background updates
/// directly from the main isolate instead.
class CustomerBackgroundLocationService {
  static final _service = FlutterBackgroundService();

  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Configure and start the foreground service. Returns true when the
  /// service is actually running after startup.
  static Future<bool> start({required String customerId}) {
    return BackgroundTrackingRole.runExclusive(
      () => _startInternal(customerId: customerId),
    );
  }

  static Future<bool> _startInternal({required String customerId}) async {
    final id = customerId.trim();
    if (!isSupported || id.isEmpty) return false;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(kPrefCustomerTrackingUid, id);
      await prefs.setBool(kPrefCustomerTrackingActive, true);

      // Reuse the already-running service only when it belongs to the customer
      // role. A driver service uses a different entry point and cannot handle
      // customer commands, so stop it before starting the customer service.
      if (await _service.isRunning()) {
        final role = await BackgroundTrackingRole.read();
        if (role == BackgroundTrackingRole.customer) {
          _service.invoke('setCustomerTracking', {'uid': id});
          return true;
        }
        _service.invoke('stopService');
        final stopped = await BackgroundTrackingRole.waitUntilStopped(
          _service.isRunning,
        );
        if (!stopped) {
          debugPrint(
            'CustomerBackgroundLocationService: could not stop existing '
            'background service for role ${role.isEmpty ? 'unknown' : role}',
          );
          return false;
        }
      }

      await BackgroundTrackingRole.set(BackgroundTrackingRole.customer);
      try {
        await FcmBootstrap.ensureInitialized();
      } catch (e) {
        debugPrint('CustomerBackgroundLocationService FCM init warning: $e');
      }
      await _service.configure(
        iosConfiguration: IosConfiguration(
          autoStart: false,
          onForeground: customerLocationOnStart,
          onBackground: customerIosBackground,
        ),
        androidConfiguration: AndroidConfiguration(
          onStart: customerLocationOnStart,
          autoStart: false,
          autoStartOnBoot: false,
          isForegroundMode: true,
          notificationChannelId: kCustomerTrackingChannelId,
          initialNotificationTitle: 'Whippy Bois — Location sharing',
          initialNotificationContent:
              'Keeping your street updated for nearby van alerts',
          foregroundServiceNotificationId: 887767,
          foregroundServiceTypes: const [AndroidForegroundType.location],
        ),
      );
      await _service.startService();
      _service.invoke('setCustomerTracking', {'uid': id});
      for (var i = 0; i < 12; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 200));
        if (await _service.isRunning()) return true;
      }
      return false;
    } catch (e) {
      debugPrint('CustomerBackgroundLocationService start error: $e');
      return false;
    }
  }

  static Future<void> stop() {
    return BackgroundTrackingRole.runExclusive(() async {
      if (!isSupported) return;
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(kPrefCustomerTrackingActive, false);
        await prefs.setString(kPrefCustomerTrackingUid, '');
        if (await _service.isRunning()) {
          final role = await BackgroundTrackingRole.read();
          if (role == BackgroundTrackingRole.customer || role.isEmpty) {
            _service.invoke('stopCustomerTracking');
            _service.invoke('stopService');
            final stopped = await BackgroundTrackingRole.waitUntilStopped(
              _service.isRunning,
            );
            if (!stopped) {
              debugPrint(
                'CustomerBackgroundLocationService: service still running after stop',
              );
            }
          }
        }
        await BackgroundTrackingRole.clearIf(BackgroundTrackingRole.customer);
      } catch (e) {
        debugPrint('CustomerBackgroundLocationService stop error: $e');
      }
    });
  }

  static Future<bool> isRunning() async {
    if (!isSupported) return false;
    try {
      return await _service.isRunning();
    } catch (_) {
      return false;
    }
  }
}

@pragma('vm:entry-point')
Future<bool> customerIosBackground(ServiceInstance service) async {
  return true;
}

/// Entry point running inside the Android foreground-service isolate.
@pragma('vm:entry-point')
Future<void> customerLocationOnStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();

  final role = await BackgroundTrackingRole.read();
  if (role != BackgroundTrackingRole.customer) {
    debugPrint('Customer bg: role mismatch ($role); stopping service');
    try {
      await service.stopSelf();
    } catch (_) {}
    return;
  }

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Customer bg Firebase init error: $e');
  }

  // Firestore rules require an authenticated user. The persisted session is
  // normally restored when FirebaseAuth is first accessed, but wait briefly
  // for auth state restoration if needed.
  try {
    final auth = FirebaseAuth.instance;
    if (auth.currentUser == null) {
      await auth
          .authStateChanges()
          .firstWhere((user) => user != null)
          .timeout(const Duration(seconds: 3));
    }
  } catch (e) {
    debugPrint('Customer bg auth restore warning: $e');
  }

  try {
    await LocationConsentService().init();
  } catch (e) {
    debugPrint('Customer bg consent load error: $e');
  }

  if (service is AndroidServiceInstance) {
    try {
      await service.setForegroundNotificationInfo(
        title: 'Whippy Bois — Location sharing',
        content: 'Keeping your street updated for nearby van alerts',
      );
    } catch (_) {}
  }

  Future<String> currentUid() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      await prefs.reload();
    } catch (_) {}
    return prefs.getString(kPrefCustomerTrackingUid) ?? '';
  }

  Future<bool> isActive() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      await prefs.reload();
    } catch (_) {}
    return prefs.getBool(kPrefCustomerTrackingActive) ?? false;
  }

  StreamSubscription<Position>? posSub;
  Timer? periodicTimer;
  Timer? watchdogTimer;
  var stopped = false;
  var processing = false;
  var starting = false;
  var lastTopicKey = '';
  Position? pendingPosition;
  var pendingForceGeocode = false;

  Future<void> processPosition(
    Position pos, {
    required bool forceGeocode,
  }) async {
    if (stopped) return;
    final uid = await currentUid();
    if (stopped || uid.isEmpty) {
      debugPrint('Customer bg: no uid; skipping update');
      return;
    }
    final result = await CustomerLocationProcessor.processPosition(
      customerId: uid,
      latitude: pos.latitude,
      longitude: pos.longitude,
      accuracy: pos.accuracy,
      timestamp: pos.timestamp,
      forceGeocode: forceGeocode,
      shouldContinue: () => !stopped,
    );
    if (stopped || !result.saved) return;
    if (!result.streetMatched && !result.streetChanged) return;
    final streetId = (result.streetId ?? '').trim();
    final topicKey = '$uid:$streetId';
    if (topicKey == lastTopicKey) return;
    await CustomerPushService.syncCustomerTopics(uid);
    lastTopicKey = topicKey;
  }

  void enqueuePosition(Position pos, {bool forceGeocode = false}) {
    if (stopped) return;
    pendingPosition = pos;
    pendingForceGeocode = pendingForceGeocode || forceGeocode;
    if (processing) return;
    processing = true;
    Future<void>(() async {
      try {
        while (!stopped && pendingPosition != null) {
          final next = pendingPosition!;
          final force = pendingForceGeocode;
          pendingPosition = null;
          pendingForceGeocode = false;
          try {
            await processPosition(next, forceGeocode: force);
          } catch (e) {
            debugPrint('Customer bg position processing error: $e');
          }
        }
      } finally {
        processing = false;
      }
    });
  }

  Future<Position?> fetchFreshPosition() async {
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
    } catch (e) {
      debugPrint('Customer bg current position unavailable: $e');
      return null;
    }
  }

  Future<void> stopEverything() async {
    stopped = true;
    watchdogTimer?.cancel();
    watchdogTimer = null;
    periodicTimer?.cancel();
    periodicTimer = null;
    pendingPosition = null;
    pendingForceGeocode = false;
    await posSub?.cancel();
    posSub = null;
    await BackgroundTrackingRole.clearIf(BackgroundTrackingRole.customer);
    try {
      await service.stopSelf();
    } catch (_) {}
  }

  Future<void> startLocation({bool forceInitialGeocode = true}) async {
    if (stopped || starting || posSub != null) return;
    starting = true;
    try {
      final uid = await currentUid();
      if (stopped || uid.isEmpty) {
        debugPrint('Customer bg: empty uid, not starting location stream');
        return;
      }
      if (!(await isActive())) {
        debugPrint('Customer bg: tracking inactive, stopping service');
        await stopEverything();
        return;
      }
      if (stopped) return;
      if (!LocationConsentService().isGrantEnabled) {
        debugPrint('Customer bg: location consent not granted');
        return;
      }
      final permission = await Geolocator.checkPermission();
      if (stopped) return;
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        debugPrint('Customer bg: OS location permission missing');
        return;
      }
      final locationEnabled = await Geolocator.isLocationServiceEnabled();
      if (stopped) return;
      if (!locationEnabled) {
        debugPrint('Customer bg: location services disabled');
        return;
      }

      posSub =
          Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 10,
            ),
          ).listen(
            (pos) => enqueuePosition(pos),
            onError: (Object e) {
              debugPrint('Customer bg position stream error: $e');
              posSub = null;
              periodicTimer?.cancel();
              periodicTimer = null;
            },
            onDone: () {
              posSub = null;
              periodicTimer?.cancel();
              periodicTimer = null;
            },
          );

      periodicTimer?.cancel();
      periodicTimer = Timer.periodic(const Duration(seconds: 30), (_) async {
        if (stopped) return;
        final pos = await fetchFreshPosition();
        if (stopped || pos == null) return;
        enqueuePosition(pos);
      });

      final first = await fetchFreshPosition();
      if (stopped || first == null) return;
      enqueuePosition(first, forceGeocode: forceInitialGeocode);
    } catch (e) {
      debugPrint('Customer bg startLocation error: $e');
    } finally {
      starting = false;
    }
  }

  service.on('setCustomerTracking').listen((event) async {
    if (stopped) return;
    try {
      await startLocation(forceInitialGeocode: true);
    } catch (e) {
      debugPrint('Customer bg setCustomerTracking error: $e');
    }
  });

  service.on('stopCustomerTracking').listen((_) async {
    try {
      await stopEverything();
    } catch (e) {
      debugPrint('Customer bg stopCustomerTracking error: $e');
    }
  });

  service.on('stopService').listen((_) async {
    try {
      await stopEverything();
    } catch (e) {
      debugPrint('Customer bg stopService error: $e');
    }
  });

  try {
    final uidInit = await currentUid();
    final activeInit = await isActive();
    if (!activeInit || uidInit.isEmpty) {
      await stopEverything();
      return;
    }
    await startLocation(forceInitialGeocode: true);
  } catch (e) {
    debugPrint('Customer bg startup error: $e');
  }

  // Keep retrying after transient permission/location/stream outages while
  // the Android foreground service remains alive.
  watchdogTimer = Timer.periodic(const Duration(seconds: 45), (_) async {
    if (stopped) return;
    try {
      if (!(await isActive())) {
        await stopEverything();
        return;
      }
      if (posSub == null) {
        await startLocation(forceInitialGeocode: true);
      }
    } catch (e) {
      debugPrint('Customer bg watchdog error: $e');
    }
  });
}
