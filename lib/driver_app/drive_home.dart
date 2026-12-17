// import 'dart:async';
// import 'package:flutter/material.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:geolocator/geolocator.dart';
// import 'package:google_maps_flutter/google_maps_flutter.dart';
// import 'package:intl/intl.dart';
// import 'package:whippy_bois/utlis/app_theme.dart';

// class InterestedCustomer {
//   final String id;
//   final String customerId;
//   final String name;
//   final String address;
//   final GeoPoint location;
//   final DateTime interestedAt;
//   final bool notifiedArrival;
//   final bool served;

//   InterestedCustomer({
//     required this.id, required this.customerId, required this.name,
//     required this.address, required this.location,
//     required this.interestedAt, required this.notifiedArrival,
//     required this.served,
//   });

//   factory InterestedCustomer.fromFirestore(DocumentSnapshot doc) {
//     final d = doc.data() as Map<String, dynamic>;
//     return InterestedCustomer(
//       id: doc.id,
//       customerId: d['customerId'] ?? '',
//       name: d['customerName'] ?? 'Customer',
//       address: d['address'] ?? '',
//       location: d['location'] ?? const GeoPoint(0, 0),
//       interestedAt: d['interestedAt'] != null
//           ? (d['interestedAt'] as Timestamp).toDate() : DateTime.now(),
//       notifiedArrival: d['notifiedArrival'] ?? false,
//       served: d['served'] ?? false,
//     );
//   }

//   LatLng get latLng => LatLng(location.latitude, location.longitude);

//   double distanceTo(double lat, double lng) =>
//       Geolocator.distanceBetween(lat, lng, location.latitude, location.longitude);
// }

// class AssignedStreet {
//   final String id;
//   final String name;
//   final bool isActive;

//   AssignedStreet({required this.id, required this.name, required this.isActive});

//   factory AssignedStreet.fromFirestore(DocumentSnapshot doc) {
//     final d = doc.data() as Map<String, dynamic>;
//     return AssignedStreet(
//       id: doc.id,
//       name: d['streetName'] ?? '',
//       isActive: d['isActive'] ?? true,
//     );
//   }
// }

// // ============================================================
// //  FIREBASE SERVICE
// // ============================================================x
// class DriverService {
//   static final _db = FirebaseFirestore.instance;
//   static final _auth = FirebaseAuth.instance;
//   static String? get uid => _auth.currentUser?.uid;

//   static Stream<DocumentSnapshot> driverStream() {
//     final id = uid;
//     if (id == null) return const Stream.empty();
//     return _db.collection('drivers').doc(id).snapshots();
//   }

//   static Stream<List<AssignedStreet>> streetsStream() {
//     final id = uid;
//     if (id == null) return Stream.value([]);
//     final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
//     return _db
//         .collection('active_routes')
//         .where('driverId', isEqualTo: id)
//         .where('date', isEqualTo: today)
//         .snapshots()
//         .map((s) => s.docs.map(AssignedStreet.fromFirestore).toList());
//   }

//   static Stream<List<InterestedCustomer>> customersStream() {
//     final id = uid;
//     if (id == null) return Stream.value([]);
//     final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
//     return _db
//         .collection('route_responses')
//         .where('driverId', isEqualTo: id)
//         .where('date', isEqualTo: today)
//         .where('interested', isEqualTo: true)
//         .snapshots()
//         .map((s) {
//           final list = s.docs.map(InterestedCustomer.fromFirestore).toList();
//           list.sort((a, b) => b.interestedAt.compareTo(a.interestedAt));
//           return list;
//         });
//   }

//   static Stream<int> unreadStream() {
//     final id = uid;
//     if (id == null) return Stream.value(0);
//     return _db
//         .collection('notifications')
//         .where('driverId', isEqualTo: id)
//         .where('read', isEqualTo: false)
//         .snapshots()
//         .map((s) => s.docs.length);
//   }

//   static Future<void> updateLocation(double lat, double lng) async {
//     final id = uid;
//     if (id == null) return;
//     await _db.collection('drivers').doc(id).update({
//       'location': GeoPoint(lat, lng),
//       'lastSeen': FieldValue.serverTimestamp(),
//     });
//   }

//   static Future<void> setOnline(bool val) async {
//     final id = uid;
//     if (id == null) return;
//     await _db.collection('drivers').doc(id).update({
//       'isOnline': val,
//       'lastSeen': FieldValue.serverTimestamp(),
//     });
//   }

//   static Future<void> startRoute() async {
//     final id = uid;
//     if (id == null) return;
//     await _db.collection('drivers').doc(id).update({
//       'routeStatus': 'active',
//       'routeStartedAt': FieldValue.serverTimestamp(),
//     });
//   }

//   // ✅ 100 yard (91m) — customer ko notify karo
//   static Future<void> notifyArrival(InterestedCustomer c, String driverName) async {
//     await _db.collection('notifications').add({
//       'userId': c.customerId,
//       'type': 'driver_outside',
//       'title': 'Driver Bahar Hai! 🚐',
//       'body': '$driverName aapke ghar ke bahar hai — jaldi aao!',
//       'read': false,
//       'forCustomer': true,
//       'bookingId': c.id,
//       'createdAt': FieldValue.serverTimestamp(),
//     });
//     await _db.collection('route_responses').doc(c.id).update({
//       'notifiedArrival': true,
//       'arrivedAt': FieldValue.serverTimestamp(),
//     });
//   }

//   static Future<void> markServed(String responseId) async {
//     await _db.collection('route_responses').doc(responseId).update({
//       'served': true,
//       'servedAt': FieldValue.serverTimestamp(),
//     });
//   }
// }

// // ============================================================
// //  SCREEN
// // ============================================================
// class DriverDashboardScreen extends StatefulWidget {
//   const DriverDashboardScreen({super.key});

//   @override
//   State<DriverDashboardScreen> createState() => _DriverDashboardScreenState();
// }

// class _DriverDashboardScreenState extends State<DriverDashboardScreen>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _animCtrl;
//   late Animation<double> _fadeAnim;
//   late Animation<Offset> _slideAnim;

//   GoogleMapController? _mapCtrl;
//   bool _mapView = false;

//   Map<String, dynamic> _driverData = {};
//   List<AssignedStreet> _streets = [];
//   List<InterestedCustomer> _customers = [];
//   int _unreadCount = 0;
//   bool _isOnline = false;
//   bool _routeActive = false;
//   bool _isLoading = true;
//   Position? _myPos;

//   Set<Marker> _markers = {};
//   Set<Circle> _circles = {};

//   StreamSubscription? _driverSub;
//   StreamSubscription<List<AssignedStreet>>? _streetsSub;
//   StreamSubscription<List<InterestedCustomer>>? _customersSub;
//   StreamSubscription<int>? _unreadSub;
//   StreamSubscription<Position>? _locationSub;

//   @override
//   void initState() {
//     super.initState();
//     _animCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 750));
//     _fadeAnim = Tween<double>(begin: 0, end: 1)
//         .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
//     _slideAnim = Tween<Offset>(begin: const Offset(0, 0.25), end: Offset.zero)
//         .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
//     _animCtrl.forward();
//     _init();
//   }

//   @override
//   void dispose() {
//     _animCtrl.dispose();
//     _driverSub?.cancel();
//     _streetsSub?.cancel();
//     _customersSub?.cancel();
//     _unreadSub?.cancel();
//     _locationSub?.cancel();
//     _mapCtrl?.dispose();
//     super.dispose();
//   }

//   Future<void> _init() async {
//     _driverSub = DriverService.driverStream().listen((doc) {
//       if (!doc.exists || !mounted) return;
//       final d = doc.data() as Map<String, dynamic>;
//       setState(() {
//         _driverData = d;
//         _isOnline = d['isOnline'] ?? false;
//         _routeActive = (d['routeStatus'] ?? '') == 'active';
//         _isLoading = false;
//       });
//     });

//     _streetsSub = DriverService.streetsStream().listen((list) {
//       if (mounted) setState(() => _streets = list);
//     });

//     _customersSub = DriverService.customersStream().listen((list) {
//       if (mounted) {
//         setState(() => _customers = list);
//         _rebuildMarkers();
//         if (_myPos != null) _checkProximity(_myPos!);
//       }
//     });

//     _unreadSub = DriverService.unreadStream().listen((c) {
//       if (mounted) setState(() => _unreadCount = c);
//     });

//     await _initLocation();
//   }

//   Future<void> _initLocation() async {
//     LocationPermission perm = await Geolocator.checkPermission();
//     if (perm == LocationPermission.denied) {
//       perm = await Geolocator.requestPermission();
//     }
//     if (perm == LocationPermission.deniedForever) return;

//     _locationSub = Geolocator.getPositionStream(
//       locationSettings: const LocationSettings(
//           accuracy: LocationAccuracy.high, distanceFilter: 15),
//     ).listen((pos) async {
//       if (!mounted) return;
//       setState(() { _myPos = pos; _rebuildMarkers(); });
//       if (_isOnline) await DriverService.updateLocation(pos.latitude, pos.longitude);
//       _checkProximity(pos);
//       if (_mapCtrl != null && _mapView) {
//         _mapCtrl!.animateCamera(
//             CameraUpdate.newLatLng(LatLng(pos.latitude, pos.longitude)));
//       }
//     });
//   }

//   void _checkProximity(Position pos) {
//     for (final c in _customers) {
//       if (c.notifiedArrival || c.served) continue;
//       if (c.distanceTo(pos.latitude, pos.longitude) <= 91) {
//         DriverService.notifyArrival(c, _driverData['name'] ?? 'Driver');
//       }
//     }
//   }

//   void _rebuildMarkers() {
//     final markers = <Marker>{};
//     final circles = <Circle>{};

//     if (_myPos != null) {
//       markers.add(Marker(
//         markerId: const MarkerId('driver'),
//         position: LatLng(_myPos!.latitude, _myPos!.longitude),
//         icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
//         infoWindow: const InfoWindow(title: '🚐 Aap'),
//       ));
//       circles.add(Circle(
//         circleId: const CircleId('radius'),
//         center: LatLng(_myPos!.latitude, _myPos!.longitude),
//         radius: 91,
//         fillColor: AppColors.accent.withOpacity(0.08),
//         strokeColor: AppColors.accent.withOpacity(0.4),
//         strokeWidth: 2,
//       ));
//     }

//     for (final c in _customers) {
//       if (c.served) continue;
//       final isNear = _myPos != null &&
//           c.distanceTo(_myPos!.latitude, _myPos!.longitude) <= 91;
//       markers.add(Marker(
//         markerId: MarkerId(c.id),
//         position: c.latLng,
//         icon: BitmapDescriptor.defaultMarkerWithHue(
//             isNear ? BitmapDescriptor.hueGreen : BitmapDescriptor.hueOrange),
//         infoWindow: InfoWindow(title: c.name, snippet: c.address),
//       ));
//     }

//     setState(() { _markers = markers; _circles = circles; });
//   }

//   Future<void> _toggleOnline() async {
//     final v = !_isOnline;
//     setState(() => _isOnline = v);
//     await DriverService.setOnline(v);
//     _showSnack(v ? 'Online Ho Gaye! 🟢' : 'Offline Ho Gaye');
//   }

//   Future<void> _startRoute() async {
//     await DriverService.startRoute();
//     setState(() => _routeActive = true);
//     _showSnack('Route Start Ho Gaya! 🚐');
//   }

//   void _showSnack(String msg, {bool isError = false}) {
//     if (!mounted) return;
//     ScaffoldMessenger.of(context).showSnackBar(SnackBar(
//       content: Text(msg, style: GoogleFonts.poppins(fontSize: 13)),
//       backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
//       behavior: SnackBarBehavior.floating,
//       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//       margin: const EdgeInsets.all(16),
//     ));
//   }

//   // ============================================================
//   //  BUILD
//   // ============================================================
//   @override
//   Widget build(BuildContext context) {
//     if (_isLoading) {
//       return Scaffold(
//         backgroundColor: const Color(0xFF0A0F1E),
//         body: Center(child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             const CircularProgressIndicator(color: AppColors.accent),
//             const SizedBox(height: 14),
//             Text('Loading...', style: GoogleFonts.poppins(fontSize: 13, color: AppColors.textMuted)),
//           ],
//         )),
//       );
//     }

//     return Scaffold(
//       body: Container(
//         decoration: const BoxDecoration(
//           gradient: LinearGradient(
//             colors: [Color(0xFF0A0F1E), Color(0xFF0D1824)],
//             begin: Alignment.topCenter, end: Alignment.bottomCenter,
//           ),
//         ),
//         child: Stack(
//           children: [
//             _glow(top: -100, left: -100, color: AppColors.accent.withOpacity(0.10), size: 300),
//             _glow(bottom: -80, right: -80, color: AppColors.blue.withOpacity(0.08), size: 260),
//             SafeArea(
//               child: FadeTransition(
//                 opacity: _fadeAnim,
//                 child: SlideTransition(
//                   position: _slideAnim,
//                   child: Column(
//                     children: [
//                       _buildHeader(),
//                       const SizedBox(height: 12),
//                       _buildOnlineStrip(),
//                       const SizedBox(height: 12),
//                       _buildViewToggle(),
//                       const SizedBox(height: 12),
//                       Expanded(child: _mapView ? _buildMapView() : _buildListView()),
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

//   // ── HEADER ──
//   Widget _buildHeader() {
//     return Padding(
//       padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
//       child: Row(
//         children: [
//           Expanded(
//             child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//               Text('Whippy Bois 🚐',
//                   style: GoogleFonts.poppins(
//                       fontSize: 11, color: AppColors.accent,
//                       fontWeight: FontWeight.w600, letterSpacing: 1)),
//               Text(_driverData['name'] ?? 'Driver',
//                   style: GoogleFonts.poppins(
//                       fontSize: 20, fontWeight: FontWeight.w700,
//                       color: AppColors.textPrimary)),
//             ]),
//           ),
//           GestureDetector(
//             onTap: () { /* Navigate to DriverNotificationsScreen */ },
//             child: Stack(children: [
//               Container(
//                 width: 46, height: 46,
//                 decoration: BoxDecoration(
//                   color: AppColors.card,
//                   borderRadius: BorderRadius.circular(14),
//                   border: Border.all(color: AppColors.border),
//                 ),
//                 child: const Icon(Icons.notifications_none_rounded,
//                     color: AppColors.textPrimary, size: 22),
//               ),
//               if (_unreadCount > 0)
//                 Positioned(
//                   top: 6, right: 6,
//                   child: Container(
//                     width: 17, height: 17,
//                     decoration: BoxDecoration(
//                       color: Colors.red, shape: BoxShape.circle,
//                       border: Border.all(color: AppColors.card, width: 2),
//                     ),
//                     child: Center(
//                       child: Text(
//                         _unreadCount > 9 ? '9+' : '$_unreadCount',
//                         style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
//                       ),
//                     ),
//                   ),
//                 ),
//             ]),
//           ),
//         ],
//       ),
//     );
//   }

//   // ── ONLINE STRIP ──
//   Widget _buildOnlineStrip() {
//     return Padding(
//       padding: const EdgeInsets.symmetric(horizontal: 20),
//       child: GestureDetector(
//         onTap: _toggleOnline,
//         child: AnimatedContainer(
//           duration: const Duration(milliseconds: 300),
//           padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
//           decoration: BoxDecoration(
//             color: _isOnline ? Colors.green.withOpacity(0.08) : AppColors.card,
//             borderRadius: BorderRadius.circular(16),
//             border: Border.all(
//                 color: _isOnline ? Colors.green.withOpacity(0.4) : AppColors.border),
//           ),
//           child: Row(children: [
//             AnimatedContainer(
//               duration: const Duration(milliseconds: 300),
//               width: 10, height: 10,
//               decoration: BoxDecoration(
//                 color: _isOnline ? Colors.green : Colors.grey,
//                 shape: BoxShape.circle,
//                 boxShadow: _isOnline
//                     ? [BoxShadow(color: Colors.green.withOpacity(0.5), blurRadius: 6, spreadRadius: 2)]
//                     : [],
//               ),
//             ),
//             const SizedBox(width: 10),
//             Expanded(
//               child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//                 Text(
//                   _isOnline ? 'Online — Customers dekh sakte hain' : 'Offline — Customers nahi dekh sakte',
//                   style: GoogleFonts.poppins(
//                       fontSize: 12, fontWeight: FontWeight.w600,
//                       color: _isOnline ? Colors.green : AppColors.textMuted),
//                 ),
//                 Text(
//                   _isOnline ? '${_customers.length} interested aaj' : 'Online ho kar route start karo',
//                   style: GoogleFonts.poppins(fontSize: 10, color: AppColors.textMuted),
//                 ),
//               ]),
//             ),
//             Switch.adaptive(
//               value: _isOnline,
//               onChanged: (_) => _toggleOnline(),
//               activeColor: Colors.green,
//               inactiveThumbColor: Colors.grey,
//             ),
//           ]),
//         ),
//       ),
//     );
//   }

//   // ── VIEW TOGGLE ──
//   Widget _buildViewToggle() {
//     return Padding(
//       padding: const EdgeInsets.symmetric(horizontal: 20),
//       child: Container(
//         padding: const EdgeInsets.all(4),
//         decoration: BoxDecoration(
//           color: AppColors.card,
//           borderRadius: BorderRadius.circular(16),
//           border: Border.all(color: AppColors.border),
//         ),
//         child: Row(children: [
//           Expanded(child: _toggleBtn('Customers', Icons.people_rounded, !_mapView,
//               () => setState(() => _mapView = false))),
//           const SizedBox(width: 4),
//           Expanded(child: _toggleBtn('Map', Icons.map_rounded, _mapView,
//               () => setState(() => _mapView = true))),
//         ]),
//       ),
//     );
//   }

//   Widget _toggleBtn(String label, IconData icon, bool active, VoidCallback onTap) {
//     return GestureDetector(
//       onTap: onTap,
//       child: AnimatedContainer(
//         duration: const Duration(milliseconds: 200),
//         padding: const EdgeInsets.symmetric(vertical: 10),
//         decoration: BoxDecoration(
//           gradient: active
//               ? const LinearGradient(colors: [AppColors.accent, AppColors.blue])
//               : null,
//           borderRadius: BorderRadius.circular(12),
//         ),
//         child: Row(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Icon(icon, size: 15, color: active ? Colors.white : AppColors.textMuted),
//             const SizedBox(width: 6),
//             Text(label, style: GoogleFonts.poppins(
//                 fontSize: 12,
//                 fontWeight: active ? FontWeight.w600 : FontWeight.w400,
//                 color: active ? Colors.white : AppColors.textMuted)),
//           ],
//         ),
//       ),
//     );
//   }

//   // ============================================================
//   //  MAP VIEW
//   // ============================================================
//   Widget _buildMapView() {
//     final initial = _myPos != null
//         ? LatLng(_myPos!.latitude, _myPos!.longitude)
//         : const LatLng(24.8607, 67.0011);

//     return Stack(children: [
//       ClipRRect(
//         borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
//         child: GoogleMap(
//           initialCameraPosition: CameraPosition(target: initial, zoom: 15),
//           onMapCreated: (ctrl) => setState(() => _mapCtrl = ctrl),
//           myLocationEnabled: true,
//           myLocationButtonEnabled: false,
//           zoomControlsEnabled: false,
//           mapToolbarEnabled: false,
//           markers: _markers,
//           circles: _circles,
//         ),
//       ),
//       // Legend
//       Positioned(
//         top: 12, left: 12,
//         child: Container(
//           padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
//           decoration: BoxDecoration(
//             color: const Color(0xE60D1824),
//             borderRadius: BorderRadius.circular(12),
//             border: Border.all(color: AppColors.border),
//           ),
//           child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//             _legendDot(Colors.blue, '🚐 Aap'),
//             const SizedBox(height: 4),
//             _legendDot(Colors.orange, 'Customer'),
//             const SizedBox(height: 4),
//             _legendDot(Colors.green, 'Nearby <100yd'),
//           ]),
//         ),
//       ),
//       // My location
//       Positioned(
//         top: 12, right: 12,
//         child: GestureDetector(
//           onTap: () {
//             if (_myPos != null && _mapCtrl != null) {
//               _mapCtrl!.animateCamera(CameraUpdate.newLatLngZoom(
//                   LatLng(_myPos!.latitude, _myPos!.longitude), 15));
//             }
//           },
//           child: Container(
//             width: 44, height: 44,
//             decoration: BoxDecoration(
//               color: const Color(0xE60D1824),
//               borderRadius: BorderRadius.circular(12),
//               border: Border.all(color: AppColors.border),
//             ),
//             child: const Icon(Icons.my_location_rounded, color: AppColors.accent, size: 20),
//           ),
//         ),
//       ),
//       // Stats bar
//       Positioned(
//         bottom: 16, left: 16, right: 16,
//         child: Container(
//           padding: const EdgeInsets.all(14),
//           decoration: BoxDecoration(
//             color: const Color(0xF00D1824),
//             borderRadius: BorderRadius.circular(18),
//             border: Border.all(color: AppColors.border),
//           ),
//           child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
//             _mapStat('${_customers.length}', 'Interested', Colors.orange),
//             Container(width: 1, height: 28, color: AppColors.border),
//             _mapStat(
//               '${_customers.where((c) => _myPos != null && c.distanceTo(_myPos!.latitude, _myPos!.longitude) <= 91 && !c.served).length}',
//               'Nearby', Colors.green,
//             ),
//             Container(width: 1, height: 28, color: AppColors.border),
//             _mapStat('${_customers.where((c) => c.served).length}', 'Served', AppColors.accent),
//           ]),
//         ),
//       ),
//     ]);
//   }

//   Widget _legendDot(Color color, String label) {
//     return Row(mainAxisSize: MainAxisSize.min, children: [
//       Container(width: 9, height: 9,
//           decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
//       const SizedBox(width: 6),
//       Text(label, style: GoogleFonts.poppins(fontSize: 10, color: AppColors.textPrimary)),
//     ]);
//   }

//   Widget _mapStat(String value, String label, Color color) {
//     return Column(children: [
//       Text(value, style: GoogleFonts.poppins(
//           fontSize: 18, fontWeight: FontWeight.w800, color: color)),
//       Text(label, style: GoogleFonts.poppins(fontSize: 10, color: AppColors.textMuted)),
//     ]);
//   }

//   // ============================================================
//   //  LIST VIEW
//   // ============================================================
//   Widget _buildListView() {
//     return SingleChildScrollView(
//       physics: const BouncingScrollPhysics(),
//       padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
//       child: Column(children: [
//         _buildStreetsCard(),
//         const SizedBox(height: 14),
//         _buildCustomersList(),
//         const SizedBox(height: 14),
//         _buildStartBtn(),
//       ]),
//     );
//   }

//   Widget _buildStreetsCard() {
//     return Container(
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: AppColors.card, borderRadius: BorderRadius.circular(20),
//         border: Border.all(color: AppColors.border),
//       ),
//       child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//         Row(children: [
//           Container(
//             padding: const EdgeInsets.all(8),
//             decoration: BoxDecoration(
//               color: AppColors.blue.withOpacity(0.12),
//               borderRadius: BorderRadius.circular(12),
//             ),
//             child: const Icon(Icons.alt_route_rounded, color: AppColors.blue, size: 18),
//           ),
//           const SizedBox(width: 10),
//           Text("Aaj Ki Streets", style: GoogleFonts.poppins(
//               fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
//           const Spacer(),
//           Text('${_streets.length}', style: GoogleFonts.poppins(
//               fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.blue)),
//         ]),
//         const SizedBox(height: 12),
//         if (_streets.isEmpty)
//           _hint(Icons.map_outlined, 'Koi street assign nahi')
//         else
//           Wrap(
//             spacing: 8, runSpacing: 8,
//             children: _streets.map((s) => Container(
//               padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
//               decoration: BoxDecoration(
//                 color: s.isActive ? AppColors.accent.withOpacity(0.10) : Colors.grey.withOpacity(0.08),
//                 borderRadius: BorderRadius.circular(20),
//                 border: Border.all(
//                     color: s.isActive ? AppColors.accent.withOpacity(0.3) : AppColors.border),
//               ),
//               child: Row(mainAxisSize: MainAxisSize.min, children: [
//                 Icon(Icons.place_rounded, size: 12,
//                     color: s.isActive ? AppColors.accent : Colors.grey),
//                 const SizedBox(width: 5),
//                 Text(s.name, style: GoogleFonts.poppins(
//                     fontSize: 12, fontWeight: FontWeight.w500,
//                     color: s.isActive ? AppColors.textPrimary : AppColors.textMuted)),
//               ]),
//             )).toList(),
//           ),
//       ]),
//     );
//   }

//   Widget _buildCustomersList() {
//     return Container(
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: AppColors.card, borderRadius: BorderRadius.circular(20),
//         border: Border.all(color: AppColors.border),
//       ),
//       child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//         Row(children: [
//           Container(
//             padding: const EdgeInsets.all(8),
//             decoration: BoxDecoration(
//               color: Colors.green.withOpacity(0.12), borderRadius: BorderRadius.circular(12),
//             ),
//             child: const Icon(Icons.people_rounded, color: Colors.green, size: 18),
//           ),
//           const SizedBox(width: 10),
//           Text('Interested Customers', style: GoogleFonts.poppins(
//               fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
//           const Spacer(),
//           if (_customers.isNotEmpty)
//             Container(
//               padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
//               decoration: BoxDecoration(
//                 gradient: const LinearGradient(colors: [AppColors.accent, AppColors.blue]),
//                 borderRadius: BorderRadius.circular(12),
//               ),
//               child: Text('${_customers.length}', style: GoogleFonts.poppins(
//                   fontSize: 12, color: Colors.white, fontWeight: FontWeight.w700)),
//             ),
//         ]),
//         const SizedBox(height: 12),
//         if (_customers.isEmpty)
//           _hint(Icons.person_search_rounded, 'Abhi koi interested nahi\nOnline ho ke route start karo')
//         else
//           ...List.generate(_customers.length, (i) {
//             final c = _customers[i];
//             final dist = _myPos != null
//                 ? c.distanceTo(_myPos!.latitude, _myPos!.longitude) : null;
//             final isNear = dist != null && dist <= 91;
//             final distStr = dist == null ? '' : dist < 1000
//                 ? '${dist.toInt()}m' : '${(dist / 1000).toStringAsFixed(1)}km';

//             return Container(
//               margin: const EdgeInsets.only(bottom: 10),
//               padding: const EdgeInsets.all(12),
//               decoration: BoxDecoration(
//                 color: c.served ? Colors.grey.withOpacity(0.05)
//                     : isNear ? Colors.green.withOpacity(0.07)
//                     : Colors.black.withOpacity(0.15),
//                 borderRadius: BorderRadius.circular(14),
//                 border: Border.all(
//                     color: c.served ? AppColors.border
//                         : isNear ? Colors.green.withOpacity(0.35)
//                         : AppColors.border),
//               ),
//               child: Row(children: [
//                 Container(
//                   width: 42, height: 42,
//                   decoration: BoxDecoration(
//                     gradient: c.served
//                         ? const LinearGradient(colors: [Colors.grey, Colors.blueGrey])
//                         : const LinearGradient(colors: [AppColors.accent, AppColors.blue]),
//                     borderRadius: BorderRadius.circular(12),
//                   ),
//                   child: Center(child: Text(
//                     c.name.substring(0, 1).toUpperCase(),
//                     style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
//                   )),
//                 ),
//                 const SizedBox(width: 10),
//                 Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//                   Text(c.name, style: GoogleFonts.poppins(
//                       fontSize: 13, fontWeight: FontWeight.w600,
//                       color: c.served ? AppColors.textMuted : AppColors.textPrimary)),
//                   Text(c.address, style: GoogleFonts.poppins(fontSize: 11, color: AppColors.textMuted),
//                       maxLines: 1, overflow: TextOverflow.ellipsis),
//                 ])),
//                 Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
//                   if (c.served)
//                     _badge('Served ✓', Colors.teal)
//                   else if (isNear)
//                     _badge('Bahar Hain! 📍', Colors.green)
//                   else if (distStr.isNotEmpty)
//                     Text(distStr, style: GoogleFonts.poppins(
//                         fontSize: 11, color: AppColors.textMuted, fontWeight: FontWeight.w500)),
//                   if (!c.served) ...[
//                     const SizedBox(height: 5),
//                     GestureDetector(
//                       onTap: () => DriverService.markServed(c.id),
//                       child: Container(
//                         padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//                         decoration: BoxDecoration(
//                           color: AppColors.accent.withOpacity(0.12),
//                           borderRadius: BorderRadius.circular(8),
//                           border: Border.all(color: AppColors.accent.withOpacity(0.3)),
//                         ),
//                         child: Text('Served', style: GoogleFonts.poppins(
//                             fontSize: 9, color: AppColors.accent, fontWeight: FontWeight.w600)),
//                       ),
//                     ),
//                   ],
//                 ]),
//               ]),
//             );
//           }),
//       ]),
//     );
//   }

//   Widget _buildStartBtn() {
//     return GestureDetector(
//       onTap: _routeActive ? null : _startRoute,
//       child: AnimatedContainer(
//         duration: const Duration(milliseconds: 300),
//         width: double.infinity, height: 58,
//         decoration: BoxDecoration(
//           gradient: _routeActive
//               ? LinearGradient(colors: [Colors.green.shade700, Colors.teal.shade600])
//               : const LinearGradient(colors: [AppColors.accent, AppColors.blue]),
//           borderRadius: BorderRadius.circular(18),
//           boxShadow: [BoxShadow(
//             color: (_routeActive ? Colors.green : AppColors.accent).withOpacity(0.3),
//             blurRadius: 18, offset: const Offset(0, 6),
//           )],
//         ),
//         child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
//           Icon(_routeActive ? Icons.directions_run_rounded : Icons.play_arrow_rounded,
//               color: Colors.white, size: 24),
//           const SizedBox(width: 10),
//           Text(_routeActive ? 'Route Active Hai 🚐' : 'Start Route',
//               style: GoogleFonts.poppins(
//                   fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
//         ]),
//       ),
//     );
//   }

//   Widget _badge(String text, Color color) => Container(
//     padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
//     decoration: BoxDecoration(
//       color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(10),
//       border: Border.all(color: color.withOpacity(0.3)),
//     ),
//     child: Text(text, style: GoogleFonts.poppins(
//         fontSize: 9, color: color, fontWeight: FontWeight.w700)),
//   );

//   Widget _hint(IconData icon, String text) => Center(
//     child: Padding(
//       padding: const EdgeInsets.symmetric(vertical: 14),
//       child: Column(children: [
//         Icon(icon, color: AppColors.textMuted.withOpacity(0.35), size: 36),
//         const SizedBox(height: 8),
//         Text(text, textAlign: TextAlign.center,
//             style: GoogleFonts.poppins(fontSize: 12, color: AppColors.textMuted)),
//       ]),
//     ),
//   );

//   Widget _glow({double? top, double? bottom, double? left, double? right,
//       required Color color, required double size}) =>
//       Positioned(
//         top: top, bottom: bottom, left: left, right: right,
//         child: Container(width: size, height: size,
//             decoration: BoxDecoration(
//               shape: BoxShape.circle,
//               gradient: RadialGradient(colors: [color, Colors.transparent]),
//             )),
//       );
// }
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:whippy_bois/driver_app/drive_route.dart';
import 'package:whippy_bois/driver_app/driver_tracking_service.dart';
import 'package:whippy_bois/driver_app/main_screen.dart';
import 'package:whippy_bois/driver_app/proximity_engine.dart';
import 'package:whippy_bois/utlis/app_theme.dart';
import 'package:whippy_bois/utlis/location_consent_service.dart';
import 'package:whippy_bois/utlis/location_freshness.dart';

// ============================================================
//  MODELS
// ============================================================

class DashboardCustomer {
  final String id;
  final String customerId;
  final String name;
  final String area;
  final String streetId;
  final String streetName;
  final String status; // 'interested' | 'confirmed'
  final String? preferredTime;
  final GeoPoint? location;
  final DateTime respondedAt;
  final bool served;

  DashboardCustomer({
    required this.id,
    required this.customerId,
    required this.name,
    required this.area,
    required this.streetId,
    required this.streetName,
    required this.status,
    this.preferredTime,
    this.location,
    required this.respondedAt,
    required this.served,
  });

  factory DashboardCustomer.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    GeoPoint? loc;
    if (LocationFreshness.hasVerifiedRequestLocation(d)) {
      loc = d['location'] as GeoPoint;
    }
    return DashboardCustomer(
      id: doc.id,
      customerId: d['customerId'] ?? d['userId'] ?? '',
      name: d['customerName'] ?? 'Customer',
      area: d['area'] ?? '',
      streetId: d['streetId'] ?? '',
      streetName: d['streetName'] ?? '',
      status: d['status'] ?? 'interested',
      preferredTime: d['preferredTime'],
      location: loc,
      respondedAt: d['respondedAt'] != null
          ? (d['respondedAt'] as Timestamp).toDate()
          : d['interestedAt'] != null
          ? (d['interestedAt'] as Timestamp).toDate()
          : DateTime.now(),
      served: d['served'] ?? false,
    );
  }

  double? distanceTo(double lat, double lng) {
    if (location == null) return null;
    return Geolocator.distanceBetween(
      lat,
      lng,
      location!.latitude,
      location!.longitude,
    );
  }
}

class DashboardStreet {
  final String id;
  final String name;
  final bool isDone;

  DashboardStreet({required this.id, required this.name, required this.isDone});
}

class ActiveRouteInfo {
  final String id;
  final List<String> selectedStreetIds;
  final List<String> selectedStreetNames;
  final List<String> completedStreetIds;

  ActiveRouteInfo({
    required this.id,
    required this.selectedStreetIds,
    required this.selectedStreetNames,
    required this.completedStreetIds,
  });

  factory ActiveRouteInfo.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return ActiveRouteInfo(
      id: doc.id,
      selectedStreetIds: List<String>.from(d['selectedStreetIds'] ?? []),
      selectedStreetNames: List<String>.from(d['selectedStreetNames'] ?? []),
      completedStreetIds: List<String>.from(d['completedStreetIds'] ?? []),
    );
  }

  List<DashboardStreet> get streets {
    final List<DashboardStreet> result = [];
    for (int i = 0; i < selectedStreetIds.length; i++) {
      result.add(
        DashboardStreet(
          id: selectedStreetIds[i],
          name: i < selectedStreetNames.length
              ? selectedStreetNames[i]
              : 'Street ${i + 1}',
          isDone: completedStreetIds.contains(selectedStreetIds[i]),
        ),
      );
    }
    return result;
  }
}

// ============================================================
//  FIREBASE SERVICE
// ============================================================

class DashboardService {
  static final _db = FirebaseFirestore.instance;
  static final _auth = FirebaseAuth.instance;
  static String? get uid => _auth.currentUser?.uid;

  static Stream<DocumentSnapshot> driverStream() {
    final id = uid;
    if (id == null) return const Stream.empty();
    return _db.collection('drivers').doc(id).snapshots();
  }

  /// Active route — EXACT same query as RoutePlanningScreen
  static Stream<ActiveRouteInfo?> activeRouteStream() {
    final id = uid;
    if (id == null) return Stream.value(null);
    return _db
        .collection('active_routes')
        .where('driverId', isEqualTo: id)
        .where('status', isEqualTo: 'active')
        .limit(1)
        .snapshots()
        .map(
          (s) => s.docs.isEmpty
              ? null
              : ActiveRouteInfo.fromFirestore(s.docs.first),
        );
  }

  /// Customers — EXACT same query as RoutePlanningScreen
  /// Uses routeId + status field (NOT the old 'interested' boolean)
  static Stream<List<DashboardCustomer>> customersStream(String routeId) {
    return _db
        .collection('route_responses')
        .where('routeId', isEqualTo: routeId)
        .where('status', whereIn: ['interested', 'confirmed'])
        .snapshots()
        .map((s) {
          final list = s.docs.map(DashboardCustomer.fromFirestore).toList();
          list.sort((a, b) => b.respondedAt.compareTo(a.respondedAt));
          return list;
        });
  }

  static Stream<int> unreadStream() {
    final id = uid;
    if (id == null) return Stream.value(0);
    return _db
        .collection('notifications')
        .where('driverId', isEqualTo: id)
        .where('read', isEqualTo: false)
        .snapshots()
        .map((s) {
          // Match DriverNotificationsService filters so badge = real unread for drivers
          return s.docs.where((doc) {
            final d = doc.data();
            if (d['audience']?.toString() == 'customer') return false;
            if (d['rawType']?.toString() == 'driver_coming') return false;
            if (d['forCustomer'] == true) return false;
            return true;
          }).length;
        });
  }

  static Future<void> updateLocation(double lat, double lng) async {
    final id = uid;
    if (id == null) return;
    await _db.collection('drivers').doc(id).update({
      'location': GeoPoint(lat, lng),
      'currentLocation': GeoPoint(lat, lng),
      'lastLocationUpdate': FieldValue.serverTimestamp(),
      'lastSeen': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> setOnline(bool val) async {
    final id = uid;
    if (id == null) return;
    await _db.collection('drivers').doc(id).update({
      'isOnline': val,
      'lastSeen': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> markServed(String responseId) async {
    await _db.collection('route_responses').doc(responseId).update({
      'served': true,
      'servedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> notifyArrival(
    DashboardCustomer c,
    String driverName,
  ) async {
    const title = '🚨 Driver is right outside!';
    final body =
        '$driverName is within 100 Meters of ${c.streetName}. Come outside now!';
    final data = <String, String>{
      'type': 'proximity_notification',
      'streetId': c.streetId,
      'streetName': c.streetName,
      'driverName': driverName,
      'customerId': c.customerId,
    };

    // Only this specific customer gets the proximity push (their device token).
    try {
      final customerDoc = await _db
          .collection('customers')
          .doc(c.customerId)
          .get();
      final token = customerDoc.data()?['fcmToken']?.toString();
      if (token != null && token.isNotEmpty) {
        await FcmV1Service.sendToToken(
          fcmToken: token,
          title: title,
          body: body,
          data: data,
        );
      }
    } catch (e) {
      debugPrint('notifyArrival token send error: $e');
    }

    await _db.collection('notifications').add({
      'userId': c.customerId,
      'customerId': c.customerId,
      'type': 'proximity_notification',
      'title': title,
      'body': body,
      'message': body,
      'read': false,
      'forCustomer': true,
      'audience': 'customer',
      'streetId': c.streetId,
      'streetName': c.streetName,
      'driverName': driverName,
      'responseId': c.id,
      'createdAt': FieldValue.serverTimestamp(),
      'sentAt': FieldValue.serverTimestamp(),
    });
    await _db.collection('route_responses').doc(c.id).update({
      'notifiedArrival': true,
      'arrivedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Mark a customer as arrived without sending any push/inbox entry.
  /// Used when the street-level proximity alert already notified them.
  static Future<void> markArrived(String responseId) async {
    try {
      await _db.collection('route_responses').doc(responseId).update({
        'notifiedArrival': true,
        'arrivedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('markArrived error: $e');
    }
  }

  /// Load street lat/lng for 100-meter checks when customer has no GeoPoint.
  static Future<GeoPoint?> streetCoordinates(String streetId) async {
    if (streetId.isEmpty) return null;
    try {
      final doc = await _db.collection('streets').doc(streetId).get();
      if (!doc.exists) return null;
      final d = doc.data() ?? {};
      if (d['coordinates'] is GeoPoint) {
        return d['coordinates'] as GeoPoint;
      }
      if (d['coordinates'] is Map) {
        final m = d['coordinates'] as Map;
        return GeoPoint(
          (m['lat'] as num).toDouble(),
          (m['lng'] as num).toDouble(),
        );
      }
    } catch (e) {
      debugPrint('streetCoordinates error: $e');
    }
    return null;
  }

  /// Cached home GPS (register-time location) used when route_responses has
  /// no GeoPoint — keeps the 100m proximity check accurate per customer.
  static final Map<String, GeoPoint?> _homeCoordsCache = {};

  static Future<GeoPoint?> homeCoordinates(String customerId) async {
    if (customerId.isEmpty) return null;
    if (_homeCoordsCache.containsKey(customerId)) {
      return _homeCoordsCache[customerId];
    }
    GeoPoint? gp;
    try {
      final doc = await _db.collection('customers').doc(customerId).get();
      final live = doc.data()?['currentLocation'];
      if (live is GeoPoint) {
        gp = live;
      } else {
        final loc = doc.data()?['location'];
        if (loc is GeoPoint) gp = loc;
      }
    } catch (e) {
      debugPrint('homeCoordinates error: $e');
    }
    _homeCoordsCache[customerId] = gp;
    return gp;
  }
}

// ============================================================
//  SCREEN
// ============================================================

class DriverDashboardScreen extends StatefulWidget {
  const DriverDashboardScreen({super.key});

  @override
  State<DriverDashboardScreen> createState() => _DriverDashboardScreenState();
}

class _DriverDashboardScreenState extends State<DriverDashboardScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  Map<String, dynamic> _driverData = {};
  ActiveRouteInfo? _activeRoute;
  List<DashboardCustomer> _customers = [];
  int _unreadCount = 0;
  bool _isOnline = false;
  bool _isLoading = true;
  Position? _myPos;
  bool _trackingSynced = false; // guard: start foreground service once

  StreamSubscription? _driverSub;
  StreamSubscription<ActiveRouteInfo?>? _routeSub;
  StreamSubscription<List<DashboardCustomer>>? _customersSub;
  StreamSubscription<int>? _unreadSub;
  StreamSubscription<Position>? _locationSub;
  Timer? _proximityTimer;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 750),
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
    _init();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _driverSub?.cancel();
    _routeSub?.cancel();
    _customersSub?.cancel();
    _unreadSub?.cancel();
    _locationSub?.cancel();
    _proximityTimer?.cancel();
    super.dispose();
  }

  Future<void> _init() async {
    // Driver doc
    _driverSub = DashboardService.driverStream().listen((doc) {
      if (!doc.exists || !mounted) return;
      final d = doc.data() as Map<String, dynamic>;
      setState(() {
        _driverData = d;
        _isOnline = d['isOnline'] ?? false;
        _isLoading = false;
      });
      // Keep the foreground tracking service in sync with the saved state
      // (e.g. after app restart or a fresh login where isOnline is already true).
      if (!_trackingSynced) {
        _trackingSynced = true;
        final uid = FirebaseAuth.instance.currentUser?.uid;
        if (d['isOnline'] == true && uid != null) {
          DriverTrackingService.start(
            driverId: uid,
            driverName: d['name'] ?? 'Driver',
          );
        }
      }
    });

    // Active route → derive streets + listen to customers by routeId
    _routeSub = DashboardService.activeRouteStream().listen((route) {
      if (!mounted) return;
      setState(() => _activeRoute = route);

      if (route != null) {
        _listenToCustomers(route.id);
      } else {
        _customersSub?.cancel();
        if (mounted) setState(() => _customers = []);
      }
    });

    // Unread badge
    _unreadSub = DashboardService.unreadStream().listen((c) {
      if (mounted) setState(() => _unreadCount = c);
    });

    // GPS
    await _initLocation();
  }

  void _listenToCustomers(String routeId) {
    _customersSub?.cancel();
    _customersSub = DashboardService.customersStream(routeId).listen((list) {
      if (!mounted) return;
      setState(() => _customers = list);
      if (_myPos != null) _checkProximity(_myPos!);
    });
  }

  Future<void> _initLocation() async {
    // ✅ Consent gate: location access only after the user accepts the
    // prominent disclosure. Never call the Android permission dialog before
    // the disclosure has been shown.
    if (!LocationConsentService().isGrantEnabled) {
      debugPrint('Location access not consented — skipping driver location');
      return;
    }

    LocationPermission perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.deniedForever) return;

    // App open hote hi fori current position lo.
    try {
      final first = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      if (mounted) setState(() => _myPos = first);
      await DashboardService.updateLocation(first.latitude, first.longitude);
      _checkProximity(first);
    } catch (_) {}

    // Firestore save sirf 1 min me ek baar
    DateTime? lastSave;

    _locationSub =
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 5,
          ),
        ).listen((pos) async {
          if (!mounted) return;
          setState(() => _myPos = pos);
          final now = DateTime.now();
          if (lastSave == null ||
              now.difference(lastSave!) > const Duration(minutes: 1)) {
            lastSave = now;
            await DashboardService.updateLocation(pos.latitude, pos.longitude);
          }
          _checkProximity(pos);
        });

    // Sirf online ho to hi har 30 sec me proximity check hota rahega
    _proximityTimer?.cancel();
    _proximityTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && _isOnline && _myPos != null) _checkProximity(_myPos!);
    });
  }

  void _checkProximity(Position pos) {
    if (!_isOnline) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    DriverProximityEngine.checkAndNotify(
      driverId: uid,
      driverName: _driverData['name'] ?? 'Driver',
      lat: pos.latitude,
      lng: pos.longitude,
    );
  }

  Future<void> _toggleOnline() async {
    final v = !_isOnline;
    setState(() => _isOnline = v);
    await DashboardService.setOnline(v);

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (v && uid != null) {
      // Online hote hi fori ek baar check chalao (bina GPS stream ka wait)
      if (LocationConsentService().isGrantEnabled) {
        try {
          final pos = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
            ),
          );
          if (mounted) setState(() => _myPos = pos);
          await DashboardService.updateLocation(pos.latitude, pos.longitude);
          _checkProximity(pos);
          debugPrint('🟢 Online → immediate proximity check done');
        } catch (e) {
          debugPrint('online immediate check err: $e');
        }
      } else {
        debugPrint('Location access not consented — skipping online location');
      }

      await DriverTrackingService.start(
        driverId: uid,
        driverName: _driverData['name'] ?? 'Driver',
      );
    } else {
      // Offline hote hi sab band
      _proximityTimer?.cancel();
      _proximityTimer = null;
      await DriverTrackingService.stop();
      debugPrint('🔴 Offline → proximity checks stopped');
    }
    _showSnack(v ? 'You are now Online 🟢' : 'You are now Offline');
  }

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

  // ============================================================
  //  BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: const Color(0xFF0A0F1E),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(color: AppColors.accent),
              const SizedBox(height: 14),
              Text(
                'Loading...',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      );
    }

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
              size: 300,
            ),
            _glow(
              bottom: -80,
              right: -80,
              color: AppColors.blue.withValues(alpha: 0.08),
              size: 260,
            ),
            SafeArea(
              child: FadeTransition(
                opacity: _fadeAnim,
                child: SlideTransition(
                  position: _slideAnim,
                  child: Column(
                    children: [
                      _buildHeader(),
                      const SizedBox(height: 12),
                      _buildOnlineStrip(),
                      const SizedBox(height: 12),
                      Expanded(child: _buildContent()),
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
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Whippy Bois 🚐',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: AppColors.accent,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1,
                  ),
                ),
                Text(
                  _driverData['name'] ?? 'Driver',
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => DriverMainScreen.goToTab(context, 2),
            child: Stack(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Icon(
                    Icons.notifications_none_rounded,
                    color: AppColors.textPrimary,
                    size: 22,
                  ),
                ),
                if (_unreadCount > 0)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      width: 17,
                      height: 17,
                      decoration: BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.card, width: 2),
                      ),
                      child: Center(
                        child: Text(
                          _unreadCount > 9 ? '9+' : '$_unreadCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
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

  Widget _buildOnlineStrip() {
    final sub = _activeRoute != null
        ? '${_customers.length} interested on active route'
        : _isOnline
        ? 'Go to Route tab to start a route'
        : 'Go online to start your route';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GestureDetector(
        onTap: _toggleOnline,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: _isOnline
                ? Colors.green.withValues(alpha: 0.08)
                : AppColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _isOnline
                  ? Colors.green.withValues(alpha: 0.4)
                  : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: _isOnline ? Colors.green : Colors.grey,
                  shape: BoxShape.circle,
                  boxShadow: _isOnline
                      ? [
                          BoxShadow(
                            color: Colors.green.withValues(alpha: 0.5),
                            blurRadius: 6,
                            spreadRadius: 2,
                          ),
                        ]
                      : [],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isOnline
                          ? 'Online — Customers can see you'
                          : 'Offline — Customers cannot see you',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _isOnline ? Colors.green : AppColors.textMuted,
                      ),
                    ),
                    Text(
                      sub,
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: _isOnline,
                onChanged: (_) => _toggleOnline(),
                activeThumbColor: Colors.green,
                inactiveThumbColor: Colors.grey,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        children: [
          _buildStatsRow(),
          const SizedBox(height: 14),
          if (_activeRoute != null) ...[
            _buildRouteBanner(),
            const SizedBox(height: 14),
          ],
          _buildStreetsCard(),
          const SizedBox(height: 14),
          _buildCustomersList(),
          const SizedBox(height: 14),
          _buildRouteStatusBtn(),
        ],
      ),
    );
  }

  Widget _buildRouteBanner() {
    final done = _activeRoute!.completedStreetIds.length;
    final total = _activeRoute!.selectedStreetIds.length;
    final progress = total > 0 ? done / total : 0.0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.green.withValues(alpha: 0.15),
            Colors.teal.withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.green.withValues(alpha: 0.35)),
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
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Route Active — $done/$total streets done • ${_customers.length} responses',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: Colors.green,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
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

  Widget _buildStatsRow() {
    final served = _customers.where((c) => c.served).length;
    final pending = _customers.where((c) => !c.served).length;
    final nearby = _customers.where((c) {
      if (c.served || _myPos == null) return false;
      final d = c.distanceTo(_myPos!.latitude, _myPos!.longitude);
      return d != null && d <= 100;
    }).length;

    return Row(
      children: [
        Expanded(
          child: _statCard(
            icon: Icons.people_rounded,
            value: '$pending',
            label: 'Pending',
            color: Colors.orange,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard(
            icon: Icons.place_rounded,
            value: '$nearby',
            label: 'Nearby',
            color: Colors.green,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard(
            icon: Icons.check_circle_rounded,
            value: '$served',
            label: 'Served',
            color: AppColors.accent,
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

  Widget _buildStreetsCard() {
    final streets = _activeRoute?.streets ?? [];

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
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.blue.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.alt_route_rounded,
                  color: AppColors.blue,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                "Today's Streets",
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.blue.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${streets.length}',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.blue,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (streets.isEmpty)
            _hint(
              Icons.map_outlined,
              _activeRoute == null
                  ? 'No active route — go to Route tab to start'
                  : 'No streets on this route',
            )
          else
            ...streets.map((s) => _buildStreetTile(s)),
        ],
      ),
    );
  }

  Widget _buildStreetTile(DashboardStreet street) {
    final custCount = _customers.where((c) => c.streetId == street.id).length;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: street.isDone
            ? Colors.grey.withValues(alpha: 0.05)
            : AppColors.accent.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: street.isDone
              ? Colors.grey.withValues(alpha: 0.2)
              : AppColors.accent.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: street.isDone
                  ? Colors.grey.withValues(alpha: 0.10)
                  : AppColors.accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              street.isDone ? Icons.check_rounded : Icons.place_rounded,
              size: 16,
              color: street.isDone ? Colors.grey : AppColors.accent,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              street.name,
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                decoration: street.isDone ? TextDecoration.lineThrough : null,
                color: street.isDone
                    ? AppColors.textMuted
                    : AppColors.textPrimary,
              ),
            ),
          ),
          if (custCount > 0)
            Container(
              margin: const EdgeInsets.only(right: 6),
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '$custCount 👤',
                style: GoogleFonts.poppins(
                  fontSize: 9,
                  color: Colors.orange,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: street.isDone
                  ? Colors.grey.withValues(alpha: 0.10)
                  : Colors.green.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              street.isDone ? 'Done' : 'Active',
              style: GoogleFonts.poppins(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: street.isDone ? Colors.grey : Colors.green,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomersList() {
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
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.people_rounded,
                  color: Colors.green,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Interested Customers',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              if (_customers.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.accent, AppColors.blue],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${_customers.length}',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          if (_customers.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              '🔒 Exact addresses hidden — area only',
              style: GoogleFonts.poppins(
                fontSize: 9,
                color: AppColors.textMuted,
              ),
            ),
          ],
          const SizedBox(height: 10),
          if (_activeRoute == null)
            _hint(
              Icons.person_search_rounded,
              'No active route yet\nGo to Route tab to start a route',
            )
          else if (_customers.isEmpty)
            _hint(
              Icons.person_search_rounded,
              'No interested customers yet\nWaiting for responses...',
            )
          else
            ...List.generate(_customers.length, (i) {
              final c = _customers[i];
              final dist = _myPos != null
                  ? c.distanceTo(_myPos!.latitude, _myPos!.longitude)
                  : null;
              final isNear = dist != null && dist <= 100;
              final distStr = dist == null
                  ? ''
                  : dist < 1000
                  ? '${dist.toInt()}m away'
                  : '${(dist / 1000).toStringAsFixed(1)}km away';
              final isConf = c.status == 'confirmed';

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: c.served
                      ? Colors.grey.withValues(alpha: 0.05)
                      : isNear
                      ? Colors.green.withValues(alpha: 0.07)
                      : Colors.black.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: c.served
                        ? AppColors.border
                        : isNear
                        ? Colors.green.withValues(alpha: 0.35)
                        : isConf
                        ? Colors.green.withValues(alpha: 0.2)
                        : Colors.orange.withValues(alpha: 0.15),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        gradient: c.served
                            ? const LinearGradient(
                                colors: [Colors.grey, Colors.blueGrey],
                              )
                            : isConf
                            ? const LinearGradient(
                                colors: [Colors.green, Color(0xFF4CD964)],
                              )
                            : const LinearGradient(
                                colors: [Colors.orange, Colors.amber],
                              ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Icon(
                          c.served
                              ? Icons.check_rounded
                              : isConf
                              ? Icons.check_rounded
                              : Icons.access_time_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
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
                              color: c.served
                                  ? AppColors.textMuted
                                  : AppColors.textPrimary,
                            ),
                          ),
                          if (c.area.isNotEmpty)
                            Text(
                              c.area,
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          if (c.streetName.isNotEmpty)
                            Text(
                              c.streetName,
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                color: AppColors.textMuted.withValues(
                                  alpha: 0.6,
                                ),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          Text(
                            DateFormat('hh:mm a').format(c.respondedAt),
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              color: AppColors.textMuted.withValues(alpha: 0.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (c.served)
                          _badge('Served ✓', Colors.teal)
                        else if (isNear)
                          _badge('You\'re Here! 📍', Colors.green)
                        else if (isConf)
                          _badge('✓ Confirmed', Colors.green)
                        else
                          _badge('⏳ Interested', Colors.orange),
                        if (distStr.isNotEmpty && !isNear) ...[
                          const SizedBox(height: 4),
                          Text(
                            distStr,
                            style: GoogleFonts.poppins(
                              fontSize: 9,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                        if (!c.served) ...[
                          const SizedBox(height: 6),
                          GestureDetector(
                            onTap: () => DashboardService.markServed(c.id),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.accent.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: AppColors.accent.withValues(
                                    alpha: 0.3,
                                  ),
                                ),
                              ),
                              child: Text(
                                'Mark Served',
                                style: GoogleFonts.poppins(
                                  fontSize: 9,
                                  color: AppColors.accent,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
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

  Widget _buildRouteStatusBtn() {
    if (_activeRoute != null) {
      return Container(
        width: double.infinity,
        height: 54,
        decoration: BoxDecoration(
          color: Colors.green.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.green.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.directions_run_rounded,
              color: Colors.green,
              size: 22,
            ),
            const SizedBox(width: 10),
            Text(
              'Route is Active 🚐',
              style: GoogleFonts.poppins(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Colors.green,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      height: 54,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: AppColors.textMuted,
            size: 20,
          ),
          const SizedBox(width: 10),
          Text(
            'Go to Route tab to start a route',
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _badge(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: color.withValues(alpha: 0.3)),
    ),
    child: Text(
      text,
      style: GoogleFonts.poppins(
        fontSize: 9,
        color: color,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  Widget _hint(IconData icon, String text) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        children: [
          Icon(
            icon,
            color: AppColors.textMuted.withValues(alpha: 0.35),
            size: 36,
          ),
          const SizedBox(height: 8),
          Text(
            text,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _glow({
    double? top,
    double? bottom,
    double? left,
    double? right,
    required Color color,
    required double size,
  }) => Positioned(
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
