import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../utlis/fcm_sender.dart';

/// 100-meter proximity notification engine.
///
/// Driver ki current location se poore Firebase ke sab customers ki
/// location match hoti hai — jo bhi customer 100m circle me hai,
/// usko targeted push notification jaati hai.
///
/// Used by BOTH the in-app dashboard and the background foreground-service
/// isolate, so the alert fires whether or not the driver app UI is open.
///
/// Double-send protection: customer doc par ek claim transaction hoti hai —
/// agar pehle se notified hai (same driver, 10 min ke andar) to skip.
class DriverProximityEngine {
  static final _db = FirebaseFirestore.instance;

  static const double radiusMeters = 100;

  /// Same driver se same customer ko 10 min me dubara notify nahi.
  static const Duration _cooldown = Duration(minutes: 10);

  static Future<void> checkAndNotify({
    required String driverId,
    required String driverName,
    required double lat,
    required double lng,
  }) async {
    if (driverId.isEmpty) return;
    try {
      final snap = await _db.collection('customers').get();
      final now = DateTime.now();

      for (final doc in snap.docs) {
        final d = doc.data();
        if (d['isActive'] == false) continue;

        // Location: currentLocation (live GPS) ya location (home) — dono me se jo available ho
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

        // Cooldown check — same driver ne recently notify kiya to skip
        final lastDriver = d['lastNotifiedDriverId']?.toString() ?? '';
        final lastAt = d['lastNotifiedAt'];
        if (lastDriver == driverId && lastAt is Timestamp) {
          final diff = now.difference(lastAt.toDate());
          if (diff < _cooldown) continue;
        }

        // Atomically claim — dono isolates (UI + service) ek saath chalein
        // to bhi sirf ek baar notify hoga.
        final claimed = await _db.runTransaction<bool>((txn) async {
          final fresh = await txn.get(doc.reference);
          final data = fresh.data() ?? {};
          final prevDriver = data['lastNotifiedDriverId']?.toString() ?? '';
          final prevAt = data['lastNotifiedAt'];
          if (prevDriver == driverId && prevAt is Timestamp) {
            final diff = DateTime.now().difference(prevAt.toDate());
            if (diff < _cooldown) return false;
          }
          txn.update(doc.reference, {
            'lastNotifiedDriverId': driverId,
            'lastNotifiedAt': FieldValue.serverTimestamp(),
          });
          return true;
        });
        if (!claimed) continue;

        debugPrint(
          '🎯 Proximity: customer ${doc.id} is ${dist.round()}m from driver',
        );

        await _notify(
          customerId: doc.id,
          customerName: (d['fullName'] ?? d['name'] ?? 'Customer').toString(),
          streetName: (d['street'] ?? d['area'] ?? '').toString(),
          driverName: driverName,
          distanceMeters: dist.round(),
        );
      }
    } catch (e) {
      debugPrint('proximity engine error: $e');
    }
  }

  static Future<void> _notify({
    required String customerId,
    required String customerName,
    required String streetName,
    required String driverName,
    required int distanceMeters,
  }) async {
    final place = streetName.isNotEmpty ? streetName : 'your area';
    const title = '🚨 Driver is right outside!';
    final body =
        '$driverName is ${distanceMeters}m away from $place. Come outside now!';
    final data = <String, String>{
      'type': 'proximity_notification',
      'streetName': streetName,
      'driverName': driverName,
      'customerId': customerId,
      'distanceMeters': '$distanceMeters',
    };

    // Targeted push — sirf isi customer ka FCM token.
    try {
      final customerDoc =
          await _db.collection('customers').doc(customerId).get();
      final token = customerDoc.data()?['fcmToken']?.toString();
      if (token != null && token.isNotEmpty) {
        await FcmSender.sendToToken(
          fcmToken: token,
          title: title,
          body: body,
          data: data,
          channelId: FcmSender.customerChannel,
        );
        debugPrint('✅ Proximity push sent to customer $customerId');
      } else {
        debugPrint('⚠️ Customer $customerId ka fcmToken nahi mila');
      }
    } catch (e) {
      debugPrint('proximity token send error: $e');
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
      'distanceMeters': distanceMeters,
      'createdAt': FieldValue.serverTimestamp(),
      'sentAt': FieldValue.serverTimestamp(),
    });
  }
}
