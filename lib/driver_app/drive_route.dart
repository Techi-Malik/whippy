// import 'dart:async';
// import 'dart:convert';
// import 'dart:math';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:flutter_map/flutter_map.dart';
// import 'package:latlong2/latlong.dart';
// import 'package:geolocator/geolocator.dart';
// import 'package:http/http.dart' as http;
// import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
// import 'package:whippy_bois/utlis/app_theme.dart';

// class FcmV1Service {
//   static const _serviceAccount = {
//     "type": "service_account",
//     "project_id": "whippy-bois",
//     "private_key_id": "a7c0c96522b6a15a2af979a61d9b5c182ff78723",
//     "private_key":
//         "-----BEGIN PRIVATE KEY-----\nMIIEvQIBADANBgkqhkiG9w0BAQEFAASCBKcwggSjAgEAAoIBAQDOyrrz0Mf8Ckdr\nxSNT10VKd8e9vv9RTyEvAt+ipYCGFW0t3j9p9FkZ2CAw/CI08hudGrJhp2UnyKTG\nXkwEjlD5QqPd9wJ4DVmTmnuXTzSu697FIBX/yo10wLFPOgFM0em1mBlcIZTZoLgb\nmuX8o884tg4YXXpxo4z9G/h5D77y9GB7tzXdFnBMhUhOnvSr1x6ZLZt1m8DU6kYJ\nL2xSLJO6gtoVtIYt9Tv16Ytl5906fSbs+Dy/sQcI2WiGA2WDqhsh/Dax5NaYW5Lv\nHLVRA5xciayFE6YBox/iGNrnG/bBNvUpjdeU48OGJkvJSssy9TQwTXlbX0Kh3gfi\nYWtvKBeVAgMBAAECggEABUvW7vCtdoyS2LVDWt3cFfSsZnUyV9RFfs09ig5gFM8O\nrUqQaDfMYmeRJ4AFpkJ/J45r/ClL43F1mukGXGWCuGeXB9PQOd/pp+igercaG9LJ\nsVXJinQXHGLlB6juKJgFutNq7tujUtGVdYuJkWdmosay5LfcL3XnYgIp4nvfQZyp\n46T4jhv0eqKWJR4oFiI1snu5xy3yRCYGNTiqhOW3V8wtt5yBOIGK4XhUAZo+ZHHt\n2rL9BqaUVmWDzkzInlnf3G2DkHAdOsjtjbFnMx1Jun5EnL7cLCZ5z9QoodXn7L1C\nGrLOuEEDsQgc7rCa4XKDpweQudIsxtHG22RxtIyiIQKBgQDsfsAIyj7OSsmdqLj4\nJSn1c4+X7T1SviY3igSOZrnRlErImD+5lFi58l+XOPre50BAiXEMENBNJXA87Lcm\nAIAJGEce/PGADh4lzP/MRv6EjK4tyd2FRvr+B8Rcg15/hla+GWfayKZUBZNL3kAs\njwIYTfD7ks/U4cRyi0VfVolgUQKBgQDf2Ncd9lHwKHZhj6lA4sBnWDA85MKQ2S5O\nhDhAb6UNahX6ffTJZUIBl61q66/CNGFh1PLVOlazLmVAEHnwfOmF+yk8UXtvHFPL\nclfzaFqGzTBaz7qtgDhXzCaECJr1CNKDLPzSAePqk5eoLLHEiG+zQDPOe3pd0C6u\nGTfKXL5WBQKBgF+BKEfkdMyWQylaE6iSSYmH63stIVCi3YgcQo7HSU8rla/AXCuz\njsk46gWFyzntJXNqja6Ts6sT7WmNJsE//nStyzrmZxiRmvck/EAgg3Q/4682EDFc\nYsvnkxLRMn5JYApQ9DHUSecwgTVoQX49Gll6UFEoDqonqk+fkppXtg6hAoGAM2Tu\n5xMx9ujjXT0FyD8Hm/K0iJahUW574k0bOTgo9i6AQ1X+COt1vzXa/CyG2xj5ruOc\nqXZOh69EUfQ2ew/C8h8bdZzjsTwYxSJIrTstZbvguUjufH1u8kGOKkxrf4z6AGIo\n3fLPKIGglV1Fp3EH7Gj2PBc/niB5R0HE/HJUxR0CgYEAoLR6cnMreMWDFzIO61yp\ngO2Dp3Oa0+T1InvKkrMispgOxs2gbZQa2nBB4UcGMAB/oVeO+SwPIenzVxAsm5xR\nWApShm1HQG9DGSz73j+cHhd5s/xWK1qcSYhvEYbi38FFdI5b/EGWQKi0VqYBvzfL\nGuAaqIpMbduMQeC5eQmBR74=\n-----END PRIVATE KEY-----\n",
//     "client_email":
//         "firebase-adminsdk-fbsvc@whippy-bois.iam.gserviceaccount.com",
//     "token_uri": "https://oauth2.googleapis.com/token",
//     "project_id_fcm": "whippy-bois",
//   };

//   static const _fcmScope = 'https://www.googleapis.com/auth/firebase.messaging';

//   static String? _cachedToken;
//   static DateTime? _tokenExpiry;

//   static Future<String?> getAccessToken() async {
//     if (_cachedToken != null &&
//         _tokenExpiry != null &&
//         DateTime.now().isBefore(_tokenExpiry!)) {
//       return _cachedToken;
//     }

//     try {
//       final now = DateTime.now();
//       final expiry = now.add(const Duration(hours: 1));

//       final jwt = JWT({
//         'iss': _serviceAccount['client_email'],
//         'sub': _serviceAccount['client_email'],
//         'aud': _serviceAccount['token_uri'],
//         'iat': now.millisecondsSinceEpoch ~/ 1000,
//         'exp': expiry.millisecondsSinceEpoch ~/ 1000,
//         'scope': _fcmScope,
//       });

//       final privateKey = RSAPrivateKey(_serviceAccount['private_key']!);
//       final token = jwt.sign(privateKey, algorithm: JWTAlgorithm.RS256);
//       final response = await http.post(
//         Uri.parse(_serviceAccount['token_uri']!),
//         headers: {'Content-Type': 'application/x-www-form-urlencoded'},
//         body: {
//           'grant_type': 'urn:ietf:params:oauth:grant-type:jwt-bearer',
//           'assertion': token,
//         },
//       );

//       if (response.statusCode == 200) {
//         final data = jsonDecode(response.body);
//         _cachedToken = data['access_token'] as String;
//         _tokenExpiry = now.add(
//           Duration(seconds: (data['expires_in'] as int) - 60),
//         );
//         return _cachedToken;
//       } else {
//         debugPrint('Token error: ${response.body}');
//         return null;
//       }
//     } catch (e) {
//       debugPrint('getAccessToken error: $e');
//       return null;
//     }
//   }

//   static Future<bool> sendToTopic({
//     required String topic,
//     required String title,
//     required String body,
//     required Map<String, String> data,
//   }) async {
//     try {
//       final accessToken = await getAccessToken();
//       if (accessToken == null) {
//         debugPrint('Access token null — notification nahi gayi');
//         return false;
//       }

//       final projectId = _serviceAccount['project_id']!;
//       final url =
//           'https://fcm.googleapis.com/v1/projects/$projectId/messages:send';

//       final payload = {
//         'message': {
//           'topic': topic,
//           'notification': {'title': title, 'body': body},
//           'data': data,
//           'android': {
//             'priority': 'high',
//             'notification': {'sound': 'default', 'channel_id': 'driver_alerts'},
//           },
//           'apns': {
//             'payload': {
//               'aps': {'sound': 'default', 'badge': 1},
//             },
//           },
//         },
//       };

//       final response = await http.post(
//         Uri.parse(url),
//         headers: {
//           'Content-Type': 'application/json',
//           'Authorization': 'Bearer $accessToken',
//         },
//         body: jsonEncode(payload),
//       );

//       if (response.statusCode == 200) {
//         debugPrint('✅ Notification bheji: $topic');
//         return true;
//       } else {
//         debugPrint('❌ FCM Error ${response.statusCode}: ${response.body}');
//         return false;
//       }
//     } catch (e) {
//       debugPrint('sendToTopic error: $e');
//       return false;
//     }
//   }
// }

// class StreetModel {
//   final String id;
//   final String name;
//   final String area;
//   final String city;
//   final LatLng coordinates;
//   final bool isActive;
//   final int customerCount;

//   StreetModel({
//     required this.id,
//     required this.name,
//     required this.area,
//     required this.city,
//     required this.coordinates,
//     required this.isActive,
//     this.customerCount = 0,
//   });

//   factory StreetModel.fromFirestore(DocumentSnapshot doc) {
//     final d = doc.data() as Map<String, dynamic>;
//     LatLng coords;
//     if (d['coordinates'] is GeoPoint) {
//       final gp = d['coordinates'] as GeoPoint;
//       coords = LatLng(gp.latitude, gp.longitude);
//     } else if (d['coordinates'] is Map) {
//       final m = d['coordinates'] as Map;
//       coords = LatLng(
//         (m['lat'] as num).toDouble(),
//         (m['lng'] as num).toDouble(),
//       );
//     } else {
//       coords = const LatLng(51.509865, -0.118092);
//     }
//     return StreetModel(
//       id: doc.id,
//       name: d['name'] ?? '',
//       area: d['area'] ?? '',
//       city: d['city'] ?? '',
//       coordinates: coords,
//       isActive: d['status'] == 'active',
//       customerCount: d['customerCount'] ?? d['customers'] ?? 0,
//     );
//   }
// }

// class InterestedCustomer {
//   final String id;
//   final String name;
//   final String area;
//   final String streetId;
//   final String streetName;
//   final String status;
//   final String? preferredTime;
//   final LatLng? location;
//   final DateTime respondedAt;

//   InterestedCustomer({
//     required this.id,
//     required this.name,
//     required this.area,
//     required this.streetId,
//     required this.streetName,
//     required this.status,
//     this.preferredTime,
//     this.location,
//     required this.respondedAt,
//   });

//   factory InterestedCustomer.fromFirestore(DocumentSnapshot doc) {
//     final d = doc.data() as Map<String, dynamic>;
//     LatLng? loc;
//     if (d['location'] is GeoPoint) {
//       final gp = d['location'] as GeoPoint;
//       loc = LatLng(gp.latitude, gp.longitude);
//     }
//     return InterestedCustomer(
//       id: doc.id,
//       name: d['customerName'] ?? 'Unknown',
//       area: d['area'] ?? '',
//       streetId: d['streetId'] ?? '',
//       streetName: d['streetName'] ?? '',
//       status: d['status'] ?? 'interested',
//       preferredTime: d['preferredTime'],
//       location: loc,
//       respondedAt: d['respondedAt'] != null
//           ? (d['respondedAt'] as Timestamp).toDate()
//           : DateTime.now(),
//     );
//   }
// }

// class ActiveRoute {
//   final String id;
//   final String driverId;
//   final String driverName;
//   final List<String> selectedStreetIds;
//   final List<String> selectedStreetNames;
//   final List<String> completedStreetIds;
//   final String status;
//   final int totalNotificationsSent;
//   final int totalResponses;
//   final DateTime startedAt;

//   ActiveRoute({
//     required this.id,
//     required this.driverId,
//     required this.driverName,
//     required this.selectedStreetIds,
//     required this.selectedStreetNames,
//     required this.completedStreetIds,
//     required this.status,
//     required this.totalNotificationsSent,
//     required this.totalResponses,
//     required this.startedAt,
//   });

//   factory ActiveRoute.fromFirestore(DocumentSnapshot doc) {
//     final d = doc.data() as Map<String, dynamic>;
//     return ActiveRoute(
//       id: doc.id,
//       driverId: d['driverId'] ?? '',
//       driverName: d['driverName'] ?? '',
//       selectedStreetIds: List<String>.from(d['selectedStreetIds'] ?? []),
//       selectedStreetNames: List<String>.from(d['selectedStreetNames'] ?? []),
//       completedStreetIds: List<String>.from(d['completedStreetIds'] ?? []),
//       status: d['status'] ?? 'active',
//       totalNotificationsSent: d['totalNotificationsSent'] ?? 0,
//       totalResponses: d['totalResponses'] ?? 0,
//       startedAt: d['startedAt'] != null
//           ? (d['startedAt'] as Timestamp).toDate()
//           : DateTime.now(),
//     );
//   }
// }

// class DriverLocationService {
//   static const double proximityRadiusMeters = 100;
//   static const double streetCompletionRadiusMeters = 150.0;
//   static final Distance _distance = const Distance();

//   static bool isWithinRadius(
//     LatLng driverPos,
//     LatLng targetPos,
//     double radiusMeters,
//   ) {
//     final dist = _distance.as(LengthUnit.Meter, driverPos, targetPos);
//     return dist <= radiusMeters;
//   }

//   static double distanceMeters(LatLng a, LatLng b) {
//     return _distance.as(LengthUnit.Meter, a, b);
//   }

//   static Future<bool> requestPermissions() async {
//     bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
//     if (!serviceEnabled) return false;
//     LocationPermission permission = await Geolocator.checkPermission();
//     if (permission == LocationPermission.denied) {
//       permission = await Geolocator.requestPermission();
//       if (permission == LocationPermission.denied) return false;
//     }
//     if (permission == LocationPermission.deniedForever) return false;
//     return true;
//   }

//   static Stream<Position> positionStream() {
//     return Geolocator.getPositionStream(
//       locationSettings: const LocationSettings(
//         accuracy: LocationAccuracy.bestForNavigation,
//         distanceFilter: 10,
//       ),
//     );
//   }
// }

// class RouteFirebaseService {
//   static final _db = FirebaseFirestore.instance;
//   static final _auth = FirebaseAuth.instance;

//   static Future<List<StreetModel>> fetchActiveStreets() async {
//     try {
//       final snap = await _db
//           .collection('streets')
//           .where('status', isEqualTo: 'active')
//           .get();
//       final list = snap.docs.map(StreetModel.fromFirestore).toList();
//       list.sort((a, b) => a.name.compareTo(b.name));
//       return list;
//     } catch (e) {
//       throw Exception('Firestore error: $e');
//     }
//   }

//   static Stream<List<InterestedCustomer>> interestedCustomersStream(
//     String routeId,
//   ) {
//     return _db
//         .collection('route_responses')
//         .where('routeId', isEqualTo: routeId)
//         .where('status', whereIn: ['interested', 'confirmed'])
//         .snapshots()
//         .map((snap) {
//           final list = snap.docs.map(InterestedCustomer.fromFirestore).toList();
//           list.sort((a, b) => a.respondedAt.compareTo(b.respondedAt));
//           return list;
//         });
//   }

//   static Stream<Map<String, int>> areaClusterStream(String routeId) {
//     return interestedCustomersStream(routeId).map((customers) {
//       final Map<String, int> clusters = {};
//       for (final c in customers) {
//         clusters[c.area] = (clusters[c.area] ?? 0) + 1;
//       }
//       return clusters;
//     });
//   }

//   static Future<ActiveRoute> startRoute({
//     required List<StreetModel> selectedStreets,
//   }) async {
//     final user = _auth.currentUser;
//     if (user == null) throw Exception('Not authenticated');

//     final driverDoc = await _db.collection('drivers').doc(user.uid).get();
//     final driverName = driverDoc.exists
//         ? (driverDoc.data()?['name'] ?? user.displayName ?? 'Driver')
//         : (user.displayName ?? 'Driver');

//     final routeRef = _db.collection('active_routes').doc();
//     final batch = _db.batch();

//     batch.set(routeRef, {
//       'driverId': user.uid,
//       'driverName': driverName,
//       'selectedStreetIds': selectedStreets.map((s) => s.id).toList(),
//       'selectedStreetNames': selectedStreets.map((s) => s.name).toList(),
//       'selectedAreas': selectedStreets.map((s) => s.area).toSet().toList(),
//       'completedStreetIds': [],
//       'status': 'active',
//       'totalNotificationsSent': 0,
//       'totalResponses': 0,
//       'startedAt': FieldValue.serverTimestamp(),
//       'updatedAt': FieldValue.serverTimestamp(),
//     });

//     await batch.commit();

//     int notifCount = 0;
//     for (final street in selectedStreets) {
//       final success = await FcmV1Service.sendToTopic(
//         topic: 'street_${street.id}',
//         title: '🚚 Driver aa raha hai ${street.area} mein!',
//         body:
//             '$driverName aaj ${street.name} area mein aayega. Kya aap interested hain?',
//         data: {
//           'type': 'driver_notification',
//           'routeId': routeRef.id,
//           'streetId': street.id,
//           'driverName': driverName,
//           'streetName': street.name,
//           'action': 'show_response_screen',
//         },
//       );

//       if (success) notifCount += street.customerCount;

//       await _db.collection('notifications').add({
//         'routeId': routeRef.id,
//         'streetId': street.id,
//         'streetName': street.name,
//         'area': street.area,
//         'driverId': user.uid,
//         'driverName': driverName,
//         'message': '🚚 $driverName is coming to ${street.name} today!',
//         'type': 'driver_coming',
//         'sentAt': FieldValue.serverTimestamp(),
//         'status': success ? 'sent' : 'failed',
//         'recipientCount': street.customerCount,
//       });
//     }

//     await routeRef.update({'totalNotificationsSent': notifCount});

//     await _db.collection('drivers').doc(user.uid).set({
//       'currentRouteId': routeRef.id,
//       'status': 'on_route',
//       'updatedAt': FieldValue.serverTimestamp(),
//     }, SetOptions(merge: true));

//     final snap = await routeRef.get();
//     return ActiveRoute.fromFirestore(snap);
//   }

//   static Future<void> updateDriverLocation(
//     String routeId,
//     LatLng position,
//   ) async {
//     final uid = _auth.currentUser?.uid;
//     if (uid == null) return;
//     await _db.collection('drivers').doc(uid).update({
//       'currentLocation': GeoPoint(position.latitude, position.longitude),
//       'locationUpdatedAt': FieldValue.serverTimestamp(),
//     });
//   }

//   static Future<void> markStreetCompleted(
//     String routeId,
//     String streetId,
//   ) async {
//     await _db.collection('active_routes').doc(routeId).update({
//       'completedStreetIds': FieldValue.arrayUnion([streetId]),
//       'updatedAt': FieldValue.serverTimestamp(),
//     });
//   }

//   static Future<void> sendProximityNotification({
//     required String routeId,
//     required String streetId,
//     required String driverName,
//     required String streetName,
//   }) async {
//     await FcmV1Service.sendToTopic(
//       topic: 'street_${streetId}_proximity',
//       title: '🚨 Driver bilkul bahar hai!',
//       body: '$driverName abhi $streetName ke 100 yards andar hai. Abhi niklo!',
//       data: {
//         'type': 'proximity_notification',
//         'routeId': routeId,
//         'streetId': streetId,
//         'driverName': driverName,
//         'streetName': streetName,
//       },
//     );

//     await _db.collection('fcm_dispatch').add({
//       'topic': 'street_${streetId}_proximity',
//       'routeId': routeId,
//       'streetId': streetId,
//       'type': 'proximity_alert',
//       'status': 'sent',
//       'createdAt': FieldValue.serverTimestamp(),
//     });
//   }

//   static Future<void> endRoute(String routeId, {bool cancelled = false}) async {
//     final user = _auth.currentUser;
//     if (user == null) return;

//     await _db.collection('active_routes').doc(routeId).update({
//       'status': cancelled ? 'cancelled' : 'completed',
//       'endedAt': FieldValue.serverTimestamp(),
//       'updatedAt': FieldValue.serverTimestamp(),
//     });

//     await _db.collection('drivers').doc(user.uid).set({
//       'currentRouteId': null,
//       'status': 'offline',
//       'currentLocation': null,
//       'updatedAt': FieldValue.serverTimestamp(),
//     }, SetOptions(merge: true));
//   }

//   static Stream<ActiveRoute?> currentDriverRouteStream() {
//     final uid = _auth.currentUser?.uid;
//     if (uid == null) return Stream.value(null);
//     return _db
//         .collection('active_routes')
//         .where('driverId', isEqualTo: uid)
//         .where('status', isEqualTo: 'active')
//         .limit(1)
//         .snapshots()
//         .map(
//           (snap) => snap.docs.isEmpty
//               ? null
//               : ActiveRoute.fromFirestore(snap.docs.first),
//         );
//   }
// }

// // ============================================================
// //  ROUTE PLANNING SCREEN
// // ============================================================

// class RoutePlanningScreen extends StatefulWidget {
//   const RoutePlanningScreen({super.key});

//   @override
//   State<RoutePlanningScreen> createState() => _RoutePlanningScreenState();
// }

// class _RoutePlanningScreenState extends State<RoutePlanningScreen>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _animCtrl;
//   late Animation<double> _fadeAnim;
//   late Animation<Offset> _slideAnim;

//   final MapController _mapController = MapController();

//   int _selectedTab = 0;
//   bool _isLoadingStreets = true;
//   bool _isStartingRoute = false;
//   bool _isEndingRoute = false;
//   bool _locationPermissionGranted = false;

//   List<StreetModel> _streets = [];
//   final Set<String> _selectedStreetIds = {};
//   ActiveRoute? _activeRoute;
//   List<InterestedCustomer> _interestedCustomers = [];
//   Map<String, int> _areaClusters = {};
//   Set<String> _completedStreetIds = {};

//   LatLng? _driverPosition;
//   StreamSubscription<Position>? _locationSub;

//   // ── Proximity tracking sets ──
//   // Jab driver 91.44m andar aaye → alert jaaye (sirf ek baar per route)
//   final Set<String> _proximityNotifiedStreets = {};
//   // Jab driver 150m andar aaye → "visited" mark ho
//   // Jab driver 150m se BAHAR nikal jaaye → tab street complete ho
//   final Set<String> _visitedStreets = {};

//   StreamSubscription<ActiveRoute?>? _routeSub;
//   StreamSubscription<List<InterestedCustomer>>? _customersSub;
//   StreamSubscription<Map<String, int>>? _clusterSub;

//   @override
//   void initState() {
//     super.initState();
//     _animCtrl = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 700),
//     );
//     _fadeAnim = Tween<double>(
//       begin: 0,
//       end: 1,
//     ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
//     _slideAnim = Tween<Offset>(
//       begin: const Offset(0, 0.25),
//       end: Offset.zero,
//     ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
//     _animCtrl.forward();
//     _initData();
//   }

//   @override
//   void dispose() {
//     _animCtrl.dispose();
//     _routeSub?.cancel();
//     _customersSub?.cancel();
//     _clusterSub?.cancel();
//     _locationSub?.cancel();
//     super.dispose();
//   }

//   Future<void> _initData() async {
//     await _requestLocationPermission();
//     await _loadStreets();
//     _listenToActiveRoute();
//   }

//   Future<void> _requestLocationPermission() async {
//     final granted = await DriverLocationService.requestPermissions();
//     if (mounted) setState(() => _locationPermissionGranted = granted);
//     if (granted) _startLocationTracking();
//   }

//   // ============================================================
//   //  LOCATION TRACKING — MAIN LOGIC
//   // ============================================================

//   void _startLocationTracking() {
//     _locationSub = DriverLocationService.positionStream().listen((pos) {
//       if (!mounted) return;
//       final newPos = LatLng(pos.latitude, pos.longitude);
//       setState(() => _driverPosition = newPos);

//       if (_selectedTab == 1 && _activeRoute != null) {
//         _mapController.move(newPos, _mapController.camera.zoom);
//       }

//       if (_activeRoute != null) {
//         _throttledLocationUpdate(newPos);
//         // ── STEP 1: Pehle proximity alert check (91.44m) ──
//         _checkProximityAlert(newPos);
//         // ── STEP 2: Phir visit/completion check (150m enter + exit) ──
//         _checkStreetVisitAndComplete(newPos);
//       }
//     });
//   }

//   DateTime? _lastLocationUpdate;

//   void _throttledLocationUpdate(LatLng pos) {
//     final now = DateTime.now();
//     if (_lastLocationUpdate == null ||
//         now.difference(_lastLocationUpdate!) > const Duration(seconds: 15)) {
//       _lastLocationUpdate = now;
//       RouteFirebaseService.updateDriverLocation(_activeRoute!.id, pos);
//     }
//   }

//   /// STEP 1 — 91.44m (100 yards) ke andar aane pe SIRF proximity alert bhejo.
//   /// Street complete nahi hogi yahan.
//   void _checkProximityAlert(LatLng driverPos) {
//     if (_activeRoute == null) return;

//     final pendingStreets = _streets
//         .where(
//           (s) =>
//               _selectedStreetIds.contains(s.id) &&
//               !_completedStreetIds.contains(s.id) &&
//               !_proximityNotifiedStreets.contains(s.id), // sirf ek baar
//         )
//         .toList();

//     for (final street in pendingStreets) {
//       final dist = DriverLocationService.distanceMeters(
//         driverPos,
//         street.coordinates,
//       );

//       if (dist <= DriverLocationService.proximityRadiusMeters) {
//         // Alert bhejo — driver 91.44m andar aa gaya
//         _proximityNotifiedStreets.add(street.id);
//         debugPrint(
//           '🚨 Proximity alert: ${street.name} (${dist.round()}m away)',
//         );
//         RouteFirebaseService.sendProximityNotification(
//           routeId: _activeRoute!.id,
//           streetId: street.id,
//           driverName: _activeRoute!.driverName,
//           streetName: street.name,
//         );
//         _showSnack('📍 Proximity alert sent for ${street.name}!');
//       }
//     }
//   }

//   /// STEP 2 — 150m zone:
//   ///   - Andar aane pe → _visitedStreets mein add karo
//   ///   - BAHAR jaane pe → tab street complete karo
//   ///
//   /// Yeh ensure karta hai ke street complete tab ho jab driver wahan
//   /// kaam karke nikal jaaye — na ke sirf paas se guzarte waqt.
//   void _checkStreetVisitAndComplete(LatLng driverPos) {
//     if (_activeRoute == null) return;

//     final activeStreets = _streets
//         .where(
//           (s) =>
//               _selectedStreetIds.contains(s.id) &&
//               !_completedStreetIds.contains(s.id),
//         )
//         .toList();

//     for (final street in activeStreets) {
//       final dist = DriverLocationService.distanceMeters(
//         driverPos,
//         street.coordinates,
//       );
//       final isInside =
//           dist <= DriverLocationService.streetCompletionRadiusMeters;

//       if (isInside) {
//         // Driver 150m andar hai — visited mark karo
//         _visitedStreets.add(street.id);
//         debugPrint('📍 Driver entered ${street.name} zone (${dist.round()}m)');
//       } else if (_visitedStreets.contains(street.id)) {
//         // Driver 150m se BAHAR nikal gaya — ab street complete karo
//         debugPrint('✅ Driver left ${street.name} zone — completing street');
//         _visitedStreets.remove(street.id);
//         _markStreetComplete(street);
//       }
//     }
//   }

//   Future<void> _markStreetComplete(StreetModel street) async {
//     if (!mounted) return;
//     // Guard: already complete check
//     if (_completedStreetIds.contains(street.id)) return;

//     setState(() => _completedStreetIds.add(street.id));
//     await RouteFirebaseService.markStreetCompleted(_activeRoute!.id, street.id);
//     _showSnack('✅ ${street.name} completed!');
//   }

//   // ============================================================
//   //  DATA LOADING & STREAMS
//   // ============================================================

//   Future<void> _loadStreets() async {
//     try {
//       final streets = await RouteFirebaseService.fetchActiveStreets();
//       if (mounted) {
//         setState(() {
//           _streets = streets;
//           _isLoadingStreets = false;
//         });
//         if (streets.isNotEmpty) {
//           WidgetsBinding.instance.addPostFrameCallback((_) {
//             _mapController.move(streets.first.coordinates, 13.0);
//           });
//         }
//       }
//     } catch (e) {
//       if (mounted) {
//         setState(() => _isLoadingStreets = false);
//         _showSnack('Failed to load streets: $e', isError: true);
//       }
//     }
//   }

//   void _listenToActiveRoute() {
//     _routeSub = RouteFirebaseService.currentDriverRouteStream().listen((route) {
//       if (!mounted) return;
//       setState(() {
//         _activeRoute = route;
//         if (route != null) {
//           _completedStreetIds = Set<String>.from(route.completedStreetIds);
//           _selectedStreetIds.clear();
//           _selectedStreetIds.addAll(route.selectedStreetIds);
//         }
//       });
//       if (route != null) {
//         _listenToCustomers(route.id);
//       } else {
//         _customersSub?.cancel();
//         _clusterSub?.cancel();
//         setState(() {
//           _interestedCustomers = [];
//           _areaClusters = {};
//           _completedStreetIds = {};
//           _proximityNotifiedStreets.clear();
//           _visitedStreets.clear();
//         });
//       }
//     });
//   }

//   void _listenToCustomers(String routeId) {
//     _customersSub?.cancel();
//     _clusterSub?.cancel();

//     _customersSub = RouteFirebaseService.interestedCustomersStream(routeId)
//         .listen((customers) {
//           if (mounted) setState(() => _interestedCustomers = customers);
//         });

//     _clusterSub = RouteFirebaseService.areaClusterStream(routeId).listen((
//       clusters,
//     ) {
//       if (mounted) setState(() => _areaClusters = clusters);
//     });
//   }

//   Future<void> _startRoute() async {
//     final selected = _streets
//         .where((s) => _selectedStreetIds.contains(s.id))
//         .toList();
//     if (selected.isEmpty) {
//       _showSnack('Please select at least one street', isError: true);
//       return;
//     }
//     setState(() => _isStartingRoute = true);
//     try {
//       final route = await RouteFirebaseService.startRoute(
//         selectedStreets: selected,
//       );
//       if (mounted) {
//         setState(() {
//           _activeRoute = route;
//           _isStartingRoute = false;
//           _selectedTab = 1;
//         });
//         _showSnack(
//           '✅ Route started! ${route.totalNotificationsSent} customers notified.',
//         );
//         _listenToCustomers(route.id);
//         if (selected.isNotEmpty) {
//           _mapController.move(selected.first.coordinates, 14.0);
//         }
//       }
//     } catch (e) {
//       if (mounted) {
//         setState(() => _isStartingRoute = false);
//         _showSnack('Failed to start route: $e', isError: true);
//       }
//     }
//   }

//   Future<void> _endRoute() async {
//     if (_activeRoute == null) return;
//     final confirm = await _showEndRouteDialog();
//     if (confirm != true) return;

//     setState(() => _isEndingRoute = true);
//     try {
//       await RouteFirebaseService.endRoute(_activeRoute!.id);
//       if (mounted) {
//         setState(() {
//           _activeRoute = null;
//           _isEndingRoute = false;
//           _selectedStreetIds.clear();
//           _selectedTab = 0;
//           _completedStreetIds = {};
//           _proximityNotifiedStreets.clear();
//           _visitedStreets.clear(); // ← cleared on end
//         });
//         _showSnack('Route completed successfully!');
//       }
//     } catch (e) {
//       if (mounted) {
//         setState(() => _isEndingRoute = false);
//         _showSnack('Failed to end route: $e', isError: true);
//       }
//     }
//   }

//   void _toggleStreet(String streetId) {
//     if (_activeRoute != null) return;
//     setState(() {
//       _selectedStreetIds.contains(streetId)
//           ? _selectedStreetIds.remove(streetId)
//           : _selectedStreetIds.add(streetId);
//     });
//   }

//   void _showSnack(String msg, {bool isError = false}) {
//     if (!mounted) return;
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Text(msg, style: GoogleFonts.poppins(fontSize: 13)),
//         backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
//         behavior: SnackBarBehavior.floating,
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//         margin: const EdgeInsets.all(16),
//       ),
//     );
//   }

//   List<StreetModel> get _selectedStreets =>
//       _streets.where((s) => _selectedStreetIds.contains(s.id)).toList();

//   int get _totalSelectedCustomers =>
//       _selectedStreets.fold(0, (s, st) => s + st.customerCount);

//   int get _remainingStreets =>
//       _selectedStreetIds.length - _completedStreetIds.length;

//   // ============================================================
//   //  BUILD
//   // ============================================================

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: Container(
//         decoration: const BoxDecoration(
//           gradient: LinearGradient(
//             colors: [Color(0xFF0A0F1E), Color(0xFF0D1824)],
//             begin: Alignment.topCenter,
//             end: Alignment.bottomCenter,
//           ),
//         ),
//         child: Stack(
//           children: [
//             _glow(
//               top: -100,
//               left: -100,
//               color: AppColors.accent.withOpacity(0.10),
//               size: 320,
//             ),
//             _glow(
//               bottom: -80,
//               right: -80,
//               color: AppColors.blue.withOpacity(0.08),
//               size: 280,
//             ),
//             SafeArea(
//               child: FadeTransition(
//                 opacity: _fadeAnim,
//                 child: SlideTransition(
//                   position: _slideAnim,
//                   child: Column(
//                     children: [
//                       _buildHeader(),
//                       if (_activeRoute != null) _buildActiveBanner(),
//                       _buildTabBar(),
//                       const SizedBox(height: 4),
//                       Expanded(
//                         child: _isLoadingStreets
//                             ? _buildLoader()
//                             : _selectedTab == 0
//                             ? _buildPlanningTab()
//                             : _buildLiveMapTab(),
//                       ),
//                     ],
//                   ),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildHeader() {
//     return Padding(
//       padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
//       child: Row(
//         children: [
//           _circleBtn(Icons.arrow_back_rounded, () => Navigator.pop(context)),
//           const SizedBox(width: 14),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   'Route Planning',
//                   style: GoogleFonts.poppins(
//                     fontSize: 20,
//                     fontWeight: FontWeight.w700,
//                     color: AppColors.textPrimary,
//                   ),
//                 ),
//                 Text(
//                   _activeRoute != null
//                       ? '🟢 Live • $_remainingStreets streets remaining'
//                       : 'Streets chunein aur route shuru karein',
//                   style: GoogleFonts.poppins(
//                     fontSize: 11,
//                     color: _activeRoute != null
//                         ? Colors.green
//                         : AppColors.textMuted,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           if (_activeRoute != null)
//             _circleBtn(
//               Icons.stop_rounded,
//               _isEndingRoute ? null : _endRoute,
//               color: Colors.red,
//               isLoading: _isEndingRoute,
//             ),
//           const SizedBox(width: 8),
//           _circleBtn(Icons.refresh_rounded, _loadStreets),
//         ],
//       ),
//     );
//   }

//   Widget _buildActiveBanner() {
//     final completed = _completedStreetIds.length;
//     final total = _selectedStreetIds.length;
//     final progress = total > 0 ? completed / total : 0.0;

//     return Container(
//       margin: const EdgeInsets.fromLTRB(20, 10, 20, 0),
//       padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
//       decoration: BoxDecoration(
//         gradient: LinearGradient(
//           colors: [Colors.green.withOpacity(0.2), Colors.teal.withOpacity(0.1)],
//         ),
//         borderRadius: BorderRadius.circular(14),
//         border: Border.all(color: Colors.green.withOpacity(0.4)),
//       ),
//       child: Column(
//         children: [
//           Row(
//             children: [
//               Container(
//                 width: 8,
//                 height: 8,
//                 decoration: const BoxDecoration(
//                   color: Colors.green,
//                   shape: BoxShape.circle,
//                 ),
//               ),
//               const SizedBox(width: 10),
//               Expanded(
//                 child: Text(
//                   'Route Live • $completed/$total streets done • '
//                   '${_interestedCustomers.length} responses',
//                   style: GoogleFonts.poppins(
//                     fontSize: 11,
//                     color: Colors.green,
//                     fontWeight: FontWeight.w500,
//                   ),
//                 ),
//               ),
//               _pillBtn('End', Colors.red, _isEndingRoute ? null : _endRoute),
//             ],
//           ),
//           const SizedBox(height: 8),
//           Stack(
//             children: [
//               Container(
//                 height: 5,
//                 decoration: BoxDecoration(
//                   color: Colors.green.withOpacity(0.15),
//                   borderRadius: BorderRadius.circular(4),
//                 ),
//               ),
//               AnimatedFractionallySizedBox(
//                 duration: const Duration(milliseconds: 500),
//                 widthFactor: progress,
//                 child: Container(
//                   height: 5,
//                   decoration: BoxDecoration(
//                     color: Colors.green,
//                     borderRadius: BorderRadius.circular(4),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildTabBar() {
//     return Padding(
//       padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
//       child: Container(
//         padding: const EdgeInsets.all(4),
//         decoration: BoxDecoration(
//           color: AppColors.card,
//           borderRadius: BorderRadius.circular(30),
//           border: Border.all(color: AppColors.border),
//         ),
//         child: Row(
//           children: [_tab('🗺️  Route Planning', 0), _tab('📍  Live Map', 1)],
//         ),
//       ),
//     );
//   }

//   Widget _tab(String label, int index) {
//     final sel = _selectedTab == index;
//     return Expanded(
//       child: GestureDetector(
//         onTap: () => setState(() => _selectedTab = index),
//         child: AnimatedContainer(
//           duration: const Duration(milliseconds: 250),
//           padding: const EdgeInsets.symmetric(vertical: 11),
//           decoration: BoxDecoration(
//             gradient: sel
//                 ? const LinearGradient(
//                     colors: [AppColors.accent, AppColors.blue],
//                   )
//                 : null,
//             borderRadius: BorderRadius.circular(26),
//           ),
//           child: Center(
//             child: Text(
//               label,
//               style: GoogleFonts.poppins(
//                 fontSize: 12,
//                 fontWeight: sel ? FontWeight.w600 : FontWeight.w400,
//                 color: sel ? Colors.white : AppColors.textMuted,
//               ),
//             ),
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildPlanningTab() {
//     return SingleChildScrollView(
//       physics: const BouncingScrollPhysics(),
//       padding: const EdgeInsets.all(20),
//       child: Column(
//         children: [
//           _buildSelectionMap(),
//           const SizedBox(height: 16),
//           _buildSummaryRow(),
//           const SizedBox(height: 16),
//           _buildStreetSelector(),
//           const SizedBox(height: 16),
//           if (_selectedStreetIds.isNotEmpty) _buildRouteSummaryCard(),
//           if (_selectedStreetIds.isNotEmpty) const SizedBox(height: 16),
//           _buildStartButton(),
//           const SizedBox(height: 24),
//         ],
//       ),
//     );
//   }

//   Widget _buildSelectionMap() {
//     return Container(
//       height: 220,
//       decoration: BoxDecoration(
//         borderRadius: BorderRadius.circular(24),
//         border: Border.all(color: AppColors.border),
//       ),
//       child: ClipRRect(
//         borderRadius: BorderRadius.circular(24),
//         child: Stack(
//           children: [
//             FlutterMap(
//               mapController: _mapController,
//               options: MapOptions(
//                 initialCenter: _streets.isNotEmpty
//                     ? _streets.first.coordinates
//                     : const LatLng(51.509865, -0.118092),
//                 initialZoom: 13.0,
//               ),
//               children: [
//                 TileLayer(
//                   urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
//                   userAgentPackageName: 'com.whippybois.app',
//                 ),
//                 MarkerLayer(
//                   markers: _streets.map((street) {
//                     final isSelected = _selectedStreetIds.contains(street.id);
//                     final isCompleted = _completedStreetIds.contains(street.id);
//                     return Marker(
//                       point: street.coordinates,
//                       width: 44,
//                       height: 44,
//                       child: GestureDetector(
//                         onTap: () => _toggleStreet(street.id),
//                         child: _streetMapPin(
//                           isSelected,
//                           isCompleted,
//                           street.name,
//                         ),
//                       ),
//                     );
//                   }).toList(),
//                 ),
//                 if (_driverPosition != null)
//                   MarkerLayer(
//                     markers: [
//                       Marker(
//                         point: _driverPosition!,
//                         width: 36,
//                         height: 36,
//                         child: _driverMapPin(),
//                       ),
//                     ],
//                   ),
//               ],
//             ),
//             Positioned(
//               top: 10,
//               left: 10,
//               child: Container(
//                 padding: const EdgeInsets.symmetric(
//                   horizontal: 10,
//                   vertical: 5,
//                 ),
//                 decoration: BoxDecoration(
//                   color: Colors.black.withOpacity(0.65),
//                   borderRadius: BorderRadius.circular(20),
//                 ),
//                 child: Text(
//                   'Tap pins to select streets',
//                   style: GoogleFonts.poppins(
//                     fontSize: 10,
//                     color: Colors.white70,
//                   ),
//                 ),
//               ),
//             ),
//             Positioned(bottom: 10, right: 10, child: _mapLegend()),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _streetMapPin(bool isSelected, bool isCompleted, String name) {
//     Color pinColor = isCompleted
//         ? Colors.grey
//         : isSelected
//         ? AppColors.accent
//         : Colors.white.withOpacity(0.8);
//     Color iconColor = isCompleted || isSelected
//         ? Colors.white
//         : AppColors.accent;
//     IconData icon = isCompleted
//         ? Icons.check_rounded
//         : isSelected
//         ? Icons.location_on_rounded
//         : Icons.location_on_outlined;

//     return Tooltip(
//       message: name,
//       child: AnimatedContainer(
//         duration: const Duration(milliseconds: 200),
//         width: isSelected ? 44 : 34,
//         height: isSelected ? 44 : 34,
//         decoration: BoxDecoration(
//           color: pinColor,
//           shape: BoxShape.circle,
//           border: Border.all(
//             color: isSelected ? Colors.white : AppColors.accent,
//             width: 2,
//           ),
//           boxShadow: isSelected
//               ? [
//                   BoxShadow(
//                     color: AppColors.accent.withOpacity(0.5),
//                     blurRadius: 10,
//                     spreadRadius: 1,
//                   ),
//                 ]
//               : [],
//         ),
//         child: Icon(icon, color: iconColor, size: isSelected ? 22 : 16),
//       ),
//     );
//   }

//   Widget _driverMapPin() {
//     return Container(
//       decoration: BoxDecoration(
//         color: Colors.blue.shade600,
//         shape: BoxShape.circle,
//         border: Border.all(color: Colors.white, width: 3),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.blue.withOpacity(0.5),
//             blurRadius: 12,
//             spreadRadius: 2,
//           ),
//         ],
//       ),
//       child: const Icon(
//         Icons.local_shipping_rounded,
//         color: Colors.white,
//         size: 18,
//       ),
//     );
//   }

//   Widget _mapLegend() {
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
//       decoration: BoxDecoration(
//         color: Colors.black.withOpacity(0.72),
//         borderRadius: BorderRadius.circular(12),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           _legendRow(AppColors.accent, 'Selected'),
//           const SizedBox(height: 3),
//           _legendRow(Colors.white70, 'Available'),
//           const SizedBox(height: 3),
//           _legendRow(Colors.grey, 'Completed'),
//           const SizedBox(height: 3),
//           _legendRow(Colors.blue.shade400, 'You (Driver)'),
//         ],
//       ),
//     );
//   }

//   Widget _legendRow(Color color, String label) {
//     return Row(
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         Container(
//           width: 8,
//           height: 8,
//           decoration: BoxDecoration(color: color, shape: BoxShape.circle),
//         ),
//         const SizedBox(width: 5),
//         Text(
//           label,
//           style: GoogleFonts.poppins(fontSize: 9, color: Colors.white),
//         ),
//       ],
//     );
//   }

//   Widget _buildSummaryRow() {
//     return Row(
//       children: [
//         Expanded(
//           child: _statCard(
//             icon: Icons.streetview_rounded,
//             value: '${_selectedStreetIds.length}',
//             label: 'Streets Selected',
//             color: AppColors.accent,
//           ),
//         ),
//         const SizedBox(width: 12),
//         Expanded(
//           child: _statCard(
//             icon: Icons.people_rounded,
//             value: '$_totalSelectedCustomers',
//             label: 'Will be Notified',
//             color: AppColors.blue,
//           ),
//         ),
//         const SizedBox(width: 12),
//         Expanded(
//           child: _statCard(
//             icon: Icons.reply_rounded,
//             value: '${_interestedCustomers.length}',
//             label: 'Responded',
//             color: Colors.green,
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _statCard({
//     required IconData icon,
//     required String value,
//     required String label,
//     required Color color,
//   }) {
//     return Container(
//       padding: const EdgeInsets.all(14),
//       decoration: BoxDecoration(
//         color: AppColors.card,
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(color: color.withOpacity(0.25)),
//       ),
//       child: Column(
//         children: [
//           Icon(icon, color: color, size: 20),
//           const SizedBox(height: 6),
//           Text(
//             value,
//             style: GoogleFonts.poppins(
//               fontSize: 20,
//               fontWeight: FontWeight.w800,
//               color: color,
//             ),
//           ),
//           Text(
//             label,
//             style: GoogleFonts.poppins(fontSize: 9, color: AppColors.textMuted),
//             textAlign: TextAlign.center,
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildStreetSelector() {
//     return Container(
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: AppColors.card,
//         borderRadius: BorderRadius.circular(24),
//         border: Border.all(color: AppColors.border),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               const Icon(
//                 Icons.streetview_rounded,
//                 color: AppColors.accent,
//                 size: 18,
//               ),
//               const SizedBox(width: 8),
//               Text(
//                 'Select Streets / Areas',
//                 style: GoogleFonts.poppins(
//                   fontSize: 14,
//                   fontWeight: FontWeight.w600,
//                   color: AppColors.textPrimary,
//                 ),
//               ),
//               const Spacer(),
//               GestureDetector(
//                 onTap: () {
//                   if (_activeRoute != null) return;
//                   setState(() {
//                     if (_selectedStreetIds.length == _streets.length) {
//                       _selectedStreetIds.clear();
//                     } else {
//                       _selectedStreetIds.addAll(_streets.map((s) => s.id));
//                     }
//                   });
//                 },
//                 child: Text(
//                   _selectedStreetIds.length == _streets.length
//                       ? 'Deselect all'
//                       : 'Select all',
//                   style: GoogleFonts.poppins(
//                     fontSize: 11,
//                     color: AppColors.accent,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 14),
//           if (_streets.isEmpty)
//             Center(
//               child: Padding(
//                 padding: const EdgeInsets.all(20),
//                 child: Text(
//                   'No active streets found',
//                   style: GoogleFonts.poppins(
//                     fontSize: 13,
//                     color: AppColors.textMuted,
//                   ),
//                 ),
//               ),
//             )
//           else
//             ..._streets.map((street) => _buildStreetTile(street)),
//         ],
//       ),
//     );
//   }

//   Widget _buildStreetTile(StreetModel street) {
//     final isSelected = _selectedStreetIds.contains(street.id);
//     final isCompleted = _completedStreetIds.contains(street.id);
//     final isLocked = _activeRoute != null;
//     final isVisited = _visitedStreets.contains(street.id);

//     return GestureDetector(
//       onTap: () {
//         _toggleStreet(street.id);
//         _mapController.move(street.coordinates, 15.0);
//       },
//       child: AnimatedContainer(
//         duration: const Duration(milliseconds: 200),
//         margin: const EdgeInsets.only(bottom: 8),
//         padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
//         decoration: BoxDecoration(
//           color: isCompleted
//               ? Colors.grey.withOpacity(0.08)
//               : isVisited
//               ? Colors.orange.withOpacity(0.08)
//               : isSelected
//               ? AppColors.accent.withOpacity(0.10)
//               : Colors.transparent,
//           borderRadius: BorderRadius.circular(14),
//           border: Border.all(
//             color: isCompleted
//                 ? Colors.grey.withOpacity(0.3)
//                 : isVisited
//                 ? Colors.orange.withOpacity(0.5)
//                 : isSelected
//                 ? AppColors.accent.withOpacity(0.4)
//                 : AppColors.border,
//           ),
//         ),
//         child: Row(
//           children: [
//             Icon(
//               isCompleted
//                   ? Icons.check_circle_rounded
//                   : isSelected
//                   ? Icons.check_circle_rounded
//                   : Icons.radio_button_unchecked_rounded,
//               color: isCompleted
//                   ? Colors.grey
//                   : isSelected
//                   ? AppColors.accent
//                   : AppColors.textMuted,
//               size: 20,
//             ),
//             const SizedBox(width: 12),
//             Expanded(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(
//                     street.name,
//                     style: GoogleFonts.poppins(
//                       fontSize: 14,
//                       fontWeight: FontWeight.w500,
//                       decoration: isCompleted
//                           ? TextDecoration.lineThrough
//                           : null,
//                       color: isCompleted
//                           ? AppColors.textMuted
//                           : isSelected
//                           ? AppColors.textPrimary
//                           : AppColors.textMuted,
//                     ),
//                   ),
//                   Text(
//                     '${street.area}, ${street.city}',
//                     style: GoogleFonts.poppins(
//                       fontSize: 11,
//                       color: AppColors.textMuted,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//             if (_driverPosition != null && isSelected && !isCompleted)
//               Container(
//                 margin: const EdgeInsets.only(right: 6),
//                 padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
//                 decoration: BoxDecoration(
//                   color: AppColors.blue.withOpacity(0.12),
//                   borderRadius: BorderRadius.circular(8),
//                 ),
//                 child: Text(
//                   _formatDistance(
//                     DriverLocationService.distanceMeters(
//                       _driverPosition!,
//                       street.coordinates,
//                     ),
//                   ),
//                   style: GoogleFonts.poppins(
//                     fontSize: 9,
//                     color: AppColors.blue,
//                     fontWeight: FontWeight.w600,
//                   ),
//                 ),
//               ),
//             // Visited indicator
//             if (isVisited && !isCompleted)
//               Container(
//                 margin: const EdgeInsets.only(right: 6),
//                 padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
//                 decoration: BoxDecoration(
//                   color: Colors.orange.withOpacity(0.15),
//                   borderRadius: BorderRadius.circular(8),
//                 ),
//                 child: Text(
//                   '🚚 Inside',
//                   style: GoogleFonts.poppins(
//                     fontSize: 9,
//                     color: Colors.orange,
//                     fontWeight: FontWeight.w600,
//                   ),
//                 ),
//               ),
//             Container(
//               padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
//               decoration: BoxDecoration(
//                 color: isCompleted
//                     ? Colors.grey.withOpacity(0.1)
//                     : isSelected
//                     ? AppColors.accent.withOpacity(0.2)
//                     : Colors.grey.withOpacity(0.1),
//                 borderRadius: BorderRadius.circular(10),
//               ),
//               child: Text(
//                 '${street.customerCount}',
//                 style: GoogleFonts.poppins(
//                   fontSize: 10,
//                   fontWeight: FontWeight.w600,
//                   color: isCompleted
//                       ? Colors.grey
//                       : isSelected
//                       ? AppColors.accent
//                       : AppColors.textMuted,
//                 ),
//               ),
//             ),
//             if (isLocked && !isCompleted) ...[
//               const SizedBox(width: 6),
//               const Icon(
//                 Icons.lock_rounded,
//                 size: 13,
//                 color: AppColors.textMuted,
//               ),
//             ],
//             if (isCompleted) ...[
//               const SizedBox(width: 6),
//               Container(
//                 padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
//                 decoration: BoxDecoration(
//                   color: Colors.grey.withOpacity(0.1),
//                   borderRadius: BorderRadius.circular(8),
//                 ),
//                 child: Text(
//                   'Done',
//                   style: GoogleFonts.poppins(fontSize: 9, color: Colors.grey),
//                 ),
//               ),
//             ],
//           ],
//         ),
//       ),
//     );
//   }

//   String _formatDistance(double meters) {
//     if (meters < 1000) return '${meters.round()}m';
//     return '${(meters / 1000).toStringAsFixed(1)}km';
//   }

//   Widget _buildRouteSummaryCard() {
//     final areas = _selectedStreets.map((s) => s.area).toSet().length;
//     return Container(
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         gradient: LinearGradient(
//           colors: [
//             AppColors.accent.withOpacity(0.10),
//             AppColors.blue.withOpacity(0.08),
//           ],
//         ),
//         borderRadius: BorderRadius.circular(20),
//         border: Border.all(color: AppColors.accent.withOpacity(0.2)),
//       ),
//       child: Column(
//         children: [
//           Row(
//             children: [
//               const Icon(
//                 Icons.summarize_rounded,
//                 color: AppColors.accent,
//                 size: 18,
//               ),
//               const SizedBox(width: 8),
//               Text(
//                 'Route Summary',
//                 style: GoogleFonts.poppins(
//                   fontSize: 14,
//                   fontWeight: FontWeight.w600,
//                   color: AppColors.textPrimary,
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 14),
//           Row(
//             mainAxisAlignment: MainAxisAlignment.spaceAround,
//             children: [
//               _summaryItem('Streets', '${_selectedStreetIds.length}'),
//               _summaryItem('Areas', '$areas'),
//               _summaryItem('Customers', '$_totalSelectedCustomers'),
//               _summaryItem(
//                 'Est. Time',
//                 _selectedStreetIds.length > 3
//                     ? '4+ hrs'
//                     : '${_selectedStreetIds.length}–${_selectedStreetIds.length * 2} hrs',
//               ),
//             ],
//           ),
//           const SizedBox(height: 12),
//           Container(
//             padding: const EdgeInsets.all(10),
//             decoration: BoxDecoration(
//               color: Colors.black.withOpacity(0.2),
//               borderRadius: BorderRadius.circular(12),
//             ),
//             child: Row(
//               children: [
//                 const Icon(
//                   Icons.notifications_rounded,
//                   color: AppColors.accent,
//                   size: 14,
//                 ),
//                 const SizedBox(width: 8),
//                 Expanded(
//                   child: Text(
//                     '$_totalSelectedCustomers customers ko FCM V1 se notify kiya jayega. '
//                     '100-yard proximity alert auto-trigger hoga jab driver andar aaye. '
//                     'Street complete tab hogi jab driver nikal jaaye.',
//                     style: GoogleFonts.poppins(
//                       fontSize: 11,
//                       color: AppColors.textMuted,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _summaryItem(String label, String value) {
//     return Column(
//       children: [
//         Text(
//           value,
//           style: GoogleFonts.poppins(
//             fontSize: 18,
//             fontWeight: FontWeight.w800,
//             color: AppColors.textPrimary,
//           ),
//         ),
//         Text(
//           label,
//           style: GoogleFonts.poppins(fontSize: 10, color: AppColors.textMuted),
//         ),
//       ],
//     );
//   }

//   Widget _buildStartButton() {
//     if (_activeRoute != null) {
//       return Column(
//         children: [
//           Container(
//             width: double.infinity,
//             height: 56,
//             decoration: BoxDecoration(
//               color: Colors.green.withOpacity(0.15),
//               borderRadius: BorderRadius.circular(16),
//               border: Border.all(color: Colors.green.withOpacity(0.4)),
//             ),
//             child: Center(
//               child: Row(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   const Icon(
//                     Icons.check_circle_rounded,
//                     color: Colors.green,
//                     size: 22,
//                   ),
//                   const SizedBox(width: 10),
//                   Text(
//                     'Route is Active',
//                     style: GoogleFonts.poppins(
//                       fontSize: 16,
//                       fontWeight: FontWeight.w600,
//                       color: Colors.green,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//           const SizedBox(height: 12),
//           GestureDetector(
//             onTap: () => setState(() => _selectedTab = 1),
//             child: Container(
//               width: double.infinity,
//               height: 48,
//               decoration: BoxDecoration(
//                 color: AppColors.blue.withOpacity(0.15),
//                 borderRadius: BorderRadius.circular(16),
//                 border: Border.all(color: AppColors.blue.withOpacity(0.3)),
//               ),
//               child: Center(
//                 child: Row(
//                   mainAxisAlignment: MainAxisAlignment.center,
//                   children: [
//                     const Icon(
//                       Icons.map_rounded,
//                       color: AppColors.blue,
//                       size: 20,
//                     ),
//                     const SizedBox(width: 8),
//                     Text(
//                       'View Live Map',
//                       style: GoogleFonts.poppins(
//                         fontSize: 14,
//                         fontWeight: FontWeight.w500,
//                         color: AppColors.blue,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//           ),
//         ],
//       );
//     }

//     return Container(
//       width: double.infinity,
//       height: 56,
//       decoration: BoxDecoration(
//         gradient: _selectedStreetIds.isEmpty
//             ? LinearGradient(
//                 colors: [Colors.grey.shade800, Colors.grey.shade700],
//               )
//             : const LinearGradient(colors: [AppColors.accent, AppColors.blue]),
//         borderRadius: BorderRadius.circular(16),
//         boxShadow: _selectedStreetIds.isEmpty
//             ? []
//             : [
//                 BoxShadow(
//                   color: AppColors.accent.withOpacity(0.3),
//                   blurRadius: 20,
//                   offset: const Offset(0, 8),
//                 ),
//               ],
//       ),
//       child: ElevatedButton(
//         onPressed: _selectedStreetIds.isEmpty || _isStartingRoute
//             ? null
//             : _startRoute,
//         style: ElevatedButton.styleFrom(
//           backgroundColor: Colors.transparent,
//           shadowColor: Colors.transparent,
//           disabledBackgroundColor: Colors.transparent,
//           shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(16),
//           ),
//         ),
//         child: _isStartingRoute
//             ? const SizedBox(
//                 width: 22,
//                 height: 22,
//                 child: CircularProgressIndicator(
//                   color: Colors.white,
//                   strokeWidth: 2.5,
//                 ),
//               )
//             : Row(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   const Icon(
//                     Icons.play_arrow_rounded,
//                     color: Colors.white,
//                     size: 24,
//                   ),
//                   const SizedBox(width: 10),
//                   Text(
//                     _selectedStreetIds.isEmpty
//                         ? 'Select streets to continue'
//                         : 'Start Route & Notify Customers',
//                     style: GoogleFonts.poppins(
//                       fontSize: 14,
//                       fontWeight: FontWeight.w600,
//                       color: Colors.white,
//                     ),
//                   ),
//                 ],
//               ),
//       ),
//     );
//   }

//   Widget _buildLiveMapTab() {
//     if (_activeRoute == null) return _buildNoRouteCard();

//     return Column(
//       children: [
//         Expanded(
//           flex: 3,
//           child: Container(
//             margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
//             decoration: BoxDecoration(
//               borderRadius: BorderRadius.circular(24),
//               border: Border.all(color: AppColors.border),
//             ),
//             child: ClipRRect(
//               borderRadius: BorderRadius.circular(24),
//               child: Stack(
//                 children: [
//                   FlutterMap(
//                     mapController: _mapController,
//                     options: MapOptions(
//                       initialCenter:
//                           _driverPosition ??
//                           (_selectedStreets.isNotEmpty
//                               ? _selectedStreets.first.coordinates
//                               : const LatLng(51.509865, -0.118092)),
//                       initialZoom: 14.0,
//                     ),
//                     children: [
//                       TileLayer(
//                         urlTemplate:
//                             'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
//                         userAgentPackageName: 'com.whippybois.app',
//                       ),
//                       MarkerLayer(
//                         markers: _streets
//                             .where((s) => _completedStreetIds.contains(s.id))
//                             .map(
//                               (street) => Marker(
//                                 point: street.coordinates,
//                                 width: 38,
//                                 height: 38,
//                                 child: _streetMapPin(false, true, street.name),
//                               ),
//                             )
//                             .toList(),
//                       ),
//                       MarkerLayer(
//                         markers: _streets
//                             .where(
//                               (s) =>
//                                   _selectedStreetIds.contains(s.id) &&
//                                   !_completedStreetIds.contains(s.id),
//                             )
//                             .map((street) {
//                               final hasCustomers = _interestedCustomers.any(
//                                 (c) => c.streetId == street.id,
//                               );
//                               return Marker(
//                                 point: street.coordinates,
//                                 width: 50,
//                                 height: 50,
//                                 child: Stack(
//                                   alignment: Alignment.center,
//                                   children: [
//                                     _streetMapPin(true, false, street.name),
//                                     if (hasCustomers)
//                                       Positioned(
//                                         top: 0,
//                                         right: 0,
//                                         child: Container(
//                                           width: 14,
//                                           height: 14,
//                                           decoration: BoxDecoration(
//                                             color: Colors.orange,
//                                             shape: BoxShape.circle,
//                                             border: Border.all(
//                                               color: Colors.white,
//                                               width: 1.5,
//                                             ),
//                                           ),
//                                           child: Center(
//                                             child: Text(
//                                               '${_interestedCustomers.where((c) => c.streetId == street.id).length}',
//                                               style: const TextStyle(
//                                                 fontSize: 8,
//                                                 color: Colors.white,
//                                                 fontWeight: FontWeight.bold,
//                                               ),
//                                             ),
//                                           ),
//                                         ),
//                                       ),
//                                   ],
//                                 ),
//                               );
//                             })
//                             .toList(),
//                       ),
//                       MarkerLayer(
//                         markers: _interestedCustomers
//                             .where((c) => c.location != null)
//                             .map(
//                               (c) => Marker(
//                                 point: c.location!,
//                                 width: 30,
//                                 height: 30,
//                                 child: _customerMarker(c),
//                               ),
//                             )
//                             .toList(),
//                       ),
//                       if (_driverPosition != null)
//                         CircleLayer(
//                           circles: [
//                             CircleMarker(
//                               point: _driverPosition!,
//                               radius: 100,
//                               useRadiusInMeter: true,
//                               color: AppColors.accent.withOpacity(0.12),
//                               borderColor: AppColors.accent.withOpacity(0.4),
//                               borderStrokeWidth: 1.5,
//                             ),
//                           ],
//                         ),
//                       if (_driverPosition != null)
//                         MarkerLayer(
//                           markers: [
//                             Marker(
//                               point: _driverPosition!,
//                               width: 44,
//                               height: 44,
//                               child: _driverMapPin(),
//                             ),
//                           ],
//                         ),
//                     ],
//                   ),
//                   Positioned(top: 12, left: 12, child: _liveBadge()),
//                   Positioned(
//                     top: 12,
//                     right: 12,
//                     child: _routeProgressOverlay(),
//                   ),
//                   if (_driverPosition != null)
//                     Positioned(
//                       bottom: 16,
//                       right: 16,
//                       child: GestureDetector(
//                         onTap: () =>
//                             _mapController.move(_driverPosition!, 15.0),
//                         child: Container(
//                           width: 44,
//                           height: 44,
//                           decoration: BoxDecoration(
//                             color: AppColors.card,
//                             shape: BoxShape.circle,
//                             border: Border.all(color: AppColors.border),
//                             boxShadow: const [
//                               BoxShadow(color: Colors.black38, blurRadius: 8),
//                             ],
//                           ),
//                           child: const Icon(
//                             Icons.my_location_rounded,
//                             color: AppColors.accent,
//                             size: 20,
//                           ),
//                         ),
//                       ),
//                     ),
//                 ],
//               ),
//             ),
//           ),
//         ),
//         Expanded(
//           flex: 2,
//           child: SingleChildScrollView(
//             physics: const BouncingScrollPhysics(),
//             padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
//             child: Column(
//               children: [
//                 _buildAreaClusters(),
//                 const SizedBox(height: 12),
//                 _buildCustomersList(),
//               ],
//             ),
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _customerMarker(InterestedCustomer c) {
//     final isConf = c.status == 'confirmed';
//     return Container(
//       decoration: BoxDecoration(
//         gradient: LinearGradient(
//           colors: isConf
//               ? [Colors.green, const Color(0xFF4CD964)]
//               : [Colors.orange, Colors.amber],
//         ),
//         shape: BoxShape.circle,
//         border: Border.all(color: Colors.white, width: 2),
//         boxShadow: [
//           BoxShadow(
//             color: (isConf ? Colors.green : Colors.orange).withOpacity(0.5),
//             blurRadius: 6,
//           ),
//         ],
//       ),
//       child: Icon(
//         isConf ? Icons.person_rounded : Icons.person_outline_rounded,
//         color: Colors.white,
//         size: 14,
//       ),
//     );
//   }

//   Widget _liveBadge() {
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
//       decoration: BoxDecoration(
//         color: Colors.black.withOpacity(0.75),
//         borderRadius: BorderRadius.circular(20),
//         border: Border.all(color: Colors.green.withOpacity(0.5)),
//       ),
//       child: Row(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Container(
//             width: 7,
//             height: 7,
//             decoration: const BoxDecoration(
//               color: Colors.green,
//               shape: BoxShape.circle,
//             ),
//           ),
//           const SizedBox(width: 5),
//           Text(
//             'LIVE',
//             style: GoogleFonts.poppins(
//               fontSize: 10,
//               color: Colors.green,
//               fontWeight: FontWeight.w700,
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _routeProgressOverlay() {
//     final done = _completedStreetIds.length;
//     final total = _selectedStreetIds.length;
//     return Container(
//       padding: const EdgeInsets.all(10),
//       decoration: BoxDecoration(
//         color: Colors.black.withOpacity(0.75),
//         borderRadius: BorderRadius.circular(12),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           _overlayRow(AppColors.accent, '$done/$total Streets done'),
//           const SizedBox(height: 3),
//           _overlayRow(
//             Colors.orange,
//             '${_interestedCustomers.length} responses',
//           ),
//           if (_visitedStreets.isNotEmpty) ...[
//             const SizedBox(height: 3),
//             _overlayRow(Colors.orange, '🚚 In zone: ${_visitedStreets.length}'),
//           ],
//           if (_driverPosition != null) ...[
//             const SizedBox(height: 3),
//             _overlayRow(Colors.blue.shade300, '📍 GPS Active'),
//           ],
//         ],
//       ),
//     );
//   }

//   Widget _overlayRow(Color color, String text) {
//     return Row(
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         Container(
//           width: 8,
//           height: 8,
//           decoration: BoxDecoration(color: color, shape: BoxShape.circle),
//         ),
//         const SizedBox(width: 6),
//         Text(
//           text,
//           style: GoogleFonts.poppins(fontSize: 10, color: Colors.white),
//         ),
//       ],
//     );
//   }

//   Widget _buildAreaClusters() {
//     if (_areaClusters.isEmpty) {
//       return Container(
//         padding: const EdgeInsets.all(14),
//         decoration: BoxDecoration(
//           color: AppColors.card,
//           borderRadius: BorderRadius.circular(16),
//           border: Border.all(color: AppColors.border),
//         ),
//         child: Center(
//           child: Text(
//             'No responses yet — waiting for customers...',
//             style: GoogleFonts.poppins(
//               fontSize: 12,
//               color: AppColors.textMuted,
//             ),
//           ),
//         ),
//       );
//     }

//     final maxCount = _areaClusters.values.reduce((a, b) => a > b ? a : b);

//     return Container(
//       padding: const EdgeInsets.all(14),
//       decoration: BoxDecoration(
//         color: AppColors.card,
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(color: AppColors.border),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               const Icon(
//                 Icons.bar_chart_rounded,
//                 color: AppColors.accent,
//                 size: 16,
//               ),
//               const SizedBox(width: 6),
//               Text(
//                 'Responses by Area',
//                 style: GoogleFonts.poppins(
//                   fontSize: 13,
//                   fontWeight: FontWeight.w600,
//                   color: AppColors.textPrimary,
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 12),
//           ...(_areaClusters.entries.toList()
//                 ..sort((a, b) => b.value.compareTo(a.value)))
//               .map((entry) {
//                 final fraction = entry.value / maxCount;
//                 return Padding(
//                   padding: const EdgeInsets.only(bottom: 8),
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Row(
//                         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                         children: [
//                           Text(
//                             entry.key,
//                             style: GoogleFonts.poppins(
//                               fontSize: 12,
//                               color: AppColors.textPrimary,
//                             ),
//                           ),
//                           Text(
//                             '${entry.value}',
//                             style: GoogleFonts.poppins(
//                               fontSize: 11,
//                               fontWeight: FontWeight.w700,
//                               color: AppColors.accent,
//                             ),
//                           ),
//                         ],
//                       ),
//                       const SizedBox(height: 4),
//                       Stack(
//                         children: [
//                           Container(
//                             height: 6,
//                             decoration: BoxDecoration(
//                               color: AppColors.border,
//                               borderRadius: BorderRadius.circular(4),
//                             ),
//                           ),
//                           AnimatedFractionallySizedBox(
//                             duration: const Duration(milliseconds: 600),
//                             widthFactor: fraction,
//                             child: Container(
//                               height: 6,
//                               decoration: BoxDecoration(
//                                 gradient: const LinearGradient(
//                                   colors: [AppColors.accent, AppColors.blue],
//                                 ),
//                                 borderRadius: BorderRadius.circular(4),
//                               ),
//                             ),
//                           ),
//                         ],
//                       ),
//                     ],
//                   ),
//                 );
//               }),
//         ],
//       ),
//     );
//   }

//   Widget _buildCustomersList() {
//     return Container(
//       padding: const EdgeInsets.all(14),
//       decoration: BoxDecoration(
//         color: AppColors.card,
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(color: AppColors.border),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               const Icon(
//                 Icons.people_rounded,
//                 color: AppColors.accent,
//                 size: 16,
//               ),
//               const SizedBox(width: 6),
//               Text(
//                 'Interested Customers',
//                 style: GoogleFonts.poppins(
//                   fontSize: 13,
//                   fontWeight: FontWeight.w600,
//                   color: AppColors.textPrimary,
//                 ),
//               ),
//               const Spacer(),
//               Text(
//                 '${_interestedCustomers.length} total',
//                 style: GoogleFonts.poppins(
//                   fontSize: 11,
//                   color: AppColors.accent,
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 4),
//           Text(
//             '🔒 Exact addresses hidden — area only',
//             style: GoogleFonts.poppins(fontSize: 9, color: AppColors.textMuted),
//           ),
//           const SizedBox(height: 10),
//           if (_interestedCustomers.isEmpty)
//             Center(
//               child: Padding(
//                 padding: const EdgeInsets.all(16),
//                 child: Text(
//                   'Waiting for customer responses...',
//                   style: GoogleFonts.poppins(
//                     fontSize: 12,
//                     color: AppColors.textMuted,
//                   ),
//                 ),
//               ),
//             )
//           else
//             ..._interestedCustomers.map((c) {
//               final isConf = c.status == 'confirmed';
//               bool isNearby = false;
//               if (_driverPosition != null && c.location != null) {
//                 isNearby = DriverLocationService.isWithinRadius(
//                   _driverPosition!,
//                   c.location!,
//                   DriverLocationService.proximityRadiusMeters,
//                 );
//               }
//               return Container(
//                 margin: const EdgeInsets.only(bottom: 8),
//                 padding: const EdgeInsets.all(10),
//                 decoration: BoxDecoration(
//                   color: isNearby
//                       ? Colors.green.withOpacity(0.08)
//                       : Colors.black.withOpacity(0.15),
//                   borderRadius: BorderRadius.circular(12),
//                   border: Border.all(
//                     color: isNearby
//                         ? Colors.green.withOpacity(0.4)
//                         : isConf
//                         ? Colors.green.withOpacity(0.2)
//                         : Colors.orange.withOpacity(0.15),
//                   ),
//                 ),
//                 child: Row(
//                   children: [
//                     Container(
//                       width: 36,
//                       height: 36,
//                       decoration: BoxDecoration(
//                         gradient: LinearGradient(
//                           colors: isConf
//                               ? [Colors.green, const Color(0xFF4CD964)]
//                               : [Colors.orange, Colors.amber],
//                         ),
//                         borderRadius: BorderRadius.circular(10),
//                       ),
//                       child: Icon(
//                         isConf
//                             ? Icons.check_rounded
//                             : Icons.access_time_rounded,
//                         color: Colors.white,
//                         size: 18,
//                       ),
//                     ),
//                     const SizedBox(width: 10),
//                     Expanded(
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           Text(
//                             c.name,
//                             style: GoogleFonts.poppins(
//                               fontSize: 13,
//                               fontWeight: FontWeight.w600,
//                               color: AppColors.textPrimary,
//                             ),
//                           ),
//                           Text(
//                             c.area,
//                             style: GoogleFonts.poppins(
//                               fontSize: 10,
//                               color: AppColors.textMuted,
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                     Column(
//                       crossAxisAlignment: CrossAxisAlignment.end,
//                       children: [
//                         Container(
//                           padding: const EdgeInsets.symmetric(
//                             horizontal: 7,
//                             vertical: 3,
//                           ),
//                           decoration: BoxDecoration(
//                             color: isNearby
//                                 ? Colors.green.withOpacity(0.2)
//                                 : isConf
//                                 ? Colors.green.withOpacity(0.12)
//                                 : Colors.orange.withOpacity(0.12),
//                             borderRadius: BorderRadius.circular(8),
//                           ),
//                           child: Text(
//                             isNearby
//                                 ? '📍 Nearby!'
//                                 : isConf
//                                 ? '✓ Confirmed'
//                                 : '⏳ Interested',
//                             style: GoogleFonts.poppins(
//                               fontSize: 9,
//                               fontWeight: FontWeight.w600,
//                               color: isNearby
//                                   ? Colors.green
//                                   : isConf
//                                   ? Colors.green
//                                   : Colors.orange,
//                             ),
//                           ),
//                         ),
//                         if (c.preferredTime != null) ...[
//                           const SizedBox(height: 2),
//                           Text(
//                             c.preferredTime!,
//                             style: GoogleFonts.poppins(
//                               fontSize: 9,
//                               color: AppColors.textMuted,
//                             ),
//                           ),
//                         ],
//                       ],
//                     ),
//                   ],
//                 ),
//               );
//             }),
//         ],
//       ),
//     );
//   }

//   Widget _buildNoRouteCard() {
//     return Center(
//       child: Padding(
//         padding: const EdgeInsets.all(32),
//         child: Container(
//           padding: const EdgeInsets.all(32),
//           decoration: BoxDecoration(
//             color: AppColors.card,
//             borderRadius: BorderRadius.circular(24),
//             border: Border.all(color: AppColors.border),
//           ),
//           child: Column(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               Icon(
//                 Icons.map_outlined,
//                 size: 64,
//                 color: AppColors.textMuted.withOpacity(0.3),
//               ),
//               const SizedBox(height: 16),
//               Text(
//                 'No Active Route',
//                 style: GoogleFonts.poppins(
//                   fontSize: 18,
//                   fontWeight: FontWeight.w700,
//                   color: AppColors.textPrimary,
//                 ),
//               ),
//               const SizedBox(height: 8),
//               Text(
//                 'Route Planning tab se streets chunein\naur route shuru karein.',
//                 textAlign: TextAlign.center,
//                 style: GoogleFonts.poppins(
//                   fontSize: 13,
//                   color: AppColors.textMuted,
//                 ),
//               ),
//               const SizedBox(height: 20),
//               GestureDetector(
//                 onTap: () => setState(() => _selectedTab = 0),
//                 child: Container(
//                   padding: const EdgeInsets.symmetric(
//                     horizontal: 24,
//                     vertical: 12,
//                   ),
//                   decoration: BoxDecoration(
//                     gradient: const LinearGradient(
//                       colors: [AppColors.accent, AppColors.blue],
//                     ),
//                     borderRadius: BorderRadius.circular(30),
//                   ),
//                   child: Text(
//                     'Go to Route Planning',
//                     style: GoogleFonts.poppins(
//                       fontSize: 13,
//                       color: Colors.white,
//                       fontWeight: FontWeight.w600,
//                     ),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   Future<bool?> _showEndRouteDialog() {
//     return showDialog<bool>(
//       context: context,
//       builder: (ctx) => AlertDialog(
//         backgroundColor: AppColors.card,
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
//         title: Row(
//           children: [
//             Container(
//               padding: const EdgeInsets.all(8),
//               decoration: BoxDecoration(
//                 color: Colors.orange.withOpacity(0.2),
//                 borderRadius: BorderRadius.circular(12),
//               ),
//               child: const Icon(
//                 Icons.warning_rounded,
//                 color: Colors.orange,
//                 size: 20,
//               ),
//             ),
//             const SizedBox(width: 12),
//             Text(
//               'End Route?',
//               style: GoogleFonts.poppins(
//                 fontSize: 18,
//                 fontWeight: FontWeight.w700,
//                 color: AppColors.textPrimary,
//               ),
//             ),
//           ],
//         ),
//         content: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             _dialogInfoRow(
//               Icons.people_rounded,
//               '${_interestedCustomers.length} customers responded',
//               Colors.blue,
//             ),
//             const SizedBox(height: 6),
//             _dialogInfoRow(
//               Icons.check_circle_rounded,
//               '${_completedStreetIds.length}/${_selectedStreetIds.length} streets completed',
//               Colors.green,
//             ),
//             const SizedBox(height: 6),
//             _dialogInfoRow(
//               Icons.notifications_rounded,
//               '${_activeRoute?.totalNotificationsSent ?? 0} notifications sent',
//               AppColors.accent,
//             ),
//             const SizedBox(height: 12),
//             Text(
//               'Are you sure you want to end the current route?',
//               style: GoogleFonts.poppins(
//                 fontSize: 13,
//                 color: AppColors.textMuted,
//               ),
//             ),
//           ],
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(ctx, false),
//             child: Text(
//               'Cancel',
//               style: GoogleFonts.poppins(color: AppColors.textMuted),
//             ),
//           ),
//           Container(
//             decoration: BoxDecoration(
//               color: Colors.red,
//               borderRadius: BorderRadius.circular(12),
//             ),
//             child: TextButton(
//               onPressed: () => Navigator.pop(ctx, true),
//               child: Text(
//                 'End Route',
//                 style: GoogleFonts.poppins(
//                   color: Colors.white,
//                   fontWeight: FontWeight.w600,
//                 ),
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _dialogInfoRow(IconData icon, String text, Color color) {
//     return Row(
//       children: [
//         Icon(icon, size: 13, color: color),
//         const SizedBox(width: 8),
//         Expanded(
//           child: Text(
//             text,
//             style: GoogleFonts.poppins(
//               fontSize: 12,
//               color: AppColors.textPrimary,
//             ),
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _buildLoader() {
//     return Center(
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           const CircularProgressIndicator(color: AppColors.accent),
//           const SizedBox(height: 16),
//           Text(
//             'Loading streets...',
//             style: GoogleFonts.poppins(
//               fontSize: 13,
//               color: AppColors.textMuted,
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _circleBtn(
//     IconData icon,
//     VoidCallback? onTap, {
//     Color? color,
//     bool isLoading = false,
//   }) {
//     return Container(
//       decoration: BoxDecoration(
//         color: AppColors.card,
//         borderRadius: BorderRadius.circular(14),
//         border: Border.all(color: color?.withOpacity(0.4) ?? AppColors.border),
//       ),
//       child: isLoading
//           ? const SizedBox(
//               width: 44,
//               height: 44,
//               child: Center(
//                 child: SizedBox(
//                   width: 20,
//                   height: 20,
//                   child: CircularProgressIndicator(
//                     color: Colors.red,
//                     strokeWidth: 2,
//                   ),
//                 ),
//               ),
//             )
//           : IconButton(
//               onPressed: onTap,
//               icon: Icon(icon, color: color ?? AppColors.textPrimary, size: 22),
//             ),
//     );
//   }

//   Widget _pillBtn(String label, Color color, VoidCallback? onTap) {
//     return GestureDetector(
//       onTap: onTap,
//       child: Container(
//         padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
//         decoration: BoxDecoration(
//           color: color.withOpacity(0.2),
//           borderRadius: BorderRadius.circular(20),
//           border: Border.all(color: color.withOpacity(0.4)),
//         ),
//         child: Text(
//           label,
//           style: GoogleFonts.poppins(
//             fontSize: 11,
//             color: color,
//             fontWeight: FontWeight.w600,
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _glow({
//     double? top,
//     double? bottom,
//     double? left,
//     double? right,
//     required Color color,
//     required double size,
//   }) {
//     return Positioned(
//       top: top,
//       bottom: bottom,
//       left: left,
//       right: right,
//       child: Container(
//         width: size,
//         height: size,
//         decoration: BoxDecoration(
//           shape: BoxShape.circle,
//           gradient: RadialGradient(colors: [color, Colors.transparent]),
//         ),
//       ),
//     );
//   }
// }
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:whippy_bois/driver_app/main_screen.dart';
import 'package:whippy_bois/utlis/app_theme.dart';
import 'package:whippy_bois/utlis/customer_push_service.dart';
import 'package:whippy_bois/utlis/fcm_sender.dart';
import 'package:whippy_bois/utlis/location_consent_service.dart';
import 'package:whippy_bois/utlis/location_freshness.dart';

class FcmV1Service {
  static Future<bool> sendToTopic({
    required String topic,
    required String title,
    required String body,
    required Map<String, String> data,
    String channelId = FcmSender.highImportanceChannel,
  }) async {
    return FcmSender.sendToTopic(
      topic: topic,
      title: title,
      body: body,
      data: data,
      channelId: channelId,
    );
  }

  /// Send push to a single device FCM token.
  static Future<bool> sendToToken({
    required String fcmToken,
    required String title,
    required String body,
    required Map<String, String> data,
    String channelId = FcmSender.customerChannel,
  }) async {
    return FcmSender.sendToToken(
      fcmToken: fcmToken,
      title: title,
      body: body,
      data: data,
      channelId: channelId,
    );
  }
}

// ══════════════════════════════════════════════════════
//  Van Menu Item Model
// ══════════════════════════════════════════════════════
class VanMenuItem {
  final String id;
  final String name;
  final String description;
  final bool isAvailable;

  VanMenuItem({
    required this.id,
    required this.name,
    required this.description,
    required this.isAvailable,
  });

  factory VanMenuItem.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return VanMenuItem(
      id: doc.id,
      name: d['name'] ?? '',
      description: d['description'] ?? '',
      isAvailable: d['isAvailable'] ?? true,
    );
  }
}

// ══════════════════════════════════════════════════════
//  Street Model
// ══════════════════════════════════════════════════════
class StreetModel {
  final String id;
  final String name;
  final String area;
  final String city;
  final LatLng coordinates;
  final bool isActive;
  final int customerCount;
  final List<String> menuItemIds;

  StreetModel({
    required this.id,
    required this.name,
    required this.area,
    required this.city,
    required this.coordinates,
    required this.isActive,
    this.customerCount = 0,
    this.menuItemIds = const [],
  });

  factory StreetModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    LatLng coords;
    if (d['coordinates'] is GeoPoint) {
      final gp = d['coordinates'] as GeoPoint;
      coords = LatLng(gp.latitude, gp.longitude);
    } else if (d['coordinates'] is Map) {
      final m = d['coordinates'] as Map;
      coords = LatLng(
        (m['lat'] as num).toDouble(),
        (m['lng'] as num).toDouble(),
      );
    } else {
      coords = const LatLng(51.509865, -0.118092);
    }
    return StreetModel(
      id: doc.id,
      name: d['name'] ?? '',
      area: d['area'] ?? '',
      city: d['city'] ?? '',
      coordinates: coords,
      isActive: d['status'] == 'active',
      customerCount: d['customerCount'] ?? d['customers'] ?? 0,
      menuItemIds: List<String>.from(d['menuItemIds'] ?? []),
    );
  }
}

class InterestedCustomer {
  final String id;
  final String name;
  final String area;
  final String streetId;
  final String streetName;
  final String status;
  final String? preferredTime;
  final LatLng? location;
  final DateTime respondedAt;

  InterestedCustomer({
    required this.id,
    required this.name,
    required this.area,
    required this.streetId,
    required this.streetName,
    required this.status,
    this.preferredTime,
    this.location,
    required this.respondedAt,
  });

  factory InterestedCustomer.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    LatLng? loc;
    if (LocationFreshness.hasVerifiedRequestLocation(d)) {
      final gp = d['location'] as GeoPoint;
      loc = LatLng(gp.latitude, gp.longitude);
    }
    return InterestedCustomer(
      id: doc.id,
      name: d['customerName'] ?? 'Unknown',
      area: d['area'] ?? '',
      streetId: d['streetId'] ?? '',
      streetName: d['streetName'] ?? '',
      status: d['status'] ?? 'interested',
      preferredTime: d['preferredTime'],
      location: loc,
      respondedAt: d['respondedAt'] != null
          ? (d['respondedAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }
}

class ActiveRoute {
  final String id;
  final String driverId;
  final String driverName;
  final List<String> selectedStreetIds;
  final List<String> selectedStreetNames;
  final List<String> completedStreetIds;
  final String status;
  final int totalNotificationsSent;
  final int totalResponses;
  final DateTime startedAt;
  final Map<String, Map<String, String>> streetWindows;

  ActiveRoute({
    required this.id,
    required this.driverId,
    required this.driverName,
    required this.selectedStreetIds,
    required this.selectedStreetNames,
    required this.completedStreetIds,
    required this.status,
    required this.totalNotificationsSent,
    required this.totalResponses,
    required this.startedAt,
    this.streetWindows = const {},
  });

  factory ActiveRoute.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return ActiveRoute(
      id: doc.id,
      driverId: d['driverId'] ?? '',
      driverName: d['driverName'] ?? '',
      selectedStreetIds: List<String>.from(d['selectedStreetIds'] ?? []),
      selectedStreetNames: List<String>.from(d['selectedStreetNames'] ?? []),
      completedStreetIds: List<String>.from(d['completedStreetIds'] ?? []),
      status: d['status'] ?? 'active',
      totalNotificationsSent: d['totalNotificationsSent'] ?? 0,
      totalResponses: d['totalResponses'] ?? 0,
      startedAt: d['startedAt'] != null
          ? (d['startedAt'] as Timestamp).toDate()
          : DateTime.now(),
      streetWindows: _parseStreetWindows(d['streetWindows']),
    );
  }

  static Map<String, Map<String, String>> _parseStreetWindows(dynamic raw) {
    final result = <String, Map<String, String>>{};
    if (raw is Map) {
      raw.forEach((key, value) {
        if (value is Map) {
          result[key.toString()] = {
            'start': value['start']?.toString() ?? '',
            'end': value['end']?.toString() ?? '',
          };
        }
      });
    }
    return result;
  }
}

class DriverLocationService {
  static const double proximityRadiusMeters = 100;
  static const double streetCompletionRadiusMeters = 150.0;
  static final Distance _distance = const Distance();

  static bool isWithinRadius(
    LatLng driverPos,
    LatLng targetPos,
    double radiusMeters,
  ) {
    final dist = _distance.as(LengthUnit.Meter, driverPos, targetPos);
    return dist <= radiusMeters;
  }

  static double distanceMeters(LatLng a, LatLng b) {
    return _distance.as(LengthUnit.Meter, a, b);
  }

  static Future<bool> requestPermissions() async {
    // ✅ Consent gate: never request the Android permission before the user
    // has accepted the prominent location disclosure.
    if (!LocationConsentService().isGrantEnabled) {
      debugPrint('Location access not consented — skipping route location');
      return false;
    }
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled().timeout(
        const Duration(seconds: 5),
        onTimeout: () => false,
      );
      if (!serviceEnabled) return false;
      LocationPermission permission = await Geolocator.checkPermission()
          .timeout(
            const Duration(seconds: 5),
            onTimeout: () => LocationPermission.denied,
          );
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission().timeout(
          const Duration(seconds: 30),
          onTimeout: () => LocationPermission.denied,
        );
        if (permission == LocationPermission.denied) return false;
      }
      if (permission == LocationPermission.deniedForever) return false;
      return true;
    } catch (_) {
      return false;
    }
  }

  static Stream<Position> positionStream() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 10,
      ),
    );
  }
}

class RouteFirebaseService {
  static final _db = FirebaseFirestore.instance;
  static final _auth = FirebaseAuth.instance;

  static Future<List<StreetModel>> fetchActiveStreets() async {
    try {
      final snap = await _db
          .collection('streets')
          .where('status', isEqualTo: 'active')
          .get()
          .timeout(const Duration(seconds: 15));
      final list = snap.docs.map(StreetModel.fromFirestore).toList();
      list.sort((a, b) => a.name.compareTo(b.name));
      return list;
    } on TimeoutException {
      throw Exception('Loading streets timed out. Check your connection.');
    } catch (e) {
      throw Exception('Firestore error: $e');
    }
  }

  static Future<List<VanMenuItem>> fetchMenuItems(
    List<String> menuItemIds,
  ) async {
    if (menuItemIds.isEmpty) return [];
    try {
      final List<VanMenuItem> items = [];
      for (final id in menuItemIds) {
        final doc = await _db.collection('menu_items').doc(id).get();
        if (doc.exists) {
          items.add(VanMenuItem.fromFirestore(doc));
        }
      }
      return items;
    } catch (e) {
      debugPrint('fetchMenuItems error: $e');
      return [];
    }
  }

  static Stream<List<InterestedCustomer>> interestedCustomersStream(
    String routeId,
  ) {
    return _db
        .collection('route_responses')
        .where('routeId', isEqualTo: routeId)
        .where('status', whereIn: ['interested', 'confirmed'])
        .snapshots()
        .map((snap) {
          final list = snap.docs.map(InterestedCustomer.fromFirestore).toList();
          list.sort((a, b) => a.respondedAt.compareTo(b.respondedAt));
          return list;
        });
  }

  static Stream<Map<String, int>> areaClusterStream(String routeId) {
    return interestedCustomersStream(routeId).map((customers) {
      final Map<String, int> clusters = {};
      for (final c in customers) {
        clusters[c.area] = (clusters[c.area] ?? 0) + 1;
      }
      return clusters;
    });
  }

  static Future<ActiveRoute> startRoute({
    required List<StreetModel> selectedStreets,
    required Map<String, Map<String, String>> streetWindows,
    required String dateKey,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Not authenticated');

    final driverDoc = await _db.collection('drivers').doc(user.uid).get();
    final driverName = driverDoc.exists
        ? (driverDoc.data()?['name'] ?? user.displayName ?? 'Driver')
        : (user.displayName ?? 'Driver');

    final sortedStarts =
        streetWindows.values
            .map((w) => w['start'] ?? '')
            .where((v) => v.isNotEmpty)
            .toList()
          ..sort();
    final sortedEnds =
        streetWindows.values
            .map((w) => w['end'] ?? '')
            .where((v) => v.isNotEmpty)
            .toList()
          ..sort();
    final windowStart = sortedStarts.isNotEmpty ? sortedStarts.first : '00:00';
    final windowEnd = sortedEnds.isNotEmpty ? sortedEnds.last : '00:00';

    final routeRef = _db.collection('active_routes').doc();
    final batch = _db.batch();

    batch.set(routeRef, {
      'driverId': user.uid,
      'driverName': driverName,
      'selectedStreetIds': selectedStreets.map((s) => s.id).toList(),
      'selectedStreetNames': selectedStreets.map((s) => s.name).toList(),
      'selectedAreas': selectedStreets.map((s) => s.area).toSet().toList(),
      'completedStreetIds': [],
      'status': 'active',
      'timeWindowStart': windowStart,
      'timeWindowEnd': windowEnd,
      'streetWindows': streetWindows,
      'dateKey': dateKey,
      'totalNotificationsSent': 0,
      'totalResponses': 0,
      'startedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();

    // Streets already scheduled for today were notified at schedule time.
    // Link those slots to this route instead of pushing a duplicate alert.
    final slotSnap = await _db
        .collection('route_time_slots')
        .where('driverId', isEqualTo: user.uid)
        .where('dateKey', isEqualTo: dateKey)
        .where('status', whereIn: ['scheduled', 'active'])
        .get();
    final slotByStreet =
        <String, QueryDocumentSnapshot<Map<String, dynamic>>>{};
    for (final doc in slotSnap.docs) {
      final sid = (doc.data()['streetId'] ?? '').toString();
      if (sid.isNotEmpty) slotByStreet[sid] = doc;
    }
    final slotBatch = _db.batch();
    var slotBatchHasWrites = false;

    // Fetch menu items ONCE before the loop
    final Set<String> allMenuIds = {};
    for (final s in selectedStreets) {
      allMenuIds.addAll(s.menuItemIds);
    }
    final List<String> itemNames = [];
    for (final id in allMenuIds) {
      final doc = await _db.collection('menu_items').doc(id).get();
      if (doc.exists) {
        final d = doc.data()!;
        if (d['isAvailable'] == true) {
          itemNames.add(d['name'] as String? ?? '');
        }
      }
    }
    final itemsText = itemNames.isNotEmpty
        ? itemNames.take(4).join(', ')
        : 'Fresh items';

    int notifCount = 0;
    final notifiedCustomerIds = <String>{};
    for (final street in selectedStreets) {
      final existingSlot = slotByStreet[street.id];
      Map<String, dynamic>? existingSlotData;
      if (existingSlot != null) {
        existingSlotData = existingSlot.data();
        final oldRouteId = (existingSlotData['routeId'] ?? '').toString();
        slotBatch.update(existingSlot.reference, {
          'status': 'active',
          'routeId': routeRef.id,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        if (oldRouteId.isNotEmpty && oldRouteId != routeRef.id) {
          // Retire the placeholder route created at schedule time so the
          // driver never ends up with two "active" routes at once.
          slotBatch.set(
            _db.collection('active_routes').doc(oldRouteId),
            {
              'status': 'completed',
              'completedAt': FieldValue.serverTimestamp(),
              'updatedAt': FieldValue.serverTimestamp(),
            },
            SetOptions(merge: true),
          );
        }
        slotBatchHasWrites = true;

        // Slots created by older builds (or whose notification failed) have
        // no notificationSent flag — those are retried here so starting a
        // route always reaches customers exactly once.
        if (existingSlotData['notificationSent'] == true) continue;
      }
      final streetWindow = existingSlotData != null
          ? {
              'start': (existingSlotData['windowStart'] ?? windowStart)
                  .toString(),
              'end': (existingSlotData['windowEnd'] ?? windowEnd).toString(),
            }
          : (streetWindows[street.id] ??
                {'start': windowStart, 'end': windowEnd});
      final streetStart = streetWindow['start'] ?? windowStart;
      final streetEnd = streetWindow['end'] ?? windowEnd;
      final windowLabel = _windowLabel(streetStart, streetEnd);
      final title = '🚚 Driver coming to ${street.name}';
      final body =
          '$driverName will be on ${street.name} today between $windowLabel.\n🛒 In the van: $itemsText';
      final data = <String, String>{
        'type': 'driver_notification',
        'routeId': routeRef.id,
        'streetId': street.id,
        'streetName': street.name,
        'driverName': driverName,
        'windowStart': streetStart,
        'windowEnd': streetEnd,
        'vanItems': itemNames.join(','),
        'action': 'show_response_screen',
      };

      // Skip streets with no new recipients (e.g. a customer whose profile
      // matches two duplicate street docs). This also prevents the topic
      // fallback below from re-broadcasting the same announcement.
      var hasFreshCustomers = true;
      try {
        final streetCustomers = await CustomerPushService.customersForStreet(
          streetId: street.id,
          streetName: street.name,
        );
        hasFreshCustomers = streetCustomers.any(
          (doc) => !notifiedCustomerIds.contains(doc.id),
        );
      } catch (e) {
        debugPrint('Route start recipient pre-check error: $e');
      }
      if (!hasFreshCustomers) continue;

      // Direct token fan-out is the primary channel — topic subscription is
      // unreliable and sending through both channels caused duplicates.
      final delivered = await _sendRouteStartToCustomerTokens(
        streetId: street.id,
        streetName: street.name,
        area: street.area,
        routeId: routeRef.id,
        driverName: driverName,
        title: title,
        body: body,
        windowStart: streetStart,
        windowEnd: streetEnd,
        alreadyNotified: notifiedCustomerIds,
      );
      var topicFallback = false;
      if (delivered == 0) {
        topicFallback = await FcmV1Service.sendToTopic(
          topic: 'street_${street.id}',
          title: title,
          body: body,
          data: data,
        );
      }
      notifCount += delivered > 0
          ? delivered
          : (topicFallback ? street.customerCount : 0);

      // Remember that this slot's customers were actually notified so the
      // next route start does not send the same announcement again.
      if (existingSlot != null && (delivered > 0 || topicFallback)) {
        slotBatch.update(existingSlot.reference, {
          'notificationSent': true,
          'notifiedAt': FieldValue.serverTimestamp(),
        });
        slotBatchHasWrites = true;
      }

      // Audit record only — each matched customer gets their own inbox doc in
      // _sendRouteStartToCustomerTokens below. audience:'admin' + forAdmin:false
      // keeps it out of customer inboxes and out of admin send-history.
      await _db.collection('notifications').add({
        'routeId': routeRef.id,
        'streetId': street.id,
        'streetName': street.name,
        'area': street.area,
        'targetType': 'street',
        'targetId': street.id,
        'targetName': street.name,
        'senderDriverId': user.uid,
        'driverName': driverName,
        'message':
            '🚚 $driverName is coming to ${street.name} today between $windowLabel.',
        'title': title,
        'body': body,
        'type': 'driver_coming',
        'windowStart': streetStart,
        'windowEnd': streetEnd,
        'audience': 'admin',
        'forAdmin': false,
        'forCustomer': false,
        'forDriver': false,
        'read': false,
        'sentAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
        'source': 'driver_route_start',
        'status': delivered > 0 || topicFallback ? 'sent' : 'failed',
        'recipientCount': delivered > 0 ? delivered : street.customerCount,
        'delivery': delivered > 0
            ? 'token'
            : (topicFallback ? 'topic' : 'failed'),
      });
    }
    if (slotBatchHasWrites) await slotBatch.commit();

    await routeRef.update({'totalNotificationsSent': notifCount});

    await _db.collection('drivers').doc(user.uid).set({
      'currentRouteId': routeRef.id,
      'status': 'on_route',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final snap = await routeRef.get();
    return ActiveRoute.fromFirestore(snap);
  }

  /// Send the "driver heading to `street`" push directly to the device tokens
  /// of customers living on this street. Matching is exact (saved street id or
  /// exact street name) so customers on other streets in the same area are
  /// never notified.
  static Future<int> _sendRouteStartToCustomerTokens({
    required String streetId,
    required String streetName,
    required String area,
    required String routeId,
    required String driverName,
    required String title,
    required String body,
    required String windowStart,
    required String windowEnd,
    Set<String>? alreadyNotified,
  }) async {
    final data = <String, String>{
      'type': 'driver_notification',
      'routeId': routeId,
      'streetId': streetId,
      'streetName': streetName,
      'driverName': driverName,
      'windowStart': windowStart,
      'windowEnd': windowEnd,
      'action': 'show_response_screen',
    };
    return CustomerPushService.sendToStreet(
      streetId: streetId,
      streetName: streetName,
      title: title,
      body: body,
      data: data,
      alreadyNotified: alreadyNotified,
      inbox: {
        ...data,
        'title': title,
        'body': body,
        'message': body,
        'area': area,
        'targetType': 'street',
        'targetId': streetId,
        'targetName': streetName,
        'senderDriverId': _auth.currentUser?.uid ?? '',
        'forAdmin': false,
      },
    );
  }

  static Future<void> updateDriverLocation(
    String routeId,
    LatLng position,
  ) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    debugPrint(
      '📍 Saving driver location: ${position.latitude}, ${position.longitude}',
    );

    await _db.collection('drivers').doc(uid).set({
      'currentLocation': GeoPoint(position.latitude, position.longitude),
      'locationUpdatedAt': FieldValue.serverTimestamp(),
      'status': 'on_route',
      'currentRouteId': routeId,
    }, SetOptions(merge: true));
  }

  static Future<void> markStreetCompleted(
    String routeId,
    String streetId,
  ) async {
    await _db.collection('active_routes').doc(routeId).update({
      'completedStreetIds': FieldValue.arrayUnion([streetId]),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> endRoute(String routeId, {bool cancelled = false}) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final batch = _db.batch();
    batch.update(_db.collection('active_routes').doc(routeId), {
      'status': cancelled ? 'cancelled' : 'completed',
      'endedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    // Keep the schedule screen in sync with the route that just ended.
    final slotSnap = await _db
        .collection('route_time_slots')
        .where('routeId', isEqualTo: routeId)
        .get();
    for (final doc in slotSnap.docs) {
      batch.update(doc.reference, {
        'status': cancelled ? 'cancelled' : 'completed',
        'updatedAt': FieldValue.serverTimestamp(),
        if (!cancelled) 'completedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();

    await _db.collection('drivers').doc(user.uid).set({
      'currentRouteId': null,
      'status': 'offline',
      'currentLocation': null,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  static Stream<ActiveRoute?> currentDriverRouteStream() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream.value(null);
    return _db
        .collection('active_routes')
        .where('driverId', isEqualTo: uid)
        .where('status', isEqualTo: 'active')
        .limit(1)
        .snapshots()
        .map(
          (snap) => snap.docs.isEmpty
              ? null
              : ActiveRoute.fromFirestore(snap.docs.first),
        );
  }

  static String _windowLabel(String start, String end) {
    return '${_prettyTime(start)} to ${_prettyTime(end)}';
  }

  static String _prettyTime(String value) {
    final parts = value.split(':');
    if (parts.length != 2) return value;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return value;
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;
    return '$displayHour:${minute.toString().padLeft(2, '0')} ${hour >= 12 ? 'PM' : 'AM'}';
  }
}

// ============================================================
//  ROUTE PLANNING SCREEN
// ============================================================

class RoutePlanningScreen extends StatefulWidget {
  const RoutePlanningScreen({super.key});

  @override
  State<RoutePlanningScreen> createState() => _RoutePlanningScreenState();
}

class _RoutePlanningScreenState extends State<RoutePlanningScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  final MapController _mapController = MapController();

  int _selectedTab = 0;
  bool _isLoadingStreets = true;
  bool _isStartingRoute = false;
  bool _isEndingRoute = false;
  bool _locationPermissionGranted = false;
  String? _streetsError;

  final TimeOfDay _windowStart = const TimeOfDay(hour: 14, minute: 0);
  final TimeOfDay _windowEnd = const TimeOfDay(hour: 14, minute: 30);
  final Map<String, TimeOfDay> _streetStarts = {};
  final Map<String, TimeOfDay> _streetEnds = {};

  List<StreetModel> _streets = [];
  final Set<String> _selectedStreetIds = {};
  ActiveRoute? _activeRoute;
  List<InterestedCustomer> _interestedCustomers = [];
  Map<String, int> _areaClusters = {};
  Set<String> _completedStreetIds = {};

  LatLng? _driverPosition;
  StreamSubscription<Position>? _locationSub;

  List<VanMenuItem> _vanMenuItems = [];
  bool _isLoadingMenuItems = false;

  final Set<String> _visitedStreets = {};

  StreamSubscription<ActiveRoute?>? _routeSub;
  StreamSubscription<List<InterestedCustomer>>? _customersSub;
  StreamSubscription<Map<String, int>>? _clusterSub;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnim = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
    _animCtrl.forward();
    _initData();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _routeSub?.cancel();
    _customersSub?.cancel();
    _clusterSub?.cancel();
    _locationSub?.cancel();
    super.dispose();
  }

  /// Streets must load even if location permission is denied / dialog is pending.
  /// Apple rejected 1.0.7 because Route spun forever while waiting on location.
  Future<void> _initData() async {
    // Do not await location first — it can block indefinitely on iOS review devices.
    unawaited(_requestLocationPermission());
    await _loadStreets();
    _listenToActiveRoute();
  }

  Future<void> _requestLocationPermission() async {
    final granted = await DriverLocationService.requestPermissions();
    if (mounted) setState(() => _locationPermissionGranted = granted);
    if (granted) _startLocationTracking();
  }

  void _startLocationTracking() {
    _locationSub = DriverLocationService.positionStream().listen((pos) {
      if (!mounted) return;
      final newPos = LatLng(pos.latitude, pos.longitude);
      setState(() => _driverPosition = newPos);

      if (_selectedTab == 1 && _activeRoute != null) {
        _mapController.move(newPos, _mapController.camera.zoom);
      }

      if (_activeRoute != null) {
        _throttledLocationUpdate(newPos);
        _checkStreetVisitAndComplete(newPos);
      }
    });
  }

  DateTime? _lastLocationUpdate;

  void _throttledLocationUpdate(LatLng pos) {
    final now = DateTime.now();
    if (_lastLocationUpdate == null ||
        now.difference(_lastLocationUpdate!) > const Duration(seconds: 10)) {
      _lastLocationUpdate = now;
      debugPrint(
        '📍 Throttled location update: ${pos.latitude}, ${pos.longitude}',
      );
      RouteFirebaseService.updateDriverLocation(_activeRoute!.id, pos);
    }
  }

  void _checkStreetVisitAndComplete(LatLng driverPos) {
    if (_activeRoute == null) return;

    final activeStreets = _streets
        .where(
          (s) =>
              _selectedStreetIds.contains(s.id) &&
              !_completedStreetIds.contains(s.id),
        )
        .toList();

    for (final street in activeStreets) {
      final dist = DriverLocationService.distanceMeters(
        driverPos,
        street.coordinates,
      );
      final isInside =
          dist <= DriverLocationService.streetCompletionRadiusMeters;

      if (isInside) {
        _visitedStreets.add(street.id);
      } else if (_visitedStreets.contains(street.id)) {
        _visitedStreets.remove(street.id);
        _markStreetComplete(street);
      }
    }
  }

  Future<void> _markStreetComplete(StreetModel street) async {
    if (!mounted) return;
    if (_completedStreetIds.contains(street.id)) return;

    setState(() => _completedStreetIds.add(street.id));
    await RouteFirebaseService.markStreetCompleted(_activeRoute!.id, street.id);
    _showSnack('✅ ${street.name} completed!');
  }

  Future<void> _loadStreets() async {
    if (mounted) {
      setState(() {
        _isLoadingStreets = true;
        _streetsError = null;
      });
    }
    try {
      final streets = await RouteFirebaseService.fetchActiveStreets();
      if (mounted) {
        setState(() {
          _streets = streets;
          _isLoadingStreets = false;
          _streetsError = null;
        });
        if (streets.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            try {
              _mapController.move(streets.first.coordinates, 13.0);
            } catch (_) {}
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingStreets = false;
          _streetsError = e.toString().replaceFirst('Exception: ', '');
        });
        _showSnack('Failed to load streets: $e', isError: true);
      }
    }
  }

  Future<void> _fetchMenuItemsForSelectedStreets() async {
    if (_selectedStreetIds.isEmpty) {
      setState(() => _vanMenuItems = []);
      return;
    }

    setState(() => _isLoadingMenuItems = true);
    try {
      final Set<String> allMenuIds = {};
      for (final street in _streets) {
        if (_selectedStreetIds.contains(street.id)) {
          allMenuIds.addAll(street.menuItemIds);
        }
      }

      final items = await RouteFirebaseService.fetchMenuItems(
        allMenuIds.toList(),
      );
      if (mounted) {
        setState(() {
          _vanMenuItems = items;
          _isLoadingMenuItems = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingMenuItems = false);
      debugPrint('Menu fetch error: $e');
    }
  }

  void _listenToActiveRoute() {
    _routeSub?.cancel();
    _routeSub = RouteFirebaseService.currentDriverRouteStream().listen(
      (route) {
        if (!mounted) return;
        setState(() {
          _activeRoute = route;
          if (route != null) {
            _completedStreetIds = Set<String>.from(route.completedStreetIds);
            _selectedStreetIds.clear();
            _selectedStreetIds.addAll(route.selectedStreetIds);
            _streetStarts.clear();
            _streetEnds.clear();
            route.streetWindows.forEach((streetId, window) {
              final start = _parseTimeOfDay(window['start']);
              final end = _parseTimeOfDay(window['end']);
              if (start != null) _streetStarts[streetId] = start;
              if (end != null) _streetEnds[streetId] = end;
            });
            for (final streetId in route.selectedStreetIds) {
              _streetStarts.putIfAbsent(streetId, () => _windowStart);
              _streetEnds.putIfAbsent(streetId, () => _windowEnd);
            }
          }
        });
        if (route != null) {
          _listenToCustomers(route.id);
          _fetchMenuItemsForSelectedStreets();
        } else {
          _customersSub?.cancel();
          _clusterSub?.cancel();
          setState(() {
            _interestedCustomers = [];
            _areaClusters = {};
            _completedStreetIds = {};
            _selectedStreetIds.clear();
            _selectedTab = 0;
            _vanMenuItems = [];
            _visitedStreets.clear();
            _streetStarts.clear();
            _streetEnds.clear();
          });
        }
      },
      onError: (e) {
        debugPrint('active route stream error: $e');
      },
    );
  }

  void _listenToCustomers(String routeId) {
    _customersSub?.cancel();
    _clusterSub?.cancel();

    _customersSub = RouteFirebaseService.interestedCustomersStream(routeId)
        .listen((customers) {
          if (mounted) setState(() => _interestedCustomers = customers);
        });

    _clusterSub = RouteFirebaseService.areaClusterStream(routeId).listen((
      clusters,
    ) {
      if (mounted) setState(() => _areaClusters = clusters);
    });
  }

  Future<void> _startRoute() async {
    if (_isStartingRoute) return;
    if (_activeRoute != null) {
      _showSnack('Finish your current route first', isError: true);
      return;
    }
    final selected = _streets
        .where((s) => _selectedStreetIds.contains(s.id))
        .toList();
    if (selected.isEmpty) {
      _showSnack('Please select at least one street', isError: true);
      return;
    }

    final streetWindows = <String, Map<String, String>>{};
    for (final street in selected) {
      final start = _streetStarts[street.id] ?? _windowStart;
      final end = _streetEnds[street.id] ?? _windowEnd;
      if (_minutesOf(end) <= _minutesOf(start)) {
        _showSnack(
          '${street.name}: end time must be after start time',
          isError: true,
        );
        return;
      }
      streetWindows[street.id] = {
        'start': _timeToStorage(start),
        'end': _timeToStorage(end),
      };
    }

    setState(() => _isStartingRoute = true);
    try {
      final route = await RouteFirebaseService.startRoute(
        selectedStreets: selected,
        streetWindows: streetWindows,
        dateKey: _dateKey(DateTime.now()),
      );

      if (_driverPosition != null) {
        await RouteFirebaseService.updateDriverLocation(
          route.id,
          _driverPosition!,
        );
        debugPrint('✅ Initial location saved after route start');
      } else {
        debugPrint('⚠️ Driver position is null at route start');
      }

      if (mounted) {
        setState(() {
          _activeRoute = route;
          _isStartingRoute = false;
          _selectedTab = 1;
        });
        _showSnack(
          '✅ Route started! ${route.totalNotificationsSent} customers notified.',
        );
        _listenToCustomers(route.id);
        if (selected.isNotEmpty) {
          _mapController.move(selected.first.coordinates, 14.0);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isStartingRoute = false);
        _showSnack('Failed to start route: $e', isError: true);
      }
    }
  }

  Future<void> _endRoute() async {
    if (_activeRoute == null) return;
    final confirm = await _showEndRouteDialog();
    if (confirm != true) return;

    setState(() => _isEndingRoute = true);
    try {
      await RouteFirebaseService.endRoute(_activeRoute!.id);
      if (mounted) {
        setState(() {
          _activeRoute = null;
          _isEndingRoute = false;
          _selectedStreetIds.clear();
          _selectedTab = 0;
          _completedStreetIds = {};
          _vanMenuItems = [];
          _visitedStreets.clear();
          _streetStarts.clear();
          _streetEnds.clear();
        });
        _showSnack('Route completed successfully!');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isEndingRoute = false);
        _showSnack('Failed to end route: $e', isError: true);
      }
    }
  }

  void _toggleStreet(String streetId) {
    if (_activeRoute != null) return;
    setState(() {
      if (_selectedStreetIds.contains(streetId)) {
        _selectedStreetIds.remove(streetId);
        _streetStarts.remove(streetId);
        _streetEnds.remove(streetId);
      } else {
        _selectedStreetIds.add(streetId);
        _streetStarts[streetId] = _windowStart;
        _streetEnds[streetId] = _windowEnd;
      }
    });
    _fetchMenuItemsForSelectedStreets();
  }

  TimeOfDay? _parseTimeOfDay(String? value) {
    if (value == null) return null;
    final parts = value.split(':');
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }

  int _minutesOf(TimeOfDay time) => time.hour * 60 + time.minute;

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.poppins(fontSize: 13)),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  List<StreetModel> get _selectedStreets =>
      _streets.where((s) => _selectedStreetIds.contains(s.id)).toList();

  int get _totalSelectedCustomers =>
      _selectedStreets.fold(0, (s, st) => s + st.customerCount);

  int get _remainingStreets =>
      _selectedStreetIds.length - _completedStreetIds.length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0A0F1E), Color(0xFF0D1824)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Stack(
          children: [
            _glow(
              top: -100,
              left: -100,
              color: AppColors.accent.withValues(alpha: 0.10),
              size: 320,
            ),
            _glow(
              bottom: -80,
              right: -80,
              color: AppColors.blue.withValues(alpha: 0.08),
              size: 280,
            ),
            SafeArea(
              child: FadeTransition(
                opacity: _fadeAnim,
                child: SlideTransition(
                  position: _slideAnim,
                  child: Column(
                    children: [
                      _buildHeader(),
                      if (!_locationPermissionGranted) _buildLocationHint(),
                      if (_activeRoute != null) _buildActiveBanner(),
                      _buildTabBar(),
                      const SizedBox(height: 4),
                      Expanded(
                        child: _isLoadingStreets
                            ? _buildLoader()
                            : _streetsError != null
                            ? _buildStreetsError()
                            : _selectedTab == 0
                            ? _buildPlanningTab()
                            : _buildLiveMapTab(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        children: [
          _circleBtn(
            Icons.arrow_back_rounded,
            () => DriverMainScreen.goToTab(context, 0),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Route Planning',
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  _activeRoute != null
                      ? '🟢 Live • $_remainingStreets streets remaining'
                      : 'Select streets and start your route',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: _activeRoute != null
                        ? Colors.green
                        : AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (_activeRoute != null)
            _circleBtn(
              Icons.stop_rounded,
              _isEndingRoute ? null : _endRoute,
              color: Colors.red,
              isLoading: _isEndingRoute,
            ),
          const SizedBox(width: 8),
          _circleBtn(Icons.refresh_rounded, _loadStreets),
        ],
      ),
    );
  }

  Widget _buildLocationHint() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Material(
        color: Colors.orange.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: _requestLocationPermission,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                const Icon(
                  Icons.location_off_rounded,
                  color: Colors.orange,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Location is off — tap to enable for live map & proximity alerts. You can still plan routes.',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: Colors.orange.shade200,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActiveBanner() {
    final completed = _completedStreetIds.length;
    final total = _selectedStreetIds.length;
    final progress = total > 0 ? completed / total : 0.0;

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 10, 20, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.green.withValues(alpha: 0.2),
            Colors.teal.withValues(alpha: 0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.green.withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Colors.green,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Route Live • $completed/$total streets done • ${_interestedCustomers.length} responses',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: Colors.green,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              _pillBtn('End', Colors.red, _isEndingRoute ? null : _endRoute),
            ],
          ),
          const SizedBox(height: 8),
          Stack(
            children: [
              Container(
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              AnimatedFractionallySizedBox(
                duration: const Duration(milliseconds: 500),
                widthFactor: progress,
                child: Container(
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.green,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [_tab('🗺️  Route Planning', 0), _tab('📍  Live Map', 1)],
        ),
      ),
    );
  }

  Widget _tab(String label, int index) {
    final sel = _selectedTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTab = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            gradient: sel
                ? const LinearGradient(
                    colors: [AppColors.accent, AppColors.blue],
                  )
                : null,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Center(
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: sel ? FontWeight.w600 : FontWeight.w400,
                color: sel ? Colors.white : AppColors.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPlanningTab() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          _buildSelectionMap(),
          const SizedBox(height: 16),
          _buildSummaryRow(),
          const SizedBox(height: 16),
          _buildStreetSelector(),
          const SizedBox(height: 16),
          _buildTimingCard(),
          const SizedBox(height: 16),
          if (_vanMenuItems.isNotEmpty || _isLoadingMenuItems)
            _buildVanItemsCard(),
          if (_vanMenuItems.isNotEmpty || _isLoadingMenuItems)
            const SizedBox(height: 16),
          if (_selectedStreetIds.isNotEmpty) _buildRouteSummaryCard(),
          if (_selectedStreetIds.isNotEmpty) const SizedBox(height: 16),
          _buildStartButton(),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildTimingCard() {
    final selected = _selectedStreets;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.schedule_rounded,
                color: AppColors.accent,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                'Arrival time per street',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            "Set a separate time window for each street. Customers get their own street's time.",
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: AppColors.textMuted,
            ),
          ),
          if (selected.isEmpty)
            Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.touch_app_rounded,
                    size: 14,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Select streets above to set their individual times.',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            ...selected.map(_buildStreetTimeRow),
        ],
      ),
    );
  }

  Widget _buildStreetTimeRow(StreetModel street) {
    final start = _streetStarts[street.id] ?? _windowStart;
    final end = _streetEnds[street.id] ?? _windowEnd;
    final invalid = _minutesOf(end) <= _minutesOf(start);

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: invalid
              ? Colors.red.withValues(alpha: 0.45)
              : AppColors.border,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.location_on_rounded,
                size: 15,
                color: AppColors.accent,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  street.name,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (street.area.isNotEmpty)
                Text(
                  street.area,
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    color: AppColors.textMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _timeButton(
                  label: 'From',
                  time: start,
                  onTap: () => _pickStreetTime(street.id, isStart: true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _timeButton(
                  label: 'To',
                  time: end,
                  onTap: () => _pickStreetTime(street.id, isStart: false),
                ),
              ),
            ],
          ),
          if (invalid)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 13,
                    color: Colors.red,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'End time must be after start time',
                    style: GoogleFonts.poppins(fontSize: 10, color: Colors.red),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _timeButton({
    required String label,
    required TimeOfDay time,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.03),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 10,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(
                  Icons.access_time_rounded,
                  size: 16,
                  color: AppColors.accent,
                ),
                const SizedBox(width: 6),
                Text(
                  time.format(context),
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickStreetTime(String streetId, {required bool isStart}) async {
    if (_activeRoute != null) return;
    final start = _streetStarts[streetId] ?? _windowStart;
    final end = _streetEnds[streetId] ?? _windowEnd;
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? start : end,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _streetStarts[streetId] = picked;
      } else {
        _streetEnds[streetId] = picked;
      }
    });
  }

  String _timeToStorage(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  String _dateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Widget _buildVanItemsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.accent.withValues(alpha: 0.10),
            AppColors.blue.withValues(alpha: 0.06),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.accent, AppColors.blue],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.local_shipping_rounded,
                  color: Colors.white,
                  size: 16,
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Today's Van Items",
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Load these items for the selected streets',
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: AppColors.textMuted,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const Spacer(),
              if (!_isLoadingMenuItems)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.accent.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    '${_vanMenuItems.length} items',
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: AppColors.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (_isLoadingMenuItems)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        color: AppColors.accent,
                        strokeWidth: 2,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Loading items...',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (_vanMenuItems.isEmpty)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.orange.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    size: 14,
                    color: Colors.orange,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'No menu items assigned for the selected streets',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: Colors.orange,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Column(
              children: _vanMenuItems.map((item) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: item.isAvailable
                        ? Colors.black.withValues(alpha: 0.2)
                        : Colors.grey.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: item.isAvailable
                          ? AppColors.accent.withValues(alpha: 0.2)
                          : Colors.grey.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: item.isAvailable
                              ? AppColors.accent.withValues(alpha: 0.12)
                              : Colors.grey.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.fastfood_rounded,
                          size: 18,
                          color: item.isAvailable
                              ? AppColors.accent
                              : Colors.grey,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: item.isAvailable
                                    ? AppColors.textPrimary
                                    : AppColors.textMuted,
                              ),
                            ),
                            if (item.description.isNotEmpty)
                              Text(
                                item.description,
                                style: GoogleFonts.poppins(
                                  fontSize: 10,
                                  color: AppColors.textMuted,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: item.isAvailable
                              ? Colors.green.withValues(alpha: 0.12)
                              : Colors.grey.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: item.isAvailable
                                ? Colors.green.withValues(alpha: 0.3)
                                : Colors.grey.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                color: item.isAvailable
                                    ? Colors.green
                                    : Colors.grey,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              item.isAvailable ? 'Available' : 'Out of Stock',
                              style: GoogleFonts.poppins(
                                fontSize: 9,
                                fontWeight: FontWeight.w600,
                                color: item.isAvailable
                                    ? Colors.green
                                    : Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildSelectionMap() {
    return Container(
      height: 220,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _streets.isNotEmpty
                    ? _streets.first.coordinates
                    : const LatLng(51.509865, -0.118092),
                initialZoom: 13.0,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.whippybois.app',
                ),
                MarkerLayer(
                  markers: _streets.map((street) {
                    final isSelected = _selectedStreetIds.contains(street.id);
                    final isCompleted = _completedStreetIds.contains(street.id);
                    return Marker(
                      point: street.coordinates,
                      width: 44,
                      height: 44,
                      child: GestureDetector(
                        onTap: () => _toggleStreet(street.id),
                        child: _streetMapPin(
                          isSelected,
                          isCompleted,
                          street.name,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                if (_driverPosition != null)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: _driverPosition!,
                        width: 36,
                        height: 36,
                        child: _driverMapPin(),
                      ),
                    ],
                  ),
              ],
            ),
            Positioned(
              top: 10,
              left: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Tap pins to select streets',
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    color: Colors.white70,
                  ),
                ),
              ),
            ),
            Positioned(bottom: 10, right: 10, child: _mapLegend()),
          ],
        ),
      ),
    );
  }

  Widget _streetMapPin(bool isSelected, bool isCompleted, String name) {
    Color pinColor = isCompleted
        ? Colors.grey
        : isSelected
        ? AppColors.accent
        : Colors.white.withValues(alpha: 0.8);
    Color iconColor = isCompleted || isSelected
        ? Colors.white
        : AppColors.accent;
    IconData icon = isCompleted
        ? Icons.check_rounded
        : isSelected
        ? Icons.location_on_rounded
        : Icons.location_on_outlined;

    return Tooltip(
      message: name,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: isSelected ? 44 : 34,
        height: isSelected ? 44 : 34,
        decoration: BoxDecoration(
          color: pinColor,
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected ? Colors.white : AppColors.accent,
            width: 2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.accent.withValues(alpha: 0.5),
                    blurRadius: 10,
                    spreadRadius: 1,
                  ),
                ]
              : [],
        ),
        child: Icon(icon, color: iconColor, size: isSelected ? 22 : 16),
      ),
    );
  }

  Widget _driverMapPin() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.blue.shade600,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withValues(alpha: 0.5),
            blurRadius: 12,
            spreadRadius: 2,
          ),
        ],
      ),
      child: const Icon(
        Icons.local_shipping_rounded,
        color: Colors.white,
        size: 18,
      ),
    );
  }

  Widget _mapLegend() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _legendRow(AppColors.accent, 'Selected'),
          const SizedBox(height: 3),
          _legendRow(Colors.white70, 'Available'),
          const SizedBox(height: 3),
          _legendRow(Colors.grey, 'Completed'),
          const SizedBox(height: 3),
          _legendRow(Colors.blue.shade400, 'You (Driver)'),
        ],
      ),
    );
  }

  Widget _legendRow(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: GoogleFonts.poppins(fontSize: 9, color: Colors.white),
        ),
      ],
    );
  }

  Widget _buildSummaryRow() {
    return Row(
      children: [
        Expanded(
          child: _statCard(
            icon: Icons.streetview_rounded,
            value: '${_selectedStreetIds.length}',
            label: 'Streets Selected',
            color: AppColors.accent,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _statCard(
            icon: Icons.people_rounded,
            value: '$_totalSelectedCustomers',
            label: 'Will be Notified',
            color: AppColors.blue,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _statCard(
            icon: Icons.reply_rounded,
            value: '${_interestedCustomers.length}',
            label: 'Responded',
            color: Colors.green,
          ),
        ),
      ],
    );
  }

  Widget _statCard({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          Text(
            label,
            style: GoogleFonts.poppins(fontSize: 9, color: AppColors.textMuted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildStreetSelector() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.streetview_rounded,
                color: AppColors.accent,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                'Select Streets / Areas',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () {
                  if (_activeRoute != null) return;
                  setState(() {
                    if (_selectedStreetIds.length == _streets.length) {
                      _selectedStreetIds.clear();
                      _streetStarts.clear();
                      _streetEnds.clear();
                    } else {
                      for (final street in _streets) {
                        _selectedStreetIds.add(street.id);
                        _streetStarts.putIfAbsent(
                          street.id,
                          () => _windowStart,
                        );
                        _streetEnds.putIfAbsent(street.id, () => _windowEnd);
                      }
                    }
                  });
                  _fetchMenuItemsForSelectedStreets();
                },
                child: Text(
                  _selectedStreetIds.length == _streets.length
                      ? 'Deselect all'
                      : 'Select all',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: AppColors.accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_streets.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Text(
                      'No active streets found',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: _loadStreets,
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: Text(
                        'Refresh',
                        style: GoogleFonts.poppins(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ..._streets.map((street) => _buildStreetTile(street)),
        ],
      ),
    );
  }

  Widget _buildStreetTile(StreetModel street) {
    final isSelected = _selectedStreetIds.contains(street.id);
    final isCompleted = _completedStreetIds.contains(street.id);
    final isLocked = _activeRoute != null;
    final isVisited = _visitedStreets.contains(street.id);

    return GestureDetector(
      onTap: () {
        _toggleStreet(street.id);
        _mapController.move(street.coordinates, 15.0);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: isCompleted
              ? Colors.grey.withValues(alpha: 0.08)
              : isVisited
              ? Colors.orange.withValues(alpha: 0.08)
              : isSelected
              ? AppColors.accent.withValues(alpha: 0.10)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isCompleted
                ? Colors.grey.withValues(alpha: 0.3)
                : isVisited
                ? Colors.orange.withValues(alpha: 0.5)
                : isSelected
                ? AppColors.accent.withValues(alpha: 0.4)
                : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isCompleted
                  ? Icons.check_circle_rounded
                  : isSelected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: isCompleted
                  ? Colors.grey
                  : isSelected
                  ? AppColors.accent
                  : AppColors.textMuted,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    street.name,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      decoration: isCompleted
                          ? TextDecoration.lineThrough
                          : null,
                      color: isCompleted
                          ? AppColors.textMuted
                          : isSelected
                          ? AppColors.textPrimary
                          : AppColors.textMuted,
                    ),
                  ),
                  Text(
                    '${street.area}, ${street.city}',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            if (_driverPosition != null && isSelected && !isCompleted)
              Container(
                margin: const EdgeInsets.only(right: 6),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.blue.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _formatDistance(
                    DriverLocationService.distanceMeters(
                      _driverPosition!,
                      street.coordinates,
                    ),
                  ),
                  style: GoogleFonts.poppins(
                    fontSize: 9,
                    color: AppColors.blue,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            if (isVisited && !isCompleted)
              Container(
                margin: const EdgeInsets.only(right: 6),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '🚚 Inside',
                  style: GoogleFonts.poppins(
                    fontSize: 9,
                    color: Colors.orange,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: isCompleted
                    ? Colors.grey.withValues(alpha: 0.1)
                    : isSelected
                    ? AppColors.accent.withValues(alpha: 0.2)
                    : Colors.grey.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${street.customerCount}',
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: isCompleted
                      ? Colors.grey
                      : isSelected
                      ? AppColors.accent
                      : AppColors.textMuted,
                ),
              ),
            ),
            if (isLocked && !isCompleted) ...[
              const SizedBox(width: 6),
              const Icon(
                Icons.lock_rounded,
                size: 13,
                color: AppColors.textMuted,
              ),
            ],
            if (isCompleted) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Done',
                  style: GoogleFonts.poppins(fontSize: 9, color: Colors.grey),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatDistance(double meters) {
    if (meters < 1000) return '${meters.round()}m';
    return '${(meters / 1000).toStringAsFixed(1)}km';
  }

  Widget _buildRouteSummaryCard() {
    final areas = _selectedStreets.map((s) => s.area).toSet().length;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.accent.withValues(alpha: 0.10),
            AppColors.blue.withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.summarize_rounded,
                color: AppColors.accent,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                'Route Summary',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _summaryItem('Streets', '${_selectedStreetIds.length}'),
              _summaryItem('Areas', '$areas'),
              _summaryItem('Customers', '$_totalSelectedCustomers'),
              _summaryItem(
                'Est. Time',
                _selectedStreetIds.length > 3
                    ? '4+ hrs'
                    : '${_selectedStreetIds.length}–${_selectedStreetIds.length * 2} hrs',
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.notifications_rounded,
                  color: AppColors.accent,
                  size: 14,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$_totalSelectedCustomers customers will be notified via FCM V1. '
                    '100-meter proximity alert will auto-trigger when driver enters. '
                    'Street completes when driver exits the zone.',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.poppins(fontSize: 10, color: AppColors.textMuted),
        ),
      ],
    );
  }

  Widget _buildStartButton() {
    if (_activeRoute != null) {
      return Column(
        children: [
          Container(
            width: double.infinity,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.green.withValues(alpha: 0.4)),
            ),
            child: Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: Colors.green,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Route is Active',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => setState(() => _selectedTab = 1),
            child: Container(
              width: double.infinity,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.blue.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.blue.withValues(alpha: 0.3),
                ),
              ),
              child: Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.map_rounded,
                      color: AppColors.blue,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'View Live Map',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.blue,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        gradient: _selectedStreetIds.isEmpty
            ? LinearGradient(
                colors: [Colors.grey.shade800, Colors.grey.shade700],
              )
            : const LinearGradient(colors: [AppColors.accent, AppColors.blue]),
        borderRadius: BorderRadius.circular(16),
        boxShadow: _selectedStreetIds.isEmpty
            ? []
            : [
                BoxShadow(
                  color: AppColors.accent.withValues(alpha: 0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
      ),
      child: ElevatedButton(
        onPressed:
            _selectedStreetIds.isEmpty ||
                _isStartingRoute ||
                _activeRoute != null
            ? null
            : _startRoute,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: _isStartingRoute
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.5,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    _selectedStreetIds.isEmpty
                        ? 'Select streets to continue'
                        : 'Start Route & Notify Customers',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildLiveMapTab() {
    if (_activeRoute == null) return _buildNoRouteCard();

    return Column(
      children: [
        Expanded(
          flex: 3,
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.border),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter:
                          _driverPosition ??
                          (_selectedStreets.isNotEmpty
                              ? _selectedStreets.first.coordinates
                              : const LatLng(51.509865, -0.118092)),
                      initialZoom: 14.0,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.whippybois.app',
                      ),
                      MarkerLayer(
                        markers: _streets
                            .where((s) => _completedStreetIds.contains(s.id))
                            .map(
                              (street) => Marker(
                                point: street.coordinates,
                                width: 38,
                                height: 38,
                                child: _streetMapPin(false, true, street.name),
                              ),
                            )
                            .toList(),
                      ),
                      MarkerLayer(
                        markers: _streets
                            .where(
                              (s) =>
                                  _selectedStreetIds.contains(s.id) &&
                                  !_completedStreetIds.contains(s.id),
                            )
                            .map((street) {
                              final hasCustomers = _interestedCustomers.any(
                                (c) => c.streetId == street.id,
                              );
                              return Marker(
                                point: street.coordinates,
                                width: 50,
                                height: 50,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    _streetMapPin(true, false, street.name),
                                    if (hasCustomers)
                                      Positioned(
                                        top: 0,
                                        right: 0,
                                        child: Container(
                                          width: 14,
                                          height: 14,
                                          decoration: BoxDecoration(
                                            color: Colors.orange,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white,
                                              width: 1.5,
                                            ),
                                          ),
                                          child: Center(
                                            child: Text(
                                              '${_interestedCustomers.where((c) => c.streetId == street.id).length}',
                                              style: const TextStyle(
                                                fontSize: 8,
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            })
                            .toList(),
                      ),
                      MarkerLayer(
                        markers: _interestedCustomers
                            .where((c) => c.location != null)
                            .map(
                              (c) => Marker(
                                point: c.location!,
                                width: 30,
                                height: 30,
                                child: _customerMarker(c),
                              ),
                            )
                            .toList(),
                      ),
                      if (_driverPosition != null)
                        CircleLayer(
                          circles: [
                            CircleMarker(
                              point: _driverPosition!,
                              radius: 100,
                              useRadiusInMeter: true,
                              color: AppColors.accent.withValues(alpha: 0.12),
                              borderColor: AppColors.accent.withValues(
                                alpha: 0.4,
                              ),
                              borderStrokeWidth: 1.5,
                            ),
                          ],
                        ),
                      if (_driverPosition != null)
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: _driverPosition!,
                              width: 44,
                              height: 44,
                              child: _driverMapPin(),
                            ),
                          ],
                        ),
                    ],
                  ),
                  Positioned(top: 12, left: 12, child: _liveBadge()),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: _routeProgressOverlay(),
                  ),
                  if (_driverPosition != null)
                    Positioned(
                      bottom: 16,
                      right: 16,
                      child: GestureDetector(
                        onTap: () =>
                            _mapController.move(_driverPosition!, 15.0),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.card,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.border),
                            boxShadow: const [
                              BoxShadow(color: Colors.black38, blurRadius: 8),
                            ],
                          ),
                          child: const Icon(
                            Icons.my_location_rounded,
                            color: AppColors.accent,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          flex: 2,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              children: [
                if (_vanMenuItems.isNotEmpty) _buildVanItemsCard(),
                if (_vanMenuItems.isNotEmpty) const SizedBox(height: 12),
                _buildAreaClusters(),
                const SizedBox(height: 12),
                _buildCustomersList(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _customerMarker(InterestedCustomer c) {
    final isConf = c.status == 'confirmed';
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isConf
              ? [Colors.green, const Color(0xFF4CD964)]
              : [Colors.orange, Colors.amber],
        ),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: (isConf ? Colors.green : Colors.orange).withValues(
              alpha: 0.5,
            ),
            blurRadius: 6,
          ),
        ],
      ),
      child: Icon(
        isConf ? Icons.person_rounded : Icons.person_outline_rounded,
        color: Colors.white,
        size: 14,
      ),
    );
  }

  Widget _liveBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.green.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: Colors.green,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            'LIVE',
            style: GoogleFonts.poppins(
              fontSize: 10,
              color: Colors.green,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _routeProgressOverlay() {
    final done = _completedStreetIds.length;
    final total = _selectedStreetIds.length;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _overlayRow(AppColors.accent, '$done/$total Streets done'),
          const SizedBox(height: 3),
          _overlayRow(
            Colors.orange,
            '${_interestedCustomers.length} responses',
          ),
          if (_visitedStreets.isNotEmpty) ...[
            const SizedBox(height: 3),
            _overlayRow(Colors.orange, '🚚 In zone: ${_visitedStreets.length}'),
          ],
          if (_driverPosition != null) ...[
            const SizedBox(height: 3),
            _overlayRow(Colors.blue.shade300, '📍 GPS Active'),
          ],
        ],
      ),
    );
  }

  Widget _overlayRow(Color color, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          text,
          style: GoogleFonts.poppins(fontSize: 10, color: Colors.white),
        ),
      ],
    );
  }

  Widget _buildAreaClusters() {
    if (_areaClusters.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Center(
          child: Text(
            'No responses yet — waiting for customers...',
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: AppColors.textMuted,
            ),
          ),
        ),
      );
    }

    final maxCount = _areaClusters.values.reduce((a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.bar_chart_rounded,
                color: AppColors.accent,
                size: 16,
              ),
              const SizedBox(width: 6),
              Text(
                'Responses by Area',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...(_areaClusters.entries.toList()
                ..sort((a, b) => b.value.compareTo(a.value)))
              .map((entry) {
                final fraction = entry.value / maxCount;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            entry.key,
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            '${entry.value}',
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.accent,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Stack(
                        children: [
                          Container(
                            height: 6,
                            decoration: BoxDecoration(
                              color: AppColors.border,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          AnimatedFractionallySizedBox(
                            duration: const Duration(milliseconds: 600),
                            widthFactor: fraction,
                            child: Container(
                              height: 6,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [AppColors.accent, AppColors.blue],
                                ),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
        ],
      ),
    );
  }

  Widget _buildCustomersList() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.people_rounded,
                color: AppColors.accent,
                size: 16,
              ),
              const SizedBox(width: 6),
              Text(
                'Interested Customers',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                '${_interestedCustomers.length} total',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: AppColors.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '🔒 Exact addresses hidden — area only',
            style: GoogleFonts.poppins(fontSize: 9, color: AppColors.textMuted),
          ),
          const SizedBox(height: 10),
          if (_interestedCustomers.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Waiting for customer responses...',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            )
          else
            ..._interestedCustomers.map((c) {
              final isConf = c.status == 'confirmed';
              bool isNearby = false;
              if (_driverPosition != null && c.location != null) {
                isNearby = DriverLocationService.isWithinRadius(
                  _driverPosition!,
                  c.location!,
                  DriverLocationService.proximityRadiusMeters,
                );
              }
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isNearby
                      ? Colors.green.withValues(alpha: 0.08)
                      : Colors.black.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isNearby
                        ? Colors.green.withValues(alpha: 0.4)
                        : isConf
                        ? Colors.green.withValues(alpha: 0.2)
                        : Colors.orange.withValues(alpha: 0.15),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: isConf
                              ? [Colors.green, const Color(0xFF4CD964)]
                              : [Colors.orange, Colors.amber],
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        isConf
                            ? Icons.check_rounded
                            : Icons.access_time_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.name,
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            c.area,
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: isNearby
                                ? Colors.green.withValues(alpha: 0.2)
                                : isConf
                                ? Colors.green.withValues(alpha: 0.12)
                                : Colors.orange.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            isNearby
                                ? '📍 Nearby!'
                                : isConf
                                ? '✓ Confirmed'
                                : '⏳ Interested',
                            style: GoogleFonts.poppins(
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                              color: isNearby
                                  ? Colors.green
                                  : isConf
                                  ? Colors.green
                                  : Colors.orange,
                            ),
                          ),
                        ),
                        if (c.preferredTime != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            c.preferredTime!,
                            style: GoogleFonts.poppins(
                              fontSize: 9,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildNoRouteCard() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.map_outlined,
                size: 64,
                color: AppColors.textMuted.withValues(alpha: 0.3),
              ),
              const SizedBox(height: 16),
              Text(
                'No Active Route',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Go to Route Planning tab,\nselect streets and start your route.',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: () => setState(() => _selectedTab = 0),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.accent, AppColors.blue],
                    ),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    'Go to Route Planning',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<bool?> _showEndRouteDialog() {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.warning_rounded,
                color: Colors.orange,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'End Route?',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _dialogInfoRow(
              Icons.people_rounded,
              '${_interestedCustomers.length} customers responded',
              Colors.blue,
            ),
            const SizedBox(height: 6),
            _dialogInfoRow(
              Icons.check_circle_rounded,
              '${_completedStreetIds.length}/${_selectedStreetIds.length} streets completed',
              Colors.green,
            ),
            const SizedBox(height: 6),
            _dialogInfoRow(
              Icons.notifications_rounded,
              '${_activeRoute?.totalNotificationsSent ?? 0} notifications sent',
              AppColors.accent,
            ),
            const SizedBox(height: 12),
            Text(
              'Are you sure you want to end the current route?',
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.poppins(color: AppColors.textMuted),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: Colors.red,
              borderRadius: BorderRadius.circular(12),
            ),
            child: TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(
                'End Route',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dialogInfoRow(IconData icon, String text, Color color) {
    return Row(
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoader() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: AppColors.accent),
          const SizedBox(height: 16),
          Text(
            'Loading streets...',
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStreetsError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 48,
              color: AppColors.textMuted.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 14),
            Text(
              'Couldn’t load routes',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _streetsError ?? 'Please check your connection and try again.',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _loadStreets,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(
                'Retry',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _circleBtn(
    IconData icon,
    VoidCallback? onTap, {
    Color? color,
    bool isLoading = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: color?.withValues(alpha: 0.4) ?? AppColors.border,
        ),
      ),
      child: isLoading
          ? const SizedBox(
              width: 44,
              height: 44,
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    color: Colors.red,
                    strokeWidth: 2,
                  ),
                ),
              ),
            )
          : IconButton(
              onPressed: onTap,
              icon: Icon(icon, color: color ?? AppColors.textPrimary, size: 22),
            ),
    );
  }

  Widget _pillBtn(String label, Color color, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 11,
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _glow({
    double? top,
    double? bottom,
    double? left,
    double? right,
    required Color color,
    required double size,
  }) {
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, Colors.transparent]),
        ),
      ),
    );
  }
}
