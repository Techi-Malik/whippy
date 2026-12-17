// ============================================================
//  customer_route_response_service.dart
//  Customer side: receive notification + respond
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:whippy_bois/utlis/location_freshness.dart';

class CustomerRouteResponseService {
  static final _db = FirebaseFirestore.instance;
  static final _auth = FirebaseAuth.instance;
  static final _fcm = FirebaseMessaging.instance;
  static final _functions = FirebaseFunctions.instance;

  // ── Call once at app startup (CustomerHomeScreen.initState) ──
  static Future<void> initialize({required List<String> myStreetIds}) async {
    await _fcm.requestPermission(alert: true, badge: true, sound: true);

    // 2. Get token
    final token = await _fcm.getToken();
    if (token == null) return;

    // 3. Subscribe to street topics via Cloud Function
    if (myStreetIds.isNotEmpty) {
      try {
        final callable = _functions.httpsCallable('subscribeToStreets');
        await callable.call({'token': token, 'streetIds': myStreetIds});
      } catch (e) {
        debugPrint('FCM subscribe error: $e');
      }
    }

    // 4. Save token to Firestore
    final uid = _auth.currentUser?.uid;
    if (uid != null) {
      await _db.collection('users').doc(uid).set({
        'fcmToken': token,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }

    // 5. Handle token refresh
    _fcm.onTokenRefresh.listen((newToken) async {
      if (uid != null) {
        await _db.collection('users').doc(uid).update({
          'fcmToken': newToken,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        // Re-subscribe with new token
        if (myStreetIds.isNotEmpty) {
          final callable = _functions.httpsCallable('subscribeToStreets');
          await callable.call({'token': newToken, 'streetIds': myStreetIds});
        }
      }
    });
  }

  // ── Customer taps "I'm Interested" ──
  static Future<void> respondToRoute({
    required String routeId,
    required String streetId,
    required String streetName,
    required String area,
    required String status, // 'interested' | 'confirmed' | 'declined'
    String? preferredTime,
    GeoPoint? location,
    double? locationAccuracy,
    DateTime? locationCapturedAt,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Not signed in');

    Map<String, dynamic>? requestLocation;
    if (location != null &&
        locationAccuracy != null &&
        locationCapturedAt != null &&
        LocationFreshness.isUsableRequestFix(
          latitude: location.latitude,
          longitude: location.longitude,
          accuracy: locationAccuracy,
          capturedAt: locationCapturedAt,
        )) {
      requestLocation = LocationFreshness.requestLocationFields(
        latitude: location.latitude,
        longitude: location.longitude,
        accuracy: locationAccuracy,
        capturedAt: locationCapturedAt,
      );
    } else if (status == 'interested') {
      throw StateError(
        'Fresh GPS location is required for interested responses',
      );
    }

    // 1. Get customer profile
    final userDoc = await _db.collection('users').doc(user.uid).get();
    final userData = userDoc.data() ?? {};
    final customerName = userData['name'] ?? user.displayName ?? 'Customer';
    final address = userData['address'] ?? '';

    // 2. Check if already responded
    final existing = await _db
        .collection('route_responses')
        .where('routeId', isEqualTo: routeId)
        .where('customerId', isEqualTo: user.uid)
        .limit(1)
        .get();

    if (existing.docs.isNotEmpty) {
      // Update existing response
      await existing.docs.first.reference.update({
        'status': status,
        'preferredTime': preferredTime,
        if (requestLocation != null) ...requestLocation,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return;
    }

    // 3. Create new response
    await _db.collection('route_responses').add({
      'routeId': routeId,
      'customerId': user.uid,
      'customerName': customerName,
      // Address stored but only area shown to driver (privacy)
      'address': address,
      'area': area,
      'streetId': streetId,
      'streetName': streetName,
      'status': status,
      'preferredTime': preferredTime,
      // Location stored but exact coords hidden from driver view
      if (requestLocation != null) ...requestLocation,
      'respondedAt': FieldValue.serverTimestamp(),
    });
  }

  // ── Update customer's subscribed streets ──
  static Future<void> updateStreetSubscriptions({
    required List<String> newStreetIds,
    required List<String> removedStreetIds,
  }) async {
    final token = await _fcm.getToken();
    if (token == null) return;

    if (newStreetIds.isNotEmpty) {
      final callable = _functions.httpsCallable('subscribeToStreets');
      await callable.call({'token': token, 'streetIds': newStreetIds});
    }

    if (removedStreetIds.isNotEmpty) {
      final callable = _functions.httpsCallable('unsubscribeFromStreets');
      await callable.call({'token': token, 'streetIds': removedStreetIds});
    }
  }

  // ── Firestore indexes needed (firestore.indexes.json) ──
  // {
  //   "indexes": [
  //     {
  //       "collectionGroup": "route_responses",
  //       "queryScope": "COLLECTION",
  //       "fields": [
  //         { "fieldPath": "routeId", "order": "ASCENDING" },
  //         { "fieldPath": "status", "order": "ASCENDING" },
  //         { "fieldPath": "respondedAt", "order": "ASCENDING" }
  //       ]
  //     },
  //     {
  //       "collectionGroup": "route_responses",
  //       "queryScope": "COLLECTION",
  //       "fields": [
  //         { "fieldPath": "routeId", "order": "ASCENDING" },
  //         { "fieldPath": "customerId", "order": "ASCENDING" }
  //       ]
  //     },
  //     {
  //       "collectionGroup": "active_routes",
  //       "queryScope": "COLLECTION",
  //       "fields": [
  //         { "fieldPath": "driverId", "order": "ASCENDING" },
  //         { "fieldPath": "status", "order": "ASCENDING" }
  //       ]
  //     }
  //   ]
  // }
}
