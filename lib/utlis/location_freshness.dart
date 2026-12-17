import 'package:cloud_firestore/cloud_firestore.dart';

/// Helpers for deciding whether a stored Firestore location is fresh enough
/// to be treated as the current position (proximity checks, nearby drivers).
class LocationFreshness {
  static const Duration maxAge = Duration(minutes: 5);
  static const double maxAccuracyMeters = 100;

  static DateTime? extractTimestamp(Map<String, dynamic> data) {
    for (final key in const [
      'lastLocationUpdate',
      'locationUpdatedAt',
      'lastSeen',
    ]) {
      final value = data[key];
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
      if (value is num) {
        return DateTime.fromMillisecondsSinceEpoch(value.toInt());
      }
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
}
