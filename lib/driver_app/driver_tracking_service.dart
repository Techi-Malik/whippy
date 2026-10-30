import 'dart:async';
import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../firebase_options.dart';
import 'proximity_engine.dart';
import 'package:whippy_bois/utlis/location_consent_service.dart';

const String kDriverTrackingChannelId = 'driver_tracking';
const String kPrefTrackingUid = 'driver_tracking_uid';
const String kPrefTrackingName = 'driver_tracking_name';
const String kPrefTrackingOnline = 'driver_tracking_online';

/// Foreground service that keeps the driver's location + 100m proximity checks
/// alive even when the app UI is closed/minimized.
///
/// Started when the driver goes ONLINE and stopped when they go OFFLINE, so the
/// persistent notification only appears during working hours.
class DriverTrackingService {
  static final _service = FlutterBackgroundService();
  static bool _configured = false;

  /// Register the background handler. Safe to call multiple times.
  static Future<void> init() async {
    if (_configured) return;
    _configured = true;
    await _service.configure(
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: onStart,
        onBackground: onIosBackground,
      ),
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,
        autoStart: false,
        autoStartOnBoot: false,
        isForegroundMode: true,
        notificationChannelId: kDriverTrackingChannelId,
        initialNotificationTitle: 'Whippy Bois — Online',
        initialNotificationContent:
            'Sharing your location for nearby customer alerts',
        foregroundServiceNotificationId: 887766,
        foregroundServiceTypes: const [AndroidForegroundType.location],
      ),
    );
  }

  static Future<void> start({
    required String driverId,
    required String driverName,
  }) async {
    await init();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(kPrefTrackingUid, driverId);
    await prefs.setString(kPrefTrackingName, driverName);
    await prefs.setBool(kPrefTrackingOnline, true);
    await _service.startService();
    _service.invoke('setOnline', {'v': true});
  }

  static Future<void> stop() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(kPrefTrackingOnline, false);
    await prefs.setString(kPrefTrackingUid, '');
    await prefs.setString(kPrefTrackingName, '');
    _service.invoke('stopService');
  }

  static Future<bool> isRunning() => _service.isRunning();
}

@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  return true;
}

/// Entry point running inside the background isolate of the foreground service.
@pragma('vm:entry-point')
Future<void> onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('bg service Firebase init error: $e');
  }

  final db = FirebaseFirestore.instance;
  StreamSubscription<Position>? posSub;
  Position? lastPos;
  Timer? periodicCheck;

  Future<String> currentUid() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(kPrefTrackingUid) ?? '';
  }

  Future<String> currentName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(kPrefTrackingName) ?? 'Driver';
  }

  Future<void> stopEverything() async {
    periodicCheck?.cancel();
    periodicCheck = null;
    lastPos = null;
    await posSub?.cancel();
    posSub = null;
    await service.stopSelf();
  }

  Future<void> startLocation() async {
    if (posSub != null) return;
    final driverId = await currentUid();
    if (driverId.isEmpty) {
      debugPrint('bg startLocation: empty uid');
      return;
    }
    debugPrint('bg startLocation: starting for $driverId');

    // ✅ Consent gate: only proceed if user has granted location access
    // after seeing the prominent disclosure. The consent service tracks the
    // user's decision in SharedPreferences. If the user has previously granted
    // location access, we proceed. Otherwise, we skip location features.
    // The disclosure dialog is shown after sign-in (RoleLoginScreen), before
    // any location feature is accessed.
    if (!LocationConsentService().isGrantEnabled) {
      debugPrint('Location access not granted — skipping location features');
      return;
    }

    final permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      await Geolocator.requestPermission();
    }

    // Firestore save sirf 1 min me ek baar — har GPS update par nahi
    DateTime? lastFirestoreSave;

    Future<void> doCheck(Position pos) async {
      lastPos = pos;
      final id = await currentUid();
      if (id.isEmpty) return;

      // Firestore me save sirf 1 min baad
      final now = DateTime.now();
      if (lastFirestoreSave == null ||
          now.difference(lastFirestoreSave!) > const Duration(minutes: 1)) {
        lastFirestoreSave = now;
        try {
          await db.collection('drivers').doc(id).update({
            'location': GeoPoint(pos.latitude, pos.longitude),
            'currentLocation': GeoPoint(pos.latitude, pos.longitude),
            'lastSeen': FieldValue.serverTimestamp(),
          });
        } catch (e) {
          debugPrint('bg driver update err: $e');
        }
      }

      // Proximity check — real-time GPS se (Firestore cache se customers)
      try {
        await DriverProximityEngine.checkAndNotify(
          driverId: id,
          driverName: await currentName(),
          lat: pos.latitude,
          lng: pos.longitude,
        );
      } catch (e) {
        debugPrint('bg proximity err: $e');
      }
    }

    // Service start hote hi fori ek baar check karo
    try {
      final first = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      await doCheck(first);
    } catch (_) {}

    posSub =
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 5,
          ),
        ).listen(doCheck, onError: (e) {
          debugPrint('bg pos stream err: $e');
        });

    // Driver khada ho to bhi har 30 sec me check hota rahega
    periodicCheck?.cancel();
    periodicCheck = Timer.periodic(const Duration(seconds: 30), (_) async {
      if (lastPos != null) {
        await doCheck(lastPos!);
      }
    });
  }

  // Register control listeners before touching location so no early command
  // is missed.
  service.on('setOnline').listen((event) async {
    if (event?['v'] == true) {
      await startLocation();
    } else {
      await stopEverything();
    }
  });

  service.on('stopService').listen((_) async {
    await stopEverything();
  });

  final uidInit = await currentUid();
  debugPrint('bg service onStart uid=$uidInit');
  if (uidInit.isNotEmpty) {
    await startLocation();
    debugPrint('bg service location started');
  } else {
    debugPrint('bg service: no uid in prefs; waiting for setOnline');
  }
}
