import 'dart:async';
import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../firebase_options.dart';
import 'proximity_engine.dart';
import 'package:whippy_bois/utlis/background_tracking_role.dart';
import 'package:whippy_bois/utlis/fcm_bootstrap.dart';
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

  /// Register the background handler. Reconfigures on [force] because the
  /// customer tracker shares the same plugin and may have overwritten the
  /// native entry point while the app was signed in as a customer.
  static Future<void> init({bool force = false}) async {
    if (_configured && !force) return;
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
  }) {
    return BackgroundTrackingRole.runExclusive(
      () => _startInternal(driverId: driverId, driverName: driverName),
    );
  }

  static Future<void> _startInternal({
    required String driverId,
    required String driverName,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(kPrefTrackingUid, driverId);
      await prefs.setString(kPrefTrackingName, driverName);
      await prefs.setBool(kPrefTrackingOnline, true);

      if (await _service.isRunning()) {
        final role = await BackgroundTrackingRole.read();
        if (role == BackgroundTrackingRole.driver) {
          _service.invoke('setOnline', {'v': true});
          return;
        }
        _service.invoke('stopService');
        final stopped = await BackgroundTrackingRole.waitUntilStopped(
          _service.isRunning,
        );
        if (!stopped) {
          debugPrint(
            'DriverTrackingService: could not stop existing background '
            'service for role ${role.isEmpty ? 'unknown' : role}',
          );
          return;
        }
      }

      await BackgroundTrackingRole.set(BackgroundTrackingRole.driver);
      try {
        await FcmBootstrap.ensureInitialized();
      } catch (e) {
        debugPrint('DriverTrackingService notification init warning: $e');
      }
      await init(force: true);
      await _service.startService();
      _service.invoke('setOnline', {'v': true});
      for (var i = 0; i < 12; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 200));
        if (await _service.isRunning()) return;
      }
      debugPrint('DriverTrackingService: service did not start in time');
    } catch (e) {
      debugPrint('DriverTrackingService start error: $e');
    }
  }

  static Future<void> stop() {
    return BackgroundTrackingRole.runExclusive(() async {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(kPrefTrackingOnline, false);
        await prefs.setString(kPrefTrackingUid, '');
        await prefs.setString(kPrefTrackingName, '');
        if (await _service.isRunning()) {
          final role = await BackgroundTrackingRole.read();
          if (role == BackgroundTrackingRole.driver || role.isEmpty) {
            _service.invoke('setOnline', {'v': false});
            _service.invoke('stopService');
            final stopped = await BackgroundTrackingRole.waitUntilStopped(
              _service.isRunning,
            );
            if (!stopped) {
              debugPrint(
                'DriverTrackingService: service still running after stop',
              );
            }
          }
        }
        await BackgroundTrackingRole.clearIf(BackgroundTrackingRole.driver);
      } catch (e) {
        debugPrint('DriverTrackingService stop error: $e');
      }
    });
  }

  static Future<bool> isRunning() async {
    try {
      return await _service.isRunning();
    } catch (_) {
      return false;
    }
  }
}

@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  return true;
}

/// Entry point running inside the background isolate of the foreground service.
@pragma('vm:entry-point')
Future<void> onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();

  final role = await BackgroundTrackingRole.read();
  if (role != BackgroundTrackingRole.driver) {
    debugPrint('bg driver: role mismatch ($role); stopping service');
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
    debugPrint('bg service Firebase init error: $e');
  }

  try {
    final auth = FirebaseAuth.instance;
    if (auth.currentUser == null) {
      await auth
          .authStateChanges()
          .firstWhere((user) => user != null)
          .timeout(const Duration(seconds: 3));
    }
  } catch (e) {
    debugPrint('bg service auth restore warning: $e');
  }

  try {
    await LocationConsentService().init();
  } catch (e) {
    debugPrint('bg service consent load error: $e');
  }

  final FirebaseFirestore db;
  try {
    db = FirebaseFirestore.instance;
  } catch (e) {
    debugPrint('bg service Firestore init error: $e');
    try {
      await service.stopSelf();
    } catch (_) {}
    return;
  }
  StreamSubscription<Position>? posSub;
  Timer? periodicCheck;
  Timer? watchdogTimer;
  var stopped = false;
  var startingLocation = false;

  Future<String> currentUid() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      await prefs.reload();
    } catch (_) {}
    return prefs.getString(kPrefTrackingUid) ?? '';
  }

  Future<String> currentName() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(kPrefTrackingName) ?? '';
    return name.isEmpty ? 'Driver' : name;
  }

  Future<bool> isOnline() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      await prefs.reload();
    } catch (_) {}
    return prefs.getBool(kPrefTrackingOnline) ?? false;
  }

  Future<void> stopEverything() async {
    stopped = true;
    watchdogTimer?.cancel();
    watchdogTimer = null;
    periodicCheck?.cancel();
    periodicCheck = null;
    await posSub?.cancel();
    posSub = null;
    await BackgroundTrackingRole.clearIf(BackgroundTrackingRole.driver);
    try {
      await service.stopSelf();
    } catch (_) {}
  }

  // Firestore save sirf 1 min me ek baar — har GPS update par nahi
  DateTime? lastFirestoreSave;

  Future<void> doCheck(Position pos) async {
    if (stopped) return;
    final id = await currentUid();
    if (stopped || id.isEmpty) return;

    final now = DateTime.now();
    if (lastFirestoreSave == null ||
        now.difference(lastFirestoreSave!) > const Duration(minutes: 1)) {
      lastFirestoreSave = now;
      if (stopped) return;
      try {
        await db.collection('drivers').doc(id).update({
          'location': GeoPoint(pos.latitude, pos.longitude),
          'currentLocation': GeoPoint(pos.latitude, pos.longitude),
          'locationAccuracy': pos.accuracy,
          'lastLocationUpdate': FieldValue.serverTimestamp(),
          'lastSeen': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        debugPrint('bg driver update err: $e');
      }
    }

    if (stopped) return;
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

  Future<void> startLocation() async {
    if (stopped || startingLocation || posSub != null) return;
    startingLocation = true;
    try {
      final driverId = await currentUid();
      if (stopped || driverId.isEmpty) {
        debugPrint('bg startLocation: empty uid');
        return;
      }
      if (!(await isOnline())) {
        debugPrint('bg startLocation: tracking offline');
        return;
      }
      if (stopped) return;
      debugPrint('bg startLocation: starting for $driverId');

      // Consent and OS permission are requested from the UI. The background
      // isolate only verifies them; it must never depend on an Activity.
      if (!LocationConsentService().isGrantEnabled) {
        debugPrint('Location access not granted — skipping location features');
        return;
      }

      final permission = await Geolocator.checkPermission();
      if (stopped) return;
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        debugPrint('bg driver: OS location permission missing');
        return;
      }
      final locationEnabled = await Geolocator.isLocationServiceEnabled();
      if (stopped) return;
      if (!locationEnabled) {
        debugPrint('bg driver: location services disabled');
        return;
      }

      posSub =
          Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 5,
            ),
          ).listen(
            (pos) {
              if (!stopped) doCheck(pos);
            },
            onError: (Object e) {
              debugPrint('bg pos stream err: $e');
              posSub = null;
              periodicCheck?.cancel();
              periodicCheck = null;
            },
            onDone: () {
              posSub = null;
              periodicCheck?.cancel();
              periodicCheck = null;
            },
          );

      // Service start hote hi fori ek baar check karo
      try {
        final first = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 20),
          ),
        );
        if (!stopped) await doCheck(first);
      } catch (e) {
        debugPrint('bg initial position unavailable: $e');
      }

      // Driver khada ho to bhi har 30 sec me fresh fix se check hota rahega.
      // Never re-run proximity with a stale cached position.
      periodicCheck?.cancel();
      periodicCheck = Timer.periodic(const Duration(seconds: 30), (_) async {
        if (stopped) return;
        try {
          final fresh = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              timeLimit: Duration(seconds: 20),
            ),
          );
          if (!stopped) await doCheck(fresh);
        } catch (e) {
          debugPrint('bg periodic position unavailable: $e');
        }
      });
    } catch (e) {
      debugPrint('bg startLocation error: $e');
    } finally {
      startingLocation = false;
    }
  }

  // Register control listeners before touching location so no early command
  // is missed.
  service.on('setOnline').listen((event) async {
    try {
      if (event?['v'] == true) {
        // A prior stop shifted the service offline; allow a fresh start.
        if (stopped && await isOnline()) {
          stopped = false;
        }
        await startLocation();
      } else {
        await stopEverything();
      }
    } catch (e) {
      debugPrint('bg setOnline error: $e');
    }
  });

  service.on('stopService').listen((_) async {
    try {
      await stopEverything();
    } catch (e) {
      debugPrint('bg stopService error: $e');
    }
  });

  try {
    final uidInit = await currentUid();
    debugPrint('bg service onStart uid=$uidInit');
    if (uidInit.isEmpty || !(await isOnline())) {
      await stopEverything();
      return;
    }
    await startLocation();
  } catch (e) {
    debugPrint('bg service startup error: $e');
  }

  watchdogTimer = Timer.periodic(const Duration(seconds: 45), (_) async {
    if (stopped) return;
    try {
      if (!(await isOnline())) {
        await stopEverything();
        return;
      }
      if (posSub == null) {
        await startLocation();
      }
    } catch (e) {
      debugPrint('bg driver watchdog error: $e');
    }
  });
}
