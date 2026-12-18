import 'package:whippy_bois/utlis/location_consent_service.dart';
import 'package:whippy_bois/utlis/customer_street_tracker.dart';
import 'package:whippy_bois/driver_app/proximity_engine.dart';
// import 'dart:async';
// import 'package:flutter/material.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:firebase_messaging/firebase_messaging.dart';
// import 'package:flutter_map/flutter_map.dart';
// import 'package:latlong2/latlong.dart';
// import 'package:geolocator/geolocator.dart';
// import 'package:whippy_bois/auth/notifications.dart';
// import 'package:whippy_bois/utlis/app_theme.dart';

// // ============================================================
// //  CUSTOMER PROXIMITY SERVICE
// // ============================================================

// class NearbyDriver {
//   final String driverId;
//   final String driverName;
//   final String vehicleName;
//   final String vehiclePlate;
//   final LatLng location;
//   final String routeId;
//   final String streetId;
//   final String streetName;
//   final double distanceMeters;

//   NearbyDriver({
//     required this.driverId,
//     required this.driverName,
//     required this.vehicleName,
//     required this.vehiclePlate,
//     required this.location,
//     required this.routeId,
//     required this.streetId,
//     required this.streetName,
//     required this.distanceMeters,
//   });
// }

// class CustomerProximityService {
//   static const double proximityRadiusMeters = 100;
//   static final Distance _dist = const Distance();
//   static final _db = FirebaseFirestore.instance;
//   static final _auth = FirebaseAuth.instance;

//   static Future<List<NearbyDriver>> getNearbyDrivers(
//       LatLng customerPos) async {
//     try {
//       final routesSnap = await _db
//           .collection('active_routes')
//           .where('status', isEqualTo: 'active')
//           .get();

//       final List<NearbyDriver> nearby = [];

//       for (final routeDoc in routesSnap.docs) {
//         final data = routeDoc.data();
//         final driverId = data['driverId'] as String? ?? '';

//         final driverDoc =
//             await _db.collection('drivers').doc(driverId).get();
//         if (!driverDoc.exists) continue;

//         final driverData = driverDoc.data()!;
//         if (driverData['currentLocation'] == null) continue;

//         final gp = driverData['currentLocation'] as GeoPoint;
//         final driverPos = LatLng(gp.latitude, gp.longitude);

//         final distM = _dist.as(LengthUnit.Meter, customerPos, driverPos);

//         if (distM <= proximityRadiusMeters) {
//           nearby.add(
//             NearbyDriver(
//               driverId: driverId,
//               driverName:
//                   driverData['name'] ?? data['driverName'] ?? 'Driver',
//               vehicleName: driverData['vehicleName'] ?? 'Delivery Van',
//               vehiclePlate: driverData['vehiclePlate'] ?? '',
//               location: driverPos,
//               routeId: routeDoc.id,
//               streetId:
//                   (data['selectedStreetIds'] as List?)?.first ?? '',
//               streetName:
//                   (data['selectedStreetNames'] as List?)?.first ?? '',
//               distanceMeters: distM,
//             ),
//           );
//         }
//       }

//       return nearby;
//     } catch (e) {
//       return [];
//     }
//   }

//   static Future<Map<String, dynamic>?> getExistingResponse(
//       String routeId) async {
//     final uid = _auth.currentUser?.uid;
//     if (uid == null) return null;
//     try {
//       final snap = await _db
//           .collection('route_responses')
//           .where('routeId', isEqualTo: routeId)
//           .where('customerId', isEqualTo: uid)
//           .limit(1)
//           .get();
//       if (snap.docs.isEmpty) return null;
//       return snap.docs.first.data();
//     } catch (_) {
//       return null;
//     }
//   }

//   static Future<void> submitResponse({
//     required String routeId,
//     required String streetId,
//     required String streetName,
//     required String driverName,
//     required bool interested,
//     String? preferredTime,
//   }) async {
//     final uid = _auth.currentUser?.uid;
//     if (uid == null) return;

//     final userDoc =
//         await _db.collection('customers').doc(uid).get();
//     final customerName = userDoc.exists
//         ? (userDoc.data()?['name'] ?? 'Customer')
//         : 'Customer';
//     final area =
//         userDoc.exists ? (userDoc.data()?['area'] ?? '') : '';

//     final existing = await _db
//         .collection('route_responses')
//         .where('routeId', isEqualTo: routeId)
//         .where('customerId', isEqualTo: uid)
//         .limit(1)
//         .get();

//     final responseData = {
//       'routeId': routeId,
//       'customerId': uid,
//       'customerName': customerName,
//       'area': area,
//       'streetId': streetId,
//       'streetName': streetName,
//       'status': interested ? 'interested' : 'not_interested',
//       'preferredTime': preferredTime,
//       'respondedAt': FieldValue.serverTimestamp(),
//       'updatedAt': FieldValue.serverTimestamp(),
//     };

//     if (existing.docs.isNotEmpty) {
//       await existing.docs.first.reference.update(responseData);
//     } else {
//       await _db.collection('route_responses').add(responseData);
//     }
//   }

//   static Future<void> subscribeToStreet(String streetId) async {
//     try {
//       await FirebaseMessaging.instance
//           .subscribeToTopic('street_$streetId');
//       await FirebaseMessaging.instance
//           .subscribeToTopic('street_${streetId}_proximity');
//     } catch (e) {
//       debugPrint('Subscribe error: $e');
//     }
//   }

//   static Future<void> subscribeToCustomerStreets() async {
//     final uid = FirebaseAuth.instance.currentUser?.uid;
//     if (uid == null) return;

//     try {
//       final userDoc = await FirebaseFirestore.instance
//           .collection('customers')
//           .doc(uid)
//           .get();

//       if (!userDoc.exists) return;

//       final streetIds =
//           userDoc.data()?['streetIds'] as List? ?? [];
//       for (final streetId in streetIds) {
//         await subscribeToStreet(streetId.toString());
//       }

//       final area = userDoc.data()?['area'] as String? ?? '';
//       if (area.isNotEmpty) {
//         final streetsSnap = await FirebaseFirestore.instance
//             .collection('streets')
//             .where('area', isEqualTo: area)
//             .where('status', isEqualTo: 'active')
//             .get();

//         for (final streetDoc in streetsSnap.docs) {
//           await subscribeToStreet(streetDoc.id);
//         }
//       }
//     } catch (e) {
//       debugPrint('subscribeToCustomerStreets error: $e');
//     }
//   }

//   static double distanceMeters(LatLng a, LatLng b) {
//     return const Distance().as(LengthUnit.Meter, a, b);
//   }
// }

// // ============================================================
// //  HOME SCREEN
// // ============================================================

// class HomeScreen extends StatefulWidget {
//   const HomeScreen({super.key});

//   @override
//   State<HomeScreen> createState() => _HomeScreenState();
// }

// class _HomeScreenState extends State<HomeScreen>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _animController;
//   late Animation<double> _fadeAnim;
//   late Animation<Offset> _slideAnim;

//   final MapController _mapController = MapController();

//   LatLng? _customerPosition;
//   List<NearbyDriver> _nearbyDrivers = [];
//   bool _locationGranted = false;
//   bool _isLoadingLocation = true;
//   bool _showMap = false;

//   bool _showNotificationBanner = false;

//   Map<String, String> _responseStatus = {};
//   bool _isSubmittingResponse = false;

//   StreamSubscription<Position>? _locationSub;
//   Timer? _proximityCheckTimer;

//   String _customerName = 'there';

//   // ── Responsive helpers ──
//   double get _sw => MediaQuery.of(context).size.width;
//   double get _sh => MediaQuery.of(context).size.height;
//   double get _hPad => _sw < 360 ? 14 : (_sw < 480 ? 18 : 20);
//   double get _cardRadius => _sw < 360 ? 16 : 24;
//   double get _fs => _sw < 360 ? 0.88 : 1.0; // font scale

//   @override
//   void initState() {
//     super.initState();
//     _animController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 800),
//     );
//     _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
//         CurvedAnimation(parent: _animController, curve: Curves.easeOut));
//     _slideAnim = Tween<Offset>(
//       begin: const Offset(0, 0.3),
//       end: Offset.zero,
//     ).animate(
//         CurvedAnimation(parent: _animController, curve: Curves.easeOut));
//     _animController.forward();
//     _initCustomer();
//     _setupFCM();
//   }

//   @override
//   void dispose() {
//     _animController.dispose();
//     _locationSub?.cancel();
//     _proximityCheckTimer?.cancel();
//     super.dispose();
//   }

//   Future<void> _initCustomer() async {
//     await _loadCustomerName();
//     await _requestLocation();
//     await CustomerProximityService.subscribeToCustomerStreets();
//   }

//   Future<void> _loadCustomerName() async {
//     try {
//       final uid = FirebaseAuth.instance.currentUser?.uid;
//       if (uid == null) return;
//       final doc = await FirebaseFirestore.instance
//           .collection('customers')
//           .doc(uid)
//           .get();
//       if (doc.exists && mounted) {
//         setState(() => _customerName =
//             doc.data()?['name']?.split(' ').first ?? 'there');
//       }
//     } catch (_) {}
//   }

//   Future<void> _requestLocation() async {
//     bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
//     if (!serviceEnabled) {
//       if (mounted) setState(() => _isLoadingLocation = false);
//       return;
//     }

//     LocationPermission perm = await Geolocator.checkPermission();
//     if (perm == LocationPermission.denied) {
//       perm = await Geolocator.requestPermission();
//     }

//     if (perm == LocationPermission.deniedForever ||
//         perm == LocationPermission.denied) {
//       if (mounted) setState(() => _isLoadingLocation = false);
//       return;
//     }

//     if (mounted) setState(() => _locationGranted = true);

//     final pos = await Geolocator.getCurrentPosition(
//       desiredAccuracy: LocationAccuracy.high,
//     );
//     if (mounted) {
//       setState(() {
//         _customerPosition = LatLng(pos.latitude, pos.longitude);
//         _isLoadingLocation = false;
//       });
//       _checkNearbyDrivers();
//     }

//     _locationSub = Geolocator.getPositionStream(
//       locationSettings: const LocationSettings(
//         accuracy: LocationAccuracy.high,
//         distanceFilter: 20,
//       ),
//     ).listen((p) {
//       if (!mounted) return;
//       setState(
//           () => _customerPosition = LatLng(p.latitude, p.longitude));
//     });

//     _proximityCheckTimer = Timer.periodic(
//       const Duration(seconds: 30),
//       (_) => _checkNearbyDrivers(),
//     );
//   }

//   Future<void> _checkNearbyDrivers() async {
//     if (_customerPosition == null) return;
//     final drivers = await CustomerProximityService.getNearbyDrivers(
//         _customerPosition!);
//     if (!mounted) return;
//     setState(() => _nearbyDrivers = drivers);

//     for (final d in drivers) {
//       final existing =
//           await CustomerProximityService.getExistingResponse(d.routeId);
//       if (existing != null && mounted) {
//         setState(() =>
//             _responseStatus[d.routeId] =
//                 existing['status'] as String? ?? '');
//       }
//     }
//   }

//   void _setupFCM() {
//     FirebaseMessaging.onMessage.listen((message) {
//       final data = message.data;
//       if (data['type'] == 'proximity_notification' ||
//           data['type'] == 'driver_notification') {
//         _checkNearbyDrivers();
//         if (mounted) {
//           setState(() => _showNotificationBanner = true);
//           Future.delayed(
//             const Duration(seconds: 8),
//             () => mounted
//                 ? setState(() => _showNotificationBanner = false)
//                 : null,
//           );
//         }
//       }
//     });

//     FirebaseMessaging.onMessageOpenedApp.listen((message) {
//       if (message.data['type'] != null) _checkNearbyDrivers();
//     });

//     FirebaseMessaging.instance.getInitialMessage().then((message) {
//       if (message != null && message.data['type'] != null) {
//         _checkNearbyDrivers();
//       }
//     });
//   }

//   Future<void> _submitResponse(
//     NearbyDriver driver,
//     bool interested, {
//     String? time,
//   }) async {
//     setState(() => _isSubmittingResponse = true);
//     try {
//       await CustomerProximityService.submitResponse(
//         routeId: driver.routeId,
//         streetId: driver.streetId,
//         streetName: driver.streetName,
//         driverName: driver.driverName,
//         interested: interested,
//         preferredTime: time,
//       );
//       if (mounted) {
//         setState(() {
//           _responseStatus[driver.routeId] =
//               interested ? 'interested' : 'not_interested';
//           _isSubmittingResponse = false;
//         });
//         _showSnack(
//           interested
//               ? '✅ Great! Driver has been notified.'
//               : '👍 Response recorded.',
//         );
//       }
//     } catch (e) {
//       if (mounted) {
//         setState(() => _isSubmittingResponse = false);
//         _showSnack('Failed to submit response', isError: true);
//       }
//     }
//   }

//   void _showSnack(String msg, {bool isError = false}) {
//     if (!mounted) return;
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Text(msg,
//             style: GoogleFonts.poppins(fontSize: 13 * _fs)),
//         backgroundColor:
//             isError ? Colors.red.shade700 : Colors.green.shade700,
//         behavior: SnackBarBehavior.floating,
//         shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(12)),
//         margin: EdgeInsets.all(_hPad),
//       ),
//     );
//   }

//   String _formatDistance(double meters) {
//     if (meters < 100) return 'RIGHT OUTSIDE!';
//     return '${meters.round()}m away';
//   }

//   // ============================================================
//   //  BUILD
//   // ============================================================

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: const Color(0xFF0D1824),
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
//             _buildBackgroundGlow(
//               top: -120,
//               left: -120,
//               color: AppColors.accent.withOpacity(0.12),
//               size: _sw * 0.85,
//             ),
//             _buildBackgroundGlow(
//               bottom: -100,
//               right: -100,
//               color: AppColors.blue.withOpacity(0.08),
//               size: _sw * 0.75,
//             ),
//             SafeArea(
//               child: FadeTransition(
//                 opacity: _fadeAnim,
//                 child: SlideTransition(
//                   position: _slideAnim,
//                   child: SingleChildScrollView(
//                     physics: const BouncingScrollPhysics(),
//                     padding: EdgeInsets.symmetric(horizontal: _hPad),
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         SizedBox(height: _sh * 0.02),
//                         _buildHeader(),
//                         SizedBox(height: _sh * 0.018),
//                         if (_showNotificationBanner)
//                           _buildNotificationBanner(),
//                         if (_nearbyDrivers.isNotEmpty) ...[
//                           SizedBox(height: _sh * 0.008),
//                           _buildNearbyDriverSection(),
//                         ] else ...[
//                           SizedBox(height: _sh * 0.008),
//                           _buildDriverCard(),
//                         ],
//                         SizedBox(height: _sh * 0.025),
//                         _buildEventCard(),
//                         SizedBox(height: _sh * 0.025),
//                         _buildQuickActions(),
//                         SizedBox(height: _sh * 0.04),
//                       ],
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   // ── HEADER ──
//   Widget _buildHeader() {
//     return Row(
//       mainAxisAlignment: MainAxisAlignment.spaceBetween,
//       children: [
//         Expanded(
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text(
//                 'Welcome Back,',
//                 style: GoogleFonts.poppins(
//                     fontSize: 13 * _fs, color: AppColors.textMuted),
//               ),
//               const SizedBox(height: 3),
//               Text(
//                 '$_customerName!',
//                 style: GoogleFonts.poppins(
//                     fontSize: 20 * _fs,
//                     fontWeight: FontWeight.w700,
//                     color: AppColors.textPrimary),
//                 overflow: TextOverflow.ellipsis,
//               ),
//             ],
//           ),
//         ),
//         const SizedBox(width: 8),
//         Row(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             if (_nearbyDrivers.isNotEmpty)
//               Container(
//                 margin: const EdgeInsets.only(right: 8),
//                 padding: EdgeInsets.symmetric(
//                     horizontal: _sw < 360 ? 7 : 10, vertical: 5),
//                 decoration: BoxDecoration(
//                   color: Colors.green.withOpacity(0.15),
//                   borderRadius: BorderRadius.circular(20),
//                   border:
//                       Border.all(color: Colors.green.withOpacity(0.4)),
//                 ),
//                 child: Row(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     Container(
//                       width: 7,
//                       height: 7,
//                       decoration: const BoxDecoration(
//                           color: Colors.green, shape: BoxShape.circle),
//                     ),
//                     const SizedBox(width: 4),
//                     Text(
//                       _sw < 360 ? 'Nearby!' : 'Driver Nearby!',
//                       style: GoogleFonts.poppins(
//                           fontSize: 10 * _fs,
//                           color: Colors.green,
//                           fontWeight: FontWeight.w600),
//                     ),
//                   ],
//                 ),
//               ),
//             Container(
//               decoration: BoxDecoration(
//                 color: AppColors.card,
//                 borderRadius: BorderRadius.circular(14),
//                 border: Border.all(color: AppColors.border),
//               ),
//               child: IconButton(
//                 padding: EdgeInsets.all(_sw < 360 ? 6 : 8),
//                 constraints: BoxConstraints(
//                   minWidth: _sw < 360 ? 36 : 44,
//                   minHeight: _sw < 360 ? 36 : 44,
//                 ),
//                 onPressed: () => Navigator.push(
//                   context,
//                   MaterialPageRoute(
//                       builder: (_) => const NotificationsScreen()),
//                 ),
//                 icon: Stack(
//                   clipBehavior: Clip.none,
//                   children: [
//                     Icon(Icons.notifications_none_rounded,
//                         color: AppColors.textPrimary,
//                         size: _sw < 360 ? 22 : 26),
//                     if (_nearbyDrivers.isNotEmpty)
//                       Positioned(
//                         top: -2,
//                         right: -2,
//                         child: Container(
//                           width: 9,
//                           height: 9,
//                           decoration: const BoxDecoration(
//                               color: Colors.red,
//                               shape: BoxShape.circle),
//                         ),
//                       ),
//                   ],
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ],
//     );
//   }

//   // ── NOTIFICATION BANNER ──
//   Widget _buildNotificationBanner() {
//     return AnimatedContainer(
//       duration: const Duration(milliseconds: 400),
//       margin: const EdgeInsets.only(bottom: 12),
//       padding: EdgeInsets.all(_sw < 360 ? 10 : 14),
//       decoration: BoxDecoration(
//         gradient: LinearGradient(
//           colors: [
//             Colors.orange.withOpacity(0.2),
//             Colors.amber.withOpacity(0.1),
//           ],
//         ),
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(color: Colors.orange.withOpacity(0.5)),
//       ),
//       child: Row(
//         children: [
//           const Text('🚚', style: TextStyle(fontSize: 22)),
//           const SizedBox(width: 10),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   'Driver is in your area!',
//                   style: GoogleFonts.poppins(
//                       fontSize: 13 * _fs,
//                       fontWeight: FontWeight.w600,
//                       color: Colors.orange),
//                 ),
//                 Text(
//                   'Scroll down to respond',
//                   style: GoogleFonts.poppins(
//                       fontSize: 11 * _fs,
//                       color: AppColors.textMuted),
//                 ),
//               ],
//             ),
//           ),
//           GestureDetector(
//             onTap: () =>
//                 setState(() => _showNotificationBanner = false),
//             child: const Icon(Icons.close_rounded,
//                 size: 18, color: AppColors.textMuted),
//           ),
//         ],
//       ),
//     );
//   }

//   // ── NEARBY DRIVER SECTION ──
//   Widget _buildNearbyDriverSection() {
//     return Column(
//       children: _nearbyDrivers.map((driver) {
//         final responded =
//             _responseStatus.containsKey(driver.routeId);
//         final status = _responseStatus[driver.routeId] ?? '';
//         final isInterested = status == 'interested';

//         return Container(
//           margin: const EdgeInsets.only(bottom: 16),
//           decoration: BoxDecoration(
//             color: AppColors.card,
//             borderRadius: BorderRadius.circular(_cardRadius),
//             border: Border.all(
//                 color: Colors.green.withOpacity(0.4), width: 1.5),
//             boxShadow: [
//               BoxShadow(
//                 color: Colors.green.withOpacity(0.12),
//                 blurRadius: 30,
//                 offset: const Offset(0, 10),
//               ),
//             ],
//           ),
//           child: Column(
//             children: [
//               Padding(
//                 padding: EdgeInsets.fromLTRB(
//                     _sw < 360 ? 12 : 16, _sw < 360 ? 12 : 16,
//                     _sw < 360 ? 12 : 16, 0),
//                 child: Column(
//                   children: [
//                     // Status row
//                     Row(
//                       children: [
//                         _pulsingDot(),
//                         const SizedBox(width: 8),
//                         Expanded(
//                           child: Text(
//                             'Driver is RIGHT OUTSIDE! 🚚',
//                             style: GoogleFonts.poppins(
//                                 fontSize: 14 * _fs,
//                                 fontWeight: FontWeight.w700,
//                                 color: Colors.green),
//                             overflow: TextOverflow.ellipsis,
//                           ),
//                         ),
//                         const SizedBox(width: 6),
//                         Container(
//                           padding: const EdgeInsets.symmetric(
//                               horizontal: 7, vertical: 4),
//                           decoration: BoxDecoration(
//                             color: Colors.green.withOpacity(0.15),
//                             borderRadius: BorderRadius.circular(20),
//                           ),
//                           child: Text(
//                             _formatDistance(driver.distanceMeters),
//                             style: GoogleFonts.poppins(
//                                 fontSize: 9 * _fs,
//                                 color: Colors.green,
//                                 fontWeight: FontWeight.w700),
//                           ),
//                         ),
//                       ],
//                     ),
//                     const SizedBox(height: 12),
//                     // Driver info row
//                     Row(
//                       children: [
//                         // Avatar
//                         Container(
//                           width: _sw < 360 ? 42 : 50,
//                           height: _sw < 360 ? 42 : 50,
//                           decoration: BoxDecoration(
//                             gradient: const LinearGradient(
//                                 colors: [
//                                   AppColors.accent,
//                                   AppColors.blue
//                                 ]),
//                             borderRadius: BorderRadius.circular(14),
//                           ),
//                           child: Center(
//                             child: Text(
//                               driver.driverName.isNotEmpty
//                                   ? driver.driverName[0].toUpperCase()
//                                   : 'D',
//                               style: TextStyle(
//                                   fontSize: (_sw < 360 ? 18.0 : 22.0),
//                                   fontWeight: FontWeight.bold,
//                                   color: Colors.white),
//                             ),
//                           ),
//                         ),
//                         const SizedBox(width: 12),
//                         Expanded(
//                           child: Column(
//                             crossAxisAlignment:
//                                 CrossAxisAlignment.start,
//                             children: [
//                               Text(driver.driverName,
//                                   style: GoogleFonts.poppins(
//                                       fontSize: 15 * _fs,
//                                       fontWeight: FontWeight.w600,
//                                       color: AppColors.textPrimary),
//                                   overflow: TextOverflow.ellipsis),
//                               const SizedBox(height: 4),
//                               Row(
//                                 children: [
//                                   const Icon(
//                                       Icons.location_on_rounded,
//                                       size: 13,
//                                       color: AppColors.textMuted),
//                                   const SizedBox(width: 3),
//                                   Expanded(
//                                     child: Text(driver.streetName,
//                                         style: GoogleFonts.poppins(
//                                             fontSize: 11 * _fs,
//                                             color:
//                                                 AppColors.textMuted),
//                                         overflow:
//                                             TextOverflow.ellipsis),
//                                   ),
//                                 ],
//                               ),
//                             ],
//                           ),
//                         ),
//                       ],
//                     ),
//                     const SizedBox(height: 10),
//                     // Vehicle info
//                     Container(
//                       padding: EdgeInsets.symmetric(
//                           horizontal: _sw < 360 ? 10 : 12,
//                           vertical: 8),
//                       decoration: BoxDecoration(
//                         color: Colors.black.withOpacity(0.2),
//                         borderRadius: BorderRadius.circular(12),
//                         border: Border.all(color: AppColors.border),
//                       ),
//                       child: Row(
//                         children: [
//                           const Icon(Icons.directions_car_rounded,
//                               size: 15, color: AppColors.accent),
//                           const SizedBox(width: 7),
//                           Expanded(
//                             child: Text(driver.vehicleName,
//                                 style: GoogleFonts.poppins(
//                                     fontSize: 12 * _fs,
//                                     color: AppColors.textPrimary),
//                                 overflow: TextOverflow.ellipsis),
//                           ),
//                           Container(
//                               width: 1,
//                               height: 12,
//                               color: AppColors.border),
//                           const SizedBox(width: 10),
//                           Text(driver.vehiclePlate,
//                               style: GoogleFonts.poppins(
//                                   fontSize: 12 * _fs,
//                                   fontWeight: FontWeight.w600,
//                                   color: AppColors.accent)),
//                         ],
//                       ),
//                     ),
//                     const SizedBox(height: 12),
//                   ],
//                 ),
//               ),
//               // Map toggle
//               if (_showMap && _customerPosition != null)
//                 _buildProximityMap(driver),
//               GestureDetector(
//                 onTap: () => setState(() => _showMap = !_showMap),
//                 child: Container(
//                   margin: EdgeInsets.symmetric(horizontal: _hPad - 4),
//                   padding:
//                       const EdgeInsets.symmetric(vertical: 10),
//                   decoration: BoxDecoration(
//                     color: AppColors.blue.withOpacity(0.08),
//                     borderRadius: BorderRadius.circular(12),
//                     border: Border.all(
//                         color: AppColors.blue.withOpacity(0.2)),
//                   ),
//                   child: Row(
//                     mainAxisAlignment: MainAxisAlignment.center,
//                     children: [
//                       Icon(
//                           _showMap
//                               ? Icons.map_rounded
//                               : Icons.map_outlined,
//                           size: 15,
//                           color: AppColors.blue),
//                       const SizedBox(width: 5),
//                       Text(
//                           _showMap ? 'Hide Map' : 'Show on Map',
//                           style: GoogleFonts.poppins(
//                               fontSize: 12 * _fs,
//                               color: AppColors.blue,
//                               fontWeight: FontWeight.w500)),
//                       if (_sw >= 360) ...[
//                         const SizedBox(width: 4),
//                         Text('(100 yard radius)',
//                             style: GoogleFonts.poppins(
//                                 fontSize: 10 * _fs,
//                                 color: AppColors.textMuted)),
//                       ],
//                     ],
//                   ),
//                 ),
//               ),
//               const SizedBox(height: 12),
//               Padding(
//                 padding: EdgeInsets.fromLTRB(
//                     _hPad - 4, 0, _hPad - 4, 14),
//                 child: responded
//                     ? _buildAlreadyRespondedUI(driver, isInterested)
//                     : _buildResponseButtons(driver),
//               ),
//             ],
//           ),
//         );
//       }).toList(),
//     );
//   }

//   // ── PROXIMITY MAP ──
//   Widget _buildProximityMap(NearbyDriver driver) {
//     final mapHeight = (_sh * 0.25).clamp(160.0, 220.0);
//     return Container(
//       height: mapHeight,
//       margin: EdgeInsets.fromLTRB(_hPad - 4, 0, _hPad - 4, 12),
//       decoration: BoxDecoration(
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(color: AppColors.border),
//       ),
//       child: ClipRRect(
//         borderRadius: BorderRadius.circular(16),
//         child: Stack(
//           children: [
//             FlutterMap(
//               mapController: _mapController,
//               options: MapOptions(
//                 initialCenter: _customerPosition!,
//                 initialZoom: 17.0,
//                 interactionOptions: const InteractionOptions(
//                   flags: InteractiveFlag.pinchZoom |
//                       InteractiveFlag.doubleTapZoom,
//                 ),
//               ),
//               children: [
//                 TileLayer(
//                   urlTemplate:
//                       'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
//                   userAgentPackageName: 'com.whippybois.app',
//                 ),
//                 CircleLayer(
//                   circles: [
//                     CircleMarker(
//                       point: _customerPosition!,
//                       radius: 100,
//                       useRadiusInMeter: true,
//                       color: AppColors.accent.withOpacity(0.10),
//                       borderColor: AppColors.accent.withOpacity(0.5),
//                       borderStrokeWidth: 1.5,
//                     ),
//                   ],
//                 ),
//                 MarkerLayer(
//                   markers: [
//                     Marker(
//                       point: _customerPosition!,
//                       width: 38,
//                       height: 38,
//                       child: Container(
//                         decoration: BoxDecoration(
//                           color: AppColors.blue,
//                           shape: BoxShape.circle,
//                           border: Border.all(
//                               color: Colors.white, width: 2.5),
//                           boxShadow: [
//                             BoxShadow(
//                                 color: AppColors.blue.withOpacity(0.5),
//                                 blurRadius: 8),
//                           ],
//                         ),
//                         child: const Icon(Icons.person_rounded,
//                             color: Colors.white, size: 16),
//                       ),
//                     ),
//                     if (driver.distanceMeters <=
//                         CustomerProximityService.proximityRadiusMeters)
//                       Marker(
//                         point: driver.location,
//                         width: 38,
//                         height: 38,
//                         child: Container(
//                           decoration: BoxDecoration(
//                             color: Colors.green,
//                             shape: BoxShape.circle,
//                             border: Border.all(
//                                 color: Colors.white, width: 2.5),
//                             boxShadow: [
//                               BoxShadow(
//                                   color: Colors.green.withOpacity(0.5),
//                                   blurRadius: 8),
//                             ],
//                           ),
//                           child: const Icon(
//                               Icons.local_shipping_rounded,
//                               color: Colors.white,
//                               size: 15),
//                         ),
//                       ),
//                   ],
//                 ),
//               ],
//             ),
//             Positioned(
//               bottom: 8,
//               left: 8,
//               child: Container(
//                 padding: const EdgeInsets.symmetric(
//                     horizontal: 8, vertical: 4),
//                 decoration: BoxDecoration(
//                   color: Colors.black.withOpacity(0.7),
//                   borderRadius: BorderRadius.circular(8),
//                 ),
//                 child: Text(
//                   '🔒 Driver visible only within 100 meters',
//                   style: GoogleFonts.poppins(
//                       fontSize: 9, color: Colors.white70),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   // ── RESPONSE BUTTONS ──
//   Widget _buildResponseButtons(NearbyDriver driver) {
//     final btnHeight = _sw < 360 ? 46.0 : 52.0;
//     return Column(
//       children: [
//         Text(
//           'Do you want something from the driver?',
//           textAlign: TextAlign.center,
//           style: GoogleFonts.poppins(
//               fontSize: 12 * _fs, color: AppColors.textMuted),
//         ),
//         const SizedBox(height: 10),
//         Row(
//           children: [
//             // No Thanks
//             Expanded(
//               child: GestureDetector(
//                 onTap: _isSubmittingResponse
//                     ? null
//                     : () => _submitResponse(driver, false),
//                 child: Container(
//                   height: btnHeight,
//                   decoration: BoxDecoration(
//                     color: Colors.red.withOpacity(0.1),
//                     borderRadius: BorderRadius.circular(14),
//                     border: Border.all(
//                         color: Colors.red.withOpacity(0.4)),
//                   ),
//                   child: Center(
//                     child: Row(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       mainAxisSize: MainAxisSize.min,
//                       children: [
//                         const Icon(Icons.close_rounded,
//                             color: Colors.red, size: 18),
//                         const SizedBox(width: 4),
//                         Flexible(
//                           child: Text('No Thanks',
//                               style: GoogleFonts.poppins(
//                                   fontSize: 13 * _fs,
//                                   fontWeight: FontWeight.w600,
//                                   color: Colors.red),
//                               overflow: TextOverflow.ellipsis),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//             const SizedBox(width: 10),

//             Expanded(
//               flex: 2,
//               child: GestureDetector(
//                 onTap: _isSubmittingResponse
//                     ? null
//                     : () => _showTimePickerDialog(driver),
//                 child: Container(
//                   height: btnHeight,
//                   decoration: BoxDecoration(
//                     gradient: const LinearGradient(
//                         colors: [AppColors.accent, AppColors.blue]),
//                     borderRadius: BorderRadius.circular(14),
//                     boxShadow: [
//                       BoxShadow(
//                           color: AppColors.accent.withOpacity(0.3),
//                           blurRadius: 15,
//                           offset: const Offset(0, 6)),
//                     ],
//                   ),
//                   child: Center(
//                     child: _isSubmittingResponse
//                         ? const SizedBox(
//                             width: 20,
//                             height: 20,
//                             child: CircularProgressIndicator(
//                                 color: Colors.white,
//                                 strokeWidth: 2.5))
//                         : Row(
//                             mainAxisAlignment:
//                                 MainAxisAlignment.center,
//                             mainAxisSize: MainAxisSize.min,
//                             children: [
//                               const Icon(Icons.check_rounded,
//                                   color: Colors.white, size: 18),
//                               const SizedBox(width: 4),
//                               Flexible(
//                                 child: Text(
//                                     _sw < 360
//                                         ? "Interested!"
//                                         : "Yes, I'm Interested!",
//                                     style: GoogleFonts.poppins(
//                                         fontSize: 13 * _fs,
//                                         fontWeight: FontWeight.w600,
//                                         color: Colors.white),
//                                     overflow: TextOverflow.ellipsis),
//                               ),
//                             ],
//                           ),
//                   ),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ],
//     );
//   }

//   // ── ALREADY RESPONDED ──
//   Widget _buildAlreadyRespondedUI(
//       NearbyDriver driver, bool interested) {
//     return Container(
//       padding: EdgeInsets.all(_sw < 360 ? 10 : 14),
//       decoration: BoxDecoration(
//         color: interested
//             ? Colors.green.withOpacity(0.08)
//             : Colors.grey.withOpacity(0.08),
//         borderRadius: BorderRadius.circular(14),
//         border: Border.all(
//           color: interested
//               ? Colors.green.withOpacity(0.3)
//               : Colors.grey.withOpacity(0.2),
//         ),
//       ),
//       child: Row(
//         children: [
//           Icon(
//             interested
//                 ? Icons.check_circle_rounded
//                 : Icons.cancel_rounded,
//             color: interested ? Colors.green : Colors.grey,
//             size: 22,
//           ),
//           const SizedBox(width: 10),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   interested ? 'Response Sent ✅' : 'You declined',
//                   style: GoogleFonts.poppins(
//                       fontSize: 13 * _fs,
//                       fontWeight: FontWeight.w600,
//                       color: interested ? Colors.green : Colors.grey),
//                 ),
//                 Text(
//                   interested
//                       ? "Driver knows you're interested!"
//                       : 'Changed your mind? Tap to respond again.',
//                   style: GoogleFonts.poppins(
//                       fontSize: 11 * _fs,
//                       color: AppColors.textMuted),
//                 ),
//               ],
//             ),
//           ),
//           if (!interested)
//             GestureDetector(
//               onTap: () => setState(
//                   () => _responseStatus.remove(driver.routeId)),
//               child: Container(
//                 padding: const EdgeInsets.symmetric(
//                     horizontal: 9, vertical: 5),
//                 decoration: BoxDecoration(
//                   color: AppColors.accent.withOpacity(0.1),
//                   borderRadius: BorderRadius.circular(10),
//                 ),
//                 child: Text('Change',
//                     style: GoogleFonts.poppins(
//                         fontSize: 11 * _fs,
//                         color: AppColors.accent)),
//               ),
//             ),
//         ],
//       ),
//     );
//   }

//   // ── TIME PICKER BOTTOM SHEET ──
//   void _showTimePickerDialog(NearbyDriver driver) {
//     String? selectedTime;
//     final times = [
//       'Right now!',
//       'In 5 minutes',
//       'In 10 minutes',
//       'In 15 minutes',
//     ];

//     showModalBottomSheet(
//       context: context,
//       backgroundColor: Colors.transparent,
//       isScrollControlled: true,
//       builder: (ctx) => SafeArea(
//         child: StatefulBuilder(
//           builder: (ctx, setModalState) => Container(
//             padding: EdgeInsets.fromLTRB(
//                 _hPad, 20, _hPad,
//                 MediaQuery.of(ctx).viewInsets.bottom + 16),
//             decoration: BoxDecoration(
//               color: const Color(0xFF0D1824),
//               borderRadius:
//                   const BorderRadius.vertical(top: Radius.circular(28)),
//               border: Border.all(color: AppColors.border),
//             ),
//             child: Column(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 Container(
//                   width: 40,
//                   height: 4,
//                   margin: const EdgeInsets.only(bottom: 18),
//                   decoration: BoxDecoration(
//                     color: AppColors.border,
//                     borderRadius: BorderRadius.circular(2),
//                   ),
//                 ),
//                 Row(
//                   children: [
//                     const Text('🕐', style: TextStyle(fontSize: 20)),
//                     const SizedBox(width: 10),
//                     Text('When are you ready?',
//                         style: GoogleFonts.poppins(
//                             fontSize: 15 * _fs,
//                             fontWeight: FontWeight.w700,
//                             color: AppColors.textPrimary)),
//                   ],
//                 ),
//                 const SizedBox(height: 16),
//                 ...times.map(
//                   (t) => GestureDetector(
//                     onTap: () =>
//                         setModalState(() => selectedTime = t),
//                     child: AnimatedContainer(
//                       duration: const Duration(milliseconds: 200),
//                       margin: const EdgeInsets.only(bottom: 10),
//                       padding: EdgeInsets.symmetric(
//                           horizontal: _sw < 360 ? 12 : 16,
//                           vertical: _sw < 360 ? 12 : 14),
//                       decoration: BoxDecoration(
//                         color: selectedTime == t
//                             ? AppColors.accent.withOpacity(0.15)
//                             : AppColors.card,
//                         borderRadius: BorderRadius.circular(14),
//                         border: Border.all(
//                           color: selectedTime == t
//                               ? AppColors.accent.withOpacity(0.5)
//                               : AppColors.border,
//                         ),
//                       ),
//                       child: Row(
//                         children: [
//                           Icon(
//                             selectedTime == t
//                                 ? Icons.check_circle_rounded
//                                 : Icons.radio_button_unchecked_rounded,
//                             color: selectedTime == t
//                                 ? AppColors.accent
//                                 : AppColors.textMuted,
//                             size: 20,
//                           ),
//                           const SizedBox(width: 12),
//                           Text(t,
//                               style: GoogleFonts.poppins(
//                                   fontSize: 13 * _fs,
//                                   color: selectedTime == t
//                                       ? AppColors.textPrimary
//                                       : AppColors.textMuted,
//                                   fontWeight: selectedTime == t
//                                       ? FontWeight.w600
//                                       : FontWeight.w400)),
//                         ],
//                       ),
//                     ),
//                   ),
//                 ),
//                 const SizedBox(height: 10),
//                 SizedBox(
//                   width: double.infinity,
//                   height: _sw < 360 ? 48 : 54,
//                   child: DecoratedBox(
//                     decoration: BoxDecoration(
//                       gradient: const LinearGradient(
//                           colors: [AppColors.accent, AppColors.blue]),
//                       borderRadius: BorderRadius.circular(16),
//                     ),
//                     child: ElevatedButton(
//                       onPressed: () {
//                         Navigator.pop(ctx);
//                         _submitResponse(driver, true,
//                             time: selectedTime ?? 'Right now!');
//                       },
//                       style: ElevatedButton.styleFrom(
//                         backgroundColor: Colors.transparent,
//                         shadowColor: Colors.transparent,
//                         shape: RoundedRectangleBorder(
//                             borderRadius: BorderRadius.circular(16)),
//                       ),
//                       child: Text("Confirm — I'm Interested!",
//                           style: GoogleFonts.poppins(
//                               fontSize: 14 * _fs,
//                               fontWeight: FontWeight.w600,
//                               color: Colors.white)),
//                     ),
//                   ),
//                 ),
//                 const SizedBox(height: 4),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }

//   // ── NO DRIVER CARD ──
//   Widget _buildDriverCard() {
//     return Container(
//       width: double.infinity,
//       padding: EdgeInsets.all(_sw < 360 ? 14 : 20),
//       decoration: BoxDecoration(
//         color: AppColors.card,
//         borderRadius: BorderRadius.circular(_cardRadius),
//         border: Border.all(color: AppColors.border),
//         boxShadow: [
//           BoxShadow(
//               color: Colors.black.withOpacity(0.4),
//               blurRadius: 40,
//               offset: const Offset(0, 20)),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               Container(
//                 padding: const EdgeInsets.all(8),
//                 decoration: BoxDecoration(
//                   color: AppColors.textMuted.withOpacity(0.1),
//                   borderRadius: BorderRadius.circular(12),
//                 ),
//                 child: const Icon(Icons.local_shipping_rounded,
//                     color: AppColors.textMuted, size: 20),
//               ),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       'No driver nearby right now',
//                       style: GoogleFonts.poppins(
//                           fontSize: 14 * _fs,
//                           fontWeight: FontWeight.w600,
//                           color: AppColors.textPrimary),
//                     ),
//                     Text(
//                       _locationGranted
//                           ? "You'll be notified when a driver is within 100 meters"
//                           : 'Enable location to see nearby drivers',
//                       style: GoogleFonts.poppins(
//                           fontSize: 11 * _fs,
//                           color: AppColors.textMuted),
//                     ),
//                   ],
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 14),
//           if (!_locationGranted)
//             GestureDetector(
//               onTap: _requestLocation,
//               child: Container(
//                 width: double.infinity,
//                 padding: const EdgeInsets.all(14),
//                 decoration: BoxDecoration(
//                   color: AppColors.accent.withOpacity(0.08),
//                   borderRadius: BorderRadius.circular(14),
//                   border: Border.all(
//                       color: AppColors.accent.withOpacity(0.3)),
//                 ),
//                 child: Row(
//                   children: [
//                     const Icon(Icons.location_on_rounded,
//                         color: AppColors.accent, size: 18),
//                     const SizedBox(width: 10),
//                     Expanded(
//                       child: Text(
//                         'Tap to enable location — so we can show you nearby drivers',
//                         style: GoogleFonts.poppins(
//                             fontSize: 12 * _fs,
//                             color: AppColors.accent),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             )
//           else
//             Container(
//               padding: const EdgeInsets.all(12),
//               decoration: BoxDecoration(
//                 color: Colors.black.withOpacity(0.2),
//                 borderRadius: BorderRadius.circular(14),
//                 border: Border.all(color: AppColors.border),
//               ),
//               child: Row(
//                 children: [
//                   Container(
//                     width: 8,
//                     height: 8,
//                     decoration: BoxDecoration(
//                       color: AppColors.textMuted.withOpacity(0.5),
//                       shape: BoxShape.circle,
//                     ),
//                   ),
//                   const SizedBox(width: 10),
//                   Expanded(
//                     child: Text(
//                       'Watching for drivers in your area...',
//                       style: GoogleFonts.poppins(
//                           fontSize: 12 * _fs,
//                           color: AppColors.textMuted),
//                     ),
//                   ),
//                   GestureDetector(
//                     onTap: _checkNearbyDrivers,
//                     child: const Icon(Icons.refresh_rounded,
//                         size: 16, color: AppColors.textMuted),
//                   ),
//                 ],
//               ),
//             ),
//         ],
//       ),
//     );
//   }

//   // ── EVENT CARD ──
//   Widget _buildEventCard() {
//     return Container(
//       width: double.infinity,
//       padding: EdgeInsets.all(_sw < 360 ? 14 : 20),
//       decoration: BoxDecoration(
//         color: AppColors.card,
//         borderRadius: BorderRadius.circular(_cardRadius),
//         border: Border.all(color: AppColors.border),
//         boxShadow: [
//           BoxShadow(
//               color: Colors.black.withOpacity(0.4),
//               blurRadius: 40,
//               offset: const Offset(0, 20)),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               Container(
//                 padding: const EdgeInsets.all(10),
//                 decoration: BoxDecoration(
//                   color: AppColors.blue.withOpacity(0.1),
//                   borderRadius: BorderRadius.circular(14),
//                 ),
//                 child: const Icon(Icons.event_available_rounded,
//                     color: AppColors.blue, size: 22),
//               ),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text('Book for an Event',
//                         style: GoogleFonts.poppins(
//                             fontSize: 15 * _fs,
//                             fontWeight: FontWeight.w600,
//                             color: AppColors.textPrimary)),
//                     Text('Wedding, corporate, or party',
//                         style: GoogleFonts.poppins(
//                             fontSize: 11 * _fs,
//                             color: AppColors.textMuted)),
//                   ],
//                 ),
//               ),
//             ],
//           ),
//           SizedBox(height: _sw < 360 ? 14 : 18),
//           Container(
//             padding: const EdgeInsets.symmetric(
//                 horizontal: 14, vertical: 14),
//             decoration: BoxDecoration(
//               color: Colors.black.withOpacity(0.2),
//               borderRadius: BorderRadius.circular(14),
//               border: Border.all(color: AppColors.border),
//             ),
//             child: Row(
//               children: [
//                 const Icon(Icons.calendar_today_rounded,
//                     color: AppColors.accent, size: 17),
//                 const SizedBox(width: 10),
//                 Expanded(
//                   child: Text('Select Event Date',
//                       style: GoogleFonts.poppins(
//                           fontSize: 13 * _fs,
//                           color: AppColors.textMuted)),
//                 ),
//                 const Icon(Icons.arrow_forward_ios_rounded,
//                     color: AppColors.textMuted, size: 13),
//               ],
//             ),
//           ),
//           SizedBox(height: _sw < 360 ? 12 : 16),
//           SizedBox(
//             width: double.infinity,
//             height: _sw < 360 ? 48 : 54,
//             child: DecoratedBox(
//               decoration: BoxDecoration(
//                 gradient: const LinearGradient(
//                     colors: [AppColors.accent, AppColors.blue]),
//                 borderRadius: BorderRadius.circular(16),
//               ),
//               child: ElevatedButton(
//                 onPressed: () {},
//                 style: ElevatedButton.styleFrom(
//                   backgroundColor: Colors.transparent,
//                   shadowColor: Colors.transparent,
//                   shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(16)),
//                 ),
//                 child: Row(
//                   mainAxisAlignment: MainAxisAlignment.center,
//                   children: [
//                     Text('Book Event Package',
//                         style: GoogleFonts.poppins(
//                             fontSize: 15 * _fs,
//                             fontWeight: FontWeight.w600,
//                             color: Colors.white)),
//                     const SizedBox(width: 8),
//                     const Icon(Icons.event_rounded,
//                         color: Colors.white, size: 17),
//                   ],
//                 ),
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   // ── QUICK ACTIONS ──
//   Widget _buildQuickActions() {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Padding(
//           padding: const EdgeInsets.only(left: 4, bottom: 14),
//           child: Text('Quick Actions',
//               style: GoogleFonts.poppins(
//                   fontSize: 15 * _fs,
//                   fontWeight: FontWeight.w600,
//                   color: AppColors.textPrimary)),
//         ),
//         Row(
//           children: [
//             Expanded(
//               child: _buildActionCard(
//                   icon: Icons.history_rounded,
//                   label: 'History',
//                   color: AppColors.blue),
//             ),
//             SizedBox(width: _sw < 360 ? 8 : 12),
//             Expanded(
//               child: _buildActionCard(
//                   icon: Icons.support_agent_rounded,
//                   label: 'Support',
//                   color: AppColors.accent),
//             ),
//             SizedBox(width: _sw < 360 ? 8 : 12),
//             Expanded(
//               child: _buildActionCard(
//                   icon: Icons.payment_rounded,
//                   label: 'Payment',
//                   color: Colors.green),
//             ),
//           ],
//         ),
//       ],
//     );
//   }

//   Widget _buildActionCard({
//     required IconData icon,
//     required String label,
//     required Color color,
//   }) {
//     return Container(
//       padding: EdgeInsets.symmetric(
//           vertical: _sw < 360 ? 12 : 16),
//       decoration: BoxDecoration(
//         color: AppColors.card,
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(color: AppColors.border),
//       ),
//       child: Column(
//         children: [
//           Container(
//             padding: const EdgeInsets.all(8),
//             decoration: BoxDecoration(
//               color: color.withOpacity(0.1),
//               borderRadius: BorderRadius.circular(12),
//             ),
//             child: Icon(icon, color: color,
//                 size: _sw < 360 ? 18 : 22),
//           ),
//           SizedBox(height: _sw < 360 ? 6 : 8),
//           Text(label,
//               style: GoogleFonts.poppins(
//                   fontSize: 11 * _fs,
//                   color: AppColors.textMuted)),
//         ],
//       ),
//     );
//   }

//   // ── PULSING DOT ──
//   Widget _pulsingDot() {
//     return TweenAnimationBuilder<double>(
//       tween: Tween(begin: 0.5, end: 1.0),
//       duration: const Duration(milliseconds: 900),
//       builder: (_, v, child) => Opacity(
//         opacity: v,
//         child: Container(
//           width: 10,
//           height: 10,
//           decoration: const BoxDecoration(
//               color: Colors.green, shape: BoxShape.circle),
//         ),
//       ),
//       onEnd: () => setState(() {}),
//     );
//   }

//   Widget _buildBackgroundGlow({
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
//           gradient:
//               RadialGradient(colors: [color, Colors.transparent]),
//         ),
//       ),
//     );
//   }
// }
// import 'dart:async';
// import 'package:flutter/material.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:firebase_messaging/firebase_messaging.dart';
// import 'package:flutter_map/flutter_map.dart';
// import 'package:latlong2/latlong.dart';
// import 'package:geolocator/geolocator.dart';
// import 'package:whippy_bois/auth/notifications.dart';
// import 'package:whippy_bois/customer_app/order_screen.dart';
// import 'package:whippy_bois/utlis/app_theme.dart';

// // ============================================================
// //  CUSTOMER PROXIMITY SERVICE
// // ============================================================

// class NearbyDriver {
//   final String driverId;
//   final String driverName;
//   final String vehicleName;
//   final String vehiclePlate;
//   final LatLng location;
//   final String routeId;
//   final String streetId;
//   final String streetName;
//   final double distanceMeters;

//   NearbyDriver({
//     required this.driverId,
//     required this.driverName,
//     required this.vehicleName,
//     required this.vehiclePlate,
//     required this.location,
//     required this.routeId,
//     required this.streetId,
//     required this.streetName,
//     required this.distanceMeters,
//   });
// }

// class CustomerProximityService {
//   static const double proximityRadiusMeters = 100;
//   static final Distance _dist = const Distance();
//   static final _db = FirebaseFirestore.instance;
//   static final _auth = FirebaseAuth.instance;

//   // ✅ FIX: currentLocation null ho toh 'location' field se fallback lo
//   static Future<List<NearbyDriver>> getNearbyDrivers(LatLng customerPos) async {
//     try {
//       debugPrint('🔍 getNearbyDrivers chal raha hai: ${customerPos.latitude}, ${customerPos.longitude}');

//       final routesSnap = await _db
//           .collection('active_routes')
//           .where('status', isEqualTo: 'active')
//           .get();

//       debugPrint('📋 Active routes mile: ${routesSnap.docs.length}');

//       final List<NearbyDriver> nearby = [];

//       for (final routeDoc in routesSnap.docs) {
//         final data = routeDoc.data();
//         final driverId = data['driverId'] as String? ?? '';

//         debugPrint('🚗 Driver check kar raha hai: $driverId');

//         final driverDoc = await _db.collection('drivers').doc(driverId).get();
//         if (!driverDoc.exists) {
//           debugPrint('❌ Driver doc nahi mila: $driverId');
//           continue;
//         }

//         final driverData = driverDoc.data()!;

//         // ✅ FIX: currentLocation null ho toh location field try karo
//         GeoPoint? gp;
//         if (driverData['currentLocation'] != null) {
//           gp = driverData['currentLocation'] as GeoPoint;
//           debugPrint('✅ currentLocation mila: ${gp.latitude}, ${gp.longitude}');
//         } else if (driverData['location'] != null) {
//           gp = driverData['location'] as GeoPoint;
//           debugPrint('⚠️ currentLocation null, location field use kar raha hai: ${gp.latitude}, ${gp.longitude}');
//         } else {
//           debugPrint('❌ Dono locations null hain driver: $driverId');
//           continue;
//         }

//         final driverPos = LatLng(gp.latitude, gp.longitude);
//         final distM = _dist.as(LengthUnit.Meter, customerPos, driverPos);

//         debugPrint('📏 Distance: ${distM.round()}m (radius: ${proximityRadiusMeters}m)');

//         if (distM <= proximityRadiusMeters) {
//           debugPrint('🎯 Driver proximity mein hai!');
//           nearby.add(
//             NearbyDriver(
//               driverId: driverId,
//               driverName: driverData['name'] ?? data['driverName'] ?? 'Driver',
//               // ✅ FIX: vehicleType aur vehicleNumber use karo (Firestore fields se match)
//               vehicleName: driverData['vehicleType'] ?? 'Delivery Van',
//               vehiclePlate: driverData['vehicleNumber'] ?? driverData['vehiclePlate'] ?? '',
//               location: driverPos,
//               routeId: routeDoc.id,
//               streetId: (data['selectedStreetIds'] as List?)?.isNotEmpty == true
//                   ? (data['selectedStreetIds'] as List).first.toString()
//                   : '',
//               streetName: (data['selectedStreetNames'] as List?)?.isNotEmpty == true
//                   ? (data['selectedStreetNames'] as List).first.toString()
//                   : '',
//               distanceMeters: distM,
//             ),
//           );
//         }
//       }

//       debugPrint('✅ Total nearby drivers: ${nearby.length}');
//       return nearby;
//     } catch (e) {
//       debugPrint('getNearbyDrivers error: $e');
//       return [];
//     }
//   }

//   static Future<Map<String, dynamic>?> getExistingResponse(
//     String routeId,
//   ) async {
//     final uid = _auth.currentUser?.uid;
//     if (uid == null) return null;
//     try {
//       final snap = await _db
//           .collection('route_responses')
//           .where('routeId', isEqualTo: routeId)
//           .where('customerId', isEqualTo: uid)
//           .limit(1)
//           .get();
//       if (snap.docs.isEmpty) return null;
//       return snap.docs.first.data();
//     } catch (_) {
//       return null;
//     }
//   }

//   static Future<void> submitResponse({
//     required String routeId,
//     required String streetId,
//     required String streetName,
//     required String driverName,
//     required bool interested,
//     String? preferredTime,
//   }) async {
//     final uid = _auth.currentUser?.uid;
//     if (uid == null) return;

//     final userDoc = await _db.collection('customers').doc(uid).get();
//     final customerName = userDoc.exists
//         ? (userDoc.data()?['name'] ?? 'Customer')
//         : 'Customer';
//     final area = userDoc.exists ? (userDoc.data()?['area'] ?? '') : '';

//     final existing = await _db
//         .collection('route_responses')
//         .where('routeId', isEqualTo: routeId)
//         .where('customerId', isEqualTo: uid)
//         .limit(1)
//         .get();

//     final responseData = {
//       'routeId': routeId,
//       'customerId': uid,
//       'customerName': customerName,
//       'area': area,
//       'streetId': streetId,
//       'streetName': streetName,
//       'status': interested ? 'interested' : 'not_interested',
//       'preferredTime': preferredTime,
//       'respondedAt': FieldValue.serverTimestamp(),
//       'updatedAt': FieldValue.serverTimestamp(),
//     };

//     if (existing.docs.isNotEmpty) {
//       await existing.docs.first.reference.update(responseData);
//     } else {
//       await _db.collection('route_responses').add(responseData);
//     }
//   }

//   static Future<void> subscribeToStreet(String streetId) async {
//     try {
//       await FirebaseMessaging.instance.subscribeToTopic('street_$streetId');
//       await FirebaseMessaging.instance.subscribeToTopic(
//         'street_${streetId}_proximity',
//       );
//     } catch (e) {
//       debugPrint('Subscribe error: $e');
//     }
//   }

//   static Future<void> subscribeToCustomerStreets() async {
//     final uid = FirebaseAuth.instance.currentUser?.uid;
//     if (uid == null) return;

//     try {
//       final userDoc = await FirebaseFirestore.instance
//           .collection('customers')
//           .doc(uid)
//           .get();

//       if (!userDoc.exists) return;

//       final streetIds = userDoc.data()?['streetIds'] as List? ?? [];
//       for (final streetId in streetIds) {
//         await subscribeToStreet(streetId.toString());
//       }

//       final area = userDoc.data()?['area'] as String? ?? '';
//       if (area.isNotEmpty) {
//         final streetsSnap = await FirebaseFirestore.instance
//             .collection('streets')
//             .where('area', isEqualTo: area)
//             .where('status', isEqualTo: 'active')
//             .get();

//         for (final streetDoc in streetsSnap.docs) {
//           await subscribeToStreet(streetDoc.id);
//         }
//       }
//     } catch (e) {
//       debugPrint('subscribeToCustomerStreets error: $e');
//     }
//   }

//   static double distanceMeters(LatLng a, LatLng b) {
//     return const Distance().as(LengthUnit.Meter, a, b);
//   }
// }

// // ============================================================
// //  HOME SCREEN
// // ============================================================

// class HomeScreen extends StatefulWidget {
//   const HomeScreen({super.key});

//   @override
//   State<HomeScreen> createState() => _HomeScreenState();
// }

// class _HomeScreenState extends State<HomeScreen>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _animController;
//   late Animation<double> _fadeAnim;
//   late Animation<Offset> _slideAnim;

//   final MapController _mapController = MapController();

//   LatLng? _customerPosition;
//   List<NearbyDriver> _nearbyDrivers = [];
//   bool _locationGranted = false;
//   bool _isLoadingLocation = true;
//   bool _showMap = false;

//   bool _showNotificationBanner = false;
//   List<String> _bannerVanItems = [];

//   Map<String, String> _responseStatus = {};
//   bool _isSubmittingResponse = false;

//   StreamSubscription<Position>? _locationSub;
//   Timer? _proximityCheckTimer;

//   String _customerName = 'there';

//   double get _sw => MediaQuery.of(context).size.width;
//   double get _sh => MediaQuery.of(context).size.height;
//   double get _hPad => _sw < 360 ? 14 : (_sw < 480 ? 18 : 20);
//   double get _cardRadius => _sw < 360 ? 16 : 24;
//   double get _fs => _sw < 360 ? 0.88 : 1.0;

//   @override
//   void initState() {
//     super.initState();
//     _animController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 800),
//     );
//     _fadeAnim = Tween<double>(
//       begin: 0,
//       end: 1,
//     ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
//     _slideAnim = Tween<Offset>(
//       begin: const Offset(0, 0.3),
//       end: Offset.zero,
//     ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
//     _animController.forward();
//     _initCustomer();
//     _setupFCM();
//   }

//   @override
//   void dispose() {
//     _animController.dispose();
//     _locationSub?.cancel();
//     _proximityCheckTimer?.cancel();
//     super.dispose();
//   }

//   Future<void> _initCustomer() async {
//     await _loadCustomerName();
//     await _requestLocation();
//     await CustomerProximityService.subscribeToCustomerStreets();
//   }

//   Future<void> _loadCustomerName() async {
//     try {
//       final uid = FirebaseAuth.instance.currentUser?.uid;
//       if (uid == null) return;
//       final doc = await FirebaseFirestore.instance
//           .collection('customers')
//           .doc(uid)
//           .get();
//       if (doc.exists && mounted) {
//         setState(
//           () =>
//               _customerName = doc.data()?['name']?.split(' ').first ?? 'there',
//         );
//       }
//     } catch (_) {}
//   }

//   Future<void> _requestLocation() async {
//     bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
//     if (!serviceEnabled) {
//       if (mounted) setState(() => _isLoadingLocation = false);
//       return;
//     }

//     LocationPermission perm = await Geolocator.checkPermission();
//     if (perm == LocationPermission.denied) {
//       perm = await Geolocator.requestPermission();
//     }

//     if (perm == LocationPermission.deniedForever ||
//         perm == LocationPermission.denied) {
//       if (mounted) setState(() => _isLoadingLocation = false);
//       return;
//     }

//     if (mounted) setState(() => _locationGranted = true);

//     final pos = await Geolocator.getCurrentPosition(
//       desiredAccuracy: LocationAccuracy.high,
//     );
//     if (mounted) {
//       setState(() {
//         _customerPosition = LatLng(pos.latitude, pos.longitude);
//         _isLoadingLocation = false;
//       });
//       _checkNearbyDrivers();
//     }

//     _locationSub =
//         Geolocator.getPositionStream(
//           locationSettings: const LocationSettings(
//             accuracy: LocationAccuracy.high,
//             distanceFilter: 20,
//           ),
//         ).listen((p) {
//           if (!mounted) return;
//           setState(() => _customerPosition = LatLng(p.latitude, p.longitude));
//         });

//     // ✅ FIX: 30s se 15s kiya — zyada quickly check hoga
//     _proximityCheckTimer = Timer.periodic(
//       const Duration(seconds: 15),
//       (_) => _checkNearbyDrivers(),
//     );
//   }

//   Future<void> _checkNearbyDrivers() async {
//     if (_customerPosition == null) {
//       debugPrint('❌ _checkNearbyDrivers: customer position null');
//       return;
//     }

//     debugPrint('🔍 Checking nearby drivers...');
//     final drivers = await CustomerProximityService.getNearbyDrivers(
//       _customerPosition!,
//     );
//     if (!mounted) return;
//     setState(() => _nearbyDrivers = drivers);

//     for (final d in drivers) {
//       final existing = await CustomerProximityService.getExistingResponse(
//         d.routeId,
//       );
//       if (existing != null && mounted) {
//         setState(
//           () =>
//               _responseStatus[d.routeId] = existing['status'] as String? ?? '',
//         );
//       }
//     }
//   }

//   void _setupFCM() {
//     FirebaseMessaging.onMessage.listen((message) {
//       final data = message.data;
//       if (data['type'] == 'proximity_notification' ||
//           data['type'] == 'driver_notification') {
//         _checkNearbyDrivers();
//          // ✅ Van items banner mein dikhao
//       final vanItemsRaw = data['vanItems'] as String? ?? '';
//       final vanItems = vanItemsRaw.isNotEmpty
//           ? vanItemsRaw.split(',').where((s) => s.isNotEmpty).toList()
//           : <String>[];

//         if (mounted) {
//         setState(() {
//           _showNotificationBanner = true;
//           _bannerVanItems = vanItems; // ✅ new state variable
//         });
//           Future.delayed(
//             const Duration(seconds: 8),
//             () => mounted
//                 ? setState(() => _showNotificationBanner = false)
//                 : null,
//           );
//         }
//       }
//     });

//     FirebaseMessaging.onMessageOpenedApp.listen((message) {
//       if (message.data['type'] != null) _checkNearbyDrivers();
//     });

//     FirebaseMessaging.instance.getInitialMessage().then((message) {
//       if (message != null && message.data['type'] != null) {
//         _checkNearbyDrivers();
//       }
//     });
//   }

//   Future<void> _submitResponse(
//     NearbyDriver driver,
//     bool interested, {
//     String? time,
//   }) async {
//     setState(() => _isSubmittingResponse = true);
//     try {
//       await CustomerProximityService.submitResponse(
//         routeId: driver.routeId,
//         streetId: driver.streetId,
//         streetName: driver.streetName,
//         driverName: driver.driverName,
//         interested: interested,
//         preferredTime: time,
//       );
//       if (mounted) {
//         setState(() {
//           _responseStatus[driver.routeId] = interested
//               ? 'interested'
//               : 'not_interested';
//           _isSubmittingResponse = false;
//         });
//         _showSnack(
//           interested
//               ? '✅ Great! Driver has been notified.'
//               : '👍 Response recorded.',
//         );
//       }
//     } catch (e) {
//       if (mounted) {
//         setState(() => _isSubmittingResponse = false);
//         _showSnack('Failed to submit response', isError: true);
//       }
//     }
//   }

//   void _showSnack(String msg, {bool isError = false}) {
//     if (!mounted) return;
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Text(msg, style: GoogleFonts.poppins(fontSize: 13 * _fs)),
//         backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
//         behavior: SnackBarBehavior.floating,
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//         margin: EdgeInsets.all(_hPad),
//       ),
//     );
//   }

//   String _formatDistance(double meters) {
//     if (meters < 100) return 'RIGHT OUTSIDE!';
//     return '${meters.round()}m away';
//   }

//   // ============================================================
//   //  BUILD
//   // ============================================================

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: const Color(0xFF0D1824),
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
//             _buildBackgroundGlow(
//               top: -120,
//               left: -120,
//               color: AppColors.accent.withOpacity(0.12),
//               size: _sw * 0.85,
//             ),
//             _buildBackgroundGlow(
//               bottom: -100,
//               right: -100,
//               color: AppColors.blue.withOpacity(0.08),
//               size: _sw * 0.75,
//             ),
//             SafeArea(
//               child: FadeTransition(
//                 opacity: _fadeAnim,
//                 child: SlideTransition(
//                   position: _slideAnim,
//                   child: SingleChildScrollView(
//                     physics: const BouncingScrollPhysics(),
//                     padding: EdgeInsets.symmetric(horizontal: _hPad),
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         SizedBox(height: _sh * 0.02),
//                         _buildHeader(),
//                         SizedBox(height: _sh * 0.018),
//                         if (_showNotificationBanner) _buildNotificationBanner(),
//                         if (_nearbyDrivers.isNotEmpty) ...[
//                           SizedBox(height: _sh * 0.008),
//                           _buildNearbyDriverSection(),
//                         ] else ...[
//                           SizedBox(height: _sh * 0.008),
//                           _buildDriverCard(),
//                         ],
//                         SizedBox(height: _sh * 0.025),
//                         _buildEventCard(),
//                         SizedBox(height: _sh * 0.025),
//                         _buildTodayOrders(),
//                         SizedBox(height: _sh * 0.04),
//                       ],
//                     ),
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
//     return Row(
//       mainAxisAlignment: MainAxisAlignment.spaceBetween,
//       children: [
//         Expanded(
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text(
//                 'Welcome Back,',
//                 style: GoogleFonts.poppins(
//                   fontSize: 13 * _fs,
//                   color: AppColors.textMuted,
//                 ),
//               ),
//               const SizedBox(height: 3),
//               Text(
//                 '$_customerName!',
//                 style: GoogleFonts.poppins(
//                   fontSize: 20 * _fs,
//                   fontWeight: FontWeight.w700,
//                   color: AppColors.textPrimary,
//                 ),
//                 overflow: TextOverflow.ellipsis,
//               ),
//             ],
//           ),
//         ),
//         const SizedBox(width: 8),
//         Row(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             if (_nearbyDrivers.isNotEmpty)
//               Container(
//                 margin: const EdgeInsets.only(right: 8),
//                 padding: EdgeInsets.symmetric(
//                   horizontal: _sw < 360 ? 7 : 10,
//                   vertical: 5,
//                 ),
//                 decoration: BoxDecoration(
//                   color: Colors.green.withOpacity(0.15),
//                   borderRadius: BorderRadius.circular(20),
//                   border: Border.all(color: Colors.green.withOpacity(0.4)),
//                 ),
//                 child: Row(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     Container(
//                       width: 7,
//                       height: 7,
//                       decoration: const BoxDecoration(
//                         color: Colors.green,
//                         shape: BoxShape.circle,
//                       ),
//                     ),
//                     const SizedBox(width: 4),
//                     Text(
//                       _sw < 360 ? 'Nearby!' : 'Driver Nearby!',
//                       style: GoogleFonts.poppins(
//                         fontSize: 10 * _fs,
//                         color: Colors.green,
//                         fontWeight: FontWeight.w600,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             Container(
//               decoration: BoxDecoration(
//                 color: AppColors.card,
//                 borderRadius: BorderRadius.circular(14),
//                 border: Border.all(color: AppColors.border),
//               ),
//               child: IconButton(
//                 padding: EdgeInsets.all(_sw < 360 ? 6 : 8),
//                 constraints: BoxConstraints(
//                   minWidth: _sw < 360 ? 36 : 44,
//                   minHeight: _sw < 360 ? 36 : 44,
//                 ),
//                 onPressed: () => Navigator.push(
//                   context,
//                   MaterialPageRoute(
//                     builder: (_) => const NotificationsScreen(),
//                   ),
//                 ),
//                 icon: Stack(
//                   clipBehavior: Clip.none,
//                   children: [
//                     Icon(
//                       Icons.notifications_none_rounded,
//                       color: AppColors.textPrimary,
//                       size: _sw < 360 ? 22 : 26,
//                     ),
//                     if (_nearbyDrivers.isNotEmpty)
//                       Positioned(
//                         top: -2,
//                         right: -2,
//                         child: Container(
//                           width: 9,
//                           height: 9,
//                           decoration: const BoxDecoration(
//                             color: Colors.red,
//                             shape: BoxShape.circle,
//                           ),
//                         ),
//                       ),
//                   ],
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ],
//     );
//   }

// Widget _buildNotificationBanner() {
//   return AnimatedContainer(
//     duration: const Duration(milliseconds: 400),
//     margin: const EdgeInsets.only(bottom: 12),
//     padding: EdgeInsets.all(_sw < 360 ? 10 : 14),
//     decoration: BoxDecoration(
//       gradient: LinearGradient(colors: [
//         Colors.orange.withOpacity(0.2),
//         Colors.amber.withOpacity(0.1),
//       ]),
//       borderRadius: BorderRadius.circular(16),
//       border: Border.all(color: Colors.orange.withOpacity(0.5)),
//     ),
//     child: Row(
//       children: [
//         const Text('🚚', style: TextStyle(fontSize: 22)),
//         const SizedBox(width: 10),
//         Expanded(
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text('Driver is in your area!',
//                   style: GoogleFonts.poppins(
//                       fontSize: 13 * _fs,
//                       fontWeight: FontWeight.w600,
//                       color: Colors.orange)),
//               // ✅ Items show karo
//               if (_bannerVanItems.isNotEmpty)
//                 Text('🛒 ${_bannerVanItems.take(3).join(', ')}',
//                     style: GoogleFonts.poppins(
//                         fontSize: 11 * _fs,
//                         color: AppColors.textPrimary,
//                         fontWeight: FontWeight.w500)),
//               Text('Scroll down to respond',
//                   style: GoogleFonts.poppins(
//                       fontSize: 11 * _fs, color: AppColors.textMuted)),
//             ],
//           ),
//         ),
//         GestureDetector(
//           onTap: () => setState(() => _showNotificationBanner = false),
//           child: const Icon(Icons.close_rounded,
//               size: 18, color: AppColors.textMuted),
//         ),
//       ],
//     ),
//   );
// }

//   Widget _buildNearbyDriverSection() {
//     return Column(
//       children: _nearbyDrivers.map((driver) {
//         final responded = _responseStatus.containsKey(driver.routeId);
//         final status = _responseStatus[driver.routeId] ?? '';
//         final isInterested = status == 'interested';

//         return Container(
//           margin: const EdgeInsets.only(bottom: 16),
//           decoration: BoxDecoration(
//             color: AppColors.card,
//             borderRadius: BorderRadius.circular(_cardRadius),
//             border: Border.all(
//               color: Colors.green.withOpacity(0.4),
//               width: 1.5,
//             ),
//             boxShadow: [
//               BoxShadow(
//                 color: Colors.green.withOpacity(0.12),
//                 blurRadius: 30,
//                 offset: const Offset(0, 10),
//               ),
//             ],
//           ),
//           child: Column(
//             children: [
//               Padding(
//                 padding: EdgeInsets.fromLTRB(
//                   _sw < 360 ? 12 : 16,
//                   _sw < 360 ? 12 : 16,
//                   _sw < 360 ? 12 : 16,
//                   0,
//                 ),
//                 child: Column(
//                   children: [
//                     Row(
//                       children: [
//                         _pulsingDot(),
//                         const SizedBox(width: 8),
//                         Expanded(
//                           child: Text(
//                             'Driver is RIGHT OUTSIDE! 🚚',
//                             style: GoogleFonts.poppins(
//                               fontSize: 14 * _fs,
//                               fontWeight: FontWeight.w700,
//                               color: Colors.green,
//                             ),
//                             overflow: TextOverflow.ellipsis,
//                           ),
//                         ),
//                         const SizedBox(width: 6),
//                         Container(
//                           padding: const EdgeInsets.symmetric(
//                             horizontal: 7,
//                             vertical: 4,
//                           ),
//                           decoration: BoxDecoration(
//                             color: Colors.green.withOpacity(0.15),
//                             borderRadius: BorderRadius.circular(20),
//                           ),
//                           child: Text(
//                             _formatDistance(driver.distanceMeters),
//                             style: GoogleFonts.poppins(
//                               fontSize: 9 * _fs,
//                               color: Colors.green,
//                               fontWeight: FontWeight.w700,
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                     const SizedBox(height: 12),
//                     Row(
//                       children: [
//                         Container(
//                           width: _sw < 360 ? 42 : 50,
//                           height: _sw < 360 ? 42 : 50,
//                           decoration: BoxDecoration(
//                             gradient: const LinearGradient(
//                               colors: [AppColors.accent, AppColors.blue],
//                             ),
//                             borderRadius: BorderRadius.circular(14),
//                           ),
//                           child: Center(
//                             child: Text(
//                               driver.driverName.isNotEmpty
//                                   ? driver.driverName[0].toUpperCase()
//                                   : 'D',
//                               style: TextStyle(
//                                 fontSize: _sw < 360 ? 18.0 : 22.0,
//                                 fontWeight: FontWeight.bold,
//                                 color: Colors.white,
//                               ),
//                             ),
//                           ),
//                         ),
//                         const SizedBox(width: 12),
//                         Expanded(
//                           child: Column(
//                             crossAxisAlignment: CrossAxisAlignment.start,
//                             children: [
//                               Text(
//                                 driver.driverName,
//                                 style: GoogleFonts.poppins(
//                                   fontSize: 15 * _fs,
//                                   fontWeight: FontWeight.w600,
//                                   color: AppColors.textPrimary,
//                                 ),
//                                 overflow: TextOverflow.ellipsis,
//                               ),
//                               const SizedBox(height: 4),
//                               Row(
//                                 children: [
//                                   const Icon(
//                                     Icons.location_on_rounded,
//                                     size: 13,
//                                     color: AppColors.textMuted,
//                                   ),
//                                   const SizedBox(width: 3),
//                                   Expanded(
//                                     child: Text(
//                                       driver.streetName,
//                                       style: GoogleFonts.poppins(
//                                         fontSize: 11 * _fs,
//                                         color: AppColors.textMuted,
//                                       ),
//                                       overflow: TextOverflow.ellipsis,
//                                     ),
//                                   ),
//                                 ],
//                               ),
//                             ],
//                           ),
//                         ),
//                       ],
//                     ),
//                     const SizedBox(height: 10),
//                     Container(
//                       padding: EdgeInsets.symmetric(
//                         horizontal: _sw < 360 ? 10 : 12,
//                         vertical: 8,
//                       ),
//                       decoration: BoxDecoration(
//                         color: Colors.black.withOpacity(0.2),
//                         borderRadius: BorderRadius.circular(12),
//                         border: Border.all(color: AppColors.border),
//                       ),
//                       child: Row(
//                         children: [
//                           const Icon(
//                             Icons.directions_car_rounded,
//                             size: 15,
//                             color: AppColors.accent,
//                           ),
//                           const SizedBox(width: 7),
//                           Expanded(
//                             child: Text(
//                               driver.vehicleName,
//                               style: GoogleFonts.poppins(
//                                 fontSize: 12 * _fs,
//                                 color: AppColors.textPrimary,
//                               ),
//                               overflow: TextOverflow.ellipsis,
//                             ),
//                           ),
//                           Container(
//                             width: 1,
//                             height: 12,
//                             color: AppColors.border,
//                           ),
//                           const SizedBox(width: 10),
//                           Text(
//                             driver.vehiclePlate,
//                             style: GoogleFonts.poppins(
//                               fontSize: 12 * _fs,
//                               fontWeight: FontWeight.w600,
//                               color: AppColors.accent,
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                     const SizedBox(height: 12),
//                   ],
//                 ),
//               ),
//               if (_showMap && _customerPosition != null)
//                 _buildProximityMap(driver),
//               GestureDetector(
//                 onTap: () => setState(() => _showMap = !_showMap),
//                 child: Container(
//                   margin: EdgeInsets.symmetric(horizontal: _hPad - 4),
//                   padding: const EdgeInsets.symmetric(vertical: 10),
//                   decoration: BoxDecoration(
//                     color: AppColors.blue.withOpacity(0.08),
//                     borderRadius: BorderRadius.circular(12),
//                     border: Border.all(color: AppColors.blue.withOpacity(0.2)),
//                   ),
//                   child: Row(
//                     mainAxisAlignment: MainAxisAlignment.center,
//                     children: [
//                       Icon(
//                         _showMap ? Icons.map_rounded : Icons.map_outlined,
//                         size: 15,
//                         color: AppColors.blue,
//                       ),
//                       const SizedBox(width: 5),
//                       Text(
//                         _showMap ? 'Hide Map' : 'Show on Map',
//                         style: GoogleFonts.poppins(
//                           fontSize: 12 * _fs,
//                           color: AppColors.blue,
//                           fontWeight: FontWeight.w500,
//                         ),
//                       ),
//                       if (_sw >= 360) ...[
//                         const SizedBox(width: 4),
//                         Text(
//                           '(100 meter radius)',
//                           style: GoogleFonts.poppins(
//                             fontSize: 10 * _fs,
//                             color: AppColors.textMuted,
//                           ),
//                         ),
//                       ],
//                     ],
//                   ),
//                 ),
//               ),
//               const SizedBox(height: 12),
//               Padding(
//                 padding: EdgeInsets.fromLTRB(_hPad - 4, 0, _hPad - 4, 14),
//                 child: responded
//                     ? _buildAlreadyRespondedUI(driver, isInterested)
//                     : _buildResponseButtons(driver),
//               ),
//             ],
//           ),
//         );
//       }).toList(),
//     );
//   }

//   Widget _buildProximityMap(NearbyDriver driver) {
//     final mapHeight = (_sh * 0.25).clamp(160.0, 220.0);
//     return Container(
//       height: mapHeight,
//       margin: EdgeInsets.fromLTRB(_hPad - 4, 0, _hPad - 4, 12),
//       decoration: BoxDecoration(
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(color: AppColors.border),
//       ),
//       child: ClipRRect(
//         borderRadius: BorderRadius.circular(16),
//         child: Stack(
//           children: [
//             FlutterMap(
//               mapController: _mapController,
//               options: MapOptions(
//                 initialCenter: _customerPosition!,
//                 initialZoom: 17.0,
//                 interactionOptions: const InteractionOptions(
//                   flags:
//                       InteractiveFlag.pinchZoom | InteractiveFlag.doubleTapZoom,
//                 ),
//               ),
//               children: [
//                 TileLayer(
//                   urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
//                   userAgentPackageName: 'com.whippybois.app',
//                 ),
//                 CircleLayer(
//                   circles: [
//                     CircleMarker(
//                       point: _customerPosition!,
//                       radius: 100,
//                       useRadiusInMeter: true,
//                       color: AppColors.accent.withOpacity(0.10),
//                       borderColor: AppColors.accent.withOpacity(0.5),
//                       borderStrokeWidth: 1.5,
//                     ),
//                   ],
//                 ),
//                 MarkerLayer(
//                   markers: [
//                     Marker(
//                       point: _customerPosition!,
//                       width: 38,
//                       height: 38,
//                       child: Container(
//                         decoration: BoxDecoration(
//                           color: AppColors.blue,
//                           shape: BoxShape.circle,
//                           border: Border.all(color: Colors.white, width: 2.5),
//                           boxShadow: [
//                             BoxShadow(
//                               color: AppColors.blue.withOpacity(0.5),
//                               blurRadius: 8,
//                             ),
//                           ],
//                         ),
//                         child: const Icon(
//                           Icons.person_rounded,
//                           color: Colors.white,
//                           size: 16,
//                         ),
//                       ),
//                     ),
//                     if (driver.distanceMeters <=
//                         CustomerProximityService.proximityRadiusMeters)
//                       Marker(
//                         point: driver.location,
//                         width: 38,
//                         height: 38,
//                         child: Container(
//                           decoration: BoxDecoration(
//                             color: Colors.green,
//                             shape: BoxShape.circle,
//                             border: Border.all(color: Colors.white, width: 2.5),
//                             boxShadow: [
//                               BoxShadow(
//                                 color: Colors.green.withOpacity(0.5),
//                                 blurRadius: 8,
//                               ),
//                             ],
//                           ),
//                           child: const Icon(
//                             Icons.local_shipping_rounded,
//                             color: Colors.white,
//                             size: 15,
//                           ),
//                         ),
//                       ),
//                   ],
//                 ),
//               ],
//             ),
//             Positioned(
//               bottom: 8,
//               left: 8,
//               child: Container(
//                 padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//                 decoration: BoxDecoration(
//                   color: Colors.black.withOpacity(0.7),
//                   borderRadius: BorderRadius.circular(8),
//                 ),
//                 child: Text(
//                   '🔒 Driver visible only within 100 meters',
//                   style: GoogleFonts.poppins(
//                     fontSize: 9,
//                     color: Colors.white70,
//                   ),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildResponseButtons(NearbyDriver driver) {
//     final btnHeight = _sw < 360 ? 46.0 : 52.0;
//     return Column(
//       children: [
//         Text(
//           'Do you want something from the driver?',
//           textAlign: TextAlign.center,
//           style: GoogleFonts.poppins(
//             fontSize: 12 * _fs,
//             color: AppColors.textMuted,
//           ),
//         ),
//         const SizedBox(height: 10),
//         Row(
//           children: [
//             Expanded(
//               child: GestureDetector(
//                 onTap: _isSubmittingResponse
//                     ? null
//                     : () => _submitResponse(driver, false),
//                 child: Container(
//                   height: btnHeight,
//                   decoration: BoxDecoration(
//                     color: Colors.red.withOpacity(0.1),
//                     borderRadius: BorderRadius.circular(14),
//                     border: Border.all(color: Colors.red.withOpacity(0.4)),
//                   ),
//                   child: Center(
//                     child: Row(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       mainAxisSize: MainAxisSize.min,
//                       children: [
//                         const Icon(
//                           Icons.close_rounded,
//                           color: Colors.red,
//                           size: 18,
//                         ),
//                         const SizedBox(width: 4),
//                         Flexible(
//                           child: Text(
//                             'No Thanks',
//                             style: GoogleFonts.poppins(
//                               fontSize: 13 * _fs,
//                               fontWeight: FontWeight.w600,
//                               color: Colors.red,
//                             ),
//                             overflow: TextOverflow.ellipsis,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//             const SizedBox(width: 10),
//             Expanded(
//               flex: 2,
//               child: GestureDetector(
//                 onTap: _isSubmittingResponse
//                     ? null
//                     : () => _showTimePickerDialog(driver),
//                 child: Container(
//                   height: btnHeight,
//                   decoration: BoxDecoration(
//                     gradient: const LinearGradient(
//                       colors: [AppColors.accent, AppColors.blue],
//                     ),
//                     borderRadius: BorderRadius.circular(14),
//                     boxShadow: [
//                       BoxShadow(
//                         color: AppColors.accent.withOpacity(0.3),
//                         blurRadius: 15,
//                         offset: const Offset(0, 6),
//                       ),
//                     ],
//                   ),
//                   child: Center(
//                     child: _isSubmittingResponse
//                         ? const SizedBox(
//                             width: 20,
//                             height: 20,
//                             child: CircularProgressIndicator(
//                               color: Colors.white,
//                               strokeWidth: 2.5,
//                             ),
//                           )
//                         : Row(
//                             mainAxisAlignment: MainAxisAlignment.center,
//                             mainAxisSize: MainAxisSize.min,
//                             children: [
//                               const Icon(
//                                 Icons.check_rounded,
//                                 color: Colors.white,
//                                 size: 18,
//                               ),
//                               const SizedBox(width: 4),
//                               Flexible(
//                                 child: Text(
//                                   _sw < 360
//                                       ? "Interested!"
//                                       : "Yes, I'm Interested!",
//                                   style: GoogleFonts.poppins(
//                                     fontSize: 13 * _fs,
//                                     fontWeight: FontWeight.w600,
//                                     color: Colors.white,
//                                   ),
//                                   overflow: TextOverflow.ellipsis,
//                                 ),
//                               ),
//                             ],
//                           ),
//                   ),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ],
//     );
//   }

//   Widget _buildAlreadyRespondedUI(NearbyDriver driver, bool interested) {
//     return Container(
//       padding: EdgeInsets.all(_sw < 360 ? 10 : 14),
//       decoration: BoxDecoration(
//         color: interested
//             ? Colors.green.withOpacity(0.08)
//             : Colors.grey.withOpacity(0.08),
//         borderRadius: BorderRadius.circular(14),
//         border: Border.all(
//           color: interested
//               ? Colors.green.withOpacity(0.3)
//               : Colors.grey.withOpacity(0.2),
//         ),
//       ),
//       child: Row(
//         children: [
//           Icon(
//             interested ? Icons.check_circle_rounded : Icons.cancel_rounded,
//             color: interested ? Colors.green : Colors.grey,
//             size: 22,
//           ),
//           const SizedBox(width: 10),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   interested ? 'Response Sent ✅' : 'You declined',
//                   style: GoogleFonts.poppins(
//                     fontSize: 13 * _fs,
//                     fontWeight: FontWeight.w600,
//                     color: interested ? Colors.green : Colors.grey,
//                   ),
//                 ),
//                 Text(
//                   interested
//                       ? "Driver knows you're interested!"
//                       : 'Changed your mind? Tap to respond again.',
//                   style: GoogleFonts.poppins(
//                     fontSize: 11 * _fs,
//                     color: AppColors.textMuted,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           if (!interested)
//             GestureDetector(
//               onTap: () =>
//                   setState(() => _responseStatus.remove(driver.routeId)),
//               child: Container(
//                 padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
//                 decoration: BoxDecoration(
//                   color: AppColors.accent.withOpacity(0.1),
//                   borderRadius: BorderRadius.circular(10),
//                 ),
//                 child: Text(
//                   'Change',
//                   style: GoogleFonts.poppins(
//                     fontSize: 11 * _fs,
//                     color: AppColors.accent,
//                   ),
//                 ),
//               ),
//             ),
//         ],
//       ),
//     );
//   }

//   void _showTimePickerDialog(NearbyDriver driver) {
//     String? selectedTime;
//     final times = [
//       'Right now!',
//       'In 5 minutes',
//       'In 10 minutes',
//       'In 15 minutes',
//     ];

//     showModalBottomSheet(
//       context: context,
//       backgroundColor: Colors.transparent,
//       isScrollControlled: true,
//       builder: (ctx) => SafeArea(
//         child: StatefulBuilder(
//           builder: (ctx, setModalState) => Container(
//             padding: EdgeInsets.fromLTRB(
//               _hPad,
//               20,
//               _hPad,
//               MediaQuery.of(ctx).viewInsets.bottom + 16,
//             ),
//             decoration: BoxDecoration(
//               color: const Color(0xFF0D1824),
//               borderRadius: const BorderRadius.vertical(
//                 top: Radius.circular(28),
//               ),
//               border: Border.all(color: AppColors.border),
//             ),
//             child: Column(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 Container(
//                   width: 40,
//                   height: 4,
//                   margin: const EdgeInsets.only(bottom: 18),
//                   decoration: BoxDecoration(
//                     color: AppColors.border,
//                     borderRadius: BorderRadius.circular(2),
//                   ),
//                 ),
//                 Row(
//                   children: [
//                     const Text('🕐', style: TextStyle(fontSize: 20)),
//                     const SizedBox(width: 10),
//                     Text(
//                       'When are you ready?',
//                       style: GoogleFonts.poppins(
//                         fontSize: 15 * _fs,
//                         fontWeight: FontWeight.w700,
//                         color: AppColors.textPrimary,
//                       ),
//                     ),
//                   ],
//                 ),
//                 const SizedBox(height: 16),
//                 ...times.map(
//                   (t) => GestureDetector(
//                     onTap: () => setModalState(() => selectedTime = t),
//                     child: AnimatedContainer(
//                       duration: const Duration(milliseconds: 200),
//                       margin: const EdgeInsets.only(bottom: 10),
//                       padding: EdgeInsets.symmetric(
//                         horizontal: _sw < 360 ? 12 : 16,
//                         vertical: _sw < 360 ? 12 : 14,
//                       ),
//                       decoration: BoxDecoration(
//                         color: selectedTime == t
//                             ? AppColors.accent.withOpacity(0.15)
//                             : AppColors.card,
//                         borderRadius: BorderRadius.circular(14),
//                         border: Border.all(
//                           color: selectedTime == t
//                               ? AppColors.accent.withOpacity(0.5)
//                               : AppColors.border,
//                         ),
//                       ),
//                       child: Row(
//                         children: [
//                           Icon(
//                             selectedTime == t
//                                 ? Icons.check_circle_rounded
//                                 : Icons.radio_button_unchecked_rounded,
//                             color: selectedTime == t
//                                 ? AppColors.accent
//                                 : AppColors.textMuted,
//                             size: 20,
//                           ),
//                           const SizedBox(width: 12),
//                           Text(
//                             t,
//                             style: GoogleFonts.poppins(
//                               fontSize: 13 * _fs,
//                               color: selectedTime == t
//                                   ? AppColors.textPrimary
//                                   : AppColors.textMuted,
//                               fontWeight: selectedTime == t
//                                   ? FontWeight.w600
//                                   : FontWeight.w400,
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ),
//                 ),
//                 const SizedBox(height: 10),
//                 SizedBox(
//                   width: double.infinity,
//                   height: _sw < 360 ? 48 : 54,
//                   child: DecoratedBox(
//                     decoration: BoxDecoration(
//                       gradient: const LinearGradient(
//                         colors: [AppColors.accent, AppColors.blue],
//                       ),
//                       borderRadius: BorderRadius.circular(16),
//                     ),
//                     child: ElevatedButton(
//                       onPressed: () {
//                         Navigator.pop(ctx);
//                         _submitResponse(
//                           driver,
//                           true,
//                           time: selectedTime ?? 'Right now!',
//                         );
//                       },
//                       style: ElevatedButton.styleFrom(
//                         backgroundColor: Colors.transparent,
//                         shadowColor: Colors.transparent,
//                         shape: RoundedRectangleBorder(
//                           borderRadius: BorderRadius.circular(16),
//                         ),
//                       ),
//                       child: Text(
//                         "Confirm — I'm Interested!",
//                         style: GoogleFonts.poppins(
//                           fontSize: 14 * _fs,
//                           fontWeight: FontWeight.w600,
//                           color: Colors.white,
//                         ),
//                       ),
//                     ),
//                   ),
//                 ),
//                 const SizedBox(height: 4),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildDriverCard() {
//     return Container(
//       width: double.infinity,
//       padding: EdgeInsets.all(_sw < 360 ? 14 : 20),
//       decoration: BoxDecoration(
//         color: AppColors.card,
//         borderRadius: BorderRadius.circular(_cardRadius),
//         border: Border.all(color: AppColors.border),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.4),
//             blurRadius: 40,
//             offset: const Offset(0, 20),
//           ),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               Container(
//                 padding: const EdgeInsets.all(8),
//                 decoration: BoxDecoration(
//                   color: AppColors.textMuted.withOpacity(0.1),
//                   borderRadius: BorderRadius.circular(12),
//                 ),
//                 child: const Icon(
//                   Icons.local_shipping_rounded,
//                   color: AppColors.textMuted,
//                   size: 20,
//                 ),
//               ),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       'No driver nearby right now',
//                       style: GoogleFonts.poppins(
//                         fontSize: 14 * _fs,
//                         fontWeight: FontWeight.w600,
//                         color: AppColors.textPrimary,
//                       ),
//                     ),
//                     Text(
//                       _locationGranted
//                           ? "You'll be notified when a driver is within 100 meters"
//                           : 'Enable location to see nearby drivers',
//                       style: GoogleFonts.poppins(
//                         fontSize: 11 * _fs,
//                         color: AppColors.textMuted,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 14),
//           if (!_locationGranted)
//             GestureDetector(
//               onTap: _requestLocation,
//               child: Container(
//                 width: double.infinity,
//                 padding: const EdgeInsets.all(14),
//                 decoration: BoxDecoration(
//                   color: AppColors.accent.withOpacity(0.08),
//                   borderRadius: BorderRadius.circular(14),
//                   border: Border.all(color: AppColors.accent.withOpacity(0.3)),
//                 ),
//                 child: Row(
//                   children: [
//                     const Icon(
//                       Icons.location_on_rounded,
//                       color: AppColors.accent,
//                       size: 18,
//                     ),
//                     const SizedBox(width: 10),
//                     Expanded(
//                       child: Text(
//                         'Tap to enable location — so we can show you nearby drivers',
//                         style: GoogleFonts.poppins(
//                           fontSize: 12 * _fs,
//                           color: AppColors.accent,
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             )
//           else
//             Container(
//               padding: const EdgeInsets.all(12),
//               decoration: BoxDecoration(
//                 color: Colors.black.withOpacity(0.2),
//                 borderRadius: BorderRadius.circular(14),
//                 border: Border.all(color: AppColors.border),
//               ),
//               child: Row(
//                 children: [
//                   Container(
//                     width: 8,
//                     height: 8,
//                     decoration: BoxDecoration(
//                       color: AppColors.textMuted.withOpacity(0.5),
//                       shape: BoxShape.circle,
//                     ),
//                   ),
//                   const SizedBox(width: 10),
//                   Expanded(
//                     child: Text(
//                       'Watching for drivers in your area...',
//                       style: GoogleFonts.poppins(
//                         fontSize: 12 * _fs,
//                         color: AppColors.textMuted,
//                       ),
//                     ),
//                   ),
//                   GestureDetector(
//                     onTap: _checkNearbyDrivers,
//                     child: const Icon(
//                       Icons.refresh_rounded,
//                       size: 16,
//                       color: AppColors.textMuted,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//         ],
//       ),
//     );
//   }

//   Widget _buildEventCard() {
//     return Container(
//       width: double.infinity,
//       padding: EdgeInsets.all(_sw < 360 ? 14 : 20),
//       decoration: BoxDecoration(
//         color: AppColors.card,
//         borderRadius: BorderRadius.circular(_cardRadius),
//         border: Border.all(color: AppColors.border),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.4),
//             blurRadius: 40,
//             offset: const Offset(0, 20),
//           ),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               Container(
//                 padding: const EdgeInsets.all(10),
//                 decoration: BoxDecoration(
//                   color: AppColors.blue.withOpacity(0.1),
//                   borderRadius: BorderRadius.circular(14),
//                 ),
//                 child: const Icon(
//                   Icons.event_available_rounded,
//                   color: AppColors.blue,
//                   size: 22,
//                 ),
//               ),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       'Book for an Event',
//                       style: GoogleFonts.poppins(
//                         fontSize: 15 * _fs,
//                         fontWeight: FontWeight.w600,
//                         color: AppColors.textPrimary,
//                       ),
//                     ),
//                     Text(
//                       'Wedding, corporate, or party',
//                       style: GoogleFonts.poppins(
//                         fontSize: 11 * _fs,
//                         color: AppColors.textMuted,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ],
//           ),
//           SizedBox(height: _sw < 360 ? 14 : 18),
//           Container(
//             padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
//             decoration: BoxDecoration(
//               color: Colors.black.withOpacity(0.2),
//               borderRadius: BorderRadius.circular(14),
//               border: Border.all(color: AppColors.border),
//             ),
//             child: Row(
//               children: [
//                 const Icon(
//                   Icons.calendar_today_rounded,
//                   color: AppColors.accent,
//                   size: 17,
//                 ),
//                 const SizedBox(width: 10),
//                 Expanded(
//                   child: Text(
//                     'Select Event Date',
//                     style: GoogleFonts.poppins(
//                       fontSize: 13 * _fs,
//                       color: AppColors.textMuted,
//                     ),
//                   ),
//                 ),
//                 const Icon(
//                   Icons.arrow_forward_ios_rounded,
//                   color: AppColors.textMuted,
//                   size: 13,
//                 ),
//               ],
//             ),
//           ),
//           SizedBox(height: _sw < 360 ? 12 : 16),
//           SizedBox(
//             width: double.infinity,
//             height: _sw < 360 ? 48 : 54,
//             child: DecoratedBox(
//               decoration: BoxDecoration(
//                 gradient: const LinearGradient(
//                   colors: [AppColors.accent, AppColors.blue],
//                 ),
//                 borderRadius: BorderRadius.circular(16),
//               ),
//               child: ElevatedButton(
//                 onPressed: () {},
//                 style: ElevatedButton.styleFrom(
//                   backgroundColor: Colors.transparent,
//                   shadowColor: Colors.transparent,
//                   shape: RoundedRectangleBorder(
//                     borderRadius: BorderRadius.circular(16),
//                   ),
//                 ),
//                 child: Row(
//                   mainAxisAlignment: MainAxisAlignment.center,
//                   children: [
//                     Text(
//                       'Book Event Package',
//                       style: GoogleFonts.poppins(
//                         fontSize: 15 * _fs,
//                         fontWeight: FontWeight.w600,
//                         color: Colors.white,
//                       ),
//                     ),
//                     const SizedBox(width: 8),
//                     const Icon(
//                       Icons.event_rounded,
//                       color: Colors.white,
//                       size: 17,
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildTodayOrders() {
//     final uid = FirebaseAuth.instance.currentUser?.uid;
//     if (uid == null) return const SizedBox.shrink();

//     final now = DateTime.now();
//     final startOfDay = Timestamp.fromDate(
//       DateTime(now.year, now.month, now.day),
//     );
//     final endOfDay = Timestamp.fromDate(
//       DateTime(now.year, now.month, now.day, 23, 59, 59),
//     );

//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Padding(
//           padding: const EdgeInsets.only(left: 4, bottom: 14),
//           child: Row(
//             mainAxisAlignment: MainAxisAlignment.spaceBetween,
//             children: [
//               Text(
//                 "Today's Orders",
//                 style: GoogleFonts.poppins(
//                   fontSize: 15 * _fs,
//                   fontWeight: FontWeight.w600,
//                   color: AppColors.textPrimary,
//                 ),
//               ),
//               GestureDetector(
//                 onTap: () => Navigator.push(
//                   context,
//                   MaterialPageRoute(builder: (_) => const OrdersScreen()),
//                 ),
//                 child: Container(
//                   padding: const EdgeInsets.symmetric(
//                     horizontal: 12,
//                     vertical: 6,
//                   ),
//                   decoration: BoxDecoration(
//                     color: AppColors.accent.withOpacity(0.1),
//                     borderRadius: BorderRadius.circular(20),
//                     border: Border.all(
//                       color: AppColors.accent.withOpacity(0.3),
//                     ),
//                   ),
//                   child: Text(
//                     'See All →',
//                     style: GoogleFonts.poppins(
//                       fontSize: 11 * _fs,
//                       color: AppColors.accent,
//                       fontWeight: FontWeight.w600,
//                     ),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//         StreamBuilder<QuerySnapshot>(
//           stream: FirebaseFirestore.instance
//               .collection('eventBookings')
//               .where('userId', isEqualTo: uid)
//               .where('createdAt', isGreaterThanOrEqualTo: startOfDay)
//               .where('createdAt', isLessThanOrEqualTo: endOfDay)
//               .snapshots(),
//           builder: (context, snapshot) {
//             if (snapshot.connectionState == ConnectionState.waiting) {
//               return Container(
//                 height: 90,
//                 decoration: BoxDecoration(
//                   color: AppColors.card,
//                   borderRadius: BorderRadius.circular(_cardRadius),
//                   border: Border.all(color: AppColors.border),
//                 ),
//                 child: const Center(
//                   child: CircularProgressIndicator(
//                     color: AppColors.accent,
//                     strokeWidth: 2,
//                   ),
//                 ),
//               );
//             }

//             if (snapshot.hasError) {
//               return Container(
//                 padding: EdgeInsets.all(_sw < 360 ? 14 : 18),
//                 decoration: BoxDecoration(
//                   color: AppColors.card,
//                   borderRadius: BorderRadius.circular(_cardRadius),
//                   border: Border.all(color: AppColors.border),
//                 ),
//                 child: Row(
//                   children: [
//                     const Icon(
//                       Icons.error_outline_rounded,
//                       color: Colors.red,
//                       size: 18,
//                     ),
//                     const SizedBox(width: 10),
//                     Text(
//                       'No orders for today',
//                       style: GoogleFonts.poppins(
//                         fontSize: 12 * _fs,
//                         color: AppColors.textMuted,
//                       ),
//                     ),
//                   ],
//                 ),
//               );
//             }

//             final docs = snapshot.data?.docs ?? [];

//             docs.sort((a, b) {
//               final aData = a.data() as Map<String, dynamic>;
//               final bData = b.data() as Map<String, dynamic>;
//               final aTime = aData['createdAt'] as Timestamp?;
//               final bTime = bData['createdAt'] as Timestamp?;
//               if (aTime == null || bTime == null) return 0;
//               return bTime.compareTo(aTime);
//             });

//             if (docs.isEmpty) {
//               return Container(
//                 width: double.infinity,
//                 padding: EdgeInsets.symmetric(
//                   vertical: _sw < 360 ? 24 : 30,
//                   horizontal: 20,
//                 ),
//                 decoration: BoxDecoration(
//                   color: AppColors.card,
//                   borderRadius: BorderRadius.circular(_cardRadius),
//                   border: Border.all(color: AppColors.border),
//                 ),
//                 child: Column(
//                   children: [
//                     const Text('📋', style: TextStyle(fontSize: 30)),
//                     const SizedBox(height: 10),
//                     Text(
//                       'Aaj koi order nahi',
//                       style: GoogleFonts.poppins(
//                         fontSize: 13 * _fs,
//                         fontWeight: FontWeight.w600,
//                         color: AppColors.textPrimary,
//                       ),
//                     ),
//                     const SizedBox(height: 4),
//                     Text(
//                       'Upar se event book karo',
//                       style: GoogleFonts.poppins(
//                         fontSize: 11 * _fs,
//                         color: AppColors.textMuted,
//                       ),
//                     ),
//                   ],
//                 ),
//               );
//             }

//             return Column(
//               children: docs.asMap().entries.map((entry) {
//                 final data = entry.value.data() as Map<String, dynamic>;
//                 final rawStatus = (data['status'] ?? 'pending')
//                     .toString()
//                     .trim()
//                     .toLowerCase();
//                 final eventType = data['eventType'] ?? 'Event';
//                 final adminQuote = data['adminQuote'] != null
//                     ? (data['adminQuote'] as num).toDouble()
//                     : null;
//                 final guestCount = data['numberOfPeople'] ?? 0;

//                 String locationStr = '';
//                 if (data['location'] is Map) {
//                   locationStr = (data['location'] as Map)['address'] ?? '';
//                 } else {
//                   locationStr = data['location']?.toString() ?? '';
//                 }

//                 final statusColor = _orderStatusColor(rawStatus);
//                 final statusLabel = _orderStatusLabel(rawStatus);
//                 final statusIcon = _orderStatusIcon(rawStatus);
//                 final emoji = _eventEmoji(eventType);

//                 return GestureDetector(
//                   onTap: () => Navigator.push(
//                     context,
//                     MaterialPageRoute(builder: (_) => const OrdersScreen()),
//                   ),
//                   child: Container(
//                     margin: const EdgeInsets.only(bottom: 12),
//                     padding: EdgeInsets.all(_sw < 360 ? 12 : 16),
//                     decoration: BoxDecoration(
//                       color: AppColors.card,
//                       borderRadius: BorderRadius.circular(_cardRadius),
//                       border: Border.all(
//                         color: rawStatus == 'approved'
//                             ? AppColors.accent.withOpacity(0.5)
//                             : AppColors.border,
//                         width: rawStatus == 'approved' ? 1.5 : 1.0,
//                       ),
//                       boxShadow: [
//                         BoxShadow(
//                           color: rawStatus == 'approved'
//                               ? AppColors.accent.withOpacity(0.10)
//                               : Colors.black.withOpacity(0.3),
//                           blurRadius: 20,
//                           offset: const Offset(0, 6),
//                         ),
//                       ],
//                     ),
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Row(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Container(
//                               width: _sw < 360 ? 40 : 46,
//                               height: _sw < 360 ? 40 : 46,
//                               decoration: BoxDecoration(
//                                 color: statusColor.withOpacity(0.12),
//                                 borderRadius: BorderRadius.circular(12),
//                               ),
//                               child: Center(
//                                 child: Text(
//                                   emoji,
//                                   style: TextStyle(
//                                     fontSize: _sw < 360 ? 18 : 22,
//                                   ),
//                                 ),
//                               ),
//                             ),
//                             const SizedBox(width: 12),
//                             Expanded(
//                               child: Column(
//                                 crossAxisAlignment: CrossAxisAlignment.start,
//                                 children: [
//                                   Text(
//                                     eventType,
//                                     style: GoogleFonts.poppins(
//                                       fontSize: 14 * _fs,
//                                       fontWeight: FontWeight.w700,
//                                       color: AppColors.textPrimary,
//                                     ),
//                                     overflow: TextOverflow.ellipsis,
//                                   ),
//                                   const SizedBox(height: 3),
//                                   Row(
//                                     children: [
//                                       const Icon(
//                                         Icons.people_rounded,
//                                         size: 12,
//                                         color: AppColors.textMuted,
//                                       ),
//                                       const SizedBox(width: 4),
//                                       Text(
//                                         '$guestCount guests',
//                                         style: GoogleFonts.poppins(
//                                           fontSize: 11 * _fs,
//                                           color: AppColors.textMuted,
//                                         ),
//                                       ),
//                                     ],
//                                   ),
//                                 ],
//                               ),
//                             ),
//                             Container(
//                               padding: const EdgeInsets.symmetric(
//                                 horizontal: 8,
//                                 vertical: 4,
//                               ),
//                               decoration: BoxDecoration(
//                                 color: statusColor.withOpacity(0.12),
//                                 borderRadius: BorderRadius.circular(20),
//                                 border: Border.all(
//                                   color: statusColor.withOpacity(0.3),
//                                 ),
//                               ),
//                               child: Row(
//                                 mainAxisSize: MainAxisSize.min,
//                                 children: [
//                                   Icon(
//                                     statusIcon,
//                                     size: 11,
//                                     color: statusColor,
//                                   ),
//                                   const SizedBox(width: 4),
//                                   Text(
//                                     statusLabel,
//                                     style: GoogleFonts.poppins(
//                                       fontSize: 10 * _fs,
//                                       fontWeight: FontWeight.w600,
//                                       color: statusColor,
//                                     ),
//                                   ),
//                                 ],
//                               ),
//                             ),
//                           ],
//                         ),
//                         if (locationStr.isNotEmpty) ...[
//                           const SizedBox(height: 10),
//                           Container(
//                             padding: const EdgeInsets.symmetric(
//                               horizontal: 10,
//                               vertical: 7,
//                             ),
//                             decoration: BoxDecoration(
//                               color: Colors.black.withOpacity(0.2),
//                               borderRadius: BorderRadius.circular(10),
//                               border: Border.all(color: AppColors.border),
//                             ),
//                             child: Row(
//                               children: [
//                                 const Icon(
//                                   Icons.location_on_rounded,
//                                   size: 13,
//                                   color: Colors.green,
//                                 ),
//                                 const SizedBox(width: 6),
//                                 Expanded(
//                                   child: Text(
//                                     locationStr,
//                                     style: GoogleFonts.poppins(
//                                       fontSize: 11 * _fs,
//                                       color: AppColors.textMuted,
//                                     ),
//                                     maxLines: 1,
//                                     overflow: TextOverflow.ellipsis,
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ),
//                         ],
//                         if (rawStatus == 'approved' && adminQuote != null) ...[
//                           const SizedBox(height: 10),
//                           Container(
//                             padding: const EdgeInsets.symmetric(
//                               horizontal: 12,
//                               vertical: 10,
//                             ),
//                             decoration: BoxDecoration(
//                               gradient: LinearGradient(
//                                 colors: [
//                                   AppColors.accent.withOpacity(0.15),
//                                   AppColors.blue.withOpacity(0.08),
//                                 ],
//                               ),
//                               borderRadius: BorderRadius.circular(12),
//                               border: Border.all(
//                                 color: AppColors.accent.withOpacity(0.4),
//                               ),
//                             ),
//                             child: Row(
//                               children: [
//                                 const Icon(
//                                   Icons.verified_rounded,
//                                   color: AppColors.accent,
//                                   size: 16,
//                                 ),
//                                 const SizedBox(width: 8),
//                                 Text(
//                                   'Admin ka quote:',
//                                   style: GoogleFonts.poppins(
//                                     fontSize: 11 * _fs,
//                                     color: AppColors.textMuted,
//                                   ),
//                                 ),
//                                 const SizedBox(width: 6),
//                                 Text(
//                                   '£${adminQuote.toStringAsFixed(0)}',
//                                   style: GoogleFonts.poppins(
//                                     fontSize: 14 * _fs,
//                                     fontWeight: FontWeight.w800,
//                                     color: AppColors.accent,
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ),
//                         ] else if (rawStatus == 'approved' &&
//                             adminQuote == null) ...[
//                           const SizedBox(height: 10),
//                           Container(
//                             padding: const EdgeInsets.symmetric(
//                               horizontal: 12,
//                               vertical: 8,
//                             ),
//                             decoration: BoxDecoration(
//                               color: AppColors.accent.withOpacity(0.08),
//                               borderRadius: BorderRadius.circular(12),
//                               border: Border.all(
//                                 color: AppColors.accent.withOpacity(0.3),
//                               ),
//                             ),
//                             child: Row(
//                               children: [
//                                 const Icon(
//                                   Icons.verified_rounded,
//                                   color: AppColors.accent,
//                                   size: 14,
//                                 ),
//                                 const SizedBox(width: 6),
//                                 Text(
//                                   'Approved! Quote jald aayega',
//                                   style: GoogleFonts.poppins(
//                                     fontSize: 11 * _fs,
//                                     color: AppColors.accent,
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ),
//                         ] else if (rawStatus == 'pending') ...[
//                           const SizedBox(height: 10),
//                           Container(
//                             padding: const EdgeInsets.symmetric(
//                               horizontal: 12,
//                               vertical: 8,
//                             ),
//                             decoration: BoxDecoration(
//                               color: Colors.orange.withOpacity(0.08),
//                               borderRadius: BorderRadius.circular(12),
//                               border: Border.all(
//                                 color: Colors.orange.withOpacity(0.25),
//                               ),
//                             ),
//                             child: Row(
//                               children: [
//                                 const Icon(
//                                   Icons.hourglass_empty_rounded,
//                                   color: Colors.orange,
//                                   size: 14,
//                                 ),
//                                 const SizedBox(width: 6),
//                                 Text(
//                                   'Quote ka intezaar hai...',
//                                   style: GoogleFonts.poppins(
//                                     fontSize: 11 * _fs,
//                                     color: Colors.orange,
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ),
//                         ],
//                         const SizedBox(height: 8),
//                         Row(
//                           mainAxisAlignment: MainAxisAlignment.center,
//                           children: [
//                             Icon(
//                               Icons.touch_app_rounded,
//                               size: 11,
//                               color: AppColors.textMuted.withOpacity(0.4),
//                             ),
//                             const SizedBox(width: 4),
//                             Text(
//                               'Full details ke liye tap karo',
//                               style: GoogleFonts.poppins(
//                                 fontSize: 10 * _fs,
//                                 color: AppColors.textMuted.withOpacity(0.4),
//                               ),
//                             ),
//                           ],
//                         ),
//                       ],
//                     ),
//                   ),
//                 );
//               }).toList(),
//             );
//           },
//         ),
//       ],
//     );
//   }

//   Color _orderStatusColor(String status) {
//     switch (status) {
//       case 'pending':
//         return Colors.orange;
//       case 'approved':
//         return AppColors.accent;
//       case 'completed':
//         return Colors.green;
//       case 'cancelled':
//         return Colors.red;
//       default:
//         return AppColors.textMuted;
//     }
//   }

//   IconData _orderStatusIcon(String status) {
//     switch (status) {
//       case 'pending':
//         return Icons.hourglass_empty_rounded;
//       case 'approved':
//         return Icons.verified_rounded;
//       case 'completed':
//         return Icons.check_circle_rounded;
//       case 'cancelled':
//         return Icons.cancel_rounded;
//       default:
//         return Icons.circle_outlined;
//     }
//   }

//   String _orderStatusLabel(String status) {
//     switch (status) {
//       case 'pending':
//         return 'Pending';
//       case 'approved':
//         return 'Approved';
//       case 'completed':
//         return 'Completed';
//       case 'cancelled':
//         return 'Cancelled';
//       default:
//         return status;
//     }
//   }

//   String _eventEmoji(String eventType) {
//     final t = eventType.toLowerCase();
//     if (t.contains('wedding')) return '💍';
//     if (t.contains('birthday')) return '🎂';
//     if (t.contains('corporate')) return '💼';
//     if (t.contains('conference')) return '🎤';
//     if (t.contains('party')) return '🎉';
//     if (t.contains('graduation')) return '🎓';
//     if (t.contains('anniversary')) return '🥂';
//     return '🎪';
//   }

//   Widget _pulsingDot() {
//     return TweenAnimationBuilder<double>(
//       tween: Tween(begin: 0.5, end: 1.0),
//       duration: const Duration(milliseconds: 900),
//       builder: (_, v, child) => Opacity(
//         opacity: v,
//         child: Container(
//           width: 10,
//           height: 10,
//           decoration: const BoxDecoration(
//             color: Colors.green,
//             shape: BoxShape.circle,
//           ),
//         ),
//       ),
//       onEnd: () => setState(() {}),
//     );
//   }

//   Widget _buildBackgroundGlow({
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
// import 'dart:async';
// import 'package:flutter/material.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:firebase_messaging/firebase_messaging.dart';
// import 'package:flutter_map/flutter_map.dart';
// import 'package:latlong2/latlong.dart';
// import 'package:geolocator/geolocator.dart';
// import 'package:whippy_bois/auth/notifications.dart';
// import 'package:whippy_bois/customer_app/event_booking.dart';
// import 'package:whippy_bois/customer_app/order_screen.dart';
// import 'package:whippy_bois/utlis/app_theme.dart';

// // ============================================================
// //  CUSTOMER PROXIMITY SERVICE
// // ============================================================

// class NearbyDriver {
//   final String driverId;
//   final String driverName;
//   final String vehicleName;
//   final String vehiclePlate;
//   final LatLng location;
//   final String routeId;
//   final String streetId;
//   final String streetName;
//   final double distanceMeters;

//   NearbyDriver({
//     required this.driverId,
//     required this.driverName,
//     required this.vehicleName,
//     required this.vehiclePlate,
//     required this.location,
//     required this.routeId,
//     required this.streetId,
//     required this.streetName,
//     required this.distanceMeters,
//   });
// }

// class CustomerProximityService {
//   static const double proximityRadiusMeters = 100;
//   static final Distance _dist = const Distance();
//   static final _db = FirebaseFirestore.instance;
//   static final _auth = FirebaseAuth.instance;

//   static Future<List<NearbyDriver>> getNearbyDrivers(LatLng customerPos) async {
//     try {
//       debugPrint('🔍 getNearbyDrivers chal raha hai: ${customerPos.latitude}, ${customerPos.longitude}');

//       final routesSnap = await _db
//           .collection('active_routes')
//           .where('status', isEqualTo: 'active')
//           .get();

//       debugPrint('📋 Active routes mile: ${routesSnap.docs.length}');

//       final List<NearbyDriver> nearby = [];

//       for (final routeDoc in routesSnap.docs) {
//         final data = routeDoc.data();
//         final driverId = data['driverId'] as String? ?? '';

//         debugPrint('🚗 Driver check kar raha hai: $driverId');

//         final driverDoc = await _db.collection('drivers').doc(driverId).get();
//         if (!driverDoc.exists) {
//           debugPrint('❌ Driver doc nahi mila: $driverId');
//           continue;
//         }

//         final driverData = driverDoc.data()!;

//         GeoPoint? gp;
//         if (driverData['currentLocation'] != null) {
//           gp = driverData['currentLocation'] as GeoPoint;
//           debugPrint('✅ currentLocation mila: ${gp.latitude}, ${gp.longitude}');
//         } else if (driverData['location'] != null) {
//           gp = driverData['location'] as GeoPoint;
//           debugPrint('⚠️ currentLocation null, location field use kar raha hai: ${gp.latitude}, ${gp.longitude}');
//         } else {
//           debugPrint('❌ Dono locations null hain driver: $driverId');
//           continue;
//         }

//         final driverPos = LatLng(gp.latitude, gp.longitude);
//         final distM = _dist.as(LengthUnit.Meter, customerPos, driverPos);

//         debugPrint('📏 Distance: ${distM.round()}m (radius: ${proximityRadiusMeters}m)');

//         if (distM <= proximityRadiusMeters) {
//           debugPrint('🎯 Driver proximity mein hai!');
//           nearby.add(
//             NearbyDriver(
//               driverId: driverId,
//               driverName: driverData['name'] ?? data['driverName'] ?? 'Driver',
//               vehicleName: driverData['vehicleType'] ?? 'Delivery Van',
//               vehiclePlate: driverData['vehicleNumber'] ?? driverData['vehiclePlate'] ?? '',
//               location: driverPos,
//               routeId: routeDoc.id,
//               streetId: (data['selectedStreetIds'] as List?)?.isNotEmpty == true
//                   ? (data['selectedStreetIds'] as List).first.toString()
//                   : '',
//               streetName: (data['selectedStreetNames'] as List?)?.isNotEmpty == true
//                   ? (data['selectedStreetNames'] as List).first.toString()
//                   : '',
//               distanceMeters: distM,
//             ),
//           );
//         }
//       }

//       debugPrint('✅ Total nearby drivers: ${nearby.length}');
//       return nearby;
//     } catch (e) {
//       debugPrint('getNearbyDrivers error: $e');
//       return [];
//     }
//   }

//   static Future<Map<String, dynamic>?> getExistingResponse(
//     String routeId,
//   ) async {
//     final uid = _auth.currentUser?.uid;
//     if (uid == null) return null;
//     try {
//       final snap = await _db
//           .collection('route_responses')
//           .where('routeId', isEqualTo: routeId)
//           .where('customerId', isEqualTo: uid)
//           .limit(1)
//           .get();
//       if (snap.docs.isEmpty) return null;
//       return snap.docs.first.data();
//     } catch (_) {
//       return null;
//     }
//   }

//   static Future<void> submitResponse({
//     required String routeId,
//     required String streetId,
//     required String streetName,
//     required String driverName,
//     required bool interested,
//     String? preferredTime,
//   }) async {
//     final uid = _auth.currentUser?.uid;
//     if (uid == null) return;

//     final userDoc = await _db.collection('customers').doc(uid).get();
//     final customerName = userDoc.exists
//         ? (userDoc.data()?['name'] ?? 'Customer')
//         : 'Customer';
//     final area = userDoc.exists ? (userDoc.data()?['area'] ?? '') : '';

//     final existing = await _db
//         .collection('route_responses')
//         .where('routeId', isEqualTo: routeId)
//         .where('customerId', isEqualTo: uid)
//         .limit(1)
//         .get();

//     final responseData = {
//       'routeId': routeId,
//       'customerId': uid,
//       'customerName': customerName,
//       'area': area,
//       'streetId': streetId,
//       'streetName': streetName,
//       'status': interested ? 'interested' : 'not_interested',
//       'preferredTime': preferredTime,
//       'respondedAt': FieldValue.serverTimestamp(),
//       'updatedAt': FieldValue.serverTimestamp(),
//     };

//     if (existing.docs.isNotEmpty) {
//       await existing.docs.first.reference.update(responseData);
//     } else {
//       await _db.collection('route_responses').add(responseData);
//     }
//   }

//   static Future<void> subscribeToStreet(String streetId) async {
//     try {
//       await FirebaseMessaging.instance.subscribeToTopic('street_$streetId');
//       await FirebaseMessaging.instance.subscribeToTopic(
//         'street_${streetId}_proximity',
//       );
//     } catch (e) {
//       debugPrint('Subscribe error: $e');
//     }
//   }

//   static Future<void> subscribeToCustomerStreets() async {
//     final uid = FirebaseAuth.instance.currentUser?.uid;
//     if (uid == null) return;

//     try {
//       final userDoc = await FirebaseFirestore.instance
//           .collection('customers')
//           .doc(uid)
//           .get();

//       if (!userDoc.exists) return;

//       final streetIds = userDoc.data()?['streetIds'] as List? ?? [];
//       for (final streetId in streetIds) {
//         await subscribeToStreet(streetId.toString());
//       }

//       final area = userDoc.data()?['area'] as String? ?? '';
//       if (area.isNotEmpty) {
//         final streetsSnap = await FirebaseFirestore.instance
//             .collection('streets')
//             .where('area', isEqualTo: area)
//             .where('status', isEqualTo: 'active')
//             .get();

//         for (final streetDoc in streetsSnap.docs) {
//           await subscribeToStreet(streetDoc.id);
//         }
//       }
//     } catch (e) {
//       debugPrint('subscribeToCustomerStreets error: $e');
//     }
//   }

//   static double distanceMeters(LatLng a, LatLng b) {
//     return const Distance().as(LengthUnit.Meter, a, b);
//   }
// }

// // ============================================================
// //  HOME SCREEN
// // ============================================================

// class HomeScreen extends StatefulWidget {
//   const HomeScreen({super.key});

//   @override
//   State<HomeScreen> createState() => _HomeScreenState();
// }

// class _HomeScreenState extends State<HomeScreen>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _animController;
//   late Animation<double> _fadeAnim;
//   late Animation<Offset> _slideAnim;

//   final MapController _mapController = MapController();

//   LatLng? _customerPosition;
//   List<NearbyDriver> _nearbyDrivers = [];
//   bool _locationGranted = false;
//   bool _isLoadingLocation = true;
//   bool _showMap = false;

//   bool _showNotificationBanner = false;
//   List<String> _bannerVanItems = [];

//   Map<String, String> _responseStatus = {};
//   bool _isSubmittingResponse = false;

//   StreamSubscription<Position>? _locationSub;
//   Timer? _proximityCheckTimer;

//   String _customerName = 'there';

//   double get _sw => MediaQuery.of(context).size.width;
//   double get _sh => MediaQuery.of(context).size.height;
//   double get _hPad => _sw < 360 ? 14 : (_sw < 480 ? 18 : 20);
//   double get _cardRadius => _sw < 360 ? 16 : 24;
//   double get _fs => _sw < 360 ? 0.88 : 1.0;

//   @override
//   void initState() {
//     super.initState();
//     _animController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 800),
//     );
//     _fadeAnim = Tween<double>(
//       begin: 0,
//       end: 1,
//     ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
//     _slideAnim = Tween<Offset>(
//       begin: const Offset(0, 0.3),
//       end: Offset.zero,
//     ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
//     _animController.forward();
//     _initCustomer();
//     _setupFCM();
//   }

//   @override
//   void dispose() {
//     _animController.dispose();
//     _locationSub?.cancel();
//     _proximityCheckTimer?.cancel();
//     super.dispose();
//   }

//   Future<void> _initCustomer() async {
//     await _loadCustomerName();
//     await _requestLocation();
//     await CustomerProximityService.subscribeToCustomerStreets();
//   }

//   Future<void> _loadCustomerName() async {
//     try {
//       final uid = FirebaseAuth.instance.currentUser?.uid;
//       if (uid == null) return;
//       final doc = await FirebaseFirestore.instance
//           .collection('customers')
//           .doc(uid)
//           .get();
//       if (doc.exists && mounted) {
//         setState(
//           () =>
//               _customerName = doc.data()?['name']?.split(' ').first ?? 'there',
//         );
//       }
//     } catch (_) {}
//   }

//   Future<void> _requestLocation() async {
//     bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
//     if (!serviceEnabled) {
//       if (mounted) setState(() => _isLoadingLocation = false);
//       return;
//     }

//     LocationPermission perm = await Geolocator.checkPermission();
//     if (perm == LocationPermission.denied) {
//       perm = await Geolocator.requestPermission();
//     }

//     if (perm == LocationPermission.deniedForever ||
//         perm == LocationPermission.denied) {
//       if (mounted) setState(() => _isLoadingLocation = false);
//       return;
//     }

//     if (mounted) setState(() => _locationGranted = true);

//     final pos = await Geolocator.getCurrentPosition(
//       desiredAccuracy: LocationAccuracy.high,
//     );
//     if (mounted) {
//       setState(() {
//         _customerPosition = LatLng(pos.latitude, pos.longitude);
//         _isLoadingLocation = false;
//       });
//       _checkNearbyDrivers();
//     }

//     _locationSub =
//         Geolocator.getPositionStream(
//           locationSettings: const LocationSettings(
//             accuracy: LocationAccuracy.high,
//             distanceFilter: 20,
//           ),
//         ).listen((p) {
//           if (!mounted) return;
//           setState(() => _customerPosition = LatLng(p.latitude, p.longitude));
//         });

//     _proximityCheckTimer = Timer.periodic(
//       const Duration(seconds: 15),
//       (_) => _checkNearbyDrivers(),
//     );
//   }

//   Future<void> _checkNearbyDrivers() async {
//     if (_customerPosition == null) {
//       debugPrint('❌ _checkNearbyDrivers: customer position null');
//       return;
//     }

//     debugPrint('🔍 Checking nearby drivers...');
//     final drivers = await CustomerProximityService.getNearbyDrivers(
//       _customerPosition!,
//     );
//     if (!mounted) return;
//     setState(() => _nearbyDrivers = drivers);

//     for (final d in drivers) {
//       final existing = await CustomerProximityService.getExistingResponse(
//         d.routeId,
//       );
//       if (existing != null && mounted) {
//         setState(
//           () =>
//               _responseStatus[d.routeId] = existing['status'] as String? ?? '',
//         );
//       }
//     }
//   }

//   void _setupFCM() {
//     FirebaseMessaging.onMessage.listen((message) {
//       final data = message.data;
//       if (data['type'] == 'proximity_notification' ||
//           data['type'] == 'driver_notification') {
//         _checkNearbyDrivers();
//         final vanItemsRaw = data['vanItems'] as String? ?? '';
//         final vanItems = vanItemsRaw.isNotEmpty
//             ? vanItemsRaw.split(',').where((s) => s.isNotEmpty).toList()
//             : <String>[];

//         if (mounted) {
//           setState(() {
//             _showNotificationBanner = true;
//             _bannerVanItems = vanItems;
//           });
//           Future.delayed(
//             const Duration(seconds: 8),
//             () => mounted
//                 ? setState(() => _showNotificationBanner = false)
//                 : null,
//           );
//         }
//       }
//     });

//     FirebaseMessaging.onMessageOpenedApp.listen((message) {
//       if (message.data['type'] != null) _checkNearbyDrivers();
//     });

//     FirebaseMessaging.instance.getInitialMessage().then((message) {
//       if (message != null && message.data['type'] != null) {
//         _checkNearbyDrivers();
//       }
//     });
//   }

//   Future<void> _submitResponse(
//     NearbyDriver driver,
//     bool interested, {
//     String? time,
//   }) async {
//     setState(() => _isSubmittingResponse = true);
//     try {
//       await CustomerProximityService.submitResponse(
//         routeId: driver.routeId,
//         streetId: driver.streetId,
//         streetName: driver.streetName,
//         driverName: driver.driverName,
//         interested: interested,
//         preferredTime: time,
//       );
//       if (mounted) {
//         setState(() {
//           _responseStatus[driver.routeId] = interested
//               ? 'interested'
//               : 'not_interested';
//           _isSubmittingResponse = false;
//         });
//         _showSnack(
//           interested
//               ? '✅ Great! Driver has been notified.'
//               : '👍 Response recorded.',
//         );
//       }
//     } catch (e) {
//       if (mounted) {
//         setState(() => _isSubmittingResponse = false);
//         _showSnack('Failed to submit response', isError: true);
//       }
//     }
//   }

//   void _showSnack(String msg, {bool isError = false}) {
//     if (!mounted) return;
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Text(msg, style: GoogleFonts.poppins(fontSize: 13 * _fs)),
//         backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
//         behavior: SnackBarBehavior.floating,
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//         margin: EdgeInsets.all(_hPad),
//       ),
//     );
//   }

//   String _formatDistance(double meters) {
//     if (meters < 100) return 'RIGHT OUTSIDE!';
//     return '${meters.round()}m away';
//   }

//   // ✅ FIX: BookEventScreen pe navigate karne ka helper
//   void _goToBookEvent() {
//     Navigator.push(
//       context,
//       MaterialPageRoute(builder: (_) => const EventBookingScreen()),
//     );
//   }

//   // ============================================================
//   //  BUILD
//   // ============================================================

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: const Color(0xFF0D1824),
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
//             _buildBackgroundGlow(
//               top: -120,
//               left: -120,
//               color: AppColors.accent.withOpacity(0.12),
//               size: _sw * 0.85,
//             ),
//             _buildBackgroundGlow(
//               bottom: -100,
//               right: -100,
//               color: AppColors.blue.withOpacity(0.08),
//               size: _sw * 0.75,
//             ),
//             SafeArea(
//               child: FadeTransition(
//                 opacity: _fadeAnim,
//                 child: SlideTransition(
//                   position: _slideAnim,
//                   child: SingleChildScrollView(
//                     physics: const BouncingScrollPhysics(),
//                     padding: EdgeInsets.symmetric(horizontal: _hPad),
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         SizedBox(height: _sh * 0.02),
//                         _buildHeader(),
//                         SizedBox(height: _sh * 0.018),
//                         if (_showNotificationBanner) _buildNotificationBanner(),
//                         if (_nearbyDrivers.isNotEmpty) ...[
//                           SizedBox(height: _sh * 0.008),
//                           _buildNearbyDriverSection(),
//                         ] else ...[
//                           SizedBox(height: _sh * 0.008),
//                           _buildDriverCard(),
//                         ],
//                         SizedBox(height: _sh * 0.025),
//                         _buildEventCard(),
//                         SizedBox(height: _sh * 0.025),
//                         _buildTodayOrders(),
//                         SizedBox(height: _sh * 0.04),
//                       ],
//                     ),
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
//     return Row(
//       mainAxisAlignment: MainAxisAlignment.spaceBetween,
//       children: [
//         Expanded(
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text(
//                 'Welcome Back,',
//                 style: GoogleFonts.poppins(
//                   fontSize: 13 * _fs,
//                   color: AppColors.textMuted,
//                 ),
//               ),
//               const SizedBox(height: 3),
//               Text(
//                 '$_customerName!',
//                 style: GoogleFonts.poppins(
//                   fontSize: 20 * _fs,
//                   fontWeight: FontWeight.w700,
//                   color: AppColors.textPrimary,
//                 ),
//                 overflow: TextOverflow.ellipsis,
//               ),
//             ],
//           ),
//         ),
//         const SizedBox(width: 8),
//         Row(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             if (_nearbyDrivers.isNotEmpty)
//               Container(
//                 margin: const EdgeInsets.only(right: 8),
//                 padding: EdgeInsets.symmetric(
//                   horizontal: _sw < 360 ? 7 : 10,
//                   vertical: 5,
//                 ),
//                 decoration: BoxDecoration(
//                   color: Colors.green.withOpacity(0.15),
//                   borderRadius: BorderRadius.circular(20),
//                   border: Border.all(color: Colors.green.withOpacity(0.4)),
//                 ),
//                 child: Row(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     Container(
//                       width: 7,
//                       height: 7,
//                       decoration: const BoxDecoration(
//                         color: Colors.green,
//                         shape: BoxShape.circle,
//                       ),
//                     ),
//                     const SizedBox(width: 4),
//                     Text(
//                       _sw < 360 ? 'Nearby!' : 'Driver Nearby!',
//                       style: GoogleFonts.poppins(
//                         fontSize: 10 * _fs,
//                         color: Colors.green,
//                         fontWeight: FontWeight.w600,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             Container(
//               decoration: BoxDecoration(
//                 color: AppColors.card,
//                 borderRadius: BorderRadius.circular(14),
//                 border: Border.all(color: AppColors.border),
//               ),
//               child: IconButton(
//                 padding: EdgeInsets.all(_sw < 360 ? 6 : 8),
//                 constraints: BoxConstraints(
//                   minWidth: _sw < 360 ? 36 : 44,
//                   minHeight: _sw < 360 ? 36 : 44,
//                 ),
//                 onPressed: () => Navigator.push(
//                   context,
//                   MaterialPageRoute(
//                     builder: (_) => const NotificationsScreen(),
//                   ),
//                 ),
//                 icon: Stack(
//                   clipBehavior: Clip.none,
//                   children: [
//                     Icon(
//                       Icons.notifications_none_rounded,
//                       color: AppColors.textPrimary,
//                       size: _sw < 360 ? 22 : 26,
//                     ),
//                     if (_nearbyDrivers.isNotEmpty)
//                       Positioned(
//                         top: -2,
//                         right: -2,
//                         child: Container(
//                           width: 9,
//                           height: 9,
//                           decoration: const BoxDecoration(
//                             color: Colors.red,
//                             shape: BoxShape.circle,
//                           ),
//                         ),
//                       ),
//                   ],
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ],
//     );
//   }

//   Widget _buildNotificationBanner() {
//     return AnimatedContainer(
//       duration: const Duration(milliseconds: 400),
//       margin: const EdgeInsets.only(bottom: 12),
//       padding: EdgeInsets.all(_sw < 360 ? 10 : 14),
//       decoration: BoxDecoration(
//         gradient: LinearGradient(colors: [
//           Colors.orange.withOpacity(0.2),
//           Colors.amber.withOpacity(0.1),
//         ]),
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(color: Colors.orange.withOpacity(0.5)),
//       ),
//       child: Row(
//         children: [
//           const Text('🚚', style: TextStyle(fontSize: 22)),
//           const SizedBox(width: 10),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   'Driver is in your area!',
//                   style: GoogleFonts.poppins(
//                     fontSize: 13 * _fs,
//                     fontWeight: FontWeight.w600,
//                     color: Colors.orange,
//                   ),
//                 ),
//                 if (_bannerVanItems.isNotEmpty)
//                   Text(
//                     '🛒 ${_bannerVanItems.take(3).join(', ')}',
//                     style: GoogleFonts.poppins(
//                       fontSize: 11 * _fs,
//                       color: AppColors.textPrimary,
//                       fontWeight: FontWeight.w500,
//                     ),
//                   ),
//                 Text(
//                   'Scroll down to respond',
//                   style: GoogleFonts.poppins(
//                     fontSize: 11 * _fs,
//                     color: AppColors.textMuted,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           GestureDetector(
//             onTap: () => setState(() => _showNotificationBanner = false),
//             child: const Icon(
//               Icons.close_rounded,
//               size: 18,
//               color: AppColors.textMuted,
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildNearbyDriverSection() {
//     return Column(
//       children: _nearbyDrivers.map((driver) {
//         final responded = _responseStatus.containsKey(driver.routeId);
//         final status = _responseStatus[driver.routeId] ?? '';
//         final isInterested = status == 'interested';

//         return Container(
//           margin: const EdgeInsets.only(bottom: 16),
//           decoration: BoxDecoration(
//             color: AppColors.card,
//             borderRadius: BorderRadius.circular(_cardRadius),
//             border: Border.all(
//               color: Colors.green.withOpacity(0.4),
//               width: 1.5,
//             ),
//             boxShadow: [
//               BoxShadow(
//                 color: Colors.green.withOpacity(0.12),
//                 blurRadius: 30,
//                 offset: const Offset(0, 10),
//               ),
//             ],
//           ),
//           child: Column(
//             children: [
//               Padding(
//                 padding: EdgeInsets.fromLTRB(
//                   _sw < 360 ? 12 : 16,
//                   _sw < 360 ? 12 : 16,
//                   _sw < 360 ? 12 : 16,
//                   0,
//                 ),
//                 child: Column(
//                   children: [
//                     Row(
//                       children: [
//                         _pulsingDot(),
//                         const SizedBox(width: 8),
//                         Expanded(
//                           child: Text(
//                             'Driver is RIGHT OUTSIDE! 🚚',
//                             style: GoogleFonts.poppins(
//                               fontSize: 14 * _fs,
//                               fontWeight: FontWeight.w700,
//                               color: Colors.green,
//                             ),
//                             overflow: TextOverflow.ellipsis,
//                           ),
//                         ),
//                         const SizedBox(width: 6),
//                         Container(
//                           padding: const EdgeInsets.symmetric(
//                             horizontal: 7,
//                             vertical: 4,
//                           ),
//                           decoration: BoxDecoration(
//                             color: Colors.green.withOpacity(0.15),
//                             borderRadius: BorderRadius.circular(20),
//                           ),
//                           child: Text(
//                             _formatDistance(driver.distanceMeters),
//                             style: GoogleFonts.poppins(
//                               fontSize: 9 * _fs,
//                               color: Colors.green,
//                               fontWeight: FontWeight.w700,
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                     const SizedBox(height: 12),
//                     Row(
//                       children: [
//                         Container(
//                           width: _sw < 360 ? 42 : 50,
//                           height: _sw < 360 ? 42 : 50,
//                           decoration: BoxDecoration(
//                             gradient: const LinearGradient(
//                               colors: [AppColors.accent, AppColors.blue],
//                             ),
//                             borderRadius: BorderRadius.circular(14),
//                           ),
//                           child: Center(
//                             child: Text(
//                               driver.driverName.isNotEmpty
//                                   ? driver.driverName[0].toUpperCase()
//                                   : 'D',
//                               style: TextStyle(
//                                 fontSize: _sw < 360 ? 18.0 : 22.0,
//                                 fontWeight: FontWeight.bold,
//                                 color: Colors.white,
//                               ),
//                             ),
//                           ),
//                         ),
//                         const SizedBox(width: 12),
//                         Expanded(
//                           child: Column(
//                             crossAxisAlignment: CrossAxisAlignment.start,
//                             children: [
//                               Text(
//                                 driver.driverName,
//                                 style: GoogleFonts.poppins(
//                                   fontSize: 15 * _fs,
//                                   fontWeight: FontWeight.w600,
//                                   color: AppColors.textPrimary,
//                                 ),
//                                 overflow: TextOverflow.ellipsis,
//                               ),
//                               const SizedBox(height: 4),
//                               Row(
//                                 children: [
//                                   const Icon(
//                                     Icons.location_on_rounded,
//                                     size: 13,
//                                     color: AppColors.textMuted,
//                                   ),
//                                   const SizedBox(width: 3),
//                                   Expanded(
//                                     child: Text(
//                                       driver.streetName,
//                                       style: GoogleFonts.poppins(
//                                         fontSize: 11 * _fs,
//                                         color: AppColors.textMuted,
//                                       ),
//                                       overflow: TextOverflow.ellipsis,
//                                     ),
//                                   ),
//                                 ],
//                               ),
//                             ],
//                           ),
//                         ),
//                       ],
//                     ),
//                     const SizedBox(height: 10),
//                     Container(
//                       padding: EdgeInsets.symmetric(
//                         horizontal: _sw < 360 ? 10 : 12,
//                         vertical: 8,
//                       ),
//                       decoration: BoxDecoration(
//                         color: Colors.black.withOpacity(0.2),
//                         borderRadius: BorderRadius.circular(12),
//                         border: Border.all(color: AppColors.border),
//                       ),
//                       child: Row(
//                         children: [
//                           const Icon(
//                             Icons.directions_car_rounded,
//                             size: 15,
//                             color: AppColors.accent,
//                           ),
//                           const SizedBox(width: 7),
//                           Expanded(
//                             child: Text(
//                               driver.vehicleName,
//                               style: GoogleFonts.poppins(
//                                 fontSize: 12 * _fs,
//                                 color: AppColors.textPrimary,
//                               ),
//                               overflow: TextOverflow.ellipsis,
//                             ),
//                           ),
//                           Container(
//                             width: 1,
//                             height: 12,
//                             color: AppColors.border,
//                           ),
//                           const SizedBox(width: 10),
//                           Text(
//                             driver.vehiclePlate,
//                             style: GoogleFonts.poppins(
//                               fontSize: 12 * _fs,
//                               fontWeight: FontWeight.w600,
//                               color: AppColors.accent,
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                     const SizedBox(height: 12),
//                   ],
//                 ),
//               ),
//               if (_showMap && _customerPosition != null)
//                 _buildProximityMap(driver),
//               GestureDetector(
//                 onTap: () => setState(() => _showMap = !_showMap),
//                 child: Container(
//                   margin: EdgeInsets.symmetric(horizontal: _hPad - 4),
//                   padding: const EdgeInsets.symmetric(vertical: 10),
//                   decoration: BoxDecoration(
//                     color: AppColors.blue.withOpacity(0.08),
//                     borderRadius: BorderRadius.circular(12),
//                     border: Border.all(color: AppColors.blue.withOpacity(0.2)),
//                   ),
//                   child: Row(
//                     mainAxisAlignment: MainAxisAlignment.center,
//                     children: [
//                       Icon(
//                         _showMap ? Icons.map_rounded : Icons.map_outlined,
//                         size: 15,
//                         color: AppColors.blue,
//                       ),
//                       const SizedBox(width: 5),
//                       Text(
//                         _showMap ? 'Hide Map' : 'Show on Map',
//                         style: GoogleFonts.poppins(
//                           fontSize: 12 * _fs,
//                           color: AppColors.blue,
//                           fontWeight: FontWeight.w500,
//                         ),
//                       ),
//                       if (_sw >= 360) ...[
//                         const SizedBox(width: 4),
//                         Text(
//                           '(100 meter radius)',
//                           style: GoogleFonts.poppins(
//                             fontSize: 10 * _fs,
//                             color: AppColors.textMuted,
//                           ),
//                         ),
//                       ],
//                     ],
//                   ),
//                 ),
//               ),
//               const SizedBox(height: 12),
//               Padding(
//                 padding: EdgeInsets.fromLTRB(_hPad - 4, 0, _hPad - 4, 14),
//                 child: responded
//                     ? _buildAlreadyRespondedUI(driver, isInterested)
//                     : _buildResponseButtons(driver),
//               ),
//             ],
//           ),
//         );
//       }).toList(),
//     );
//   }

//   Widget _buildProximityMap(NearbyDriver driver) {
//     final mapHeight = (_sh * 0.25).clamp(160.0, 220.0);
//     return Container(
//       height: mapHeight,
//       margin: EdgeInsets.fromLTRB(_hPad - 4, 0, _hPad - 4, 12),
//       decoration: BoxDecoration(
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(color: AppColors.border),
//       ),
//       child: ClipRRect(
//         borderRadius: BorderRadius.circular(16),
//         child: Stack(
//           children: [
//             FlutterMap(
//               mapController: _mapController,
//               options: MapOptions(
//                 initialCenter: _customerPosition!,
//                 initialZoom: 17.0,
//                 interactionOptions: const InteractionOptions(
//                   flags:
//                       InteractiveFlag.pinchZoom | InteractiveFlag.doubleTapZoom,
//                 ),
//               ),
//               children: [
//                 TileLayer(
//                   urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
//                   userAgentPackageName: 'com.whippybois.app',
//                 ),
//                 CircleLayer(
//                   circles: [
//                     CircleMarker(
//                       point: _customerPosition!,
//                       radius: 100,
//                       useRadiusInMeter: true,
//                       color: AppColors.accent.withOpacity(0.10),
//                       borderColor: AppColors.accent.withOpacity(0.5),
//                       borderStrokeWidth: 1.5,
//                     ),
//                   ],
//                 ),
//                 MarkerLayer(
//                   markers: [
//                     Marker(
//                       point: _customerPosition!,
//                       width: 38,
//                       height: 38,
//                       child: Container(
//                         decoration: BoxDecoration(
//                           color: AppColors.blue,
//                           shape: BoxShape.circle,
//                           border: Border.all(color: Colors.white, width: 2.5),
//                           boxShadow: [
//                             BoxShadow(
//                               color: AppColors.blue.withOpacity(0.5),
//                               blurRadius: 8,
//                             ),
//                           ],
//                         ),
//                         child: const Icon(
//                           Icons.person_rounded,
//                           color: Colors.white,
//                           size: 16,
//                         ),
//                       ),
//                     ),
//                     if (driver.distanceMeters <=
//                         CustomerProximityService.proximityRadiusMeters)
//                       Marker(
//                         point: driver.location,
//                         width: 38,
//                         height: 38,
//                         child: Container(
//                           decoration: BoxDecoration(
//                             color: Colors.green,
//                             shape: BoxShape.circle,
//                             border: Border.all(color: Colors.white, width: 2.5),
//                             boxShadow: [
//                               BoxShadow(
//                                 color: Colors.green.withOpacity(0.5),
//                                 blurRadius: 8,
//                               ),
//                             ],
//                           ),
//                           child: const Icon(
//                             Icons.local_shipping_rounded,
//                             color: Colors.white,
//                             size: 15,
//                           ),
//                         ),
//                       ),
//                   ],
//                 ),
//               ],
//             ),
//             Positioned(
//               bottom: 8,
//               left: 8,
//               child: Container(
//                 padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//                 decoration: BoxDecoration(
//                   color: Colors.black.withOpacity(0.7),
//                   borderRadius: BorderRadius.circular(8),
//                 ),
//                 child: Text(
//                   '🔒 Driver visible only within 100 meters',
//                   style: GoogleFonts.poppins(
//                     fontSize: 9,
//                     color: Colors.white70,
//                   ),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildResponseButtons(NearbyDriver driver) {
//     final btnHeight = _sw < 360 ? 46.0 : 52.0;
//     return Column(
//       children: [
//         Text(
//           'Do you want something from the driver?',
//           textAlign: TextAlign.center,
//           style: GoogleFonts.poppins(
//             fontSize: 12 * _fs,
//             color: AppColors.textMuted,
//           ),
//         ),
//         const SizedBox(height: 10),
//         Row(
//           children: [
//             Expanded(
//               child: GestureDetector(
//                 onTap: _isSubmittingResponse
//                     ? null
//                     : () => _submitResponse(driver, false),
//                 child: Container(
//                   height: btnHeight,
//                   decoration: BoxDecoration(
//                     color: Colors.red.withOpacity(0.1),
//                     borderRadius: BorderRadius.circular(14),
//                     border: Border.all(color: Colors.red.withOpacity(0.4)),
//                   ),
//                   child: Center(
//                     child: Row(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       mainAxisSize: MainAxisSize.min,
//                       children: [
//                         const Icon(
//                           Icons.close_rounded,
//                           color: Colors.red,
//                           size: 18,
//                         ),
//                         const SizedBox(width: 4),
//                         Flexible(
//                           child: Text(
//                             'No Thanks',
//                             style: GoogleFonts.poppins(
//                               fontSize: 13 * _fs,
//                               fontWeight: FontWeight.w600,
//                               color: Colors.red,
//                             ),
//                             overflow: TextOverflow.ellipsis,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//             const SizedBox(width: 10),
//             Expanded(
//               flex: 2,
//               child: GestureDetector(
//                 onTap: _isSubmittingResponse
//                     ? null
//                     : () => _showTimePickerDialog(driver),
//                 child: Container(
//                   height: btnHeight,
//                   decoration: BoxDecoration(
//                     gradient: const LinearGradient(
//                       colors: [AppColors.accent, AppColors.blue],
//                     ),
//                     borderRadius: BorderRadius.circular(14),
//                     boxShadow: [
//                       BoxShadow(
//                         color: AppColors.accent.withOpacity(0.3),
//                         blurRadius: 15,
//                         offset: const Offset(0, 6),
//                       ),
//                     ],
//                   ),
//                   child: Center(
//                     child: _isSubmittingResponse
//                         ? const SizedBox(
//                             width: 20,
//                             height: 20,
//                             child: CircularProgressIndicator(
//                               color: Colors.white,
//                               strokeWidth: 2.5,
//                             ),
//                           )
//                         : Row(
//                             mainAxisAlignment: MainAxisAlignment.center,
//                             mainAxisSize: MainAxisSize.min,
//                             children: [
//                               const Icon(
//                                 Icons.check_rounded,
//                                 color: Colors.white,
//                                 size: 18,
//                               ),
//                               const SizedBox(width: 4),
//                               Flexible(
//                                 child: Text(
//                                   _sw < 360
//                                       ? "Interested!"
//                                       : "Yes, I'm Interested!",
//                                   style: GoogleFonts.poppins(
//                                     fontSize: 13 * _fs,
//                                     fontWeight: FontWeight.w600,
//                                     color: Colors.white,
//                                   ),
//                                   overflow: TextOverflow.ellipsis,
//                                 ),
//                               ),
//                             ],
//                           ),
//                   ),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ],
//     );
//   }

//   Widget _buildAlreadyRespondedUI(NearbyDriver driver, bool interested) {
//     return Container(
//       padding: EdgeInsets.all(_sw < 360 ? 10 : 14),
//       decoration: BoxDecoration(
//         color: interested
//             ? Colors.green.withOpacity(0.08)
//             : Colors.grey.withOpacity(0.08),
//         borderRadius: BorderRadius.circular(14),
//         border: Border.all(
//           color: interested
//               ? Colors.green.withOpacity(0.3)
//               : Colors.grey.withOpacity(0.2),
//         ),
//       ),
//       child: Row(
//         children: [
//           Icon(
//             interested ? Icons.check_circle_rounded : Icons.cancel_rounded,
//             color: interested ? Colors.green : Colors.grey,
//             size: 22,
//           ),
//           const SizedBox(width: 10),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   interested ? 'Response Sent ✅' : 'You declined',
//                   style: GoogleFonts.poppins(
//                     fontSize: 13 * _fs,
//                     fontWeight: FontWeight.w600,
//                     color: interested ? Colors.green : Colors.grey,
//                   ),
//                 ),
//                 Text(
//                   interested
//                       ? "Driver knows you're interested!"
//                       : 'Changed your mind? Tap to respond again.',
//                   style: GoogleFonts.poppins(
//                     fontSize: 11 * _fs,
//                     color: AppColors.textMuted,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           if (!interested)
//             GestureDetector(
//               onTap: () =>
//                   setState(() => _responseStatus.remove(driver.routeId)),
//               child: Container(
//                 padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
//                 decoration: BoxDecoration(
//                   color: AppColors.accent.withOpacity(0.1),
//                   borderRadius: BorderRadius.circular(10),
//                 ),
//                 child: Text(
//                   'Change',
//                   style: GoogleFonts.poppins(
//                     fontSize: 11 * _fs,
//                     color: AppColors.accent,
//                   ),
//                 ),
//               ),
//             ),
//         ],
//       ),
//     );
//   }

//   void _showTimePickerDialog(NearbyDriver driver) {
//     String? selectedTime;
//     final times = [
//       'Right now!',
//       'In 5 minutes',
//       'In 10 minutes',
//       'In 15 minutes',
//     ];

//     showModalBottomSheet(
//       context: context,
//       backgroundColor: Colors.transparent,
//       isScrollControlled: true,
//       builder: (ctx) => SafeArea(
//         child: StatefulBuilder(
//           builder: (ctx, setModalState) => Container(
//             padding: EdgeInsets.fromLTRB(
//               _hPad,
//               20,
//               _hPad,
//               MediaQuery.of(ctx).viewInsets.bottom + 16,
//             ),
//             decoration: BoxDecoration(
//               color: const Color(0xFF0D1824),
//               borderRadius: const BorderRadius.vertical(
//                 top: Radius.circular(28),
//               ),
//               border: Border.all(color: AppColors.border),
//             ),
//             child: Column(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 Container(
//                   width: 40,
//                   height: 4,
//                   margin: const EdgeInsets.only(bottom: 18),
//                   decoration: BoxDecoration(
//                     color: AppColors.border,
//                     borderRadius: BorderRadius.circular(2),
//                   ),
//                 ),
//                 Row(
//                   children: [
//                     const Text('🕐', style: TextStyle(fontSize: 20)),
//                     const SizedBox(width: 10),
//                     Text(
//                       'When are you ready?',
//                       style: GoogleFonts.poppins(
//                         fontSize: 15 * _fs,
//                         fontWeight: FontWeight.w700,
//                         color: AppColors.textPrimary,
//                       ),
//                     ),
//                   ],
//                 ),
//                 const SizedBox(height: 16),
//                 ...times.map(
//                   (t) => GestureDetector(
//                     onTap: () => setModalState(() => selectedTime = t),
//                     child: AnimatedContainer(
//                       duration: const Duration(milliseconds: 200),
//                       margin: const EdgeInsets.only(bottom: 10),
//                       padding: EdgeInsets.symmetric(
//                         horizontal: _sw < 360 ? 12 : 16,
//                         vertical: _sw < 360 ? 12 : 14,
//                       ),
//                       decoration: BoxDecoration(
//                         color: selectedTime == t
//                             ? AppColors.accent.withOpacity(0.15)
//                             : AppColors.card,
//                         borderRadius: BorderRadius.circular(14),
//                         border: Border.all(
//                           color: selectedTime == t
//                               ? AppColors.accent.withOpacity(0.5)
//                               : AppColors.border,
//                         ),
//                       ),
//                       child: Row(
//                         children: [
//                           Icon(
//                             selectedTime == t
//                                 ? Icons.check_circle_rounded
//                                 : Icons.radio_button_unchecked_rounded,
//                             color: selectedTime == t
//                                 ? AppColors.accent
//                                 : AppColors.textMuted,
//                             size: 20,
//                           ),
//                           const SizedBox(width: 12),
//                           Text(
//                             t,
//                             style: GoogleFonts.poppins(
//                               fontSize: 13 * _fs,
//                               color: selectedTime == t
//                                   ? AppColors.textPrimary
//                                   : AppColors.textMuted,
//                               fontWeight: selectedTime == t
//                                   ? FontWeight.w600
//                                   : FontWeight.w400,
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ),
//                 ),
//                 const SizedBox(height: 10),
//                 SizedBox(
//                   width: double.infinity,
//                   height: _sw < 360 ? 48 : 54,
//                   child: DecoratedBox(
//                     decoration: BoxDecoration(
//                       gradient: const LinearGradient(
//                         colors: [AppColors.accent, AppColors.blue],
//                       ),
//                       borderRadius: BorderRadius.circular(16),
//                     ),
//                     child: ElevatedButton(
//                       onPressed: () {
//                         Navigator.pop(ctx);
//                         _submitResponse(
//                           driver,
//                           true,
//                           time: selectedTime ?? 'Right now!',
//                         );
//                       },
//                       style: ElevatedButton.styleFrom(
//                         backgroundColor: Colors.transparent,
//                         shadowColor: Colors.transparent,
//                         shape: RoundedRectangleBorder(
//                           borderRadius: BorderRadius.circular(16),
//                         ),
//                       ),
//                       child: Text(
//                         "Confirm — I'm Interested!",
//                         style: GoogleFonts.poppins(
//                           fontSize: 14 * _fs,
//                           fontWeight: FontWeight.w600,
//                           color: Colors.white,
//                         ),
//                       ),
//                     ),
//                   ),
//                 ),
//                 const SizedBox(height: 4),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildDriverCard() {
//     return Container(
//       width: double.infinity,
//       padding: EdgeInsets.all(_sw < 360 ? 14 : 20),
//       decoration: BoxDecoration(
//         color: AppColors.card,
//         borderRadius: BorderRadius.circular(_cardRadius),
//         border: Border.all(color: AppColors.border),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.4),
//             blurRadius: 40,
//             offset: const Offset(0, 20),
//           ),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               Container(
//                 padding: const EdgeInsets.all(8),
//                 decoration: BoxDecoration(
//                   color: AppColors.textMuted.withOpacity(0.1),
//                   borderRadius: BorderRadius.circular(12),
//                 ),
//                 child: const Icon(
//                   Icons.local_shipping_rounded,
//                   color: AppColors.textMuted,
//                   size: 20,
//                 ),
//               ),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       'No driver nearby right now',
//                       style: GoogleFonts.poppins(
//                         fontSize: 14 * _fs,
//                         fontWeight: FontWeight.w600,
//                         color: AppColors.textPrimary,
//                       ),
//                     ),
//                     Text(
//                       _locationGranted
//                           ? "You'll be notified when a driver is within 100 meters"
//                           : 'Enable location to see nearby drivers',
//                       style: GoogleFonts.poppins(
//                         fontSize: 11 * _fs,
//                         color: AppColors.textMuted,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 14),
//           if (!_locationGranted)
//             GestureDetector(
//               onTap: _requestLocation,
//               child: Container(
//                 width: double.infinity,
//                 padding: const EdgeInsets.all(14),
//                 decoration: BoxDecoration(
//                   color: AppColors.accent.withOpacity(0.08),
//                   borderRadius: BorderRadius.circular(14),
//                   border: Border.all(color: AppColors.accent.withOpacity(0.3)),
//                 ),
//                 child: Row(
//                   children: [
//                     const Icon(
//                       Icons.location_on_rounded,
//                       color: AppColors.accent,
//                       size: 18,
//                     ),
//                     const SizedBox(width: 10),
//                     Expanded(
//                       child: Text(
//                         'Tap to enable location — so we can show you nearby drivers',
//                         style: GoogleFonts.poppins(
//                           fontSize: 12 * _fs,
//                           color: AppColors.accent,
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             )
//           else
//             Container(
//               padding: const EdgeInsets.all(12),
//               decoration: BoxDecoration(
//                 color: Colors.black.withOpacity(0.2),
//                 borderRadius: BorderRadius.circular(14),
//                 border: Border.all(color: AppColors.border),
//               ),
//               child: Row(
//                 children: [
//                   Container(
//                     width: 8,
//                     height: 8,
//                     decoration: BoxDecoration(
//                       color: AppColors.textMuted.withOpacity(0.5),
//                       shape: BoxShape.circle,
//                     ),
//                   ),
//                   const SizedBox(width: 10),
//                   Expanded(
//                     child: Text(
//                       'Watching for drivers in your area...',
//                       style: GoogleFonts.poppins(
//                         fontSize: 12 * _fs,
//                         color: AppColors.textMuted,
//                       ),
//                     ),
//                   ),
//                   GestureDetector(
//                     onTap: _checkNearbyDrivers,
//                     child: const Icon(
//                       Icons.refresh_rounded,
//                       size: 16,
//                       color: AppColors.textMuted,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//         ],
//       ),
//     );
//   }

//   // ============================================================
//   //  ✅ FIX: Event Card — dono buttons ab navigate karte hain
//   // ============================================================
//   Widget _buildEventCard() {
//     return Container(
//       width: double.infinity,
//       padding: EdgeInsets.all(_sw < 360 ? 14 : 20),
//       decoration: BoxDecoration(
//         color: AppColors.card,
//         borderRadius: BorderRadius.circular(_cardRadius),
//         border: Border.all(color: AppColors.border),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.4),
//             blurRadius: 40,
//             offset: const Offset(0, 20),
//           ),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               Container(
//                 padding: const EdgeInsets.all(10),
//                 decoration: BoxDecoration(
//                   color: AppColors.blue.withOpacity(0.1),
//                   borderRadius: BorderRadius.circular(14),
//                 ),
//                 child: const Icon(
//                   Icons.event_available_rounded,
//                   color: AppColors.blue,
//                   size: 22,
//                 ),
//               ),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       'Book for an Event',
//                       style: GoogleFonts.poppins(
//                         fontSize: 15 * _fs,
//                         fontWeight: FontWeight.w600,
//                         color: AppColors.textPrimary,
//                       ),
//                     ),
//                     Text(
//                       'Wedding, corporate, or party',
//                       style: GoogleFonts.poppins(
//                         fontSize: 11 * _fs,
//                         color: AppColors.textMuted,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ],
//           ),
//           SizedBox(height: _sw < 360 ? 14 : 18),
//           // ✅ FIX: "Select Event Date" ab bhi navigate karta hai
//           GestureDetector(
//             onTap: _goToBookEvent,
//             child: Container(
//               padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
//               decoration: BoxDecoration(
//                 color: Colors.black.withOpacity(0.2),
//                 borderRadius: BorderRadius.circular(14),
//                 border: Border.all(color: AppColors.border),
//               ),
//               child: Row(
//                 children: [
//                   const Icon(
//                     Icons.calendar_today_rounded,
//                     color: AppColors.accent,
//                     size: 17,
//                   ),
//                   const SizedBox(width: 10),
//                   Expanded(
//                     child: Text(
//                       'Select Event Date',
//                       style: GoogleFonts.poppins(
//                         fontSize: 13 * _fs,
//                         color: AppColors.textMuted,
//                       ),
//                     ),
//                   ),
//                   const Icon(
//                     Icons.arrow_forward_ios_rounded,
//                     color: AppColors.textMuted,
//                     size: 13,
//                   ),
//                 ],
//               ),
//             ),
//           ),
//           SizedBox(height: _sw < 360 ? 12 : 16),
//           // ✅ FIX: "Book Event Package" button ab navigate karta hai
//           SizedBox(
//             width: double.infinity,
//             height: _sw < 360 ? 48 : 54,
//             child: DecoratedBox(
//               decoration: BoxDecoration(
//                 gradient: const LinearGradient(
//                   colors: [AppColors.accent, AppColors.blue],
//                 ),
//                 borderRadius: BorderRadius.circular(16),
//               ),
//               child: ElevatedButton(
//                 onPressed: _goToBookEvent,
//                 style: ElevatedButton.styleFrom(
//                   backgroundColor: Colors.transparent,
//                   shadowColor: Colors.transparent,
//                   shape: RoundedRectangleBorder(
//                     borderRadius: BorderRadius.circular(16),
//                   ),
//                 ),
//                 child: Row(
//                   mainAxisAlignment: MainAxisAlignment.center,
//                   children: [
//                     Text(
//                       'Book Event Package',
//                       style: GoogleFonts.poppins(
//                         fontSize: 15 * _fs,
//                         fontWeight: FontWeight.w600,
//                         color: Colors.white,
//                       ),
//                     ),
//                     const SizedBox(width: 8),
//                     const Icon(
//                       Icons.event_rounded,
//                       color: Colors.white,
//                       size: 17,
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   // ============================================================
//   //  ✅ FIX: Today's Orders — simplified query, no stuck loader
//   // ============================================================
//   Widget _buildTodayOrders() {
//     final uid = FirebaseAuth.instance.currentUser?.uid;
//     if (uid == null) return const SizedBox.shrink();

//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Padding(
//           padding: const EdgeInsets.only(left: 4, bottom: 14),
//           child: Row(
//             mainAxisAlignment: MainAxisAlignment.spaceBetween,
//             children: [
//               Text(
//                 "Today's Orders",
//                 style: GoogleFonts.poppins(
//                   fontSize: 15 * _fs,
//                   fontWeight: FontWeight.w600,
//                   color: AppColors.textPrimary,
//                 ),
//               ),
//               GestureDetector(
//                 onTap: () => Navigator.push(
//                   context,
//                   MaterialPageRoute(builder: (_) => const OrdersScreen()),
//                 ),
//                 child: Container(
//                   padding: const EdgeInsets.symmetric(
//                     horizontal: 12,
//                     vertical: 6,
//                   ),
//                   decoration: BoxDecoration(
//                     color: AppColors.accent.withOpacity(0.1),
//                     borderRadius: BorderRadius.circular(20),
//                     border: Border.all(
//                       color: AppColors.accent.withOpacity(0.3),
//                     ),
//                   ),
//                   child: Text(
//                     'See All →',
//                     style: GoogleFonts.poppins(
//                       fontSize: 11 * _fs,
//                       color: AppColors.accent,
//                       fontWeight: FontWeight.w600,
//                     ),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//         StreamBuilder<QuerySnapshot>(
//           // ✅ FIX: Date range query hatai — composite index ki zaroorat nahi
//           // Sirf userId filter + orderBy createdAt — yeh simple query hai
//           stream: FirebaseFirestore.instance
//               .collection('eventBookings')
//               .where('userId', isEqualTo: uid)
//               .orderBy('createdAt', descending: true)
//               .limit(10)
//               .snapshots(),
//           builder: (context, snapshot) {
//             // ✅ FIX: Loading state — spinner dikhao
//             if (snapshot.connectionState == ConnectionState.waiting) {
//               return Container(
//                 height: 90,
//                 decoration: BoxDecoration(
//                   color: AppColors.card,
//                   borderRadius: BorderRadius.circular(_cardRadius),
//                   border: Border.all(color: AppColors.border),
//                 ),
//                 child: const Center(
//                   child: CircularProgressIndicator(
//                     color: AppColors.accent,
//                     strokeWidth: 2,
//                   ),
//                 ),
//               );
//             }

//             // ✅ FIX: Error state — proper message dikhao
//             if (snapshot.hasError) {
//               return Container(
//                 padding: EdgeInsets.all(_sw < 360 ? 14 : 18),
//                 decoration: BoxDecoration(
//                   color: AppColors.card,
//                   borderRadius: BorderRadius.circular(_cardRadius),
//                   border: Border.all(color: AppColors.border),
//                 ),
//                 child: Row(
//                   children: [
//                     const Icon(
//                       Icons.error_outline_rounded,
//                       color: Colors.red,
//                       size: 18,
//                     ),
//                     const SizedBox(width: 10),
//                     Text(
//                       'No orders for today.',
//                       style: GoogleFonts.poppins(
//                         fontSize: 12 * _fs,
//                         color: AppColors.textMuted,
//                       ),
//                     ),
//                   ],
//                 ),
//               );
//             }

//             final allDocs = snapshot.data?.docs ?? [];

//             // ✅ FIX: Aaj ke orders client side filter karo
//             final now = DateTime.now();
//             final startOfDay = DateTime(now.year, now.month, now.day);
//             final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59);

//             final docs = allDocs.where((doc) {
//               final data = doc.data() as Map<String, dynamic>;
//               final ts = data['createdAt'] as Timestamp?;
//               if (ts == null) return false;
//               final dt = ts.toDate();
//               return dt.isAfter(startOfDay) && dt.isBefore(endOfDay);
//             }).toList();

//             if (docs.isEmpty) {
//               return Container(
//                 width: double.infinity,
//                 padding: EdgeInsets.symmetric(
//                   vertical: _sw < 360 ? 24 : 30,
//                   horizontal: 20,
//                 ),
//                 decoration: BoxDecoration(
//                   color: AppColors.card,
//                   borderRadius: BorderRadius.circular(_cardRadius),
//                   border: Border.all(color: AppColors.border),
//                 ),
//                 child: Column(
//                   children: [
//                     const Text('📋', style: TextStyle(fontSize: 30)),
//                     const SizedBox(height: 10),
//                     Text(
//                       'Aaj koi order nahi',
//                       style: GoogleFonts.poppins(
//                         fontSize: 13 * _fs,
//                         fontWeight: FontWeight.w600,
//                         color: AppColors.textPrimary,
//                       ),
//                     ),
//                     const SizedBox(height: 4),
//                     Text(
//                       'Upar se event book karo',
//                       style: GoogleFonts.poppins(
//                         fontSize: 11 * _fs,
//                         color: AppColors.textMuted,
//                       ),
//                     ),
//                   ],
//                 ),
//               );
//             }

//             return Column(
//               children: docs.asMap().entries.map((entry) {
//                 final data = entry.value.data() as Map<String, dynamic>;
//                 final rawStatus = (data['status'] ?? 'pending')
//                     .toString()
//                     .trim()
//                     .toLowerCase();
//                 final eventType = data['eventType'] ?? 'Event';
//                 final adminQuote = data['adminQuote'] != null
//                     ? (data['adminQuote'] as num).toDouble()
//                     : null;
//                 final guestCount = data['numberOfPeople'] ?? 0;

//                 String locationStr = '';
//                 if (data['location'] is Map) {
//                   locationStr = (data['location'] as Map)['address'] ?? '';
//                 } else {
//                   locationStr = data['location']?.toString() ?? '';
//                 }

//                 final statusColor = _orderStatusColor(rawStatus);
//                 final statusLabel = _orderStatusLabel(rawStatus);
//                 final statusIcon = _orderStatusIcon(rawStatus);
//                 final emoji = _eventEmoji(eventType);

//                 return GestureDetector(
//                   onTap: () => Navigator.push(
//                     context,
//                     MaterialPageRoute(builder: (_) => const OrdersScreen()),
//                   ),
//                   child: Container(
//                     margin: const EdgeInsets.only(bottom: 12),
//                     padding: EdgeInsets.all(_sw < 360 ? 12 : 16),
//                     decoration: BoxDecoration(
//                       color: AppColors.card,
//                       borderRadius: BorderRadius.circular(_cardRadius),
//                       border: Border.all(
//                         color: rawStatus == 'approved'
//                             ? AppColors.accent.withOpacity(0.5)
//                             : AppColors.border,
//                         width: rawStatus == 'approved' ? 1.5 : 1.0,
//                       ),
//                       boxShadow: [
//                         BoxShadow(
//                           color: rawStatus == 'approved'
//                               ? AppColors.accent.withOpacity(0.10)
//                               : Colors.black.withOpacity(0.3),
//                           blurRadius: 20,
//                           offset: const Offset(0, 6),
//                         ),
//                       ],
//                     ),
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Row(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Container(
//                               width: _sw < 360 ? 40 : 46,
//                               height: _sw < 360 ? 40 : 46,
//                               decoration: BoxDecoration(
//                                 color: statusColor.withOpacity(0.12),
//                                 borderRadius: BorderRadius.circular(12),
//                               ),
//                               child: Center(
//                                 child: Text(
//                                   emoji,
//                                   style: TextStyle(
//                                     fontSize: _sw < 360 ? 18 : 22,
//                                   ),
//                                 ),
//                               ),
//                             ),
//                             const SizedBox(width: 12),
//                             Expanded(
//                               child: Column(
//                                 crossAxisAlignment: CrossAxisAlignment.start,
//                                 children: [
//                                   Text(
//                                     eventType,
//                                     style: GoogleFonts.poppins(
//                                       fontSize: 14 * _fs,
//                                       fontWeight: FontWeight.w700,
//                                       color: AppColors.textPrimary,
//                                     ),
//                                     overflow: TextOverflow.ellipsis,
//                                   ),
//                                   const SizedBox(height: 3),
//                                   Row(
//                                     children: [
//                                       const Icon(
//                                         Icons.people_rounded,
//                                         size: 12,
//                                         color: AppColors.textMuted,
//                                       ),
//                                       const SizedBox(width: 4),
//                                       Text(
//                                         '$guestCount guests',
//                                         style: GoogleFonts.poppins(
//                                           fontSize: 11 * _fs,
//                                           color: AppColors.textMuted,
//                                         ),
//                                       ),
//                                     ],
//                                   ),
//                                 ],
//                               ),
//                             ),
//                             Container(
//                               padding: const EdgeInsets.symmetric(
//                                 horizontal: 8,
//                                 vertical: 4,
//                               ),
//                               decoration: BoxDecoration(
//                                 color: statusColor.withOpacity(0.12),
//                                 borderRadius: BorderRadius.circular(20),
//                                 border: Border.all(
//                                   color: statusColor.withOpacity(0.3),
//                                 ),
//                               ),
//                               child: Row(
//                                 mainAxisSize: MainAxisSize.min,
//                                 children: [
//                                   Icon(
//                                     statusIcon,
//                                     size: 11,
//                                     color: statusColor,
//                                   ),
//                                   const SizedBox(width: 4),
//                                   Text(
//                                     statusLabel,
//                                     style: GoogleFonts.poppins(
//                                       fontSize: 10 * _fs,
//                                       fontWeight: FontWeight.w600,
//                                       color: statusColor,
//                                     ),
//                                   ),
//                                 ],
//                               ),
//                             ),
//                           ],
//                         ),
//                         if (locationStr.isNotEmpty) ...[
//                           const SizedBox(height: 10),
//                           Container(
//                             padding: const EdgeInsets.symmetric(
//                               horizontal: 10,
//                               vertical: 7,
//                             ),
//                             decoration: BoxDecoration(
//                               color: Colors.black.withOpacity(0.2),
//                               borderRadius: BorderRadius.circular(10),
//                               border: Border.all(color: AppColors.border),
//                             ),
//                             child: Row(
//                               children: [
//                                 const Icon(
//                                   Icons.location_on_rounded,
//                                   size: 13,
//                                   color: Colors.green,
//                                 ),
//                                 const SizedBox(width: 6),
//                                 Expanded(
//                                   child: Text(
//                                     locationStr,
//                                     style: GoogleFonts.poppins(
//                                       fontSize: 11 * _fs,
//                                       color: AppColors.textMuted,
//                                     ),
//                                     maxLines: 1,
//                                     overflow: TextOverflow.ellipsis,
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ),
//                         ],
//                         if (rawStatus == 'approved' && adminQuote != null) ...[
//                           const SizedBox(height: 10),
//                           Container(
//                             padding: const EdgeInsets.symmetric(
//                               horizontal: 12,
//                               vertical: 10,
//                             ),
//                             decoration: BoxDecoration(
//                               gradient: LinearGradient(
//                                 colors: [
//                                   AppColors.accent.withOpacity(0.15),
//                                   AppColors.blue.withOpacity(0.08),
//                                 ],
//                               ),
//                               borderRadius: BorderRadius.circular(12),
//                               border: Border.all(
//                                 color: AppColors.accent.withOpacity(0.4),
//                               ),
//                             ),
//                             child: Row(
//                               children: [
//                                 const Icon(
//                                   Icons.verified_rounded,
//                                   color: AppColors.accent,
//                                   size: 16,
//                                 ),
//                                 const SizedBox(width: 8),
//                                 Text(
//                                   'Admin ka quote:',
//                                   style: GoogleFonts.poppins(
//                                     fontSize: 11 * _fs,
//                                     color: AppColors.textMuted,
//                                   ),
//                                 ),
//                                 const SizedBox(width: 6),
//                                 Text(
//                                   '£${adminQuote.toStringAsFixed(0)}',
//                                   style: GoogleFonts.poppins(
//                                     fontSize: 14 * _fs,
//                                     fontWeight: FontWeight.w800,
//                                     color: AppColors.accent,
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ),
//                         ] else if (rawStatus == 'approved' &&
//                             adminQuote == null) ...[
//                           const SizedBox(height: 10),
//                           Container(
//                             padding: const EdgeInsets.symmetric(
//                               horizontal: 12,
//                               vertical: 8,
//                             ),
//                             decoration: BoxDecoration(
//                               color: AppColors.accent.withOpacity(0.08),
//                               borderRadius: BorderRadius.circular(12),
//                               border: Border.all(
//                                 color: AppColors.accent.withOpacity(0.3),
//                               ),
//                             ),
//                             child: Row(
//                               children: [
//                                 const Icon(
//                                   Icons.verified_rounded,
//                                   color: AppColors.accent,
//                                   size: 14,
//                                 ),
//                                 const SizedBox(width: 6),
//                                 Text(
//                                   'Approved! Quote jald aayega',
//                                   style: GoogleFonts.poppins(
//                                     fontSize: 11 * _fs,
//                                     color: AppColors.accent,
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ),
//                         ] else if (rawStatus == 'pending') ...[
//                           const SizedBox(height: 10),
//                           Container(
//                             padding: const EdgeInsets.symmetric(
//                               horizontal: 12,
//                               vertical: 8,
//                             ),
//                             decoration: BoxDecoration(
//                               color: Colors.orange.withOpacity(0.08),
//                               borderRadius: BorderRadius.circular(12),
//                               border: Border.all(
//                                 color: Colors.orange.withOpacity(0.25),
//                               ),
//                             ),
//                             child: Row(
//                               children: [
//                                 const Icon(
//                                   Icons.hourglass_empty_rounded,
//                                   color: Colors.orange,
//                                   size: 14,
//                                 ),
//                                 const SizedBox(width: 6),
//                                 Text(
//                                   'Quote ka intezaar hai...',
//                                   style: GoogleFonts.poppins(
//                                     fontSize: 11 * _fs,
//                                     color: Colors.orange,
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ),
//                         ],
//                         const SizedBox(height: 8),
//                         Row(
//                           mainAxisAlignment: MainAxisAlignment.center,
//                           children: [
//                             Icon(
//                               Icons.touch_app_rounded,
//                               size: 11,
//                               color: AppColors.textMuted.withOpacity(0.4),
//                             ),
//                             const SizedBox(width: 4),
//                             Text(
//                               'Full details ke liye tap karo',
//                               style: GoogleFonts.poppins(
//                                 fontSize: 10 * _fs,
//                                 color: AppColors.textMuted.withOpacity(0.4),
//                               ),
//                             ),
//                           ],
//                         ),
//                       ],
//                     ),
//                   ),
//                 );
//               }).toList(),
//             );
//           },
//         ),
//       ],
//     );
//   }

//   Color _orderStatusColor(String status) {
//     switch (status) {
//       case 'pending':
//         return Colors.orange;
//       case 'approved':
//         return AppColors.accent;
//       case 'completed':
//         return Colors.green;
//       case 'cancelled':
//         return Colors.red;
//       default:
//         return AppColors.textMuted;
//     }
//   }

//   IconData _orderStatusIcon(String status) {
//     switch (status) {
//       case 'pending':
//         return Icons.hourglass_empty_rounded;
//       case 'approved':
//         return Icons.verified_rounded;
//       case 'completed':
//         return Icons.check_circle_rounded;
//       case 'cancelled':
//         return Icons.cancel_rounded;
//       default:
//         return Icons.circle_outlined;
//     }
//   }

//   String _orderStatusLabel(String status) {
//     switch (status) {
//       case 'pending':
//         return 'Pending';
//       case 'approved':
//         return 'Approved';
//       case 'completed':
//         return 'Completed';
//       case 'cancelled':
//         return 'Cancelled';
//       default:
//         return status;
//     }
//   }

//   String _eventEmoji(String eventType) {
//     final t = eventType.toLowerCase();
//     if (t.contains('wedding')) return '💍';
//     if (t.contains('birthday')) return '🎂';
//     if (t.contains('corporate')) return '💼';
//     if (t.contains('conference')) return '🎤';
//     if (t.contains('party')) return '🎉';
//     if (t.contains('graduation')) return '🎓';
//     if (t.contains('anniversary')) return '🥂';
//     return '🎪';
//   }

//   Widget _pulsingDot() {
//     return TweenAnimationBuilder<double>(
//       tween: Tween(begin: 0.5, end: 1.0),
//       duration: const Duration(milliseconds: 900),
//       builder: (_, v, child) => Opacity(
//         opacity: v,
//         child: Container(
//           width: 10,
//           height: 10,
//           decoration: const BoxDecoration(
//             color: Colors.green,
//             shape: BoxShape.circle,
//           ),
//         ),
//       ),
//       onEnd: () => setState(() {}),
//     );
//   }

//   Widget _buildBackgroundGlow({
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
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:whippy_bois/auth/notifications.dart';
import 'package:whippy_bois/loyalty/voucher_qr_screen.dart';
import 'package:whippy_bois/customer_app/cus_main_screen.dart';
import 'package:whippy_bois/customer_app/event_booking.dart';
import 'package:whippy_bois/customer_app/order_screen.dart';
import 'package:whippy_bois/utlis/app_theme.dart';
import 'package:whippy_bois/utlis/customer_location_processor.dart';
import 'package:whippy_bois/utlis/customer_push_service.dart';
import 'package:whippy_bois/utlis/fcm_bootstrap.dart';
import 'package:whippy_bois/utlis/location_freshness.dart';
import 'package:whippy_bois/utlis/street_matcher.dart';

// ============================================================
//  CUSTOMER PROXIMITY SERVICE
// ============================================================

class NearbyDriver {
  final String driverId;
  final String driverName;
  final String vehicleName;
  final String vehiclePlate;
  final LatLng location;
  final String routeId;
  final String streetId;
  final String streetName;
  final List<String> routeStreetIds;
  final List<String> routeStreetNames;
  final double distanceMeters;

  NearbyDriver({
    required this.driverId,
    required this.driverName,
    required this.vehicleName,
    required this.vehiclePlate,
    required this.location,
    required this.routeId,
    required this.streetId,
    required this.streetName,
    this.routeStreetIds = const [],
    this.routeStreetNames = const [],
    required this.distanceMeters,
  });

  bool coversStreet({required String streetId, required String streetName}) {
    if (streetId.isNotEmpty && routeStreetIds.contains(streetId)) return true;
    final normalizedName = CustomerPushService.normalize(streetName);
    return normalizedName.isNotEmpty &&
        routeStreetNames.contains(normalizedName);
  }
}

class _CapturedRequestLocation {
  final double latitude;
  final double longitude;
  final double accuracy;
  final DateTime capturedAt;

  const _CapturedRequestLocation({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    required this.capturedAt,
  });

  GeoPoint get point => GeoPoint(latitude, longitude);
}

class CustomerProximityService {
  static const double proximityRadiusMeters = 100;
  static final Distance _dist = const Distance();
  static final _db = FirebaseFirestore.instance;
  static final _auth = FirebaseAuth.instance;

  static Future<List<NearbyDriver>> getNearbyDrivers(
    LatLng customerPos, {
    String? resolvedStreetId,
    String? resolvedStreetName,
  }) async {
    try {
      debugPrint(
        '🔍 getNearbyDrivers running: ${customerPos.latitude}, ${customerPos.longitude}',
      );

      final routesSnap = await _db
          .collection('active_routes')
          .where('status', isEqualTo: 'active')
          .get();

      debugPrint('📋 Active routes found: ${routesSnap.docs.length}');

      // The street must come from the customer's current GPS position. Home
      // passes the resolved street explicitly; profile fields are only a
      // legacy fallback for callers that did not resolve one.
      final streetWasProvided =
          resolvedStreetId != null || resolvedStreetName != null;
      var savedStreetId = (resolvedStreetId ?? '').trim();
      var savedStreetName = CustomerPushService.normalize(
        resolvedStreetName ?? '',
      );
      if (!streetWasProvided) {
        final uid = _auth.currentUser?.uid;
        if (uid != null) {
          try {
            final profile = await _db.collection('customers').doc(uid).get();
            final profileData = profile.data() ?? <String, dynamic>{};
            savedStreetId = CustomerPushService.primaryStreetId(profileData);
            if (savedStreetId.isEmpty) {
              savedStreetName = CustomerPushService.normalize(
                (profileData['street'] ?? profileData['streetName'] ?? '')
                    .toString(),
              );
            }
          } catch (e) {
            debugPrint('getNearbyDrivers profile error: $e');
          }
        }
      } else if (savedStreetId.isEmpty && savedStreetName.isEmpty) {
        debugPrint(
          'getNearbyDrivers: no GPS-verified current street; skipping routes',
        );
        return [];
      }
      final hasStreetFilter =
          savedStreetId.isNotEmpty || savedStreetName.isNotEmpty;

      final List<NearbyDriver> nearby = [];

      for (final routeDoc in routesSnap.docs) {
        final data = routeDoc.data();
        final driverId = data['driverId'] as String? ?? '';

        debugPrint('🚗 Checking driver: $driverId');

        final routeStreetIds = (data['selectedStreetIds'] as List? ?? const [])
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList();
        final routeStreetNames =
            (data['selectedStreetNames'] as List? ?? const [])
                .map((e) => CustomerPushService.normalize(e.toString()))
                .where((e) => e.isNotEmpty)
                .toList();

        // Never show a driver whose route does not cover the customer's
        // primary street — otherwise responses get filed against the wrong
        // street.
        if (hasStreetFilter) {
          final matches = savedStreetId.isNotEmpty
              ? routeStreetIds.contains(savedStreetId)
              : routeStreetNames.contains(savedStreetName);
          if (!matches) continue;
        }

        final driverDoc = await _db.collection('drivers').doc(driverId).get();
        if (!driverDoc.exists) {
          debugPrint('❌ Driver doc not found: $driverId');
          continue;
        }

        final driverData = driverDoc.data()!;

        // Ignore drivers whose saved location is too old or inaccurate.
        if (driverData['isOnline'] == false ||
            !LocationFreshness.isConfirmedCurrent(driverData)) {
          debugPrint('⚠️ Driver location stale/offline: $driverId');
          continue;
        }

        GeoPoint? gp;
        if (driverData['currentLocation'] != null) {
          gp = driverData['currentLocation'] as GeoPoint;
          debugPrint(
            '✅ currentLocation found: ${gp.latitude}, ${gp.longitude}',
          );
        } else if (driverData['location'] != null) {
          gp = driverData['location'] as GeoPoint;
          debugPrint(
            '⚠️ currentLocation null, using location field: ${gp.latitude}, ${gp.longitude}',
          );
        } else {
          debugPrint('❌ Both locations null for driver: $driverId');
          continue;
        }

        final driverPos = LatLng(gp.latitude, gp.longitude);
        final distM = _dist.as(LengthUnit.Meter, customerPos, driverPos);

        debugPrint(
          '📏 Distance: ${distM.round()}m (radius: ${proximityRadiusMeters}m)',
        );

        if (distM <= proximityRadiusMeters) {
          debugPrint('🎯 Driver is within proximity!');
          // Use the customer's own primary street from the route so
          // "I'm interested" is filed against the right street.
          final matchedIndex = savedStreetId.isNotEmpty
              ? routeStreetIds.indexOf(savedStreetId)
              : routeStreetNames.indexOf(savedStreetName);
          final streetId =
              matchedIndex >= 0 && matchedIndex < routeStreetIds.length
              ? routeStreetIds[matchedIndex]
              : routeStreetIds.isNotEmpty
              ? routeStreetIds.first
              : '';
          final streetName =
              matchedIndex >= 0 && matchedIndex < routeStreetNames.length
              ? (data['selectedStreetNames'] as List)[matchedIndex].toString()
              : (data['selectedStreetNames'] as List?)?.isNotEmpty == true
              ? (data['selectedStreetNames'] as List).first.toString()
              : '';
          nearby.add(
            NearbyDriver(
              driverId: driverId,
              driverName: driverData['name'] ?? data['driverName'] ?? 'Driver',
              vehicleName: driverData['vehicleType'] ?? 'Delivery Van',
              vehiclePlate:
                  driverData['vehicleNumber'] ??
                  driverData['vehiclePlate'] ??
                  '',
              location: driverPos,
              routeId: routeDoc.id,
              streetId: streetId,
              streetName: streetName,
              routeStreetIds: routeStreetIds,
              routeStreetNames: routeStreetNames,
              distanceMeters: distM,
            ),
          );
        }
      }

      debugPrint('✅ Total nearby drivers: ${nearby.length}');
      return nearby;
    } catch (e) {
      debugPrint('getNearbyDrivers error: $e');
      return [];
    }
  }

  static Future<Map<String, dynamic>?> getExistingResponse(
    String routeId,
  ) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;
    try {
      final snap = await _db
          .collection('route_responses')
          .where('routeId', isEqualTo: routeId)
          .where('customerId', isEqualTo: uid)
          .limit(1)
          .get();
      if (snap.docs.isEmpty) return null;
      return snap.docs.first.data();
    } catch (_) {
      return null;
    }
  }

  static Future<void> submitResponse({
    required String routeId,
    required String streetId,
    required String streetName,
    required String driverName,
    required bool interested,
    String? preferredTime,
    GeoPoint? location,
    double? locationAccuracy,
    DateTime? locationCapturedAt,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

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
    } else if (interested) {
      throw StateError(
        'Fresh GPS location is required for interested responses',
      );
    }

    final userDoc = await _db.collection('customers').doc(uid).get();
    final userData = userDoc.data() ?? <String, dynamic>{};
    final customerName = userDoc.exists
        ? (userData['name'] ?? userData['fullName'] ?? 'Customer')
        : 'Customer';
    var area = '';
    if (streetId.isNotEmpty) {
      try {
        final streetDoc = await _db.collection('streets').doc(streetId).get();
        area = (streetDoc.data()?['area'] ?? '').toString().trim();
      } catch (e) {
        debugPrint('submitResponse street area error: $e');
      }
    }
    if (area.isEmpty) {
      area = (userData['area'] ?? userData['city'] ?? '').toString().trim();
    }

    final existing = await _db
        .collection('route_responses')
        .where('routeId', isEqualTo: routeId)
        .where('customerId', isEqualTo: uid)
        .limit(1)
        .get();

    final responseData = {
      'routeId': routeId,
      'customerId': uid,
      'customerName': customerName,
      'area': area,
      'streetId': streetId,
      'streetName': streetName,
      'status': interested ? 'interested' : 'not_interested',
      'preferredTime': preferredTime,
      if (requestLocation != null) ...requestLocation,
      'respondedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (existing.docs.isNotEmpty) {
      await existing.docs.first.reference.update(responseData);
    } else {
      await _db.collection('route_responses').add(responseData);
    }
  }

  static Future<void> subscribeToStreet(String streetId) async {
    try {
      await FirebaseMessaging.instance.subscribeToTopic('street_$streetId');
      await FirebaseMessaging.instance.subscribeToTopic(
        'street_${streetId}_proximity',
      );
    } catch (e) {
      debugPrint('Subscribe error: $e');
    }
  }

  static Future<void> subscribeToCustomerStreets() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('customers')
          .doc(uid)
          .get();

      if (!userDoc.exists) return;

      final data = userDoc.data() ?? {};
      final streetName = (data['street'] as String? ?? '').trim();

      // One managed sync: repairs stale streetIds, stores the street's area and
      // subscribes/unsubscribes this device's topics to exactly match.
      await CustomerPushService.syncCustomerStreetId(
        customerId: uid,
        streetName: streetName,
        streetId: CustomerPushService.primaryStreetId(data),
      );
    } catch (e) {
      debugPrint('subscribeToCustomerStreets error: $e');
    }
  }

  static double distanceMeters(LatLng a, LatLng b) {
    return const Distance().as(LengthUnit.Meter, a, b);
  }
}

// ============================================================
//  HOME SCREEN
// ============================================================

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  final MapController _mapController = MapController();

  LatLng? _customerPosition;
  double? _customerPositionAccuracy;
  DateTime? _customerPositionCapturedAt;
  String _resolvedStreetId = '';
  String _resolvedStreetName = '';
  DateTime? _lastStreetSyncAt;
  LatLng? _lastStreetSyncPosition;
  Future<CustomerLocationUpdateResult?>? _streetDetectionInFlight;
  List<NearbyDriver> _nearbyDrivers = [];
  bool _locationGranted = false;
  bool _requestingLocation = false;
  bool _showMap = false;

  bool _showNotificationBanner = false;
  List<String> _bannerVanItems = [];

  final Map<String, String> _responseStatus = {};
  bool _isSubmittingResponse = false;

  StreamSubscription<Position>? _locationSub;
  Timer? _proximityCheckTimer;
  StreamSubscription<RemoteMessage>? _fcmMessageSub;

  // Today's Orders — FutureBuilder state (no constant reloading)
  List<Map<String, dynamic>> _todayOrders = [];
  bool _ordersLoading = true;
  bool _ordersError = false;
  Timer? _ordersRefreshTimer;

  String _customerName = 'there';

  double get _sw => MediaQuery.of(context).size.width;
  double get _sh => MediaQuery.of(context).size.height;
  double get _hPad => _sw < 360 ? 14 : (_sw < 480 ? 18 : 20);
  double get _cardRadius => _sw < 360 ? 16 : 24;
  double get _fs => _sw < 360 ? 0.88 : 1.0;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnim = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
    WidgetsBinding.instance.addObserver(this);
    _initCustomer();
    _setupFCM();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !mounted) return;
    if (!LocationConsentService().isGrantEnabled) return;
    unawaited(_resumeLocationFeatures());
  }

  Future<void> _resumeLocationFeatures() async {
    if (!mounted) return;
    try {
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return;
      }
      // Restart tracking and refresh GPS after returning from background or
      // system settings so a previous day's/session's fix is never reused.
      await CustomerStreetTracker().startTracking();
      if (mounted) {
        await _requestLocation();
      }
    } catch (e) {
      debugPrint('Home resume location error: $e');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _animController.dispose();
    _locationSub?.cancel();
    _proximityCheckTimer?.cancel();
    _ordersRefreshTimer?.cancel();
    _fcmMessageSub?.cancel();
    unawaited(CustomerStreetTracker().stopTracking());
    super.dispose();
  }

  Future<void> _initCustomer() async {
    // Tracking and location are independent of FCM. Start them first so a slow
    // token refresh or notification setup can never block location tracking.
    await CustomerStreetTracker().startTracking();
    await _requestLocation();

    try {
      await FcmBootstrap.ensureInitialized();
      // Persist this device's FCM token to the signed-in customer's document
      // so direct-token pushes (proximity, booking updates) can reach them.
      await FcmBootstrap.syncToken();
    } catch (e) {
      debugPrint('Home FCM init error: $e');
    }
    await _loadCustomerName();
    try {
      await CustomerProximityService.subscribeToCustomerStreets();
    } catch (e) {
      debugPrint('Home subscribeToCustomerStreets error: $e');
    }
    try {
      await _loadTodayOrders();
    } catch (e) {
      debugPrint('Home initial orders load error: $e');
    }
    if (!mounted) return;
    // Refresh orders every 2 minutes — not on every Firestore write
    _ordersRefreshTimer = Timer.periodic(
      const Duration(minutes: 2),
      (_) => _loadTodayOrders(),
    );
  }

  Future<void> _loadTodayOrders() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    if (mounted) {
      setState(() {
        _ordersLoading = true;
        _ordersError = false;
      });
    }

    try {
      // Only filter by userId — no orderBy to avoid composite index requirement
      final snap = await FirebaseFirestore.instance
          .collection('eventBookings')
          .where('userId', isEqualTo: uid)
          .get();

      if (!mounted) return;

      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59);

      // Filter today's orders client-side
      final orders = snap.docs
          .map((doc) {
            final data = Map<String, dynamic>.from(doc.data());
            data['_docId'] = doc.id;
            return data;
          })
          .where((data) {
            final ts = data['createdAt'];
            if (ts == null || ts is! Timestamp) return false;
            final dt = ts.toDate();
            return dt.isAfter(startOfDay) && dt.isBefore(endOfDay);
          })
          .toList();

      // Sort newest first client-side
      orders.sort((a, b) {
        final aTs = a['createdAt'] as Timestamp?;
        final bTs = b['createdAt'] as Timestamp?;
        if (aTs == null || bTs == null) return 0;
        return bTs.compareTo(aTs);
      });

      setState(() {
        _todayOrders = orders.take(10).toList();
        _ordersLoading = false;
        _ordersError = false;
      });
    } catch (e) {
      debugPrint('❌ loadTodayOrders error: $e');
      if (mounted) {
        setState(() {
          _ordersLoading = false;
          _ordersError = true;
        });
      }
    }
  }

  Future<void> _loadCustomerName() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;
      final doc = await FirebaseFirestore.instance
          .collection('customers')
          .doc(uid)
          .get();
      if (doc.exists && mounted) {
        setState(
          () =>
              _customerName = doc.data()?['name']?.split(' ').first ?? 'there',
        );
      }
    } catch (_) {}
  }

  bool _storeCustomerPosition(
    Position pos, {
    Duration maxAge = LocationFreshness.maxAge,
    double maxAccuracy = LocationFreshness.maxAccuracyMeters,
  }) {
    if (!LocationFreshness.isUsableRequestFix(
      latitude: pos.latitude,
      longitude: pos.longitude,
      accuracy: pos.accuracy,
      capturedAt: pos.timestamp,
      maxAge: maxAge,
      maxAccuracy: maxAccuracy,
    )) {
      debugPrint('Home: ignoring stale or inaccurate GPS fix');
      return false;
    }
    if (!mounted) return false;
    setState(() {
      _customerPosition = LatLng(pos.latitude, pos.longitude);
      _customerPositionAccuracy = pos.accuracy;
      _customerPositionCapturedAt = pos.timestamp;
    });
    return true;
  }

  Future<CustomerLocationUpdateResult?> _ensureDetectedStreet({
    bool forceGeocode = false,
  }) async {
    final position = _customerPosition;
    final accuracy = _customerPositionAccuracy;
    final capturedAt = _customerPositionCapturedAt;
    if (position == null || accuracy == null || capturedAt == null) {
      return null;
    }

    final lastSyncedAt = _lastStreetSyncAt;
    final lastSyncedPos = _lastStreetSyncPosition;
    if (!forceGeocode &&
        lastSyncedAt != null &&
        lastSyncedPos != null &&
        DateTime.now().difference(lastSyncedAt) <
            CustomerLocationProcessor.geocodeMinInterval &&
        StreetMatcher.distanceMeters(
              lastSyncedPos.latitude,
              lastSyncedPos.longitude,
              position.latitude,
              position.longitude,
            ) <
            CustomerLocationProcessor.geocodeMinDistanceMeters) {
      if (_resolvedStreetId.isEmpty && _resolvedStreetName.isEmpty) return null;
      return CustomerLocationUpdateResult(
        saved: true,
        streetMatched: true,
        streetId: _resolvedStreetId,
        streetName: _resolvedStreetName,
      );
    }

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    final inFlight = _streetDetectionInFlight;
    if (inFlight != null) {
      if (!forceGeocode) return inFlight;
      try {
        await inFlight;
      } catch (_) {}
    }

    final future = CustomerLocationProcessor.processPosition(
      customerId: uid,
      latitude: position.latitude,
      longitude: position.longitude,
      accuracy: accuracy,
      timestamp: capturedAt,
      forceGeocode: true,
    );
    _streetDetectionInFlight = future;
    try {
      final result = await future;
      if (result.saved && result.streetChanged) {
        unawaited(CustomerPushService.syncCustomerTopics(uid));
      }
      if (result.saved &&
          result.streetMatched &&
          (result.streetId ?? '').isNotEmpty) {
        _resolvedStreetId = result.streetId ?? '';
        _resolvedStreetName = result.streetName ?? '';
        _lastStreetSyncAt = DateTime.now();
        _lastStreetSyncPosition = position;
        return result;
      }
      _resolvedStreetId = '';
      _resolvedStreetName = '';
      if (result.saved) {
        _lastStreetSyncAt = DateTime.now();
        _lastStreetSyncPosition = position;
      }
      return result;
    } catch (e) {
      debugPrint('Home street detection error: $e');
      _resolvedStreetId = '';
      _resolvedStreetName = '';
      return null;
    } finally {
      if (identical(_streetDetectionInFlight, future)) {
        _streetDetectionInFlight = null;
      }
    }
  }

  _CapturedRequestLocation? _recentRequestLocation() {
    final position = _customerPosition;
    final accuracy = _customerPositionAccuracy;
    final capturedAt = _customerPositionCapturedAt;
    if (position == null || accuracy == null || capturedAt == null) {
      return null;
    }
    if (!LocationFreshness.isUsableRequestFix(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracy: accuracy,
      capturedAt: capturedAt,
      maxAge: LocationFreshness.requestFixMaxAge,
      maxAccuracy: LocationFreshness.requestMaxAccuracyMeters,
    )) {
      return null;
    }
    return _CapturedRequestLocation(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracy: accuracy,
      capturedAt: capturedAt,
    );
  }

  _CapturedRequestLocation? _acceptRequestPosition(Position pos) {
    if (!LocationFreshness.isUsableRequestFix(
      latitude: pos.latitude,
      longitude: pos.longitude,
      accuracy: pos.accuracy,
      capturedAt: pos.timestamp,
      maxAge: LocationFreshness.requestFixMaxAge,
      maxAccuracy: LocationFreshness.requestMaxAccuracyMeters,
    )) {
      debugPrint(
        'Home: rejected request GPS fix '
        'accuracy=${pos.accuracy.toStringAsFixed(1)} '
        'capturedAt=${pos.timestamp.toIso8601String()}',
      );
      return null;
    }
    if (!_storeCustomerPosition(
      pos,
      maxAge: LocationFreshness.requestFixMaxAge,
      maxAccuracy: LocationFreshness.requestMaxAccuracyMeters,
    )) {
      return null;
    }
    return _CapturedRequestLocation(
      latitude: pos.latitude,
      longitude: pos.longitude,
      accuracy: pos.accuracy,
      capturedAt: pos.timestamp,
    );
  }

  Future<_CapturedRequestLocation?> _captureFreshRequestLocation() async {
    if (!LocationConsentService().isGrantEnabled) return null;
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }
      if (!mounted) return null;
      if (!_locationGranted) {
        setState(() => _locationGranted = true);
      }

      final recent = _recentRequestLocation();
      if (recent != null) return recent;

      for (final accuracy in const [
        LocationAccuracy.best,
        LocationAccuracy.high,
      ]) {
        if (!mounted) return null;
        try {
          final pos = await Geolocator.getCurrentPosition(
            locationSettings: LocationSettings(
              accuracy: accuracy,
              timeLimit: const Duration(seconds: 10),
            ),
          );
          final accepted = _acceptRequestPosition(pos);
          if (accepted != null) return accepted;
        } catch (e) {
          debugPrint('Home fresh request GPS unavailable: $e');
        }
      }

      try {
        final lastKnown = await Geolocator.getLastKnownPosition();
        if (lastKnown != null) {
          final accepted = _acceptRequestPosition(lastKnown);
          if (accepted != null) return accepted;
        }
      } catch (e) {
        debugPrint('Home last-known request GPS unavailable: $e');
      }
      return null;
    } catch (e) {
      debugPrint('Home fresh request location error: $e');
      return null;
    }
  }

  Future<void> _requestLocation() async {
    if (_requestingLocation) return;
    _requestingLocation = true;
    try {
      // ✅ Consent gate: location access only after user accepts the prominent
      // disclosure. This satisfies Google Play policy for "Inadequate Prominent
      // Disclosure - Location Data".
      if (!LocationConsentService().isGrantEnabled) {
        debugPrint(
          'Location access denied by user — skipping location features',
        );
        return;
      }

      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return;
      }

      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }

      if (perm == LocationPermission.deniedForever ||
          perm == LocationPermission.denied) {
        return;
      }

      // Permission may have just been granted here; startTracking returned
      // early during init when the permission was still missing.
      await CustomerStreetTracker().startTracking();
      if (!mounted) return;
      setState(() => _locationGranted = true);

      try {
        final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.best,
            timeLimit: Duration(seconds: 20),
          ),
        );
        if (_storeCustomerPosition(pos)) {
          _checkNearbyDrivers();
        }
      } catch (e) {
        debugPrint('Home current position unavailable: $e');
      }

      if (!mounted) return;
      await _locationSub?.cancel();
      _locationSub =
          Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.best,
              distanceFilter: 20,
            ),
          ).listen(
            (p) {
              _storeCustomerPosition(p);
            },
            onError: (Object e) {
              debugPrint('Home position stream error: $e');
            },
          );

      _proximityCheckTimer?.cancel();
      _proximityCheckTimer = Timer.periodic(
        const Duration(seconds: 15),
        (_) => _checkNearbyDrivers(),
      );
    } catch (e) {
      debugPrint('Home location request error: $e');
    } finally {
      _requestingLocation = false;
    }
  }

  Future<void> _checkNearbyDrivers() async {
    if (_customerPosition == null) {
      debugPrint('❌ _checkNearbyDrivers: customer position is null');
      if (mounted && _nearbyDrivers.isNotEmpty) {
        setState(() => _nearbyDrivers = []);
      }
      return;
    }

    debugPrint('🔍 Checking nearby drivers...');
    await _ensureDetectedStreet();
    if (!mounted) return;
    final drivers = await CustomerProximityService.getNearbyDrivers(
      _customerPosition!,
      resolvedStreetId: _resolvedStreetId,
      resolvedStreetName: _resolvedStreetName,
    );
    if (!mounted) return;
    setState(() => _nearbyDrivers = drivers);

    for (final d in drivers) {
      final existing = await CustomerProximityService.getExistingResponse(
        d.routeId,
      );
      if (existing != null && mounted) {
        setState(
          () =>
              _responseStatus[d.routeId] = existing['status'] as String? ?? '',
        );
      }
    }
  }

  void _setupFCM() {
    _fcmMessageSub?.cancel();
    _fcmMessageSub = FirebaseMessaging.onMessage.listen((message) {
      final data = message.data;
      final title =
          message.notification?.title ?? data['title'] ?? 'Notification';
      final body = message.notification?.body ?? data['body'] ?? '';

      if (data['type'] == 'proximity_notification' ||
          data['type'] == 'driver_notification' ||
          data['type'] == 'route_time_slot') {
        _checkNearbyDrivers();
        final vanItemsRaw = data['vanItems'] as String? ?? '';
        final vanItems = vanItemsRaw.isNotEmpty
            ? vanItemsRaw.split(',').where((s) => s.isNotEmpty).toList()
            : <String>[];

        if (mounted) {
          setState(() {
            _showNotificationBanner = true;
            _bannerVanItems = vanItems;
          });
          Future.delayed(
            const Duration(seconds: 8),
            () => mounted
                ? setState(() => _showNotificationBanner = false)
                : null,
          );
        }
      } else if (mounted &&
          (title.toString().isNotEmpty || body.toString().isNotEmpty)) {
        // Show admin / general pushes while app is open
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              body.toString().isNotEmpty ? '$title\n$body' : title.toString(),
              style: GoogleFonts.poppins(fontSize: 13),
            ),
            backgroundColor: AppColors.card,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    });

    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      if (message.data['type'] != null) _checkNearbyDrivers();
      _openVoucherFromPush(message.data);
    });

    FirebaseMessaging.instance.getInitialMessage().then((message) {
      if (message == null) return;
      if (message.data['type'] != null) _checkNearbyDrivers();
      _openVoucherFromPush(message.data);
    });
  }

  void _openVoucherFromPush(Map<String, dynamic> data) {
    if (!mounted) return;
    final code = (data['code'] ?? '').toString().trim();
    if (code.isEmpty) {
      // Loyalty/reward alerts have no voucher code — take the customer to the
      // Rewards tab instead of doing nothing.
      final type = (data['type'] ?? '').toString();
      const loyaltyTypes = {
        'reward_unlocked',
        'reward_claimed',
        'referral_bonus',
        'voucher_issued',
        'voucher_redeemed',
      };
      if (loyaltyTypes.contains(type)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          CustomerMainScreen.goToTab(context, 2);
        });
        return;
      }
      const driverTypes = {
        'driver_notification',
        'route_time_slot',
        'proximity_notification',
        'driver_coming',
      };
      if (driverTypes.contains(type)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          CustomerMainScreen.goToTab(context, 0);
        });
      }
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => VoucherQrScreen(code: code)),
      );
    });
  }

  Future<void> _submitResponse(
    NearbyDriver driver,
    bool interested, {
    String? time,
  }) async {
    if (_isSubmittingResponse) return;
    setState(() => _isSubmittingResponse = true);
    try {
      _CapturedRequestLocation? location;
      if (interested) {
        location = await _captureFreshRequestLocation();
        if (location == null) {
          if (mounted) {
            setState(() => _isSubmittingResponse = false);
            _showSnack(
              'Exact GPS location not available. Enable precise location and try again.',
              isError: true,
            );
          }
          return;
        }
      } else {
        location = _recentRequestLocation();
      }

      final streetResult = await _ensureDetectedStreet(
        forceGeocode: interested,
      );
      final resolvedStreetId =
          streetResult?.saved == true &&
              streetResult!.streetMatched &&
              (streetResult.streetId ?? '').isNotEmpty
          ? streetResult.streetId!
          : '';
      final resolvedStreetName = resolvedStreetId.isNotEmpty
          ? (streetResult?.streetName ?? '')
          : '';
      if (interested &&
          (resolvedStreetId.isEmpty || resolvedStreetName.isEmpty)) {
        if (mounted) {
          setState(() => _isSubmittingResponse = false);
          _showSnack(
            'Could not verify your current street from GPS. Check location and try again.',
            isError: true,
          );
          unawaited(_checkNearbyDrivers());
        }
        return;
      }
      if (resolvedStreetId.isNotEmpty &&
          !driver.coversStreet(
            streetId: resolvedStreetId,
            streetName: resolvedStreetName,
          )) {
        if (mounted) {
          setState(() => _isSubmittingResponse = false);
          _showSnack(
            'Your current street changed. Nearby drivers refreshed — please choose again.',
            isError: true,
          );
          unawaited(_checkNearbyDrivers());
        }
        return;
      }

      await CustomerProximityService.submitResponse(
        routeId: driver.routeId,
        streetId: resolvedStreetId.isNotEmpty
            ? resolvedStreetId
            : driver.streetId,
        streetName: resolvedStreetId.isNotEmpty
            ? resolvedStreetName
            : driver.streetName,
        driverName: driver.driverName,
        interested: interested,
        preferredTime: time,
        location: location?.point,
        locationAccuracy: location?.accuracy,
        locationCapturedAt: location?.capturedAt,
      );
      if (mounted) {
        setState(() {
          _responseStatus[driver.routeId] = interested
              ? 'interested'
              : 'not_interested';
          _isSubmittingResponse = false;
        });
        _showSnack(
          interested
              ? '✅ Great! Driver has been notified.'
              : '👍 Response recorded.',
        );
      }
    } on StateError catch (_) {
      if (mounted) {
        setState(() => _isSubmittingResponse = false);
        _showSnack(
          'Exact GPS location is required. Enable precise location and try again.',
          isError: true,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmittingResponse = false);
        _showSnack('Failed to submit response', isError: true);
      }
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.poppins(fontSize: 13 * _fs)),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: EdgeInsets.all(_hPad),
      ),
    );
  }

  String _formatDistance(double meters) {
    return DriverProximityEngine.formatDistance(meters);
  }

  void _goToBookEvent() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const EventBookingScreen()),
    );
  }

  // ============================================================
  //  BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1824),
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
            _buildBackgroundGlow(
              top: -120,
              left: -120,
              color: AppColors.accent.withValues(alpha: 0.12),
              size: _sw * 0.85,
            ),
            _buildBackgroundGlow(
              bottom: -100,
              right: -100,
              color: AppColors.blue.withValues(alpha: 0.08),
              size: _sw * 0.75,
            ),
            SafeArea(
              child: FadeTransition(
                opacity: _fadeAnim,
                child: SlideTransition(
                  position: _slideAnim,
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.symmetric(horizontal: _hPad),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(height: _sh * 0.02),
                        _buildHeader(),
                        SizedBox(height: _sh * 0.018),
                        if (_showNotificationBanner) _buildNotificationBanner(),
                        if (_nearbyDrivers.isNotEmpty) ...[
                          SizedBox(height: _sh * 0.008),
                          _buildNearbyDriverSection(),
                        ] else ...[
                          SizedBox(height: _sh * 0.008),
                          _buildDriverCard(),
                        ],
                        SizedBox(height: _sh * 0.025),
                        _buildEventCard(),
                        SizedBox(height: _sh * 0.025),
                        _buildTodayOrders(),
                        SizedBox(height: _sh * 0.04),
                      ],
                    ),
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
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome Back,',
                style: GoogleFonts.poppins(
                  fontSize: 13 * _fs,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '$_customerName!',
                style: GoogleFonts.poppins(
                  fontSize: 20 * _fs,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_nearbyDrivers.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(right: 8),
                padding: EdgeInsets.symmetric(
                  horizontal: _sw < 360 ? 7 : 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.green.withValues(alpha: 0.4),
                  ),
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
                    const SizedBox(width: 4),
                    Text(
                      _sw < 360 ? 'Nearby!' : 'Driver Nearby!',
                      style: GoogleFonts.poppins(
                        fontSize: 10 * _fs,
                        color: Colors.green,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            Container(
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: IconButton(
                padding: EdgeInsets.all(_sw < 360 ? 6 : 8),
                constraints: BoxConstraints(
                  minWidth: _sw < 360 ? 36 : 44,
                  minHeight: _sw < 360 ? 36 : 44,
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const NotificationsScreen(),
                  ),
                ),
                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(
                      Icons.notifications_none_rounded,
                      color: AppColors.textPrimary,
                      size: _sw < 360 ? 22 : 26,
                    ),
                    if (_nearbyDrivers.isNotEmpty)
                      Positioned(
                        top: -2,
                        right: -2,
                        child: Container(
                          width: 9,
                          height: 9,
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildNotificationBanner() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      margin: const EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.all(_sw < 360 ? 10 : 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.orange.withValues(alpha: 0.2),
            Colors.amber.withValues(alpha: 0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          const Text('🚚', style: TextStyle(fontSize: 22)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'A driver is in your area!',
                  style: GoogleFonts.poppins(
                    fontSize: 13 * _fs,
                    fontWeight: FontWeight.w600,
                    color: Colors.orange,
                  ),
                ),
                if (_bannerVanItems.isNotEmpty)
                  Text(
                    '🛒 ${_bannerVanItems.take(3).join(', ')}',
                    style: GoogleFonts.poppins(
                      fontSize: 11 * _fs,
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                Text(
                  'Scroll down to respond',
                  style: GoogleFonts.poppins(
                    fontSize: 11 * _fs,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => setState(() => _showNotificationBanner = false),
            child: const Icon(
              Icons.close_rounded,
              size: 18,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNearbyDriverSection() {
    return Column(
      children: _nearbyDrivers.map((driver) {
        final responded = _responseStatus.containsKey(driver.routeId);
        final status = _responseStatus[driver.routeId] ?? '';
        final isInterested = status == 'interested';

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(_cardRadius),
            border: Border.all(
              color: Colors.green.withValues(alpha: 0.4),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.green.withValues(alpha: 0.12),
                blurRadius: 30,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  _sw < 360 ? 12 : 16,
                  _sw < 360 ? 12 : 16,
                  _sw < 360 ? 12 : 16,
                  0,
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        _pulsingDot(),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Driver is RIGHT OUTSIDE! 🚚',
                            style: GoogleFonts.poppins(
                              fontSize: 14 * _fs,
                              fontWeight: FontWeight.w700,
                              color: Colors.green,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _formatDistance(driver.distanceMeters),
                            style: GoogleFonts.poppins(
                              fontSize: 9 * _fs,
                              color: Colors.green,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Container(
                          width: _sw < 360 ? 42 : 50,
                          height: _sw < 360 ? 42 : 50,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AppColors.accent, AppColors.blue],
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Center(
                            child: Text(
                              driver.driverName.isNotEmpty
                                  ? driver.driverName[0].toUpperCase()
                                  : 'D',
                              style: TextStyle(
                                fontSize: _sw < 360 ? 18.0 : 22.0,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                driver.driverName,
                                style: GoogleFonts.poppins(
                                  fontSize: 15 * _fs,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.location_on_rounded,
                                    size: 13,
                                    color: AppColors.textMuted,
                                  ),
                                  const SizedBox(width: 3),
                                  Expanded(
                                    child: Text(
                                      driver.streetName,
                                      style: GoogleFonts.poppins(
                                        fontSize: 11 * _fs,
                                        color: AppColors.textMuted,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: _sw < 360 ? 10 : 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.directions_car_rounded,
                            size: 15,
                            color: AppColors.accent,
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              driver.vehicleName,
                              style: GoogleFonts.poppins(
                                fontSize: 12 * _fs,
                                color: AppColors.textPrimary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 12,
                            color: AppColors.border,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            driver.vehiclePlate,
                            style: GoogleFonts.poppins(
                              fontSize: 12 * _fs,
                              fontWeight: FontWeight.w600,
                              color: AppColors.accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
              if (_showMap && _customerPosition != null)
                _buildProximityMap(driver),
              GestureDetector(
                onTap: () => setState(() => _showMap = !_showMap),
                child: Container(
                  margin: EdgeInsets.symmetric(horizontal: _hPad - 4),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.blue.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.blue.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _showMap ? Icons.map_rounded : Icons.map_outlined,
                        size: 15,
                        color: AppColors.blue,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        _showMap ? 'Hide Map' : 'Show on Map',
                        style: GoogleFonts.poppins(
                          fontSize: 12 * _fs,
                          color: AppColors.blue,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (_sw >= 360) ...[
                        const SizedBox(width: 4),
                        Text(
                          '(100 meter radius)',
                          style: GoogleFonts.poppins(
                            fontSize: 10 * _fs,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: EdgeInsets.fromLTRB(_hPad - 4, 0, _hPad - 4, 14),
                child: responded
                    ? _buildAlreadyRespondedUI(driver, isInterested)
                    : _buildResponseButtons(driver),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildProximityMap(NearbyDriver driver) {
    final mapHeight = (_sh * 0.25).clamp(160.0, 220.0);
    return Container(
      height: mapHeight,
      margin: EdgeInsets.fromLTRB(_hPad - 4, 0, _hPad - 4, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _customerPosition!,
                initialZoom: 17.0,
                interactionOptions: const InteractionOptions(
                  flags:
                      InteractiveFlag.pinchZoom | InteractiveFlag.doubleTapZoom,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.whippybois.app',
                ),
                CircleLayer(
                  circles: [
                    CircleMarker(
                      point: _customerPosition!,
                      radius: 100,
                      useRadiusInMeter: true,
                      color: AppColors.accent.withValues(alpha: 0.10),
                      borderColor: AppColors.accent.withValues(alpha: 0.5),
                      borderStrokeWidth: 1.5,
                    ),
                  ],
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _customerPosition!,
                      width: 38,
                      height: 38,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.blue,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2.5),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.blue.withValues(alpha: 0.5),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.person_rounded,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ),
                    if (driver.distanceMeters <=
                        CustomerProximityService.proximityRadiusMeters)
                      Marker(
                        point: driver.location,
                        width: 38,
                        height: 38,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.green,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2.5),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.green.withValues(alpha: 0.5),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.local_shipping_rounded,
                            color: Colors.white,
                            size: 15,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            Positioned(
              bottom: 8,
              left: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '🔒 Driver visible only within 100 meters',
                  style: GoogleFonts.poppins(
                    fontSize: 9,
                    color: Colors.white70,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResponseButtons(NearbyDriver driver) {
    final btnHeight = _sw < 360 ? 46.0 : 52.0;
    return Column(
      children: [
        Text(
          'Would you like something from the driver?',
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(
            fontSize: 12 * _fs,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: _isSubmittingResponse
                    ? null
                    : () => _submitResponse(driver, false),
                child: Container(
                  height: btnHeight,
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.red.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.close_rounded,
                          color: Colors.red,
                          size: 18,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            'No Thanks',
                            style: GoogleFonts.poppins(
                              fontSize: 13 * _fs,
                              fontWeight: FontWeight.w600,
                              color: Colors.red,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: GestureDetector(
                onTap: _isSubmittingResponse
                    ? null
                    : () => _submitResponse(driver, true),
                child: Container(
                  height: btnHeight,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.accent, AppColors.blue],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.accent.withValues(alpha: 0.3),
                        blurRadius: 15,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Center(
                    child: _isSubmittingResponse
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.check_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  _sw < 360
                                      ? "Interested!"
                                      : "Yes, I'm Interested!",
                                  style: GoogleFonts.poppins(
                                    fontSize: 13 * _fs,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAlreadyRespondedUI(NearbyDriver driver, bool interested) {
    return Container(
      padding: EdgeInsets.all(_sw < 360 ? 10 : 14),
      decoration: BoxDecoration(
        color: interested
            ? Colors.green.withValues(alpha: 0.08)
            : Colors.grey.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: interested
              ? Colors.green.withValues(alpha: 0.3)
              : Colors.grey.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Icon(
            interested ? Icons.check_circle_rounded : Icons.cancel_rounded,
            color: interested ? Colors.green : Colors.grey,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  interested ? 'Response Sent ✅' : 'You declined',
                  style: GoogleFonts.poppins(
                    fontSize: 13 * _fs,
                    fontWeight: FontWeight.w600,
                    color: interested ? Colors.green : Colors.grey,
                  ),
                ),
                Text(
                  interested
                      ? "The driver knows you're interested!"
                      : 'Changed your mind? Tap to respond again.',
                  style: GoogleFonts.poppins(
                    fontSize: 11 * _fs,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (!interested)
            GestureDetector(
              onTap: () =>
                  setState(() => _responseStatus.remove(driver.routeId)),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Change',
                  style: GoogleFonts.poppins(
                    fontSize: 11 * _fs,
                    color: AppColors.accent,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDriverCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(_sw < 360 ? 14 : 20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(_cardRadius),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 40,
            offset: const Offset(0, 20),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.textMuted.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.local_shipping_rounded,
                  color: AppColors.textMuted,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'No driver nearby right now',
                      style: GoogleFonts.poppins(
                        fontSize: 14 * _fs,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      _locationGranted
                          ? "You'll be notified when a driver is within 100 meters"
                          : 'Enable location to see nearby drivers',
                      style: GoogleFonts.poppins(
                        fontSize: 11 * _fs,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (!_locationGranted)
            GestureDetector(
              onTap: _requestLocation,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.accent.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.location_on_rounded,
                      color: AppColors.accent,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Tap to enable location — so we can show you nearby drivers',
                        style: GoogleFonts.poppins(
                          fontSize: 12 * _fs,
                          color: AppColors.accent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: AppColors.textMuted.withValues(alpha: 0.5),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Watching for drivers in your area...',
                      style: GoogleFonts.poppins(
                        fontSize: 12 * _fs,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: _checkNearbyDrivers,
                    child: const Icon(
                      Icons.refresh_rounded,
                      size: 16,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEventCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(_sw < 360 ? 14 : 20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(_cardRadius),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 40,
            offset: const Offset(0, 20),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.blue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.event_available_rounded,
                  color: AppColors.blue,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Book for an Event',
                      style: GoogleFonts.poppins(
                        fontSize: 15 * _fs,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Wedding, corporate, or party',
                      style: GoogleFonts.poppins(
                        fontSize: 11 * _fs,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: _sw < 360 ? 14 : 18),
          GestureDetector(
            onTap: _goToBookEvent,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_today_rounded,
                    color: AppColors.accent,
                    size: 17,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Select Event Date',
                      style: GoogleFonts.poppins(
                        fontSize: 13 * _fs,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: AppColors.textMuted,
                    size: 13,
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: _sw < 360 ? 12 : 16),
          SizedBox(
            width: double.infinity,
            height: _sw < 360 ? 48 : 54,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.accent, AppColors.blue],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: ElevatedButton(
                onPressed: _goToBookEvent,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Book Event Package',
                      style: GoogleFonts.poppins(
                        fontSize: 15 * _fs,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.event_rounded,
                      color: Colors.white,
                      size: 17,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  //  Today's Orders — state-based, no StreamBuilder, no reload loop
  // ============================================================
  Widget _buildTodayOrders() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Today's Bookings",
                style: GoogleFonts.poppins(
                  fontSize: 15 * _fs,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              Row(
                children: [
                  // Manual refresh button
                  GestureDetector(
                    onTap: _loadTodayOrders,
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Icon(
                        Icons.refresh_rounded,
                        size: 15,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const OrdersScreen()),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.accent.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        'See All →',
                        style: GoogleFonts.poppins(
                          fontSize: 11 * _fs,
                          color: AppColors.accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Loading state
        if (_ordersLoading)
          Container(
            height: 90,
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(_cardRadius),
              border: Border.all(color: AppColors.border),
            ),
            child: const Center(
              child: CircularProgressIndicator(
                color: AppColors.accent,
                strokeWidth: 2,
              ),
            ),
          )
        // Error state
        else if (_ordersError)
          GestureDetector(
            onTap: _loadTodayOrders,
            child: Container(
              padding: EdgeInsets.all(_sw < 360 ? 14 : 18),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(_cardRadius),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: Colors.orange,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Failed to load bookings. Tap to retry.',
                      style: GoogleFonts.poppins(
                        fontSize: 12 * _fs,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.refresh_rounded,
                    color: AppColors.accent,
                    size: 16,
                  ),
                ],
              ),
            ),
          )
        // Empty state
        else if (_todayOrders.isEmpty)
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              vertical: _sw < 360 ? 24 : 30,
              horizontal: 20,
            ),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(_cardRadius),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                const Text('📋', style: TextStyle(fontSize: 30)),
                const SizedBox(height: 10),
                Text(
                  'No bookings today',
                  style: GoogleFonts.poppins(
                    fontSize: 13 * _fs,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Book an event above to get started',
                  style: GoogleFonts.poppins(
                    fontSize: 11 * _fs,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          )
        // Orders list
        else
          Column(
            children: _todayOrders.map((data) {
              final storedStatus = (data['status'] ?? 'pending')
                  .toString()
                  .trim()
                  .toLowerCase();
              final rawStatus = storedStatus == 'quoted'
                  ? 'approved'
                  : storedStatus == 'rejected'
                  ? 'cancelled'
                  : storedStatus;
              final eventType = data['eventType'] ?? 'Event';
              final adminQuote = data['adminQuote'] != null
                  ? (data['adminQuote'] as num).toDouble()
                  : null;
              final guestCount = data['numberOfPeople'] ?? 0;

              String locationStr = '';
              if (data['location'] is Map) {
                locationStr = (data['location'] as Map)['address'] ?? '';
              } else {
                locationStr = data['location']?.toString() ?? '';
              }

              final statusColor = _orderStatusColor(rawStatus);
              final statusLabel = _orderStatusLabel(rawStatus);
              final statusIcon = _orderStatusIcon(rawStatus);
              final emoji = _eventEmoji(eventType);

              return GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const OrdersScreen()),
                ),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: EdgeInsets.all(_sw < 360 ? 12 : 16),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(_cardRadius),
                    border: Border.all(
                      color: rawStatus == 'approved'
                          ? AppColors.accent.withValues(alpha: 0.5)
                          : AppColors.border,
                      width: rawStatus == 'approved' ? 1.5 : 1.0,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: rawStatus == 'approved'
                            ? AppColors.accent.withValues(alpha: 0.10)
                            : Colors.black.withValues(alpha: 0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: _sw < 360 ? 40 : 46,
                            height: _sw < 360 ? 40 : 46,
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Center(
                              child: Text(
                                emoji,
                                style: TextStyle(fontSize: _sw < 360 ? 18 : 22),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  eventType,
                                  style: GoogleFonts.poppins(
                                    fontSize: 14 * _fs,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 3),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.people_rounded,
                                      size: 12,
                                      color: AppColors.textMuted,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '$guestCount guests',
                                      style: GoogleFonts.poppins(
                                        fontSize: 11 * _fs,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: statusColor.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(statusIcon, size: 11, color: statusColor),
                                const SizedBox(width: 4),
                                Text(
                                  statusLabel,
                                  style: GoogleFonts.poppins(
                                    fontSize: 10 * _fs,
                                    fontWeight: FontWeight.w600,
                                    color: statusColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (locationStr.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.location_on_rounded,
                                size: 13,
                                color: Colors.green,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  locationStr,
                                  style: GoogleFonts.poppins(
                                    fontSize: 11 * _fs,
                                    color: AppColors.textMuted,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (rawStatus == 'approved' && adminQuote != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppColors.accent.withValues(alpha: 0.15),
                                AppColors.blue.withValues(alpha: 0.08),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.accent.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.verified_rounded,
                                color: AppColors.accent,
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Quoted price:',
                                style: GoogleFonts.poppins(
                                  fontSize: 11 * _fs,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '£${adminQuote.toStringAsFixed(0)}',
                                style: GoogleFonts.poppins(
                                  fontSize: 14 * _fs,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.accent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ] else if (rawStatus == 'approved' &&
                          adminQuote == null) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.accent.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.accent.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.verified_rounded,
                                color: AppColors.accent,
                                size: 14,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Approved! Quote will be sent shortly.',
                                style: GoogleFonts.poppins(
                                  fontSize: 11 * _fs,
                                  color: AppColors.accent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ] else if (rawStatus == 'pending') ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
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
                                Icons.hourglass_empty_rounded,
                                color: Colors.orange,
                                size: 14,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Waiting for a quote...',
                                style: GoogleFonts.poppins(
                                  fontSize: 11 * _fs,
                                  color: Colors.orange,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.touch_app_rounded,
                            size: 11,
                            color: AppColors.textMuted.withValues(alpha: 0.4),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Tap for full details',
                            style: GoogleFonts.poppins(
                              fontSize: 10 * _fs,
                              color: AppColors.textMuted.withValues(alpha: 0.4),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
      ],
    );
  }

  Color _orderStatusColor(String status) {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'approved':
        return AppColors.accent;
      case 'completed':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      default:
        return AppColors.textMuted;
    }
  }

  IconData _orderStatusIcon(String status) {
    switch (status) {
      case 'pending':
        return Icons.hourglass_empty_rounded;
      case 'approved':
        return Icons.verified_rounded;
      case 'completed':
        return Icons.check_circle_rounded;
      case 'cancelled':
        return Icons.cancel_rounded;
      default:
        return Icons.circle_outlined;
    }
  }

  String _orderStatusLabel(String status) {
    switch (status) {
      case 'pending':
        return 'Pending';
      case 'approved':
        return 'Approved';
      case 'completed':
        return 'Completed';
      case 'cancelled':
        return 'Cancelled';
      default:
        return status;
    }
  }

  String _eventEmoji(String eventType) {
    final t = eventType.toLowerCase();
    if (t.contains('wedding')) return '💍';
    if (t.contains('birthday')) return '🎂';
    if (t.contains('corporate')) return '💼';
    if (t.contains('conference')) return '🎤';
    if (t.contains('party')) return '🎉';
    if (t.contains('graduation')) return '🎓';
    if (t.contains('anniversary')) return '🥂';
    return '🎪';
  }

  Widget _pulsingDot() {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.5, end: 1.0),
      duration: const Duration(milliseconds: 900),
      builder: (_, v, child) => Opacity(
        opacity: v,
        child: Container(
          width: 10,
          height: 10,
          decoration: const BoxDecoration(
            color: Colors.green,
            shape: BoxShape.circle,
          ),
        ),
      ),
      onEnd: () => setState(() {}),
    );
  }

  Widget _buildBackgroundGlow({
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
