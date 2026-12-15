import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../utlis/fcm_sender.dart';

/// 100-meter proximity notification.
///
/// Driver ki current location se customer ki last stored location
/// (currentLocation ya location — jo bhi ho) match hoti hai.
/// 100m ke andar ho to FCM push jaati hai.
/// Customer ki app band ho ya khuli — FCM dono me deliver hoti hai.
class DriverProximityEngine {
  static final _db = FirebaseFirestore.instance;

  static const double radiusMeters = 100;

  /// Same customer ko dubara notify hone se 10 min ruk.
  static const Duration _cooldown = Duration(minutes: 10);

  // Customer list 60s cache — baar baar Firestore mat padho
  static List<Map<String, dynamic>> _cachedCustomers = [];
  static DateTime? _cacheAt;
  static const Duration _cacheTTL = Duration(seconds: 60);

  static Future<List<Map<String, dynamic>>> _getCustomers() async {
    final now = DateTime.now();
    if (_cacheAt != null && now.difference(_cacheAt!) < _cacheTTL) {
      return _cachedCustomers;
    }
    final snap = await _db.collection('customers').get();
    _cachedCustomers = snap.docs.map((doc) {
      final d = doc.data();
      d['_id'] = doc.id;
      return d;
    }).toList();
    _cacheAt = now;
    return _cachedCustomers;
  }

  static Future<void> checkAndNotify({
    required String driverId,
    required String driverName,
    required double lat,
    required double lng,
  }) async {
    if (driverId.isEmpty) return;
    try {
      final customers = await _getCustomers();
      final now = DateTime.now();

      for (final d in customers) {
        if (d['isActive'] == false) continue;
        final customerId = d['_id'] as String;
        if (customerId == driverId) continue;

        // Customer ki last stored location — live ya home, jo bhi mile
        GeoPoint? target;
        if (d['currentLocation'] is GeoPoint) {
          target = d['currentLocation'] as GeoPoint;
        } else if (d['location'] is GeoPoint) {
          target = d['location'] as GeoPoint;
        }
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

        // Transaction claim — double-send impossible
        final claimed = await _db.runTransaction<bool>((txn) async {
          final fresh = await txn.get(
            _db.collection('customers').doc(customerId),
          );
          final data = fresh.data() ?? {};
          final prevDriver = data['lastNotifiedDriverId']?.toString() ?? '';
          final prevAt = data['lastNotifiedAt'];
          if (prevDriver == driverId && prevAt is Timestamp) {
            if (DateTime.now().difference(prevAt.toDate()) < _cooldown) {
              return false;
            }
          }
          txn.update(fresh.reference, {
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
    final body =
        '$driverName is $distanceStr from $place. Come outside now!';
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
