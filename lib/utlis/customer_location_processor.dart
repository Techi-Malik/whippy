import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'geocoding_service.dart';
import 'street_matcher.dart';

class CustomerLocationSnapshot {
  final double? latitude;
  final double? longitude;
  final double? accuracy;
  final String? streetName;
  final DateTime? updatedAt;

  const CustomerLocationSnapshot({
    this.latitude,
    this.longitude,
    this.accuracy,
    this.streetName,
    this.updatedAt,
  });
}

class CustomerLocationUpdateResult {
  final bool saved;
  final bool streetMatched;
  final bool streetChanged;
  final bool geocoded;
  final String? streetId;
  final String? streetName;
  final String? issue;
  final String? reason;

  const CustomerLocationUpdateResult({
    required this.saved,
    this.streetMatched = false,
    this.streetChanged = false,
    this.geocoded = false,
    this.streetId,
    this.streetName,
    this.issue,
    this.reason,
  });
}

/// Shared customer location persistence used by both the UI isolate and the
/// Android background service isolate.
class CustomerLocationProcessor {
  static const double maxAcceptedAccuracyMeters = 100;
  static const Duration maxFixAge = Duration(minutes: 2);
  static const Duration geocodeMinInterval = Duration(seconds: 45);
  static const double geocodeMinDistanceMeters = 25;

  static const String prefsLastStreet = 'customer_last_street';
  static const String prefsLastLat = 'customer_last_lat';
  static const String prefsLastLng = 'customer_last_lng';
  static const String prefsLastUpdate = 'customer_last_update';
  static const String prefsLastAccuracy = 'customer_last_accuracy';
  static const String prefsGeocodeLat = 'customer_geocode_lat';
  static const String prefsGeocodeLng = 'customer_geocode_lng';
  static const String prefsGeocodeAttemptMs = 'customer_geocode_attempt_ms';

  /// Returns a machine-readable rejection reason, or null when the fix is
  /// accurate, recent and has valid coordinates.
  static String? validateFix({
    required double latitude,
    required double longitude,
    required double accuracy,
    DateTime? timestamp,
    DateTime? now,
  }) {
    if (!latitude.isFinite || !longitude.isFinite) {
      return 'invalid_coordinates';
    }
    if (latitude.abs() > 90 || longitude.abs() > 180) {
      return 'invalid_coordinates';
    }
    if (latitude == 0 && longitude == 0) return 'invalid_coordinates';
    if (!accuracy.isFinite || accuracy < 0) return 'invalid_accuracy';
    if (accuracy > maxAcceptedAccuracyMeters) return 'poor_accuracy';
    if (timestamp != null) {
      final age = (now ?? DateTime.now()).difference(timestamp);
      if (age > maxFixAge) return 'stale_fix';
      if (age < -const Duration(minutes: 1)) return 'future_fix';
    }
    return null;
  }

  static Map<String, dynamic> buildLocationFields({
    required double latitude,
    required double longitude,
    required double accuracy,
  }) {
    final point = GeoPoint(latitude, longitude);
    return {
      'currentLocation': point,
      'location': point,
      'lastLatitude': latitude,
      'lastLongitude': longitude,
      'locationAccuracy': accuracy,
      'lastLocationUpdate': FieldValue.serverTimestamp(),
      'lastSeen': FieldValue.serverTimestamp(),
    };
  }

  static Map<String, dynamic> buildVerifiedStreetUpdate({
    required StreetRecord street,
    GeocodeResult? geocode,
    String currentArea = '',
  }) {
    final update = <String, dynamic>{
      'street': street.name,
      'streetId': street.id,
      'streetIds': [street.id],
      'detectedStreet': street.name,
      'streetAutoDetected': true,
      'streetDetectedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (street.area.isNotEmpty) {
      update['streetArea'] = StreetMatcher.normalize(street.area);
    }
    if (street.city.isNotEmpty) {
      update['streetCity'] = street.city;
    }

    if (geocode != null) {
      final detectedArea = (geocode.neighborhood ?? geocode.city ?? '')
          .toString()
          .trim();
      if (detectedArea.isNotEmpty) update['detectedArea'] = detectedArea;
      final city = (geocode.city ?? '').trim();
      if (city.isNotEmpty) update['detectedCity'] = city;
      final postalCode = (geocode.postalCode ?? '').trim();
      if (postalCode.isNotEmpty) update['postalCode'] = postalCode;
      final formattedAddress = (geocode.formattedAddress ?? '').trim();
      if (formattedAddress.isNotEmpty) {
        update['formattedAddress'] = formattedAddress;
      }
    }

    if (currentArea.trim().isEmpty) {
      final area = street.area.isNotEmpty
          ? street.area
          : (geocode?.neighborhood ?? geocode?.city ?? '').toString().trim();
      if (area.isNotEmpty) update['area'] = area;
    }
    return update;
  }

  static Future<CustomerLocationUpdateResult> processPosition({
    required String customerId,
    required double latitude,
    required double longitude,
    required double accuracy,
    DateTime? timestamp,
    bool forceGeocode = false,
    bool allowGeocode = true,
    FirebaseFirestore? firestore,
    bool Function()? shouldContinue,
  }) async {
    bool canContinue() => shouldContinue == null || shouldContinue();

    if (customerId.trim().isEmpty) {
      return const CustomerLocationUpdateResult(
        saved: false,
        reason: 'missing_customer_id',
      );
    }
    if (!canContinue()) {
      return const CustomerLocationUpdateResult(
        saved: false,
        reason: 'cancelled',
      );
    }

    final now = DateTime.now();
    final validation = validateFix(
      latitude: latitude,
      longitude: longitude,
      accuracy: accuracy,
      timestamp: timestamp,
      now: now,
    );
    if (validation != null) {
      debugPrint(
        'CustomerLocationProcessor: rejected fix for $customerId: $validation',
      );
      return CustomerLocationUpdateResult(saved: false, reason: validation);
    }

    final db = firestore ?? FirebaseFirestore.instance;
    final customerRef = db.collection('customers').doc(customerId);

    Map<String, dynamic> currentData;
    try {
      final currentSnap = await customerRef.get();
      if (!currentSnap.exists) {
        debugPrint(
          'CustomerLocationProcessor: customer document missing for $customerId',
        );
        return const CustomerLocationUpdateResult(
          saved: false,
          reason: 'customer_missing',
        );
      }
      currentData = currentSnap.data() ?? <String, dynamic>{};
    } catch (e) {
      debugPrint('CustomerLocationProcessor: customer read error: $e');
      return const CustomerLocationUpdateResult(
        saved: false,
        reason: 'customer_read_failed',
      );
    }
    if (!canContinue()) {
      return const CustomerLocationUpdateResult(
        saved: false,
        reason: 'cancelled',
      );
    }

    final updateData = buildLocationFields(
      latitude: latitude,
      longitude: longitude,
      accuracy: accuracy,
    );

    var geocoded = false;
    StreetRecord? matchedStreet;
    var streetChanged = false;
    String? issue;

    if (allowGeocode) {
      try {
        final shouldGeocode = await _shouldGeocode(
          latitude,
          longitude,
          force: forceGeocode,
          now: now,
        );
        if (!canContinue()) {
          return const CustomerLocationUpdateResult(
            saved: false,
            reason: 'cancelled',
          );
        }
        if (shouldGeocode) {
          await _markGeocodeAttempt(latitude, longitude, now);
          final geocodeResult = await GeocodingService.reverseGeocode(
            latitude: latitude,
            longitude: longitude,
            forceRefresh: forceGeocode,
          );
          if (!canContinue()) {
            return const CustomerLocationUpdateResult(
              saved: false,
              reason: 'cancelled',
            );
          }
          geocoded = geocodeResult != null;
          if (geocodeResult == null) {
            issue = 'geocoding_failed';
            debugPrint(
              'CustomerLocationProcessor: geocoding failed for $customerId; keeping previous street',
            );
          } else if (!geocodeResult.hasReliableStreet) {
            issue = 'unreliable_street';
            debugPrint(
              'CustomerLocationProcessor: unreliable street result for $customerId; keeping previous street',
            );
          } else {
            final streetsSnap = await db.collection('streets').get();
            if (!canContinue()) {
              return const CustomerLocationUpdateResult(
                saved: false,
                reason: 'cancelled',
              );
            }
            final streets = streetsSnap.docs
                .map((doc) => StreetRecord.fromMap(doc.id, doc.data()))
                .toList();
            matchedStreet = StreetMatcher.findVerifiedStreet(
              detectedStreetName: geocodeResult.verifiedStreetName,
              streets: streets,
              latitude: latitude,
              longitude: longitude,
            );
            if (matchedStreet == null) {
              issue = 'no_verified_street_match';
              debugPrint(
                'CustomerLocationProcessor: no verified street match for '
                '"${geocodeResult.verifiedStreetName}" ($customerId); '
                'keeping previous street',
              );
            } else {
              final previousId = (currentData['streetId'] ?? '')
                  .toString()
                  .trim();
              final previousName = (currentData['street'] ?? '').toString();
              streetChanged =
                  previousId != matchedStreet.id ||
                  StreetMatcher.normalize(previousName) !=
                      StreetMatcher.normalize(matchedStreet.name);
              updateData.addAll(
                buildVerifiedStreetUpdate(
                  street: matchedStreet,
                  geocode: geocodeResult,
                  currentArea: (currentData['area'] ?? '').toString(),
                ),
              );
            }
          }
        }
      } catch (e) {
        issue = 'geocode_error';
        debugPrint('CustomerLocationProcessor: geocode/street error: $e');
      }
    }

    if (!canContinue()) {
      return const CustomerLocationUpdateResult(
        saved: false,
        reason: 'cancelled',
      );
    }
    try {
      await customerRef.update(updateData);
    } catch (e) {
      debugPrint('CustomerLocationProcessor: Firestore update error: $e');
      return const CustomerLocationUpdateResult(
        saved: false,
        reason: 'firestore_update_failed',
      );
    }

    if (canContinue()) {
      final snapshotStreet =
          matchedStreet?.name ??
          (currentData['street'] ?? '').toString().trim();
      await _saveSnapshot(
        latitude: latitude,
        longitude: longitude,
        accuracy: accuracy,
        streetName: snapshotStreet,
        updatedAt: now,
      );
    }

    debugPrint(
      'CustomerLocationProcessor: saved location for $customerId '
      '(street=${matchedStreet?.name ?? 'unchanged'}, '
      'changed=$streetChanged, geocoded=$geocoded${issue != null ? ', issue=$issue' : ''})',
    );

    return CustomerLocationUpdateResult(
      saved: true,
      streetMatched: matchedStreet != null,
      streetChanged: streetChanged,
      geocoded: geocoded,
      streetId: matchedStreet?.id,
      streetName: matchedStreet?.name,
      issue: issue,
    );
  }

  static Future<bool> _shouldGeocode(
    double latitude,
    double longitude, {
    required bool force,
    required DateTime now,
  }) async {
    if (force) return true;
    try {
      final prefs = await SharedPreferences.getInstance();
      try {
        await prefs.reload();
      } catch (_) {}
      final lastLat = prefs.getDouble(prefsGeocodeLat);
      final lastLng = prefs.getDouble(prefsGeocodeLng);
      final lastAttemptMs = prefs.getInt(prefsGeocodeAttemptMs);
      if (lastLat == null || lastLng == null || lastAttemptMs == null) {
        return true;
      }
      final lastAttempt = DateTime.fromMillisecondsSinceEpoch(lastAttemptMs);
      if (now.difference(lastAttempt) >= geocodeMinInterval) return true;
      final distance = StreetMatcher.distanceMeters(
        lastLat,
        lastLng,
        latitude,
        longitude,
      );
      return distance >= geocodeMinDistanceMeters;
    } catch (_) {
      return true;
    }
  }

  static Future<void> _markGeocodeAttempt(
    double latitude,
    double longitude,
    DateTime now,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(prefsGeocodeLat, latitude);
      await prefs.setDouble(prefsGeocodeLng, longitude);
      await prefs.setInt(prefsGeocodeAttemptMs, now.millisecondsSinceEpoch);
    } catch (_) {}
  }

  static Future<void> _saveSnapshot({
    required double latitude,
    required double longitude,
    required double accuracy,
    required String streetName,
    required DateTime updatedAt,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(prefsLastLat, latitude);
      await prefs.setDouble(prefsLastLng, longitude);
      await prefs.setDouble(prefsLastAccuracy, accuracy);
      await prefs.setInt(prefsLastUpdate, updatedAt.millisecondsSinceEpoch);
      if (streetName.isNotEmpty) {
        await prefs.setString(prefsLastStreet, streetName);
      }
    } catch (e) {
      debugPrint('CustomerLocationProcessor: prefs save error: $e');
    }
  }

  static Future<CustomerLocationSnapshot> loadSnapshot() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      try {
        await prefs.reload();
      } catch (_) {}
      final lat = prefs.getDouble(prefsLastLat);
      final lng = prefs.getDouble(prefsLastLng);
      final accuracy = prefs.getDouble(prefsLastAccuracy);
      final street = prefs.getString(prefsLastStreet);
      final updateMs = prefs.getInt(prefsLastUpdate);
      return CustomerLocationSnapshot(
        latitude: lat,
        longitude: lng,
        accuracy: accuracy,
        streetName: street,
        updatedAt: updateMs == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(updateMs),
      );
    } catch (_) {
      return const CustomerLocationSnapshot();
    }
  }

  static Future<void> clearSnapshot() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final key in const [
        prefsLastStreet,
        prefsLastLat,
        prefsLastLng,
        prefsLastUpdate,
        prefsLastAccuracy,
        prefsGeocodeLat,
        prefsGeocodeLng,
        prefsGeocodeAttemptMs,
      ]) {
        await prefs.remove(key);
      }
    } catch (_) {}
  }
}
