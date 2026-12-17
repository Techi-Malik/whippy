import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:geolocator/geolocator.dart';

import 'customer_background_location_service.dart';
import 'customer_location_processor.dart';
import 'customer_push_service.dart';
import 'location_consent_service.dart';

class CustomerStreetTracker with WidgetsBindingObserver {
  static final CustomerStreetTracker _instance = CustomerStreetTracker._();
  factory CustomerStreetTracker() => _instance;
  CustomerStreetTracker._();

  static final _auth = FirebaseAuth.instance;

  static const Duration _locationUpdateInterval = Duration(seconds: 30);
  static const Duration _watchdogInterval = Duration(seconds: 45);
  static const int _minDistanceFilter = 10;

  StreamSubscription<Position>? _positionSubscription;
  Timer? _periodicUpdateTimer;
  Timer? _watchdogTimer;

  bool _isTracking = false;
  bool _isStarting = false;
  bool _observerRegistered = false;
  bool _modeCheckInProgress = false;
  bool _usingBackgroundService = false;
  int _sessionToken = 0;
  int _foregroundStreamGeneration = 0;
  String? _foregroundStreamKey;

  GeoPoint? _lastKnownPosition;
  String? _lastKnownStreet;
  DateTime? _lastFirebaseUpdate;
  double? _lastAccuracy;
  String? _lastSyncedStreetId;

  bool _processing = false;
  Position? _pendingPosition;
  bool _pendingForceGeocode = false;

  bool get isTracking => _isTracking;
  bool get isUsingBackgroundService => _usingBackgroundService;
  String? getCurrentStreet() => _lastKnownStreet;
  GeoPoint? getCurrentPosition() => _lastKnownPosition;
  DateTime? get lastFirebaseUpdate => _lastFirebaseUpdate;
  double? get lastAccuracy => _lastAccuracy;

  Future<void> startTracking() async {
    if (_isTracking || _isStarting) return;
    _isStarting = true;
    final token = ++_sessionToken;
    try {
      if (!LocationConsentService().isGrantEnabled) {
        debugPrint('CustomerStreetTracker: Location consent not granted');
        return;
      }

      final permission = await Geolocator.checkPermission();
      if (token != _sessionToken) return;
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        debugPrint('CustomerStreetTracker: Location permission not granted');
        return;
      }

      final uid = _auth.currentUser?.uid;
      if (uid == null) {
        debugPrint('CustomerStreetTracker: No authenticated user');
        return;
      }

      _isTracking = true;
      _lastSyncedStreetId = null;
      if (!_observerRegistered) {
        WidgetsBinding.instance.addObserver(this);
        _observerRegistered = true;
      }

      await _loadPersistedState();
      if (!_isTracking || token != _sessionToken) return;
      await _ensureTrackingMode(forceInitial: true);
      if (!_isTracking || token != _sessionToken) return;
      _watchdogTimer?.cancel();
      _watchdogTimer = Timer.periodic(
        _watchdogInterval,
        (_) => _watchdogTick(),
      );

      debugPrint(
        'CustomerStreetTracker: Started tracking '
        '(${_usingBackgroundService ? 'background service' : 'foreground fallback'})',
      );
    } catch (e) {
      debugPrint('CustomerStreetTracker: startTracking error: $e');
    } finally {
      if (token == _sessionToken) {
        _isStarting = false;
      }
    }
  }

  Future<void> stopTracking() async {
    _sessionToken++;
    if (!_isTracking && !_isStarting) {
      await CustomerBackgroundLocationService.stop();
      return;
    }
    _isTracking = false;
    _isStarting = false;
    if (_observerRegistered) {
      WidgetsBinding.instance.removeObserver(this);
      _observerRegistered = false;
    }
    _watchdogTimer?.cancel();
    _watchdogTimer = null;
    await _stopForegroundStream();
    _pendingPosition = null;
    _pendingForceGeocode = false;
    _usingBackgroundService = false;
    _lastSyncedStreetId = null;
    await CustomerBackgroundLocationService.stop();
    debugPrint('CustomerStreetTracker: Stopped tracking');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_isTracking) return;
    if (state == AppLifecycleState.resumed) {
      unawaited(_onAppResumed());
    }
  }

  Future<void> _onAppResumed() async {
    if (!_isTracking) return;
    if (!LocationConsentService().isGrantEnabled) return;
    final token = _sessionToken;
    await _loadPersistedState();
    if (!_isTracking || token != _sessionToken) return;
    _lastSyncedStreetId = null;
    await _ensureTrackingMode(forceInitial: true);
    if (!_isTracking || token != _sessionToken) return;
    if (_usingBackgroundService) {
      await _fetchAndProcessCurrent(forceGeocode: true);
    }
    if (!_isTracking || token != _sessionToken) return;
    final uid = _auth.currentUser?.uid;
    if (uid != null) {
      try {
        await CustomerPushService.syncCustomerTopics(uid);
      } catch (e) {
        debugPrint('CustomerStreetTracker: topic sync on resume error: $e');
      }
    }
  }

  Future<void> _loadPersistedState() async {
    try {
      final snapshot = await CustomerLocationProcessor.loadSnapshot();
      final lat = snapshot.latitude;
      final lng = snapshot.longitude;
      if (lat != null && lng != null) {
        _lastKnownPosition = GeoPoint(lat, lng);
      }
      if (snapshot.streetName != null && snapshot.streetName!.isNotEmpty) {
        _lastKnownStreet = snapshot.streetName;
      }
      _lastAccuracy = snapshot.accuracy;
      _lastFirebaseUpdate = snapshot.updatedAt;
    } catch (e) {
      debugPrint('CustomerStreetTracker: Error loading persisted state: $e');
    }
  }

  Future<void> _ensureTrackingMode({required bool forceInitial}) async {
    if (!_isTracking || _modeCheckInProgress) return;
    _modeCheckInProgress = true;
    final token = _sessionToken;
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) {
        debugPrint('CustomerStreetTracker: No authenticated user');
        return;
      }

      final permission = await Geolocator.checkPermission();
      if (!_isTracking || token != _sessionToken) return;
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        debugPrint('CustomerStreetTracker: Location permission missing');
        await _stopForegroundStream();
        return;
      }

      final locationEnabled = await Geolocator.isLocationServiceEnabled();
      if (!_isTracking || token != _sessionToken) return;
      if (!locationEnabled) {
        debugPrint(
          'CustomerStreetTracker: Location services disabled; keeping last known location',
        );
        await _stopForegroundStream();
        return;
      }

      if (CustomerBackgroundLocationService.isSupported) {
        final running = await CustomerBackgroundLocationService.start(
          customerId: uid,
        );
        if (!_isTracking || token != _sessionToken) return;
        if (running) {
          _usingBackgroundService = true;
          await _stopForegroundStream();
        } else {
          _usingBackgroundService = false;
          await _startForegroundStream(
            permission: permission,
            fetchInitial: forceInitial,
          );
        }
      } else {
        _usingBackgroundService = false;
        await _startForegroundStream(
          permission: permission,
          fetchInitial: forceInitial,
        );
      }
    } catch (e) {
      debugPrint('CustomerStreetTracker: tracking mode error: $e');
    } finally {
      _modeCheckInProgress = false;
    }
  }

  Future<void> _startForegroundStream({
    required LocationPermission permission,
    required bool fetchInitial,
  }) async {
    if (!_isTracking) return;
    final token = _sessionToken;
    final canBackgroundOnIos =
        defaultTargetPlatform == TargetPlatform.iOS &&
        permission == LocationPermission.always;
    final streamKey = '${defaultTargetPlatform.name}:$canBackgroundOnIos';

    final LocationSettings settings =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS
        ? AppleSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: _minDistanceFilter,
            pauseLocationUpdatesAutomatically: false,
            allowBackgroundLocationUpdates: canBackgroundOnIos,
            showBackgroundLocationIndicator: canBackgroundOnIos,
          )
        : const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: _minDistanceFilter,
          );

    if (_positionSubscription == null || _foregroundStreamKey != streamKey) {
      await _stopForegroundStream();
      if (!_isTracking || token != _sessionToken) return;
      final generation = ++_foregroundStreamGeneration;
      _foregroundStreamKey = streamKey;
      _positionSubscription =
          Geolocator.getPositionStream(locationSettings: settings).listen(
            (position) => _enqueuePosition(position),
            onError: (Object e) {
              debugPrint('CustomerStreetTracker: position stream error: $e');
              if (generation != _foregroundStreamGeneration) return;
              _positionSubscription = null;
              _foregroundStreamKey = null;
            },
            onDone: () {
              if (generation != _foregroundStreamGeneration) return;
              _positionSubscription = null;
              _foregroundStreamKey = null;
            },
          );
    }

    if (!_isTracking || token != _sessionToken) return;
    if (_periodicUpdateTimer == null || !_periodicUpdateTimer!.isActive) {
      _periodicUpdateTimer = Timer.periodic(_locationUpdateInterval, (_) async {
        if (!_isTracking) return;
        await _fetchAndProcessCurrent(forceGeocode: false);
      });
    }

    if (fetchInitial) {
      await _fetchAndProcessCurrent(forceGeocode: true);
    }
  }

  Future<void> _stopForegroundStream() async {
    _foregroundStreamGeneration++;
    _periodicUpdateTimer?.cancel();
    _periodicUpdateTimer = null;
    final sub = _positionSubscription;
    _positionSubscription = null;
    _foregroundStreamKey = null;
    await sub?.cancel();
  }

  Future<void> _fetchAndProcessCurrent({required bool forceGeocode}) async {
    if (!_isTracking) return;
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      if (!_isTracking) return;
      _enqueuePosition(position, forceGeocode: forceGeocode);
    } catch (e) {
      debugPrint(
        'CustomerStreetTracker: Current position unavailable, keeping last known: $e',
      );
    }
  }

  void _enqueuePosition(Position position, {bool forceGeocode = false}) {
    if (!_isTracking) return;
    _pendingPosition = position;
    _pendingForceGeocode = _pendingForceGeocode || forceGeocode;
    if (_processing) return;
    _processing = true;
    Future<void>(() async {
      try {
        while (_isTracking && _pendingPosition != null) {
          final next = _pendingPosition!;
          final force = _pendingForceGeocode;
          _pendingPosition = null;
          _pendingForceGeocode = false;
          await _processPosition(next, forceGeocode: force);
        }
      } finally {
        _processing = false;
      }
    });
  }

  Future<void> _processPosition(
    Position position, {
    required bool forceGeocode,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    try {
      final result = await CustomerLocationProcessor.processPosition(
        customerId: uid,
        latitude: position.latitude,
        longitude: position.longitude,
        accuracy: position.accuracy,
        timestamp: position.timestamp,
        forceGeocode: forceGeocode,
        shouldContinue: () => _isTracking && _auth.currentUser?.uid == uid,
      );
      if (!_isTracking || _auth.currentUser?.uid != uid || !result.saved) {
        return;
      }

      _lastKnownPosition = GeoPoint(position.latitude, position.longitude);
      _lastAccuracy = position.accuracy;
      _lastFirebaseUpdate = DateTime.now();
      if (result.streetChanged || result.streetMatched) {
        _lastKnownStreet = result.streetMatched ? result.streetName : null;
        final streetId = result.streetId ?? '';
        if (result.streetChanged || streetId != (_lastSyncedStreetId ?? '')) {
          _lastSyncedStreetId = streetId;
          try {
            await CustomerPushService.syncCustomerTopics(uid);
          } catch (e) {
            debugPrint('CustomerStreetTracker: FCM topic sync error: $e');
          }
        }
      }
    } catch (e) {
      debugPrint('CustomerStreetTracker: position processing error: $e');
    }
  }

  void _watchdogTick() {
    if (!_isTracking) return;
    if (!LocationConsentService().isGrantEnabled) return;
    unawaited(_ensureTrackingMode(forceInitial: false));
  }
}
