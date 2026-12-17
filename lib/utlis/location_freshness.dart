import 'package:cloud_firestore/cloud_firestore.dart';

/// Helpers for deciding whether a stored Firestore location is fresh enough
/// to be treated as the current position (proximity checks, nearby drivers).
class LocationFreshness {
  static const Duration maxAge = Duration(minutes: 5);
  static const Duration requestFixMaxAge = Duration(seconds: 30);
  static const double maxAccuracyMeters = 100;
  static const double requestMaxAccuracyMeters = 25;

  static DateTime? _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is num) return DateTime.fromMillisecondsSinceEpoch(value.toInt());
    return null;
  }

  static DateTime? extractTimestamp(Map<String, dynamic> data) {
    for (final key in const [
      'locationCapturedAt',
      'lastLocationUpdate',
      'locationUpdatedAt',
      'lastSeen',
    ]) {
      final parsed = _parseTimestamp(data[key]);
      if (parsed != null) return parsed;
    }
    return null;
  }

  static double? extractAccuracy(Map<String, dynamic> data) {
    final value = data['locationAccuracy'];
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim());
    return null;
  }

  static bool hasAcceptableAccuracy(
    Map<String, dynamic> data, {
    double maxAccuracy = maxAccuracyMeters,
  }) {
    final accuracy = extractAccuracy(data);
    if (accuracy == null) return true;
    if (!accuracy.isFinite || accuracy < 0) return false;
    return accuracy <= maxAccuracy;
  }

  static bool isFresh(
    Map<String, dynamic> data, {
    DateTime? now,
    Duration maxAge = maxAge,
  }) {
    final timestamp = extractTimestamp(data);
    if (timestamp == null) return false;
    final current = now ?? DateTime.now();
    final age = current.difference(timestamp);
    if (age < -const Duration(minutes: 1)) return false;
    return age <= maxAge;
  }

  static bool isConfirmedCurrent(
    Map<String, dynamic> data, {
    DateTime? now,
    Duration maxAge = maxAge,
    double maxAccuracy = maxAccuracyMeters,
  }) {
    return isFresh(data, now: now, maxAge: maxAge) &&
        hasAcceptableAccuracy(data, maxAccuracy: maxAccuracy);
  }

  /// Validates a GPS fix before it is attached to a new "I'm Interested"
  /// request. Stale, future, invalid or low-accuracy fixes must never be
  /// accepted as the customer's request location.
  static bool isUsableRequestFix({
    required double latitude,
    required double longitude,
    required double accuracy,
    required DateTime capturedAt,
    DateTime? now,
    DateTime? requestStartedAt,
    Duration maxAge = requestFixMaxAge,
    double maxAccuracy = requestMaxAccuracyMeters,
  }) {
    if (!latitude.isFinite || !longitude.isFinite) return false;
    if (latitude.abs() > 90 || longitude.abs() > 180) return false;
    if (latitude == 0 && longitude == 0) return false;
    if (!accuracy.isFinite || accuracy < 0) return false;
    if (accuracy > maxAccuracy) return false;
    final current = now ?? DateTime.now();
    final age = current.difference(capturedAt);
    if (age > maxAge) return false;
    if (age < -const Duration(minutes: 1)) return false;
    if (requestStartedAt != null &&
        capturedAt.isBefore(
          requestStartedAt.subtract(const Duration(seconds: 1)),
        )) {
      return false;
    }
    return true;
  }

  static Map<String, dynamic> requestLocationFields({
    required double latitude,
    required double longitude,
    required double accuracy,
    required DateTime capturedAt,
  }) {
    return {
      'location': GeoPoint(latitude, longitude),
      'locationAccuracy': accuracy,
      'locationCapturedAt': Timestamp.fromDate(capturedAt),
      'locationSource': 'gps',
    };
  }

  static bool hasVerifiedRequestLocation(Map<String, dynamic> data) {
    final rawLocation = data['location'];
    if (rawLocation is! GeoPoint) return false;
    if (data['locationSource'] != 'gps') return false;
    final capturedAt = _parseTimestamp(data['locationCapturedAt']);
    final accuracy = extractAccuracy(data);
    if (capturedAt == null || accuracy == null) return false;
    return isUsableRequestFix(
      latitude: rawLocation.latitude,
      longitude: rawLocation.longitude,
      accuracy: accuracy,
      capturedAt: capturedAt,
      now: capturedAt,
    );
  }
}
