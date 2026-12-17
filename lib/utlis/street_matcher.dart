import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';

/// A street document loaded from Firestore.
class StreetRecord {
  final String id;
  final String name;
  final String area;
  final String city;
  final bool isActive;
  final double? latitude;
  final double? longitude;

  const StreetRecord({
    required this.id,
    required this.name,
    this.area = '',
    this.city = '',
    this.isActive = true,
    this.latitude,
    this.longitude,
  });

  factory StreetRecord.fromMap(String id, Map<String, dynamic> data) {
    final status = (data['status'] ?? '').toString().trim().toLowerCase();
    var latitude = _toDouble(data['latitude'] ?? data['lat']);
    var longitude = _toDouble(data['longitude'] ?? data['lng']);

    final coordinates = data['coordinates'];
    if (coordinates is GeoPoint) {
      latitude = coordinates.latitude;
      longitude = coordinates.longitude;
    } else if (coordinates is Map) {
      latitude = _toDouble(coordinates['lat'] ?? coordinates['latitude']);
      longitude = _toDouble(coordinates['lng'] ?? coordinates['longitude']);
    }

    return StreetRecord(
      id: id,
      name: (data['name'] ?? '').toString().trim(),
      area: (data['area'] ?? '').toString().trim(),
      city: (data['city'] ?? '').toString().trim(),
      isActive: status.isEmpty || status == 'active',
      latitude: latitude,
      longitude: longitude,
    );
  }

  static double? _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim());
    return null;
  }
}

/// Exact, normalized street-name matching against existing Firestore streets.
///
/// A customer is only assigned to a street that already exists and is active.
/// Fuzzy matching is intentionally not supported: an unverified guess must
/// never overwrite the customer's last verified street.
class StreetMatcher {
  static const double maxDuplicateResolutionDistanceMeters = 10000;
  static const double duplicateTieToleranceMeters = 25;
  static const double maxNearestStreetDistanceMeters = 150;

  static String normalize(String value) =>
      value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  static StreetRecord? findVerifiedStreet({
    required String detectedStreetName,
    required Iterable<StreetRecord> streets,
    double? latitude,
    double? longitude,
  }) {
    final target = normalize(detectedStreetName);
    if (target.isEmpty) return null;

    final matches = streets
        .where(
          (street) =>
              street.id.isNotEmpty &&
              street.isActive &&
              normalize(street.name) == target,
        )
        .toList();
    if (matches.isEmpty) return null;
    if (matches.length == 1) return matches.first;

    if (latitude == null || longitude == null) return null;

    final ranked = <({StreetRecord street, double distance})>[];
    for (final street in matches) {
      final streetLat = street.latitude;
      final streetLng = street.longitude;
      if (streetLat == null || streetLng == null) continue;
      if (!_isValidCoordinate(streetLat, streetLng)) continue;
      ranked.add((
        street: street,
        distance: distanceMeters(latitude, longitude, streetLat, streetLng),
      ));
    }
    if (ranked.isEmpty) return null;

    ranked.sort((a, b) => a.distance.compareTo(b.distance));
    final best = ranked.first;
    if (best.distance > maxDuplicateResolutionDistanceMeters) return null;
    if (ranked.length > 1 &&
        ranked[1].distance - best.distance < duplicateTieToleranceMeters) {
      return null;
    }
    return best.street;
  }

  static StreetRecord? findNearestStreet({
    required double latitude,
    required double longitude,
    required Iterable<StreetRecord> streets,
    double maxDistanceMeters = maxNearestStreetDistanceMeters,
  }) {
    if (!_isValidCoordinate(latitude, longitude)) return null;
    final ranked = <({StreetRecord street, double distance})>[];
    for (final street in streets) {
      if (street.id.isEmpty || !street.isActive) continue;
      final streetLat = street.latitude;
      final streetLng = street.longitude;
      if (streetLat == null || streetLng == null) continue;
      if (!_isValidCoordinate(streetLat, streetLng)) continue;
      final distance = distanceMeters(
        latitude,
        longitude,
        streetLat,
        streetLng,
      );
      if (distance <= maxDistanceMeters) {
        ranked.add((street: street, distance: distance));
      }
    }
    if (ranked.isEmpty) return null;
    ranked.sort((a, b) => a.distance.compareTo(b.distance));
    if (ranked.length > 1 &&
        ranked[1].distance - ranked[0].distance < duplicateTieToleranceMeters) {
      return null;
    }
    return ranked.first.street;
  }

  static bool _isValidCoordinate(double latitude, double longitude) {
    return latitude.isFinite &&
        longitude.isFinite &&
        latitude.abs() <= 90 &&
        longitude.abs() <= 180 &&
        !(latitude == 0 && longitude == 0);
  }

  static double distanceMeters(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const earthRadius = 6371000.0;
    final dLat = _toRadians(lat2 - lat1);
    final dLng = _toRadians(lng2 - lng1);
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRadians(lat1)) *
            math.cos(_toRadians(lat2)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadius * c;
  }

  static double _toRadians(double degrees) => degrees * math.pi / 180.0;
}
