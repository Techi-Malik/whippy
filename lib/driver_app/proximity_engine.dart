import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../utlis/customer_push_service.dart';
import '../utlis/fcm_sender.dart';
import '../utlis/location_freshness.dart';

class _RouteTarget {
  final String routeId;
  final Set<String> streetIds;
  final Set<String> streetNames;

  const _RouteTarget({
    required this.routeId,
    required this.streetIds,
    required this.streetNames,
  });
}

/// 100-meter proximity notification.
///
/// Sirf un customers ko alert jata hai jo driver ke current active route ki
/// selected streets par rehte hain — 100m ke andar hone bhar se doosri street
/// ke customers ko "driver outside" nahi jata.
class DriverProximityEngine {
  static final _db = FirebaseFirestore.instance;

  static const double radiusMeters = 100;

  /// Same customer ko dubara notify hone se 10 min ruk.
  static const Duration _cooldown = Duration(minutes: 10);

  static String _norm(String value) => CustomerPushService.normalize(value);

  static Set<String> _parseStreetIds(dynamic raw) {
    final out = <String>{};
    if (raw is Iterable) {
      for (final value in raw) {
        final id = value?.toString().trim() ?? '';
        if (id.isNotEmpty) out.add(id);
      }
    }
    return out;
  }

  static Set<String> _parseStreetNames(dynamic raw) {
    final out = <String>{};
    if (raw is Iterable) {
      for (final value in raw) {
        final name = _norm(value?.toString() ?? '');
        if (name.isNotEmpty) out.add(name);
      }
    }
    return out;
  }

  static _RouteTarget? _routeTargetFromData(
    Map<String, dynamic> data,
    String routeId,
  ) {
    if ((data['status'] ?? '').toString() != 'active') return null;
    final ids = _parseStreetIds(data['selectedStreetIds']);
    final names = _parseStreetNames(data['selectedStreetNames']);
    if (ids.isEmpty && names.isEmpty) return null;
    return _RouteTarget(routeId: routeId, streetIds: ids, streetNames: names);
  }

  /// Pure street matching used by outer scan and transaction revalidation.
  ///
  /// The saved primary `streetId` is authoritative; the street name is only a
  /// fallback for legacy profiles that never had an id saved.
  static bool customerOnActiveRoute(
    Map<String, dynamic> data, {
    required Set<String> streetIds,
    required Set<String> streetNames,
  }) {
    if (data['isActive'] == false) return false;
    final primaryId = CustomerPushService.primaryStreetId(data);
    if (primaryId.isNotEmpty) return streetIds.contains(primaryId);
    final name = _norm((data['street'] ?? data['streetName'] ?? '').toString());
    return name.isNotEmpty && streetNames.contains(name);
  }

  static GeoPoint? customerLocation(Map<String, dynamic> data) {
    GeoPoint? point;
    if (data['currentLocation'] is GeoPoint) {
      point = data['currentLocation'] as GeoPoint;
    } else if (data['location'] is GeoPoint) {
      point = data['location'] as GeoPoint;
    }
    if (point == null) return null;
    if (!point.latitude.isFinite ||
        !point.longitude.isFinite ||
        point.latitude.abs() > 90 ||
        point.longitude.abs() > 180 ||
        (point.latitude == 0 && point.longitude == 0)) {
      return null;
    }
    return point;
  }

  /// A customer only counts as nearby when their saved location is recent
  /// enough and was captured with acceptable GPS accuracy.
  static bool customerHasFreshLocation(
    Map<String, dynamic> data, {
    DateTime? now,
  }) {
    return customerLocation(data) != null &&
        LocationFreshness.isConfirmedCurrent(data, now: now);
  }

  /// Streets of the driver's currently active route. Null means "do not send
  /// proximity alerts" (no active route / not on route).
  static Future<_RouteTarget?> _activeRouteStreets(String driverId) async {
    final driverSnap = await _db.collection('drivers').doc(driverId).get();
    final routeId = (driverSnap.data()?['currentRouteId'] ?? '').toString();
    if (routeId.isEmpty) return null;
    final routeSnap = await _db.collection('active_routes').doc(routeId).get();
    if (!routeSnap.exists) return null;
    return _routeTargetFromData(routeSnap.data() ?? {}, routeId);
  }

  static Future<void> checkAndNotify({
    required String driverId,
    required String driverName,
    required double lat,
    required double lng,
  }) async {
    if (driverId.isEmpty) return;
    try {
      final routeStreets = await _activeRouteStreets(driverId);
      if (routeStreets == null) return;

      // Always read customers fresh: a cached list can hold stale street ids
      // or stale locations and must never trigger proximity notifications.
      final customersSnap = await _db.collection('customers').get();
      final now = DateTime.now();

      for (final doc in customersSnap.docs) {
        final d = doc.data();
        if (d['isActive'] == false) continue;
        final customerId = doc.id;
        if (customerId == driverId) continue;

        if (!customerOnActiveRoute(
          d,
          streetIds: routeStreets.streetIds,
          streetNames: routeStreets.streetNames,
        )) {
          continue;
        }

        if (!customerHasFreshLocation(d, now: now)) continue;
        final target = customerLocation(d);
        if (target == null) continue;

        final dist = Geolocator.distanceBetween(
          lat,
          lng,
          target.latitude,
          target.longitude,
        );
        if (dist > radiusMeters) continue;

        // 10 min cooldown — spam nahi
        final lastDriver = d['lastNotifiedDriverId']?.toString() ?? '';
        final lastAt = d['lastNotifiedAt'];
        if (lastDriver == driverId && lastAt is Timestamp) {
          if (now.difference(lastAt.toDate()) < _cooldown) continue;
        }

        // Transaction claim — double-send impossible. Revalidate route,
        // street, freshness, 100m radius and cooldown before writing.
        final claimed = await _db.runTransaction<bool>((txn) async {
          final driverSnap = await txn.get(
            _db.collection('drivers').doc(driverId),
          );
          final currentRouteId = (driverSnap.data()?['currentRouteId'] ?? '')
              .toString();
          if (currentRouteId.isEmpty ||
              currentRouteId != routeStreets.routeId) {
            return false;
          }
          final routeSnap = await txn.get(
            _db.collection('active_routes').doc(currentRouteId),
          );
          if (!routeSnap.exists) return false;
          final freshRoute = _routeTargetFromData(
            routeSnap.data() ?? {},
            currentRouteId,
          );
          if (freshRoute == null) return false;

          final freshSnap = await txn.get(
            _db.collection('customers').doc(customerId),
          );
          if (!freshSnap.exists) return false;
          final fresh = freshSnap.data() ?? {};
          if (fresh['isActive'] == false) return false;
          if (!customerOnActiveRoute(
            fresh,
            streetIds: freshRoute.streetIds,
            streetNames: freshRoute.streetNames,
          )) {
            return false;
          }
          if (!customerHasFreshLocation(fresh, now: DateTime.now())) {
            return false;
          }
          final freshTarget = customerLocation(fresh);
          if (freshTarget == null) return false;
          final freshDist = Geolocator.distanceBetween(
            lat,
            lng,
            freshTarget.latitude,
            freshTarget.longitude,
          );
          if (freshDist > radiusMeters) return false;

          final prevDriver = fresh['lastNotifiedDriverId']?.toString() ?? '';
          final prevAt = fresh['lastNotifiedAt'];
          if (prevDriver == driverId && prevAt is Timestamp) {
            if (DateTime.now().difference(prevAt.toDate()) < _cooldown) {
              return false;
            }
          }
          txn.update(freshSnap.reference, {
            'lastNotifiedDriverId': driverId,
            'lastNotifiedAt': FieldValue.serverTimestamp(),
          });
          return true;
        });
        if (!claimed) continue;

        debugPrint(
          '🎯 Proximity: customer $customerId is ${dist.round()}m from driver',
        );

        await _notify(
          customerId: customerId,
          fcmToken: d['fcmToken']?.toString() ?? '',
          streetName: (d['street'] ?? d['area'] ?? '').toString(),
          driverName: driverName,
          distanceMeters: dist,
        );
      }
    } catch (e) {
      debugPrint('proximity engine error: $e');
    }
  }

  static String formatDistance(double meters) {
    if (meters < 10) return '${meters.toStringAsFixed(1)} Meters away';
    if (meters < 1000) return '${meters.round()} Meters away';
    return '${(meters / 1000).toStringAsFixed(1)} km away';
  }

  static String formatDistanceShort(double meters) {
    if (meters <= 0) return '0 m';
    if (meters < 1) return '${(meters * 100).round()} cm';
    if (meters < 100) return '${meters.round()} m';
    return '${meters.round()} m';
  }

  static Future<void> _notify({
    required String customerId,
    required String fcmToken,
    required String streetName,
    required String driverName,
    required double distanceMeters,
  }) async {
    final place = streetName.isNotEmpty ? streetName : 'your area';
    const title = '🚨 Driver is right outside!';
    final distanceStr = formatDistance(distanceMeters);
    final body = '$driverName is $distanceStr from $place. Come outside now!';
    final data = <String, String>{
      'type': 'proximity_notification',
      'streetName': streetName,
      'driverName': driverName,
      'customerId': customerId,
      'distanceMeters': '${distanceMeters.round()}',
    };

    // FCM push — device token first; per-user topic only as a fallback
    // (customer_$uid is subscribed in FcmBootstrap._saveToken).
    var sent = false;
    if (fcmToken.isNotEmpty) {
      try {
        sent = await FcmSender.sendToToken(
          fcmToken: fcmToken,
          title: title,
          body: body,
          data: data,
          channelId: FcmSender.customerChannel,
        );
        debugPrint(
          sent
              ? '✅ Proximity push sent to customer $customerId'
              : '⚠️ Proximity token send failed for $customerId',
        );
      } catch (e) {
        debugPrint('proximity token send error: $e');
      }
    } else {
      debugPrint('⚠️ Customer $customerId ka fcmToken nahi mila');
    }

    if (!sent) {
      try {
        final topicOk = await FcmSender.sendToTopic(
          topic: 'customer_$customerId',
          title: title,
          body: body,
          data: data,
          channelId: FcmSender.customerChannel,
        );
        if (topicOk) {
          sent = true;
          debugPrint('✅ Proximity topic push sent to customer_$customerId');
        }
      } catch (e) {
        debugPrint('proximity topic send error: $e');
      }
    }

    if (!sent) {
      debugPrint(
        '❌ No proximity push delivered for $customerId '
        '(check FCM token + Firebase APNs Auth Key)',
      );
    }

    await _db.collection('notifications').add({
      'userId': customerId,
      'customerId': customerId,
      'type': 'proximity_notification',
      'title': title,
      'body': body,
      'message': body,
      'read': false,
      'forCustomer': true,
      'audience': 'customer',
      'streetName': streetName,
      'driverName': driverName,
      'distanceMeters': distanceMeters.round(),
      'createdAt': FieldValue.serverTimestamp(),
      'sentAt': FieldValue.serverTimestamp(),
    });
  }
}
