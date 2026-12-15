import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'customer_push_service.dart';
import 'geocoding_service.dart';
import 'location_consent_service.dart';

class CustomerStreetTracker {
  static final CustomerStreetTracker _instance =
      CustomerStreetTracker._internal();
  factory CustomerStreetTracker() => _instance;
  CustomerStreetTracker._internal();

  static final _db = FirebaseFirestore.instance;
  static final _auth = FirebaseAuth.instance;

  static const Duration _locationUpdateInterval = Duration(seconds: 30);
  static const int _minDistanceFilter = 10;
  static const String _prefsLastStreet = 'customer_last_street';
  static const String _prefsLastLat = 'customer_last_lat';
  static const String _prefsLastLng = 'customer_last_lng';
  static const String _prefsLastUpdate = 'customer_last_update';

  StreamSubscription<Position>? _positionSubscription;
  Timer? _periodicUpdateTimer;
  bool _isTracking = false;
  GeoPoint? _lastKnownPosition;
  String? _lastKnownStreet;
  DateTime? _lastFirebaseUpdate;
  String? _fallbackStreetName;
  final StreetChangeDetector _detector = StreetChangeDetector();

  Future<void> startTracking() async {
    if (_isTracking) return;

    final consent = await _checkLocationConsent();
    if (!consent) {
      debugPrint('CustomerStreetTracker: Location consent not granted');
      return;
    }

    final permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      debugPrint('CustomerStreetTracker: Location permission not granted');
      return;
    }

    _isTracking = true;
    debugPrint('CustomerStreetTracker: Starting street tracking');

    await _loadPersistedState();
    await _loadFallbackStreetName();
    await _doInitialUpdate();

    _positionSubscription =
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: _minDistanceFilter,
          ),
        ).listen(
          _onPositionUpdate,
          onError: (e) {
            debugPrint('CustomerStreetTracker position stream error: $e');
          },
        );

    _periodicUpdateTimer?.cancel();
    _periodicUpdateTimer = Timer.periodic(_locationUpdateInterval, (_) {
      if (_lastKnownPosition != null) {
        _onPositionUpdate(
          Position(
            latitude: _lastKnownPosition!.latitude,
            longitude: _lastKnownPosition!.longitude,
            timestamp: DateTime.now(),
            accuracy: 0,
            altitude: 0,
            altitudeAccuracy: 0,
            heading: 0,
            headingAccuracy: 0,
            speed: 0,
            speedAccuracy: 0,
          ),
        );
      }
    });
  }

  Future<void> stopTracking() async {
    _isTracking = false;
    await _positionSubscription?.cancel();
    _positionSubscription = null;
    _periodicUpdateTimer?.cancel();
    _periodicUpdateTimer = null;
    debugPrint('CustomerStreetTracker: Stopped tracking');
  }

  Future<bool> _checkLocationConsent() async {
    return LocationConsentService().isGrantEnabled;
  }

  Future<void> _loadPersistedState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _lastKnownStreet = prefs.getString(_prefsLastStreet);
      final lat = prefs.getDouble(_prefsLastLat);
      final lng = prefs.getDouble(_prefsLastLng);
      final lastUpdateMs = prefs.getInt(_prefsLastUpdate);

      if (lat != null && lng != null) {
        _lastKnownPosition = GeoPoint(lat, lng);
      }
      if (lastUpdateMs != null) {
        _lastFirebaseUpdate = DateTime.fromMillisecondsSinceEpoch(lastUpdateMs);
      }

      if (_lastKnownStreet != null && _lastKnownPosition != null) {
        _detector.updateState(_lastKnownStreet!, _lastKnownPosition!);
      }
    } catch (e) {
      debugPrint('CustomerStreetTracker: Error loading persisted state: $e');
    }
  }

  Future<void> _loadFallbackStreetName() async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) return;

      final doc = await _db.collection('customers').doc(uid).get();
      if (doc.exists) {
        final data = doc.data()!;
        // Fallback to existing street name from customer profile
        _fallbackStreetName = data['street']?.toString().trim();
        if (_fallbackStreetName?.isEmpty ?? true) {
          _fallbackStreetName = data['area']?.toString().trim();
        }
        debugPrint(
          'CustomerStreetTracker: Fallback street name loaded: $_fallbackStreetName',
        );
      }
    } catch (e) {
      debugPrint('CustomerStreetTracker: Error loading fallback street: $e');
    }
  }

  Future<void> _persistState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_lastKnownStreet != null) {
        await prefs.setString(_prefsLastStreet, _lastKnownStreet!);
      }
      if (_lastKnownPosition != null) {
        await prefs.setDouble(_prefsLastLat, _lastKnownPosition!.latitude);
        await prefs.setDouble(_prefsLastLng, _lastKnownPosition!.longitude);
      }
      if (_lastFirebaseUpdate != null) {
        await prefs.setInt(
          _prefsLastUpdate,
          _lastFirebaseUpdate!.millisecondsSinceEpoch,
        );
      }
    } catch (e) {
      debugPrint('CustomerStreetTracker: Error persisting state: $e');
    }
  }

  Future<void> _doInitialUpdate() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      _lastKnownPosition = GeoPoint(position.latitude, position.longitude);
      await _updateStreetIfNeeded(
        position.latitude,
        position.longitude,
        force: true,
      );
    } catch (e) {
      debugPrint('CustomerStreetTracker: Initial position error: $e');
    }
  }

  void _onPositionUpdate(Position position) {
    if (!_isTracking) return;

    _lastKnownPosition = GeoPoint(position.latitude, position.longitude);
    _updateStreetIfNeeded(position.latitude, position.longitude);
  }

  Future<void> _updateStreetIfNeeded(
    double lat,
    double lng, {
    bool force = false,
  }) async {
    if (!force && _lastFirebaseUpdate != null) {
      final sinceLastUpdate = DateTime.now().difference(_lastFirebaseUpdate!);
      if (sinceLastUpdate < const Duration(minutes: 2)) {
        return;
      }
    }

    final result = await GeocodingService.reverseGeocode(
      latitude: lat,
      longitude: lng,
    );

    String? newStreetName;
    bool usedFallback = false;

    if (result != null &&
        result.bestStreetName != 'Unknown Location' &&
        result.bestStreetName.isNotEmpty) {
      newStreetName = result.bestStreetName;
      debugPrint(
        'CustomerStreetTracker: Detected street via geocoding: $newStreetName',
      );
    } else {
      // Fallback to existing predefined street name
      if (_fallbackStreetName != null && _fallbackStreetName!.isNotEmpty) {
        newStreetName = _fallbackStreetName;
        usedFallback = true;
        debugPrint(
          'CustomerStreetTracker: Using fallback street name: $newStreetName',
        );
      } else {
        debugPrint(
          'CustomerStreetTracker: Geocoding returned null and no fallback available, skipping update',
        );
        return;
      }
    }

    if (!force &&
        !_detector.shouldUpdateStreet(newStreetName!, _lastKnownPosition!)) {
      debugPrint(
        'CustomerStreetTracker: Street unchanged or threshold not met, skipping Firebase update',
      );
      return;
    }

    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      debugPrint('CustomerStreetTracker: No authenticated user');
      return;
    }

    try {
      final customerRef = _db.collection('customers').doc(uid);
      final currentSnap = await customerRef.get();
      final currentData = currentSnap.data() ?? <String, dynamic>{};
      final registeredStreet = (currentData['street'] ?? '').toString().trim();
      final registeredArea = (currentData['area'] ?? '').toString().trim();
      final detectedArea = (result?.neighborhood ?? result?.city ?? '')
          .toString()
          .trim();

      final updateData = <String, dynamic>{
        'detectedStreet': newStreetName,
        'currentLocation': _lastKnownPosition,
        'location': _lastKnownPosition,
        'lastLocationUpdate': FieldValue.serverTimestamp(),
        'streetAutoDetected': !usedFallback,
        'streetDetectedAt': FieldValue.serverTimestamp(),
      };

      if (!usedFallback && result != null) {
        updateData['detectedArea'] = detectedArea;
        updateData['detectedCity'] = result.city ?? '';
        updateData['postalCode'] = result.postalCode ?? '';
        updateData['formattedAddress'] = result.formattedAddress ?? '';
      }

      // Never overwrite the address the customer registered with — street
      // notification targeting relies on it. Only fill in blanks.
      if (registeredStreet.isEmpty) {
        updateData['street'] = newStreetName;
      }
      if (registeredArea.isEmpty && detectedArea.isNotEmpty) {
        updateData['area'] = detectedArea;
      }

      await customerRef.update(updateData);

      _lastKnownStreet = newStreetName;
      _lastFirebaseUpdate = DateTime.now();
      _detector.updateState(newStreetName!, _lastKnownPosition!);
      await _persistState();

      debugPrint(
        'CustomerStreetTracker: Updated street to "$newStreetName" for user $uid (fallback: $usedFallback)',
      );
      await _updateFCMSubscriptions(
        registeredStreet.isNotEmpty ? registeredStreet : newStreetName,
      );
    } catch (e) {
      debugPrint('CustomerStreetTracker: Firebase update error: $e');
    }
  }

  Future<void> _updateFCMSubscriptions(String streetName) async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) return;
      await CustomerPushService.syncCustomerStreetId(
        customerId: uid,
        streetName: streetName,
      );
    } catch (e) {
      debugPrint('CustomerStreetTracker: FCM subscription update error: $e');
    }
  }

  String? getCurrentStreet() => _lastKnownStreet;
  GeoPoint? getCurrentPosition() => _lastKnownPosition;
  bool get isTracking => _isTracking;
}
