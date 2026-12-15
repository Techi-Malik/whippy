// import 'dart:async';
// import 'dart:convert';
// import 'package:flutter/material.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:http/http.dart' as http;
// import 'package:flutter_map/flutter_map.dart';
// import 'package:latlong2/latlong.dart';
// import 'package:whippy_bois/utlis/app_theme.dart';
// import 'package:whippy_bois/web_admin/widgets/admin_sidebar.dart';
// import 'package:whippy_bois/web_admin/widgets/admin_header.dart';

// // ══════════════════════════════════════════════════════
// //  Nominatim result model
// // ══════════════════════════════════════════════════════
// class NominatimResult {
//   final String displayName;
//   final double lat;
//   final double lng;

//   NominatimResult({
//     required this.displayName,
//     required this.lat,
//     required this.lng,
//   });

//   factory NominatimResult.fromJson(Map<String, dynamic> json) {
//     return NominatimResult(
//       displayName: json['display_name'] ?? '',
//       lat: double.tryParse(json['lat'] ?? '0') ?? 0,
//       lng: double.tryParse(json['lon'] ?? '0') ?? 0,
//     );
//   }

//   String get shortName {
//     final parts = displayName.split(',');
//     return parts.take(2).join(',').trim();
//   }
// }

// // ══════════════════════════════════════════════════════
// //  Live Driver Model — Firestore se aata hai
// // ══════════════════════════════════════════════════════
// class LiveDriverModel {
//   final String id;
//   final String name;
//   final String status; // 'on_route', 'offline', 'online'
//   final String? currentRouteId;
//   final LatLng? currentLocation;
//   final DateTime? locationUpdatedAt;

//   // Route info (active_routes collection se)
//   final String? currentStreet;
//   final String? currentArea;
//   final List<String> selectedStreetNames;
//   final List<String> completedStreetIds;
//   final int totalNotificationsSent;
//   final int totalResponses;
//   final DateTime? routeStartedAt;

//   LiveDriverModel({
//     required this.id,
//     required this.name,
//     required this.status,
//     this.currentRouteId,
//     this.currentLocation,
//     this.locationUpdatedAt,
//     this.currentStreet,
//     this.currentArea,
//     this.selectedStreetNames = const [],
//     this.completedStreetIds = const [],
//     this.totalNotificationsSent = 0,
//     this.totalResponses = 0,
//     this.routeStartedAt,
//   });

//   bool get isOnRoute => status == 'on_route';
//   bool get isOnline => status == 'online' || status == 'on_route';

//   String get initials {
//     final parts = name.trim().split(' ');
//     if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}';
//     return name.isNotEmpty ? name[0] : '?';
//   }

//   String get lastSeenText {
//     if (locationUpdatedAt == null) return 'Unknown';
//     final diff = DateTime.now().difference(locationUpdatedAt!);
//     if (diff.inSeconds < 60) return '${diff.inSeconds}s ago';
//     if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
//     return '${diff.inHours}h ago';
//   }

//   int get remainingStreets =>
//       selectedStreetNames.length - completedStreetIds.length;

//   double get routeProgress => selectedStreetNames.isEmpty
//       ? 0
//       : completedStreetIds.length / selectedStreetNames.length;
// }

// class AdminStreetsAndRoutesScreen extends StatefulWidget {
//   const AdminStreetsAndRoutesScreen({super.key});

//   @override
//   State<AdminStreetsAndRoutesScreen> createState() =>
//       _AdminStreetsAndRoutesScreenState();
// }

// class _AdminStreetsAndRoutesScreenState
//     extends State<AdminStreetsAndRoutesScreen>
//     with SingleTickerProviderStateMixin {
//   // ==================== FIREBASE ====================
//   final FirebaseFirestore _firestore = FirebaseFirestore.instance;
//   final FirebaseAuth _auth = FirebaseAuth.instance;

//   late TabController _tabController;

//   // ── Street form controllers ──
//   final TextEditingController _searchController = TextEditingController();
//   final TextEditingController _streetNameController = TextEditingController();
//   final TextEditingController _areaController = TextEditingController();
//   final TextEditingController _cityController = TextEditingController();
//   final TextEditingController _latController = TextEditingController();
//   final TextEditingController _lngController = TextEditingController();

//   // ── Nominatim search ──
//   final TextEditingController _locationSearchController =
//       TextEditingController();
//   List<NominatimResult> _nominatimResults = [];
//   bool _isSearchingLocation = false;
//   Timer? _debounce;
//   bool _showDropdown = false;

//   // Loading states
//   bool _isLoading = false;
//   bool _isAddingStreet = false;

//   List<Map<String, dynamic>> _streets = [];

//   // ==================== LIVE DRIVER TRACKING ====================
//   List<LiveDriverModel> _liveDrivers = [];
//   LiveDriverModel? _selectedDriver;
//   bool _isLoadingDrivers = false;
//   StreamSubscription<QuerySnapshot>? _driversSub;
//   StreamSubscription<QuerySnapshot>? _routesSub;

//   // Route details map: driverId -> active route doc data
//   final Map<String, Map<String, dynamic>> _activeRoutesMap = {};

//   // Map controller for live driver map
//   final MapController _adminMapController = MapController();
//   bool _mapReady = false;

//   // Auto-refresh timer for "last seen" text
//   Timer? _uiRefreshTimer;

//   @override
//   void initState() {
//     super.initState();
//     _tabController = TabController(length: 2, vsync: this);
//     _loadStreetsFromFirebase();
//     _startLiveDriverTracking();
//     _searchController.addListener(() => setState(() {}));

//     // Refresh UI every 10s to update "last seen" text
//     _uiRefreshTimer = Timer.periodic(
//       const Duration(seconds: 10),
//       (_) { if (mounted) setState(() {}); },
//     );
//   }

//   @override
//   void dispose() {
//     _tabController.dispose();
//     _searchController.dispose();
//     _streetNameController.dispose();
//     _areaController.dispose();
//     _cityController.dispose();
//     _latController.dispose();
//     _lngController.dispose();
//     _locationSearchController.dispose();
//     _debounce?.cancel();
//     _driversSub?.cancel();
//     _routesSub?.cancel();
//     _uiRefreshTimer?.cancel();
//     super.dispose();
//   }

//   // ==================== LIVE DRIVER TRACKING ====================

//   void _startLiveDriverTracking() {
//     setState(() => _isLoadingDrivers = true);

//     // Step 1: Listen to ALL active routes in real-time
//     _routesSub = _firestore
//         .collection('active_routes')
//         .where('status', isEqualTo: 'active')
//         .snapshots()
//         .listen((routeSnap) {
//       _activeRoutesMap.clear();
//       for (final doc in routeSnap.docs) {
//         final data = doc.data() as Map<String, dynamic>;
//         final driverId = data['driverId'] as String?;
//         if (driverId != null) {
//           _activeRoutesMap[driverId] = {...data, 'routeId': doc.id};
//         }
//       }
//       _rebuildDriversList();
//     });

//     // Step 2: Listen to ALL driver documents in real-time
//     _driversSub = _firestore
//         .collection('drivers')
//         .snapshots()
//         .listen((driverSnap) async {
//       if (!mounted) return;

//       final List<LiveDriverModel> drivers = [];

//       for (final doc in driverSnap.docs) {
//         final data = doc.data() as Map<String, dynamic>;
//         final driverId = doc.id;

//         // Parse location
//         LatLng? location;
//         final rawLoc = data['currentLocation'];
//         if (rawLoc is GeoPoint) {
//           location = LatLng(rawLoc.latitude, rawLoc.longitude);
//         }

//         // Parse locationUpdatedAt
//         DateTime? locUpdatedAt;
//         final rawUpdated = data['locationUpdatedAt'];
//         if (rawUpdated is Timestamp) {
//           locUpdatedAt = rawUpdated.toDate();
//         }

//         // Get driver name — try 'name' field, fallback to email/uid
//         String driverName = data['name'] ??
//             data['displayName'] ??
//             data['email'] ??
//             'Driver $driverId';

//         // Merge with active route data if exists
//         final routeData = _activeRoutesMap[driverId];

//         // Determine current street/area from route streets list
//         String? currentStreet;
//         String? currentArea;
//         if (routeData != null) {
//           final selectedNames =
//               List<String>.from(routeData['selectedStreetNames'] ?? []);
//           final completedIds =
//               List<String>.from(routeData['completedStreetIds'] ?? []);
//           final selectedIds =
//               List<String>.from(routeData['selectedStreetIds'] ?? []);

//           // Current street = first non-completed street in list
//           for (int i = 0; i < selectedIds.length; i++) {
//             if (!completedIds.contains(selectedIds[i])) {
//               currentStreet =
//                   i < selectedNames.length ? selectedNames[i] : null;
//               break;
//             }
//           }

//           // driverName from route if not in drivers doc
//           if (routeData['driverName'] != null &&
//               routeData['driverName'].toString().isNotEmpty) {
//             driverName = routeData['driverName'];
//           }
//         }

//         drivers.add(LiveDriverModel(
//           id: driverId,
//           name: driverName,
//           status: data['status'] ?? 'offline',
//           currentRouteId: data['currentRouteId'],
//           currentLocation: location,
//           locationUpdatedAt: locUpdatedAt,
//           currentStreet: currentStreet,
//           currentArea: currentArea,
//           selectedStreetNames: routeData != null
//               ? List<String>.from(routeData['selectedStreetNames'] ?? [])
//               : [],
//           completedStreetIds: routeData != null
//               ? List<String>.from(routeData['completedStreetIds'] ?? [])
//               : [],
//           totalNotificationsSent:
//               routeData?['totalNotificationsSent'] ?? 0,
//           totalResponses: routeData?['totalResponses'] ?? 0,
//           routeStartedAt: routeData != null &&
//                   routeData['startedAt'] is Timestamp
//               ? (routeData['startedAt'] as Timestamp).toDate()
//               : null,
//         ));
//       }

//       if (mounted) {
//         setState(() {
//           _liveDrivers = drivers;
//           _isLoadingDrivers = false;

//           // Update selectedDriver if it exists
//           if (_selectedDriver != null) {
//             final updated = drivers.firstWhere(
//               (d) => d.id == _selectedDriver!.id,
//               orElse: () => _selectedDriver!,
//             );
//             _selectedDriver = updated;
//           }
//         });
//       }
//     });
//   }

//   void _rebuildDriversList() {
//     // This is called when routes change — triggers a rebuild
//     // The drivers listener will handle the actual rebuild
//     if (mounted) setState(() {});
//   }

//   // ==================== NOMINATIM SEARCH ====================

//   void _onLocationSearchChanged(String query, StateSetter setDialogState) {
//     _debounce?.cancel();
//     if (query.length < 3) {
//       setDialogState(() {
//         _nominatimResults = [];
//         _showDropdown = false;
//       });
//       return;
//     }
//     _debounce = Timer(const Duration(milliseconds: 600), () async {
//       setDialogState(() => _isSearchingLocation = true);
//       try {
//         final uri = Uri.parse(
//           'https://nominatim.openstreetmap.org/search'
//           '?q=${Uri.encodeComponent(query)}'
//           '&format=json&addressdetails=1&limit=6',
//         );
//         final response = await http.get(uri, headers: {
//           'User-Agent': 'WhippyBoisAdminApp/1.0',
//           'Accept-Language': 'en',
//         });
//         if (response.statusCode == 200) {
//           final List data = jsonDecode(response.body);
//           setDialogState(() {
//             _nominatimResults =
//                 data.map((e) => NominatimResult.fromJson(e)).toList();
//             _showDropdown = _nominatimResults.isNotEmpty;
//             _isSearchingLocation = false;
//           });
//         } else {
//           setDialogState(() => _isSearchingLocation = false);
//         }
//       } catch (e) {
//         setDialogState(() => _isSearchingLocation = false);
//         _showSnackBar('Search error: $e', isError: true);
//       }
//     });
//   }

//   void _selectNominatimResult(
//       NominatimResult result, StateSetter setDialogState) {
//     final parts = result.displayName.split(',');
//     final streetPart = parts.isNotEmpty ? parts[0].trim() : '';
//     final areaPart = parts.length > 1 ? parts[1].trim() : '';
//     final cityPart = parts.length > 2 ? parts[2].trim() : '';

//     setDialogState(() {
//       _locationSearchController.text = result.displayName;
//       _streetNameController.text = streetPart;
//       _areaController.text = areaPart;
//       _cityController.text = cityPart;
//       _latController.text = result.lat.toStringAsFixed(6);
//       _lngController.text = result.lng.toStringAsFixed(6);
//       _showDropdown = false;
//       _nominatimResults = [];
//     });
//   }

//   // ==================== FIREBASE: STREETS ====================

//   Future<void> _loadStreetsFromFirebase() async {
//     setState(() => _isLoading = true);
//     try {
//       QuerySnapshot snapshot = await _firestore
//           .collection('streets')
//           .orderBy('createdAt', descending: true)
//           .get();

//       if (snapshot.docs.isEmpty) {
//         _loadSampleData();
//       } else {
//         setState(() {
//           _streets = snapshot.docs.map((doc) {
//             var data = doc.data() as Map<String, dynamic>;
//             data['id'] = doc.id;
//             return data;
//           }).toList();
//           _isLoading = false;
//         });
//       }
//     } catch (e) {
//       _loadSampleData();
//     }
//   }

//   void _loadSampleData() {
//     setState(() {
//       _streets = [
//         {
//           'id': 'STR001',
//           'name': 'Main Street',
//           'area': 'Downtown',
//           'city': 'New York',
//           'customers': 45,
//           'activeDrivers': 2,
//           'lastNotification': '2024-02-28 09:30 AM',
//           'status': 'active',
//           'coordinates': {'lat': 40.7128, 'lng': -74.0060},
//           'radius': 100,
//         },
//         {
//           'id': 'STR002',
//           'name': 'Oak Avenue',
//           'area': 'Brooklyn Heights',
//           'city': 'New York',
//           'customers': 32,
//           'activeDrivers': 1,
//           'lastNotification': '2024-02-28 10:15 AM',
//           'status': 'active',
//           'coordinates': {'lat': 40.6782, 'lng': -73.9442},
//           'radius': 100,
//         },
//         {
//           'id': 'STR003',
//           'name': 'Pine Road',
//           'area': 'Forest Hills',
//           'city': 'Queens',
//           'customers': 28,
//           'activeDrivers': 0,
//           'lastNotification': '2024-02-27 02:30 PM',
//           'status': 'inactive',
//           'coordinates': {'lat': 40.7198, 'lng': -73.8460},
//           'radius': 100,
//         },
//         {
//           'id': 'STR004',
//           'name': 'Lake Drive',
//           'area': 'Staten Island',
//           'city': 'New York',
//           'customers': 19,
//           'activeDrivers': 1,
//           'lastNotification': '2024-02-28 08:45 AM',
//           'status': 'active',
//           'coordinates': {'lat': 40.5795, 'lng': -74.1502},
//           'radius': 100,
//         },
//       ];
//       _isLoading = false;
//     });
//   }

//   Future<void> _addStreetToFirebase() async {
//     if (_streetNameController.text.isEmpty || _areaController.text.isEmpty) {
//       _showSnackBar('Please fill all required fields', isError: true);
//       return;
//     }
//     setState(() => _isAddingStreet = true);
//     try {
//       String streetId = 'STR_${DateTime.now().millisecondsSinceEpoch}';
//       double lat = double.tryParse(_latController.text) ?? 0.0;
//       double lng = double.tryParse(_lngController.text) ?? 0.0;

//       Map<String, dynamic> streetData = {
//         'name': _streetNameController.text.trim(),
//         'area': _areaController.text.trim(),
//         'city': _cityController.text.trim().isEmpty
//             ? 'Unknown'
//             : _cityController.text.trim(),
//         'customers': 0,
//         'activeDrivers': 0,
//         'lastNotification': null,
//         'status': 'active',
//         'coordinates': {'lat': lat, 'lng': lng},
//         'radius': 100,
//         'createdAt': FieldValue.serverTimestamp(),
//         'createdBy': _auth.currentUser?.email ?? 'admin@whippy.com',
//         'updatedAt': FieldValue.serverTimestamp(),
//       };

//       await _firestore.collection('streets').doc(streetId).set(streetData);
//       streetData['id'] = streetId;
//       streetData['createdAt'] = DateTime.now();

//       setState(() => _streets.insert(0, streetData));

//       _clearDialogControllers();
//       Navigator.pop(context);
//       _showSnackBar('✅ Street added successfully!');
//     } catch (e) {
//       _showSnackBar('Error adding street: $e', isError: true);
//     } finally {
//       setState(() => _isAddingStreet = false);
//     }
//   }

//   void _clearDialogControllers() {
//     _streetNameController.clear();
//     _areaController.clear();
//     _cityController.clear();
//     _latController.clear();
//     _lngController.clear();
//     _locationSearchController.clear();
//     _nominatimResults = [];
//     _showDropdown = false;
//   }

//   Future<void> _updateStreetInFirebase(
//       String streetId, Map<String, dynamic> updatedData) async {
//     try {
//       updatedData['updatedAt'] = FieldValue.serverTimestamp();
//       await _firestore.collection('streets').doc(streetId).update(updatedData);
//       setState(() {
//         int index = _streets.indexWhere((s) => s['id'] == streetId);
//         if (index != -1) {
//           _streets[index] = {..._streets[index], ...updatedData};
//         }
//       });
//       _showSnackBar('Street updated successfully!');
//     } catch (e) {
//       _showSnackBar('Error updating street: $e', isError: true);
//     }
//   }

//   Future<void> _deleteStreetFromFirebase(String streetId) async {
//     try {
//       await _firestore.collection('streets').doc(streetId).delete();
//       setState(() => _streets.removeWhere((s) => s['id'] == streetId));
//       _showSnackBar('Street deleted successfully!');
//     } catch (e) {
//       _showSnackBar('Error deleting street: $e', isError: true);
//     }
//   }

//   Future<void> _toggleStreetStatus(Map<String, dynamic> street) async {
//     String newStatus = street['status'] == 'active' ? 'inactive' : 'active';
//     await _updateStreetInFirebase(street['id'], {'status': newStatus});
//   }

//   Future<void> _sendNotificationToStreet(
//       String streetId, String message) async {
//     try {
//       var street = _streets.firstWhere((s) => s['id'] == streetId);
//       Map<String, dynamic> notificationData = {
//         'streetId': streetId,
//         'streetName': street['name'],
//         'message': message,
//         'recipientCount': street['customers'],
//         'sentAt': FieldValue.serverTimestamp(),
//         'sentBy': _auth.currentUser?.email ?? 'admin',
//         'status': 'sent',
//       };
//       await _firestore.collection('notifications').add(notificationData);
//       String timeString =
//           DateTime.now().toString().substring(0, 16).replaceAll('T', ' ');
//       await _updateStreetInFirebase(streetId, {'lastNotification': timeString});
//       _showSnackBar('Notification sent to ${street['customers']} customers!');
//     } catch (e) {
//       _showSnackBar('Error sending notification: $e', isError: true);
//     }
//   }

//   // ==================== HELPERS ====================

//   void _showSnackBar(String message, {bool isError = false}) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Text(message),
//         backgroundColor: isError ? Colors.red : Colors.green,
//         behavior: SnackBarBehavior.floating,
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//       ),
//     );
//   }

//   List<Map<String, dynamic>> get _filteredStreets {
//     if (_searchController.text.isEmpty) return _streets;
//     return _streets.where((s) {
//       final q = _searchController.text.toLowerCase();
//       return (s['name'] as String).toLowerCase().contains(q) ||
//           (s['area'] as String).toLowerCase().contains(q) ||
//           (s['city']?.toLowerCase() ?? '').contains(q);
//     }).toList();
//   }

//   int get _totalStreets => _streets.length;
//   int get _activeStreets =>
//       _streets.where((s) => s['status'] == 'active').length;
//   int get _totalCustomers => _streets.fold(
//       0,
//       (sum, s) =>
//           sum +
//           (s['customers'] is int
//               ? s['customers'] as int
//               : int.tryParse('${s['customers']}') ?? 0));
//   int get _activeDriverCount => _streets.fold(
//       0,
//       (sum, s) =>
//           sum +
//           (s['activeDrivers'] is int
//               ? s['activeDrivers'] as int
//               : int.tryParse('${s['activeDrivers']}') ?? 0));
//   int get _onlineDrivers =>
//       _liveDrivers.where((d) => d.isOnline).length;
//   int get _onRouteDrivers =>
//       _liveDrivers.where((d) => d.isOnRoute).length;

//   // ==================== BUILD ====================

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
//         child: Row(
//           children: [
//             const AdminSidebar(currentIndex: 4),
//             Expanded(
//               child: Column(
//                 children: [
//                   const AdminHeader(title: 'Streets & Route Monitoring'),
//                   Container(
//                     margin: const EdgeInsets.fromLTRB(24, 12, 24, 0),
//                     decoration: BoxDecoration(
//                       color: AppColors.card,
//                       borderRadius: BorderRadius.circular(16),
//                       border: Border.all(color: AppColors.border),
//                     ),
//                     child: TabBar(
//                       controller: _tabController,
//                       indicator: BoxDecoration(
//                         gradient: const LinearGradient(
//                           colors: [AppColors.accent, AppColors.blue],
//                         ),
//                         borderRadius: BorderRadius.circular(14),
//                       ),
//                       labelColor: Colors.white,
//                       unselectedLabelColor: AppColors.textMuted,
//                       labelStyle: GoogleFonts.poppins(
//                           fontSize: 14, fontWeight: FontWeight.w600),
//                       unselectedLabelStyle: GoogleFonts.poppins(fontSize: 14),
//                       dividerColor: Colors.transparent,
//                       tabs: [
//                         Tab(
//                           child: Row(
//                             mainAxisAlignment: MainAxisAlignment.center,
//                             children: const [
//                               Icon(Icons.add_road_rounded, size: 18),
//                               SizedBox(width: 8),
//                               Text('Streets & Areas'),
//                             ],
//                           ),
//                         ),
//                         Tab(
//                           child: Row(
//                             mainAxisAlignment: MainAxisAlignment.center,
//                             children: [
//                               const Icon(Icons.satellite_alt_rounded, size: 18),
//                               const SizedBox(width: 8),
//                               const Text('Route Monitoring'),
//                               if (_onRouteDrivers > 0) ...[
//                                 const SizedBox(width: 6),
//                                 Container(
//                                   padding: const EdgeInsets.symmetric(
//                                       horizontal: 7, vertical: 2),
//                                   decoration: BoxDecoration(
//                                     color: Colors.green,
//                                     borderRadius: BorderRadius.circular(20),
//                                   ),
//                                   child: Text('$_onRouteDrivers',
//                                       style: const TextStyle(
//                                           fontSize: 10,
//                                           color: Colors.white,
//                                           fontWeight: FontWeight.w700)),
//                                 ),
//                               ],
//                             ],
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                   Expanded(
//                     child: TabBarView(
//                       controller: _tabController,
//                       children: [
//                         _buildStreetsTab(),
//                         _buildRouteMonitoringTab(),
//                       ],
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   // ==================== TAB 1: STREETS ====================

//   Widget _buildStreetsTab() {
//     if (_isLoading) {
//       return Center(child: CircularProgressIndicator(color: AppColors.accent));
//     }
//     return SingleChildScrollView(
//       physics: const BouncingScrollPhysics(),
//       padding: const EdgeInsets.all(24),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text('Manage Streets & Areas',
//                       style: GoogleFonts.poppins(
//                           fontSize: 22,
//                           fontWeight: FontWeight.w700,
//                           color: AppColors.textPrimary)),
//                   Text(
//                       '$_totalStreets streets • $_activeStreets active • $_totalCustomers customers',
//                       style: GoogleFonts.poppins(
//                           fontSize: 13, color: AppColors.textMuted)),
//                 ],
//               ),
//               const Spacer(),
//               _iconBtn(Icons.refresh_rounded, _loadStreetsFromFirebase),
//               const SizedBox(width: 10),
//               Container(
//                 height: 48,
//                 decoration: BoxDecoration(
//                   gradient: const LinearGradient(
//                       colors: [AppColors.accent, AppColors.blue]),
//                   borderRadius: BorderRadius.circular(14),
//                 ),
//                 child: Material(
//                   color: Colors.transparent,
//                   child: InkWell(
//                     onTap: _showAddStreetDialog,
//                     borderRadius: BorderRadius.circular(14),
//                     child: Padding(
//                       padding: const EdgeInsets.symmetric(horizontal: 20),
//                       child: Row(
//                         children: [
//                           const Icon(Icons.add_road_rounded,
//                               color: Colors.white, size: 18),
//                           const SizedBox(width: 8),
//                           Text('Add Street',
//                               style: GoogleFonts.poppins(
//                                   color: Colors.white,
//                                   fontSize: 14,
//                                   fontWeight: FontWeight.w600)),
//                         ],
//                       ),
//                     ),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 20),
//           Row(
//             children: [
//               _statChip(Icons.streetview_rounded, '$_totalStreets', 'Streets',
//                   AppColors.accent),
//               const SizedBox(width: 12),
//               _statChip(Icons.check_circle_rounded, '$_activeStreets', 'Active',
//                   Colors.green),
//               const SizedBox(width: 12),
//               _statChip(Icons.people_rounded, '$_totalCustomers', 'Customers',
//                   AppColors.blue),
//               const SizedBox(width: 12),
//               _statChip(Icons.local_shipping_rounded, '$_activeDriverCount',
//                   'Drivers on Route', Colors.orange),
//             ],
//           ),
//           const SizedBox(height: 20),
//           Container(
//             height: 48,
//             decoration: BoxDecoration(
//               color: AppColors.card,
//               borderRadius: BorderRadius.circular(14),
//               border: Border.all(color: AppColors.border),
//             ),
//             child: TextField(
//               controller: _searchController,
//               style: GoogleFonts.poppins(
//                   color: AppColors.textPrimary, fontSize: 14),
//               decoration: InputDecoration(
//                 hintText: 'Search streets or areas...',
//                 hintStyle: GoogleFonts.poppins(
//                     color: AppColors.textMuted, fontSize: 14),
//                 prefixIcon: const Icon(Icons.search_rounded,
//                     color: AppColors.textMuted, size: 20),
//                 border: InputBorder.none,
//                 contentPadding: const EdgeInsets.symmetric(vertical: 14),
//               ),
//             ),
//           ),
//           const SizedBox(height: 20),
//           _filteredStreets.isEmpty
//               ? _emptyState()
//               : GridView.builder(
//                   shrinkWrap: true,
//                   physics: const NeverScrollableScrollPhysics(),
//                   gridDelegate:
//                       const SliverGridDelegateWithFixedCrossAxisCount(
//                     crossAxisCount: 2,
//                     crossAxisSpacing: 16,
//                     mainAxisSpacing: 16,
//                     childAspectRatio: 1.55,
//                   ),
//                   itemCount: _filteredStreets.length,
//                   itemBuilder: (context, i) =>
//                       _buildStreetCard(_filteredStreets[i]),
//                 ),
//           const SizedBox(height: 20),
//         ],
//       ),
//     );
//   }

//   // ==================== TAB 2: LIVE ROUTE MONITORING ====================

//   Widget _buildRouteMonitoringTab() {
//     return Row(
//       children: [
//         // ── LEFT: Driver list ──
//         Container(
//           width: 300,
//           margin: const EdgeInsets.fromLTRB(24, 20, 0, 24),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Row(
//                 children: [
//                   Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text('Live Drivers',
//                           style: GoogleFonts.poppins(
//                               fontSize: 18,
//                               fontWeight: FontWeight.w700,
//                               color: AppColors.textPrimary)),
//                       Row(
//                         children: [
//                           Container(
//                             width: 7,
//                             height: 7,
//                             margin: const EdgeInsets.only(right: 5),
//                             decoration: const BoxDecoration(
//                               color: Colors.green,
//                               shape: BoxShape.circle,
//                             ),
//                           ),
//                           Text('LIVE',
//                               style: GoogleFonts.poppins(
//                                   fontSize: 9,
//                                   color: Colors.green,
//                                   fontWeight: FontWeight.w700)),
//                           const SizedBox(width: 6),
//                           Text(
//                             '$_onRouteDrivers on route • ${_liveDrivers.length} total',
//                             style: GoogleFonts.poppins(
//                                 fontSize: 11, color: AppColors.textMuted),
//                           ),
//                         ],
//                       ),
//                     ],
//                   ),
//                 ],
//               ),
//               const SizedBox(height: 16),

//               // Loading shimmer
//               if (_isLoadingDrivers)
//                 Expanded(
//                   child: Center(
//                     child: Column(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         CircularProgressIndicator(color: AppColors.accent),
//                         const SizedBox(height: 12),
//                         Text('Connecting to live data...',
//                             style: GoogleFonts.poppins(
//                                 fontSize: 12, color: AppColors.textMuted)),
//                       ],
//                     ),
//                   ),
//                 )
//               else if (_liveDrivers.isEmpty)
//                 Expanded(child: _buildNoDriversState())
//               else
//                 Expanded(
//                   child: ListView.separated(
//                     itemCount: _liveDrivers.length,
//                     separatorBuilder: (_, __) => const SizedBox(height: 10),
//                     itemBuilder: (context, i) =>
//                         _buildLiveDriverTile(_liveDrivers[i]),
//                   ),
//                 ),
//             ],
//           ),
//         ),

//         const SizedBox(width: 20),

//         // ── RIGHT: Driver detail + Live Map ──
//         Expanded(
//           child: Container(
//             margin: const EdgeInsets.fromLTRB(0, 20, 24, 24),
//             child: _selectedDriver == null
//                 ? _buildSelectDriverHint()
//                 : _buildLiveDriverDetailPanel(_selectedDriver!),
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _buildNoDriversState() {
//     return Center(
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           Icon(Icons.local_shipping_outlined,
//               size: 56, color: AppColors.textMuted.withOpacity(0.3)),
//           const SizedBox(height: 12),
//           Text('No drivers found',
//               style: GoogleFonts.poppins(
//                   fontSize: 14, color: AppColors.textMuted)),
//           const SizedBox(height: 6),
//           Text('Drivers will appear here\nonce they are registered',
//               textAlign: TextAlign.center,
//               style:
//                   GoogleFonts.poppins(fontSize: 11, color: AppColors.textMuted)),
//         ],
//       ),
//     );
//   }

//   Widget _buildLiveDriverTile(LiveDriverModel driver) {
//     final isSelected = _selectedDriver?.id == driver.id;

//     return GestureDetector(
//       onTap: () {
//         setState(() => _selectedDriver = driver);
//         // Move map to driver if they have location
//         if (driver.currentLocation != null && _mapReady) {
//           _adminMapController.move(driver.currentLocation!, 15.0);
//         }
//       },
//       child: AnimatedContainer(
//         duration: const Duration(milliseconds: 200),
//         padding: const EdgeInsets.all(14),
//         decoration: BoxDecoration(
//           color: isSelected
//               ? AppColors.accent.withOpacity(0.15)
//               : AppColors.card,
//           borderRadius: BorderRadius.circular(16),
//           border: Border.all(
//             color: isSelected
//                 ? AppColors.accent.withOpacity(0.5)
//                 : driver.isOnRoute
//                     ? Colors.green.withOpacity(0.3)
//                     : AppColors.border,
//             width: isSelected ? 1.5 : 1,
//           ),
//         ),
//         child: Row(
//           children: [
//             // Avatar with status dot
//             Stack(
//               children: [
//                 CircleAvatar(
//                   radius: 22,
//                   backgroundColor: driver.isOnRoute
//                       ? AppColors.accent.withOpacity(0.2)
//                       : driver.isOnline
//                           ? Colors.blue.withOpacity(0.2)
//                           : Colors.grey.withOpacity(0.2),
//                   child: Text(
//                     driver.initials,
//                     style: GoogleFonts.poppins(
//                       fontSize: 14,
//                       fontWeight: FontWeight.w700,
//                       color: driver.isOnRoute
//                           ? AppColors.accent
//                           : driver.isOnline
//                               ? Colors.blue
//                               : Colors.grey,
//                     ),
//                   ),
//                 ),
//                 Positioned(
//                   right: 0,
//                   bottom: 0,
//                   child: Container(
//                     width: 11,
//                     height: 11,
//                     decoration: BoxDecoration(
//                       color: driver.isOnRoute
//                           ? Colors.green
//                           : driver.isOnline
//                               ? Colors.blue
//                               : Colors.grey,
//                       shape: BoxShape.circle,
//                       border: Border.all(color: AppColors.card, width: 1.5),
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//             const SizedBox(width: 12),

//             Expanded(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(driver.name,
//                       style: GoogleFonts.poppins(
//                           fontSize: 13,
//                           fontWeight: FontWeight.w600,
//                           color: AppColors.textPrimary),
//                       maxLines: 1,
//                       overflow: TextOverflow.ellipsis),
//                   const SizedBox(height: 2),
//                   if (driver.isOnRoute && driver.currentStreet != null)
//                     Row(
//                       children: [
//                         const Icon(Icons.navigation_rounded,
//                             size: 10, color: Colors.green),
//                         const SizedBox(width: 3),
//                         Expanded(
//                           child: Text(driver.currentStreet!,
//                               style: GoogleFonts.poppins(
//                                   fontSize: 10, color: Colors.green),
//                               maxLines: 1,
//                               overflow: TextOverflow.ellipsis),
//                         ),
//                       ],
//                     )
//                   else
//                     Text(
//                       driver.isOnRoute
//                           ? 'On Route'
//                           : driver.isOnline
//                               ? 'Online'
//                               : 'Offline',
//                       style: GoogleFonts.poppins(
//                           fontSize: 10, color: AppColors.textMuted),
//                     ),
//                   if (driver.locationUpdatedAt != null)
//                     Text(driver.lastSeenText,
//                         style: GoogleFonts.poppins(
//                             fontSize: 9,
//                             color: AppColors.textMuted.withOpacity(0.6))),
//                 ],
//               ),
//             ),

//             // Route badge + GPS indicator
//             Column(
//               crossAxisAlignment: CrossAxisAlignment.end,
//               children: [
//                 if (driver.isOnRoute)
//                   Container(
//                     padding:
//                         const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
//                     decoration: BoxDecoration(
//                       color: Colors.green.withOpacity(0.15),
//                       borderRadius: BorderRadius.circular(8),
//                     ),
//                     child: Text('ON ROUTE',
//                         style: GoogleFonts.poppins(
//                             fontSize: 8,
//                             color: Colors.green,
//                             fontWeight: FontWeight.w700)),
//                   )
//                 else if (!driver.isOnline)
//                   Container(
//                     padding:
//                         const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
//                     decoration: BoxDecoration(
//                       color: Colors.grey.withOpacity(0.1),
//                       borderRadius: BorderRadius.circular(8),
//                     ),
//                     child: Text('OFFLINE',
//                         style: GoogleFonts.poppins(
//                             fontSize: 8,
//                             color: Colors.grey,
//                             fontWeight: FontWeight.w700)),
//                   ),
//                 const SizedBox(height: 4),
//                 if (driver.currentLocation != null)
//                   const Icon(Icons.gps_fixed_rounded,
//                       size: 12, color: Colors.green)
//                 else
//                   const Icon(Icons.gps_off_rounded,
//                       size: 12, color: Colors.grey),
//               ],
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildSelectDriverHint() {
//     return Container(
//       decoration: BoxDecoration(
//         color: AppColors.card,
//         borderRadius: BorderRadius.circular(20),
//         border: Border.all(color: AppColors.border),
//       ),
//       child: Center(
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Icon(Icons.satellite_alt_rounded,
//                 size: 70, color: AppColors.textMuted.withOpacity(0.3)),
//             const SizedBox(height: 16),
//             Text('Select a driver to view\nlive route & location',
//                 textAlign: TextAlign.center,
//                 style: GoogleFonts.poppins(
//                     fontSize: 15, color: AppColors.textMuted)),
//             const SizedBox(height: 8),
//             if (_onRouteDrivers > 0)
//               Container(
//                 margin: const EdgeInsets.only(top: 8),
//                 padding:
//                     const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
//                 decoration: BoxDecoration(
//                   color: Colors.green.withOpacity(0.1),
//                   borderRadius: BorderRadius.circular(20),
//                   border:
//                       Border.all(color: Colors.green.withOpacity(0.3)),
//                 ),
//                 child: Row(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     Container(
//                         width: 7,
//                         height: 7,
//                         decoration: const BoxDecoration(
//                             color: Colors.green, shape: BoxShape.circle)),
//                     const SizedBox(width: 6),
//                     Text('$_onRouteDrivers driver(s) on route now',
//                         style: GoogleFonts.poppins(
//                             fontSize: 11, color: Colors.green)),
//                   ],
//                 ),
//               ),
//           ],
//         ),
//       ),
//     );
//   }

//   // ── MAIN DETAIL PANEL ──
//   Widget _buildLiveDriverDetailPanel(LiveDriverModel driver) {
//     return SingleChildScrollView(
//       physics: const BouncingScrollPhysics(),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           // Header card
//           _buildDriverHeaderCard(driver),
//           const SizedBox(height: 14),

//           // Live Map — real OpenStreetMap with driver pin
//           _buildLiveMap(driver),
//           const SizedBox(height: 14),

//           // Route progress + stats
//           if (driver.isOnRoute) _buildRouteProgressCard(driver),
//           if (driver.isOnRoute) const SizedBox(height: 14),

//           // Streets list
//           if (driver.selectedStreetNames.isNotEmpty)
//             _buildDriverStreetsCard(driver),
//         ],
//       ),
//     );
//   }

//   Widget _buildDriverHeaderCard(LiveDriverModel driver) {
//     return Container(
//       padding: const EdgeInsets.all(20),
//       decoration: BoxDecoration(
//         gradient: LinearGradient(
//           colors: driver.isOnRoute
//               ? [
//                   Colors.green.withOpacity(0.15),
//                   AppColors.accent.withOpacity(0.08),
//                 ]
//               : driver.isOnline
//                   ? [
//                       AppColors.blue.withOpacity(0.15),
//                       AppColors.accent.withOpacity(0.05),
//                     ]
//                   : [
//                       Colors.grey.withOpacity(0.1),
//                       Colors.grey.withOpacity(0.05),
//                     ],
//         ),
//         borderRadius: BorderRadius.circular(20),
//         border: Border.all(
//           color: driver.isOnRoute
//               ? Colors.green.withOpacity(0.3)
//               : driver.isOnline
//                   ? AppColors.blue.withOpacity(0.3)
//                   : AppColors.border,
//         ),
//       ),
//       child: Row(
//         children: [
//           CircleAvatar(
//             radius: 30,
//             backgroundColor: driver.isOnRoute
//                 ? Colors.green.withOpacity(0.2)
//                 : Colors.grey.withOpacity(0.2),
//             child: Text(
//               driver.initials,
//               style: GoogleFonts.poppins(
//                   fontSize: 20,
//                   fontWeight: FontWeight.w800,
//                   color: driver.isOnRoute
//                       ? Colors.green
//                       : driver.isOnline
//                           ? AppColors.blue
//                           : Colors.grey),
//             ),
//           ),
//           const SizedBox(width: 16),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(driver.name,
//                     style: GoogleFonts.poppins(
//                         fontSize: 20,
//                         fontWeight: FontWeight.w700,
//                         color: AppColors.textPrimary)),
//                 Row(
//                   children: [
//                     Container(
//                       padding: const EdgeInsets.symmetric(
//                           horizontal: 8, vertical: 2),
//                       decoration: BoxDecoration(
//                         color: driver.isOnRoute
//                             ? Colors.green.withOpacity(0.2)
//                             : driver.isOnline
//                                 ? AppColors.blue.withOpacity(0.2)
//                                 : Colors.grey.withOpacity(0.2),
//                         borderRadius: BorderRadius.circular(20),
//                       ),
//                       child: Row(
//                         mainAxisSize: MainAxisSize.min,
//                         children: [
//                           Container(
//                             width: 6,
//                             height: 6,
//                             decoration: BoxDecoration(
//                               color: driver.isOnRoute
//                                   ? Colors.green
//                                   : driver.isOnline
//                                       ? AppColors.blue
//                                       : Colors.grey,
//                               shape: BoxShape.circle,
//                             ),
//                           ),
//                           const SizedBox(width: 4),
//                           Text(
//                             driver.isOnRoute
//                                 ? 'ON ROUTE'
//                                 : driver.isOnline
//                                     ? 'ONLINE'
//                                     : 'OFFLINE',
//                             style: GoogleFonts.poppins(
//                                 fontSize: 10,
//                                 fontWeight: FontWeight.w700,
//                                 color: driver.isOnRoute
//                                     ? Colors.green
//                                     : driver.isOnline
//                                         ? AppColors.blue
//                                         : Colors.grey),
//                           ),
//                         ],
//                       ),
//                     ),
//                     const SizedBox(width: 8),
//                     Text('Last seen: ${driver.lastSeenText}',
//                         style: GoogleFonts.poppins(
//                             fontSize: 11, color: AppColors.textMuted)),
//                   ],
//                 ),
//                 if (driver.currentLocation != null) ...[
//                   const SizedBox(height: 4),
//                   Row(
//                     children: [
//                       const Icon(Icons.gps_fixed_rounded,
//                           size: 11, color: Colors.green),
//                       const SizedBox(width: 4),
//                       Text(
//                         '${driver.currentLocation!.latitude.toStringAsFixed(5)}, '
//                         '${driver.currentLocation!.longitude.toStringAsFixed(5)}',
//                         style: GoogleFonts.poppins(
//                             fontSize: 10, color: AppColors.textMuted),
//                       ),
//                     ],
//                   ),
//                 ],
//               ],
//             ),
//           ),

//           // Stats
//           Row(
//             children: [
//               _liveStatBadge(Icons.notifications_rounded,
//                   '${driver.totalNotificationsSent}', 'Sent'),
//               const SizedBox(width: 14),
//               _liveStatBadge(Icons.reply_rounded,
//                   '${driver.totalResponses}', 'Responses'),
//               const SizedBox(width: 14),
//               _liveStatBadge(
//                   Icons.route_rounded,
//                   '${driver.remainingStreets}',
//                   'Remaining'),
//             ],
//           ),
//         ],
//       ),
//     );
//   }

//   // ── LIVE MAP — Real OpenStreetMap ──
//   Widget _buildLiveMap(LiveDriverModel driver) {
//     final defaultCenter = driver.currentLocation ??
//         const LatLng(24.8607, 67.0011); // Karachi default

//     return Container(
//       height: 300,
//       decoration: BoxDecoration(
//         borderRadius: BorderRadius.circular(20),
//         border: Border.all(
//             color: driver.isOnRoute
//                 ? Colors.green.withOpacity(0.4)
//                 : AppColors.border),
//       ),
//       child: ClipRRect(
//         borderRadius: BorderRadius.circular(20),
//         child: Stack(
//           children: [
//             FlutterMap(
//               mapController: _adminMapController,
//               options: MapOptions(
//                 initialCenter: defaultCenter,
//                 initialZoom: 15.0,
//                 onMapReady: () => setState(() => _mapReady = true),
//               ),
//               children: [
//                 TileLayer(
//                   urlTemplate:
//                       'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
//                   userAgentPackageName: 'com.whippybois.admin',
//                 ),

//                 // Route street markers
//                 MarkerLayer(
//                   markers: driver.selectedStreetNames
//                       .asMap()
//                       .entries
//                       .map((entry) {
//                     final isCompleted =
//                         entry.key < driver.completedStreetIds.length &&
//                             driver.completedStreetIds.isNotEmpty;
//                     // We don't have coords for streets here — show driver location only
//                     return null;
//                   })
//                       .whereType<Marker>()
//                       .toList(),
//                 ),

//                 // Driver location marker with pulsing circle
//                 if (driver.currentLocation != null) ...[
//                   CircleLayer(circles: [
//                     CircleMarker(
//                       point: driver.currentLocation!,
//                       radius: 80,
//                       useRadiusInMeter: true,
//                       color: Colors.green.withOpacity(0.1),
//                       borderColor: Colors.green.withOpacity(0.4),
//                       borderStrokeWidth: 2,
//                     ),
//                   ]),
//                   MarkerLayer(
//                     markers: [
//                       Marker(
//                         point: driver.currentLocation!,
//                         width: 56,
//                         height: 66,
//                         child: Column(
//                           mainAxisSize: MainAxisSize.min,
//                           children: [
//                             Container(
//                               padding: const EdgeInsets.all(10),
//                               decoration: BoxDecoration(
//                                 color: Colors.green,
//                                 shape: BoxShape.circle,
//                                 boxShadow: [
//                                   BoxShadow(
//                                     color: Colors.green.withOpacity(0.6),
//                                     blurRadius: 16,
//                                     spreadRadius: 3,
//                                   ),
//                                 ],
//                               ),
//                               child: const Icon(
//                                   Icons.local_shipping_rounded,
//                                   color: Colors.white,
//                                   size: 20),
//                             ),
//                             Container(
//                               width: 2,
//                               height: 10,
//                               color: Colors.green,
//                             ),
//                           ],
//                         ),
//                       ),
//                     ],
//                   ),
//                 ],
//               ],
//             ),

//             // Map overlay: driver name badge
//             Positioned(
//               top: 12,
//               left: 12,
//               child: Container(
//                 padding: const EdgeInsets.symmetric(
//                     horizontal: 12, vertical: 6),
//                 decoration: BoxDecoration(
//                   color: Colors.black.withOpacity(0.75),
//                   borderRadius: BorderRadius.circular(20),
//                   border: Border.all(
//                       color: driver.isOnRoute
//                           ? Colors.green.withOpacity(0.5)
//                           : AppColors.border),
//                 ),
//                 child: Row(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     if (driver.isOnRoute) ...[
//                       Container(
//                         width: 7,
//                         height: 7,
//                         decoration: const BoxDecoration(
//                             color: Colors.green,
//                             shape: BoxShape.circle),
//                       ),
//                       const SizedBox(width: 6),
//                     ],
//                     const Icon(Icons.local_shipping_rounded,
//                         color: Colors.white, size: 13),
//                     const SizedBox(width: 6),
//                     Text(driver.name,
//                         style: GoogleFonts.poppins(
//                             fontSize: 11,
//                             color: Colors.white,
//                             fontWeight: FontWeight.w600)),
//                   ],
//                 ),
//               ),
//             ),

//             // Admin view badge
//             Positioned(
//               top: 12,
//               right: 12,
//               child: Container(
//                 padding: const EdgeInsets.symmetric(
//                     horizontal: 10, vertical: 4),
//                 decoration: BoxDecoration(
//                   color: Colors.black.withOpacity(0.6),
//                   borderRadius: BorderRadius.circular(20),
//                   border: Border.all(
//                       color: AppColors.accent.withOpacity(0.5)),
//                 ),
//                 child: Row(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     const Icon(Icons.lock_rounded,
//                         color: AppColors.accent, size: 11),
//                     const SizedBox(width: 5),
//                     Text('Admin View Only',
//                         style: GoogleFonts.poppins(
//                             fontSize: 10,
//                             color: AppColors.accent,
//                             fontWeight: FontWeight.w600)),
//                   ],
//                 ),
//               ),
//             ),

//             // No GPS message
//             if (driver.currentLocation == null)
//               Center(
//                 child: Container(
//                   padding: const EdgeInsets.symmetric(
//                       horizontal: 16, vertical: 10),
//                   decoration: BoxDecoration(
//                     color: Colors.black.withOpacity(0.7),
//                     borderRadius: BorderRadius.circular(14),
//                   ),
//                   child: Row(
//                     mainAxisSize: MainAxisSize.min,
//                     children: [
//                       const Icon(Icons.gps_off_rounded,
//                           color: Colors.orange, size: 16),
//                       const SizedBox(width: 8),
//                       Text(
//                         driver.isOnRoute
//                             ? 'Waiting for GPS signal...'
//                             : 'Driver is offline — no location',
//                         style: GoogleFonts.poppins(
//                             fontSize: 12, color: Colors.white),
//                       ),
//                     ],
//                   ),
//                 ),
//               ),

//             // Zoom + center buttons
//             Positioned(
//               bottom: 16,
//               right: 16,
//               child: Column(
//                 children: [
//                   if (driver.currentLocation != null)
//                     _mapControlBtn(Icons.my_location_rounded, () {
//                       _adminMapController.move(
//                           driver.currentLocation!, 15.0);
//                     }),
//                   const SizedBox(height: 6),
//                   _mapControlBtn(Icons.add_rounded, () {
//                     _adminMapController.move(
//                       _adminMapController.camera.center,
//                       _adminMapController.camera.zoom + 1,
//                     );
//                   }),
//                   const SizedBox(height: 6),
//                   _mapControlBtn(Icons.remove_rounded, () {
//                     _adminMapController.move(
//                       _adminMapController.camera.center,
//                       _adminMapController.camera.zoom - 1,
//                     );
//                   }),
//                 ],
//               ),
//             ),

//             // OSM attribution
//             Positioned(
//               left: 0,
//               right: 0,
//               bottom: 0,
//               child: Container(
//                 padding:
//                     const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
//                 color: Colors.black54,
//                 child: Text(
//                   '© OpenStreetMap contributors',
//                   style: GoogleFonts.poppins(
//                       fontSize: 9, color: Colors.white54),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildRouteProgressCard(LiveDriverModel driver) {
//     final completed = driver.completedStreetIds.length;
//     final total = driver.selectedStreetNames.length;
//     final progress = driver.routeProgress;

//     return Container(
//       padding: const EdgeInsets.all(16),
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
//               const Icon(Icons.route_rounded,
//                   color: Colors.green, size: 16),
//               const SizedBox(width: 8),
//               Text('Route Progress',
//                   style: GoogleFonts.poppins(
//                       fontSize: 14,
//                       fontWeight: FontWeight.w600,
//                       color: AppColors.textPrimary)),
//               const Spacer(),
//               Text('$completed / $total streets',
//                   style: GoogleFonts.poppins(
//                       fontSize: 12, color: AppColors.textMuted)),
//             ],
//           ),
//           const SizedBox(height: 12),
//           Stack(
//             children: [
//               Container(
//                 height: 8,
//                 decoration: BoxDecoration(
//                     color: AppColors.border,
//                     borderRadius: BorderRadius.circular(6)),
//               ),
//               FractionallySizedBox(
//                 widthFactor: progress.clamp(0.0, 1.0),
//                 child: Container(
//                   height: 8,
//                   decoration: BoxDecoration(
//                     gradient: const LinearGradient(
//                         colors: [Colors.green, Colors.teal]),
//                     borderRadius: BorderRadius.circular(6),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 8),
//           Row(
//             mainAxisAlignment: MainAxisAlignment.spaceBetween,
//             children: [
//               Text('${(progress * 100).toStringAsFixed(0)}% complete',
//                   style: GoogleFonts.poppins(
//                       fontSize: 11, color: Colors.green)),
//               if (driver.routeStartedAt != null)
//                 Text(
//                     'Started: ${_formatTime(driver.routeStartedAt!)}',
//                     style: GoogleFonts.poppins(
//                         fontSize: 11, color: AppColors.textMuted)),
//             ],
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildDriverStreetsCard(LiveDriverModel driver) {
//     return Container(
//       padding: const EdgeInsets.all(16),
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
//               const Icon(Icons.streetview_rounded,
//                   color: AppColors.blue, size: 16),
//               const SizedBox(width: 8),
//               Text('Assigned Streets',
//                   style: GoogleFonts.poppins(
//                       fontSize: 14,
//                       fontWeight: FontWeight.w600,
//                       color: AppColors.textPrimary)),
//             ],
//           ),
//           const SizedBox(height: 14),
//           ...driver.selectedStreetNames.asMap().entries.map((entry) {
//             final i = entry.key;
//             final streetName = entry.value;
//             // Determine if completed — by index (since we don't have IDs here)
//             // We use completedStreetIds count as proxy
//             final isCompleted = i < driver.completedStreetIds.length;
//             final isLast = i == driver.selectedStreetNames.length - 1;
//             return _buildRouteStopItem(streetName, isCompleted, isLast);
//           }),
//         ],
//       ),
//     );
//   }

//   Widget _buildRouteStopItem(
//       String streetName, bool isCompleted, bool isLast) {
//     return Row(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Column(
//           children: [
//             Container(
//               width: 12,
//               height: 12,
//               decoration: BoxDecoration(
//                 color: isCompleted ? Colors.green : AppColors.accent,
//                 shape: BoxShape.circle,
//                 border: Border.all(
//                     color: isCompleted
//                         ? Colors.green.withOpacity(0.4)
//                         : AppColors.accent.withOpacity(0.4),
//                     width: 2),
//               ),
//               child: isCompleted
//                   ? const Icon(Icons.check_rounded,
//                       size: 7, color: Colors.white)
//                   : null,
//             ),
//             if (!isLast)
//               Container(
//                   width: 1.5, height: 32, color: AppColors.border),
//           ],
//         ),
//         const SizedBox(width: 10),
//         Expanded(
//           child: Padding(
//             padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
//             child: Row(
//               children: [
//                 Expanded(
//                   child: Text(
//                     streetName,
//                     style: GoogleFonts.poppins(
//                         fontSize: 13,
//                         fontWeight: FontWeight.w500,
//                         color: isCompleted
//                             ? AppColors.textMuted
//                             : AppColors.textPrimary,
//                         decoration: isCompleted
//                             ? TextDecoration.lineThrough
//                             : null),
//                   ),
//                 ),
//                 if (isCompleted)
//                   Container(
//                     padding: const EdgeInsets.symmetric(
//                         horizontal: 7, vertical: 2),
//                     decoration: BoxDecoration(
//                       color: Colors.green.withOpacity(0.1),
//                       borderRadius: BorderRadius.circular(8),
//                     ),
//                     child: Text('Done',
//                         style: GoogleFonts.poppins(
//                             fontSize: 9,
//                             color: Colors.green,
//                             fontWeight: FontWeight.w600)),
//                   ),
//               ],
//             ),
//           ),
//         ),
//       ],
//     );
//   }

//   String _formatTime(DateTime dt) {
//     final h = dt.hour.toString().padLeft(2, '0');
//     final m = dt.minute.toString().padLeft(2, '0');
//     return '$h:$m';
//   }

//   // ==================== REUSABLE WIDGETS ====================

//   Widget _liveStatBadge(IconData icon, String value, String label) {
//     return Column(
//       children: [
//         Icon(icon, size: 16, color: AppColors.textMuted),
//         const SizedBox(height: 2),
//         Text(value,
//             style: GoogleFonts.poppins(
//                 fontSize: 14,
//                 fontWeight: FontWeight.w700,
//                 color: AppColors.textPrimary)),
//         Text(label,
//             style:
//                 GoogleFonts.poppins(fontSize: 9, color: AppColors.textMuted)),
//       ],
//     );
//   }

//   Widget _mapControlBtn(IconData icon, VoidCallback onTap) {
//     return GestureDetector(
//       onTap: onTap,
//       child: Container(
//         width: 36,
//         height: 36,
//         decoration: BoxDecoration(
//           color: Colors.black.withOpacity(0.75),
//           borderRadius: BorderRadius.circular(8),
//           border: Border.all(color: AppColors.border),
//         ),
//         child: Icon(icon, color: Colors.white, size: 18),
//       ),
//     );
//   }

//   // ==================== STREET CARD ====================

//   Widget _buildStreetCard(Map<String, dynamic> street) {
//     final isActive = street['status'] == 'active';
//     final streetId = street['id'];

//     return Container(
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: AppColors.card,
//         borderRadius: BorderRadius.circular(20),
//         border: Border.all(
//           color:
//               isActive ? AppColors.accent.withOpacity(0.3) : AppColors.border,
//         ),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               Container(
//                 padding: const EdgeInsets.all(8),
//                 decoration: BoxDecoration(
//                   gradient: LinearGradient(
//                     colors: isActive
//                         ? [AppColors.accent, AppColors.blue]
//                         : [Colors.grey, Colors.grey.shade700],
//                   ),
//                   borderRadius: BorderRadius.circular(12),
//                 ),
//                 child: const Icon(Icons.streetview_rounded,
//                     color: Colors.white, size: 18),
//               ),
//               const SizedBox(width: 10),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(street['name'],
//                         style: GoogleFonts.poppins(
//                             fontSize: 15,
//                             fontWeight: FontWeight.w600,
//                             color: AppColors.textPrimary)),
//                     Text('${street['area']}, ${street['city'] ?? ''}',
//                         style: GoogleFonts.poppins(
//                             fontSize: 11, color: AppColors.textMuted)),
//                   ],
//                 ),
//               ),
//               GestureDetector(
//                 onTap: () => _toggleStreetStatus(street),
//                 child: Container(
//                   padding:
//                       const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
//                   decoration: BoxDecoration(
//                     color: isActive
//                         ? Colors.green.withOpacity(0.2)
//                         : Colors.grey.withOpacity(0.15),
//                     borderRadius: BorderRadius.circular(20),
//                     border: Border.all(
//                       color: isActive
//                           ? Colors.green.withOpacity(0.4)
//                           : Colors.grey.withOpacity(0.3),
//                     ),
//                   ),
//                   child: Text(
//                     isActive ? 'Active' : 'Inactive',
//                     style: GoogleFonts.poppins(
//                         fontSize: 10,
//                         fontWeight: FontWeight.w600,
//                         color: isActive ? Colors.green : Colors.grey),
//                   ),
//                 ),
//               ),
//               PopupMenuButton(
//                 icon: Icon(Icons.more_vert_rounded,
//                     color: AppColors.textMuted, size: 18),
//                 color: AppColors.card,
//                 onSelected: (value) async {
//                   if (value == 'edit') {
//                     _showEditStreetDialog(street);
//                   } else if (value == 'notify') {
//                     _showSendNotificationDialog(street);
//                   } else if (value == 'delete') {
//                     bool? confirm = await _showDeleteConfirmation(street);
//                     if (confirm == true) {
//                       _deleteStreetFromFirebase(streetId);
//                     }
//                   }
//                 },
//                 itemBuilder: (context) => [
//                   _popupItem(
//                       'edit', Icons.edit_rounded, 'Edit', AppColors.blue),
//                   _popupItem('notify', Icons.notifications_rounded,
//                       'Send Notification', AppColors.accent),
//                   _popupItem(
//                       'delete', Icons.delete_rounded, 'Delete', Colors.red),
//                 ],
//               ),
//             ],
//           ),
//           const SizedBox(height: 12),
//           Row(
//             children: [
//               Expanded(
//                 child: _streetStat(Icons.people_rounded,
//                     '${street['customers']}', 'Customers', Colors.green),
//               ),
//               Expanded(
//                 child: _streetStat(Icons.local_shipping_rounded,
//                     '${street['activeDrivers']}', 'Drivers', AppColors.blue),
//               ),
//             ],
//           ),
//           const SizedBox(height: 10),
//           Container(
//             padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
//             decoration: BoxDecoration(
//               color: Colors.black.withOpacity(0.2),
//               borderRadius: BorderRadius.circular(10),
//             ),
//             child: Row(
//               children: [
//                 Icon(Icons.notifications_rounded,
//                     size: 11,
//                     color: street['lastNotification'] == null
//                         ? Colors.grey
//                         : AppColors.accent),
//                 const SizedBox(width: 6),
//                 Expanded(
//                   child: Text(
//                     street['lastNotification'] ?? 'No notifications yet',
//                     style: GoogleFonts.poppins(
//                         fontSize: 10, color: AppColors.textMuted),
//                     maxLines: 1,
//                     overflow: TextOverflow.ellipsis,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           const SizedBox(height: 10),
//           Row(
//             children: [
//               Expanded(
//                 child: _actionBtn(
//                   'Send Alert',
//                   Icons.notifications_active_rounded,
//                   AppColors.accent,
//                   () => _showSendNotificationDialog(street),
//                 ),
//               ),
//               const SizedBox(width: 8),
//               Expanded(
//                 child: _actionBtn(
//                   'Route View',
//                   Icons.satellite_alt_rounded,
//                   AppColors.blue,
//                   () => _tabController.animateTo(1),
//                 ),
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }

//   PopupMenuItem _popupItem(
//       String value, IconData icon, String label, Color color) {
//     return PopupMenuItem(
//       value: value,
//       child: ListTile(
//         leading: Icon(icon, color: color, size: 18),
//         title: Text(label,
//             style: GoogleFonts.poppins(
//                 color: AppColors.textPrimary, fontSize: 13)),
//       ),
//     );
//   }

//   Widget _streetStat(IconData icon, String value, String label, Color color) {
//     return Row(
//       children: [
//         Icon(icon, size: 13, color: color),
//         const SizedBox(width: 4),
//         Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text(value,
//                 style: GoogleFonts.poppins(
//                     fontSize: 13,
//                     fontWeight: FontWeight.w600,
//                     color: AppColors.textPrimary)),
//             Text(label,
//                 style: GoogleFonts.poppins(
//                     fontSize: 9, color: AppColors.textMuted)),
//           ],
//         ),
//       ],
//     );
//   }

//   Widget _actionBtn(
//       String label, IconData icon, Color color, VoidCallback onTap) {
//     return Container(
//       height: 30,
//       decoration: BoxDecoration(
//         color: color.withOpacity(0.15),
//         borderRadius: BorderRadius.circular(8),
//         border: Border.all(color: color.withOpacity(0.3)),
//       ),
//       child: Material(
//         color: Colors.transparent,
//         child: InkWell(
//           onTap: onTap,
//           borderRadius: BorderRadius.circular(8),
//           child: Row(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               Icon(icon, color: color, size: 12),
//               const SizedBox(width: 4),
//               Text(label,
//                   style: GoogleFonts.poppins(
//                       fontSize: 10,
//                       color: color,
//                       fontWeight: FontWeight.w500)),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _iconBtn(IconData icon, VoidCallback onTap) {
//     return Container(
//       width: 44,
//       height: 44,
//       decoration: BoxDecoration(
//         color: AppColors.card,
//         borderRadius: BorderRadius.circular(12),
//         border: Border.all(color: AppColors.border),
//       ),
//       child: Material(
//         color: Colors.transparent,
//         child: InkWell(
//           onTap: onTap,
//           borderRadius: BorderRadius.circular(12),
//           child: Icon(icon, color: AppColors.textMuted, size: 18),
//         ),
//       ),
//     );
//   }

//   Widget _statChip(IconData icon, String value, String label, Color color) {
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
//       decoration: BoxDecoration(
//         color: color.withOpacity(0.1),
//         borderRadius: BorderRadius.circular(12),
//         border: Border.all(color: color.withOpacity(0.25)),
//       ),
//       child: Row(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Icon(icon, color: color, size: 15),
//           const SizedBox(width: 6),
//           Text(value,
//               style: GoogleFonts.poppins(
//                   fontSize: 14,
//                   fontWeight: FontWeight.w700,
//                   color: color)),
//           const SizedBox(width: 4),
//           Text(label,
//               style: GoogleFonts.poppins(
//                   fontSize: 11, color: AppColors.textMuted)),
//         ],
//       ),
//     );
//   }

//   Widget _emptyState() {
//     return Center(
//       child: Padding(
//         padding: const EdgeInsets.all(50),
//         child: Column(
//           children: [
//             Icon(Icons.map_rounded,
//                 size: 80, color: AppColors.textMuted.withOpacity(0.3)),
//             const SizedBox(height: 16),
//             Text('No streets found',
//                 style: GoogleFonts.poppins(
//                     fontSize: 18,
//                     fontWeight: FontWeight.w600,
//                     color: AppColors.textPrimary)),
//             Text('Add your first street to get started',
//                 style: GoogleFonts.poppins(
//                     fontSize: 14, color: AppColors.textMuted)),
//           ],
//         ),
//       ),
//     );
//   }

//   // ==================== DIALOG FIELD ====================

//   Widget _buildDialogField({
//     required TextEditingController controller,
//     required String label,
//     required IconData icon,
//     String? hint,
//   }) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(label,
//             style:
//                 GoogleFonts.poppins(fontSize: 12, color: AppColors.textMuted)),
//         const SizedBox(height: 4),
//         Container(
//           decoration: BoxDecoration(
//             color: Colors.black.withOpacity(0.2),
//             borderRadius: BorderRadius.circular(12),
//             border: Border.all(color: AppColors.border),
//           ),
//           child: TextFormField(
//             controller: controller,
//             style: GoogleFonts.poppins(
//                 color: AppColors.textPrimary, fontSize: 14),
//             decoration: InputDecoration(
//               prefixIcon: Icon(icon, color: AppColors.accent, size: 18),
//               hintText: hint,
//               hintStyle: GoogleFonts.poppins(
//                   color: AppColors.textMuted, fontSize: 13),
//               border: InputBorder.none,
//               contentPadding: const EdgeInsets.symmetric(vertical: 12),
//             ),
//           ),
//         ),
//       ],
//     );
//   }

//   // ══════════════════════════════════════════════════════
//   //  MAP PICKER DIALOG (unchanged)
//   // ══════════════════════════════════════════════════════

//   void _showMapPickerDialog(StateSetter setDialogState) {
//     LatLng pickedLocation = const LatLng(24.8607, 67.0011);
//     String pickedAddress = '';
//     bool isFetchingAddress = false;
//     final MapController mapController = MapController();

//     Future<void> reverseGeocode(
//         LatLng latlng, StateSetter setMapState) async {
//       setMapState(() => isFetchingAddress = true);
//       try {
//         final uri = Uri.parse(
//           'https://nominatim.openstreetmap.org/reverse'
//           '?lat=${latlng.latitude}&lon=${latlng.longitude}'
//           '&format=json',
//         );
//         final response = await http.get(uri, headers: {
//           'User-Agent': 'WhippyBoisAdminApp/1.0',
//           'Accept-Language': 'en',
//         });
//         if (response.statusCode == 200) {
//           final data = jsonDecode(response.body);
//           setMapState(() {
//             pickedAddress = data['display_name'] ?? '';
//             isFetchingAddress = false;
//           });
//         } else {
//           setMapState(() => isFetchingAddress = false);
//         }
//       } catch (_) {
//         setMapState(() => isFetchingAddress = false);
//       }
//     }

//     showDialog(
//       context: context,
//       builder: (ctx) => StatefulBuilder(
//         builder: (ctx, setMapState) => Dialog(
//           backgroundColor: Colors.transparent,
//           insetPadding: const EdgeInsets.all(24),
//           child: Container(
//             width: 720,
//             height: 620,
//             decoration: BoxDecoration(
//               color: const Color(0xFF0A0F1E),
//               borderRadius: BorderRadius.circular(24),
//               border: Border.all(color: AppColors.accent.withOpacity(0.4)),
//             ),
//             child: Column(
//               children: [
//                 Container(
//                   padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
//                   decoration: BoxDecoration(
//                     gradient: LinearGradient(
//                       colors: [
//                         AppColors.accent.withOpacity(0.18),
//                         AppColors.blue.withOpacity(0.08),
//                       ],
//                     ),
//                     borderRadius:
//                         const BorderRadius.vertical(top: Radius.circular(24)),
//                     border:
//                         Border(bottom: BorderSide(color: AppColors.border)),
//                   ),
//                   child: Row(
//                     children: [
//                       Container(
//                         padding: const EdgeInsets.all(8),
//                         decoration: BoxDecoration(
//                           gradient: const LinearGradient(
//                             colors: [Color(0xFF1a6b3a), Color(0xFF22943f)],
//                           ),
//                           borderRadius: BorderRadius.circular(10),
//                         ),
//                         child: const Icon(Icons.map_rounded,
//                             color: Colors.white, size: 18),
//                       ),
//                       const SizedBox(width: 12),
//                       Expanded(
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Text('Pick Location on Map',
//                                 style: GoogleFonts.poppins(
//                                     fontSize: 16,
//                                     fontWeight: FontWeight.w700,
//                                     color: AppColors.textPrimary)),
//                             Text('Tap anywhere on the map to drop a pin',
//                                 style: GoogleFonts.poppins(
//                                     fontSize: 11,
//                                     color: AppColors.textMuted)),
//                           ],
//                         ),
//                       ),
//                       IconButton(
//                         onPressed: () => Navigator.pop(ctx),
//                         icon: const Icon(Icons.close_rounded,
//                             color: AppColors.textMuted),
//                       ),
//                     ],
//                   ),
//                 ),
//                 Expanded(
//                   child: Stack(
//                     children: [
//                       FlutterMap(
//                         mapController: mapController,
//                         options: MapOptions(
//                           initialCenter: pickedLocation,
//                           initialZoom: 13,
//                           onTap: (tapPosition, latlng) {
//                             setMapState(() {
//                               pickedLocation = latlng;
//                               pickedAddress = '';
//                             });
//                             reverseGeocode(latlng, setMapState);
//                           },
//                         ),
//                         children: [
//                           TileLayer(
//                             urlTemplate:
//                                 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
//                             userAgentPackageName: 'com.whippybois.admin',
//                           ),
//                           MarkerLayer(
//                             markers: [
//                               Marker(
//                                 point: pickedLocation,
//                                 width: 48,
//                                 height: 58,
//                                 child: Column(
//                                   mainAxisSize: MainAxisSize.min,
//                                   children: [
//                                     Container(
//                                       padding: const EdgeInsets.all(8),
//                                       decoration: BoxDecoration(
//                                         color: AppColors.accent,
//                                         shape: BoxShape.circle,
//                                         boxShadow: [
//                                           BoxShadow(
//                                             color: AppColors.accent
//                                                 .withOpacity(0.55),
//                                             blurRadius: 14,
//                                           ),
//                                         ],
//                                       ),
//                                       child: const Icon(
//                                           Icons.location_on_rounded,
//                                           color: Colors.white,
//                                           size: 18),
//                                     ),
//                                     Container(
//                                         width: 2,
//                                         height: 12,
//                                         color: AppColors.accent),
//                                   ],
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ],
//                       ),
//                       if (pickedAddress.isEmpty && !isFetchingAddress)
//                         Positioned(
//                           top: 14,
//                           left: 0,
//                           right: 0,
//                           child: Center(
//                             child: Container(
//                               padding: const EdgeInsets.symmetric(
//                                   horizontal: 14, vertical: 7),
//                               decoration: BoxDecoration(
//                                 color: Colors.black.withOpacity(0.65),
//                                 borderRadius: BorderRadius.circular(20),
//                               ),
//                               child: Row(
//                                 mainAxisSize: MainAxisSize.min,
//                                 children: [
//                                   const Icon(Icons.touch_app_rounded,
//                                       color: Colors.white70, size: 14),
//                                   const SizedBox(width: 6),
//                                   Text('Tap the map to drop a pin',
//                                       style: GoogleFonts.poppins(
//                                           fontSize: 11,
//                                           color: Colors.white70)),
//                                 ],
//                               ),
//                             ),
//                           ),
//                         ),
//                       Positioned(
//                         left: 0,
//                         right: 0,
//                         bottom: 0,
//                         child: Container(
//                           padding: const EdgeInsets.symmetric(
//                               horizontal: 10, vertical: 3),
//                           color: Colors.black54,
//                           child: Text('© OpenStreetMap contributors',
//                               style: GoogleFonts.poppins(
//                                   fontSize: 9, color: Colors.white54)),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//                 Container(
//                   padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
//                   decoration: BoxDecoration(
//                     color: const Color(0xFF0D1824),
//                     borderRadius: const BorderRadius.vertical(
//                         bottom: Radius.circular(24)),
//                     border: Border(top: BorderSide(color: AppColors.border)),
//                   ),
//                   child: Row(
//                     children: [
//                       Expanded(
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           mainAxisSize: MainAxisSize.min,
//                           children: [
//                             Row(children: [
//                               const Icon(Icons.pin_drop_rounded,
//                                   color: AppColors.accent, size: 14),
//                               const SizedBox(width: 6),
//                               Text(
//                                 '${pickedLocation.latitude.toStringAsFixed(6)},  '
//                                 '${pickedLocation.longitude.toStringAsFixed(6)}',
//                                 style: GoogleFonts.poppins(
//                                     fontSize: 12,
//                                     fontWeight: FontWeight.w700,
//                                     color: AppColors.accent),
//                               ),
//                             ]),
//                             const SizedBox(height: 4),
//                             if (isFetchingAddress)
//                               Row(children: [
//                                 SizedBox(
//                                     width: 12,
//                                     height: 12,
//                                     child: CircularProgressIndicator(
//                                         color: AppColors.textMuted,
//                                         strokeWidth: 1.5)),
//                                 const SizedBox(width: 8),
//                                 Text('Getting address...',
//                                     style: GoogleFonts.poppins(
//                                         fontSize: 11,
//                                         color: AppColors.textMuted)),
//                               ])
//                             else if (pickedAddress.isNotEmpty)
//                               Text(pickedAddress,
//                                   style: GoogleFonts.poppins(
//                                       fontSize: 11,
//                                       color: AppColors.textMuted),
//                                   maxLines: 2,
//                                   overflow: TextOverflow.ellipsis)
//                             else
//                               Text('Tap the map to pick a location',
//                                   style: GoogleFonts.poppins(
//                                       fontSize: 11,
//                                       color: AppColors.textMuted)),
//                           ],
//                         ),
//                       ),
//                       const SizedBox(width: 16),
//                       GestureDetector(
//                         onTap: isFetchingAddress
//                             ? null
//                             : () {
//                                 final parts = pickedAddress.split(',');
//                                 setDialogState(() {
//                                   _locationSearchController.text =
//                                       pickedAddress;
//                                   _streetNameController.text =
//                                       parts.isNotEmpty ? parts[0].trim() : '';
//                                   _areaController.text =
//                                       parts.length > 1 ? parts[1].trim() : '';
//                                   _cityController.text =
//                                       parts.length > 2 ? parts[2].trim() : '';
//                                   _latController.text = pickedLocation.latitude
//                                       .toStringAsFixed(6);
//                                   _lngController.text =
//                                       pickedLocation.longitude
//                                           .toStringAsFixed(6);
//                                   _showDropdown = false;
//                                   _nominatimResults = [];
//                                 });
//                                 Navigator.pop(ctx);
//                                 _showSnackBar('📍 Location picked from map!');
//                               },
//                         child: Container(
//                           padding: const EdgeInsets.symmetric(
//                               horizontal: 22, vertical: 13),
//                           decoration: BoxDecoration(
//                             gradient: isFetchingAddress
//                                 ? null
//                                 : const LinearGradient(
//                                     colors: [AppColors.accent, AppColors.blue]),
//                             color: isFetchingAddress ? AppColors.border : null,
//                             borderRadius: BorderRadius.circular(14),
//                           ),
//                           child: Row(
//                             mainAxisSize: MainAxisSize.min,
//                             children: [
//                               Icon(Icons.check_circle_rounded,
//                                   color: isFetchingAddress
//                                       ? AppColors.textMuted
//                                       : Colors.white,
//                                   size: 16),
//                               const SizedBox(width: 8),
//                               Text('Use This Location',
//                                   style: GoogleFonts.poppins(
//                                       fontSize: 13,
//                                       fontWeight: FontWeight.w700,
//                                       color: isFetchingAddress
//                                           ? AppColors.textMuted
//                                           : Colors.white)),
//                             ],
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }

//   // ══════════════════════════════════════════════════════
//   //  LOCATION SEARCH FIELD
//   // ══════════════════════════════════════════════════════

//   Widget _buildLocationSearchField(StateSetter setDialogState) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Row(
//           children: [
//             const Icon(Icons.travel_explore_rounded,
//                 color: AppColors.accent, size: 15),
//             const SizedBox(width: 6),
//             Text('Search Address / Location',
//                 style: GoogleFonts.poppins(
//                     fontSize: 12,
//                     fontWeight: FontWeight.w600,
//                     color: AppColors.accent)),
//             const SizedBox(width: 6),
//             Container(
//               padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
//               decoration: BoxDecoration(
//                 color: Colors.green.withOpacity(0.15),
//                 borderRadius: BorderRadius.circular(6),
//               ),
//               child: Text('Free · Worldwide',
//                   style:
//                       GoogleFonts.poppins(fontSize: 9, color: Colors.green)),
//             ),
//             const Spacer(),
//             GestureDetector(
//               onTap: () => _showMapPickerDialog(setDialogState),
//               child: Container(
//                 padding:
//                     const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
//                 decoration: BoxDecoration(
//                   gradient: const LinearGradient(
//                     colors: [Color(0xFF1a6b3a), Color(0xFF22943f)],
//                   ),
//                   borderRadius: BorderRadius.circular(8),
//                 ),
//                 child: Row(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     const Icon(Icons.map_rounded,
//                         color: Colors.white, size: 13),
//                     const SizedBox(width: 5),
//                     Text('Pick on Map',
//                         style: GoogleFonts.poppins(
//                             fontSize: 11,
//                             fontWeight: FontWeight.w600,
//                             color: Colors.white)),
//                   ],
//                 ),
//               ),
//             ),
//           ],
//         ),
//         const SizedBox(height: 6),
//         Container(
//           decoration: BoxDecoration(
//             color: AppColors.accent.withOpacity(0.07),
//             borderRadius: BorderRadius.circular(12),
//             border: Border.all(color: AppColors.accent.withOpacity(0.4)),
//           ),
//           child: TextFormField(
//             controller: _locationSearchController,
//             style: GoogleFonts.poppins(
//                 color: AppColors.textPrimary, fontSize: 14),
//             onChanged: (v) => _onLocationSearchChanged(v, setDialogState),
//             decoration: InputDecoration(
//               prefixIcon: _isSearchingLocation
//                   ? Padding(
//                       padding: const EdgeInsets.all(12),
//                       child: SizedBox(
//                         width: 16,
//                         height: 16,
//                         child: CircularProgressIndicator(
//                             color: AppColors.accent, strokeWidth: 2),
//                       ),
//                     )
//                   : const Icon(Icons.search_rounded,
//                       color: AppColors.accent, size: 20),
//               hintText: 'e.g. Tariq Road Karachi  or  Oxford Street London',
//               hintStyle: GoogleFonts.poppins(
//                   color: AppColors.textMuted, fontSize: 12),
//               border: InputBorder.none,
//               contentPadding: const EdgeInsets.symmetric(vertical: 14),
//               suffixIcon: _locationSearchController.text.isNotEmpty
//                   ? IconButton(
//                       icon: const Icon(Icons.clear_rounded,
//                           color: AppColors.textMuted, size: 16),
//                       onPressed: () {
//                         setDialogState(() {
//                           _locationSearchController.clear();
//                           _nominatimResults = [];
//                           _showDropdown = false;
//                         });
//                       },
//                     )
//                   : null,
//             ),
//           ),
//         ),
//         if (_showDropdown && _nominatimResults.isNotEmpty) ...[
//           const SizedBox(height: 4),
//           Container(
//             constraints: const BoxConstraints(maxHeight: 220),
//             decoration: BoxDecoration(
//               color: const Color(0xFF0D1824),
//               borderRadius: BorderRadius.circular(12),
//               border: Border.all(color: AppColors.accent.withOpacity(0.3)),
//             ),
//             child: ListView.separated(
//               shrinkWrap: true,
//               padding: const EdgeInsets.symmetric(vertical: 6),
//               itemCount: _nominatimResults.length,
//               separatorBuilder: (_, __) =>
//                   Divider(height: 1, color: AppColors.border.withOpacity(0.5)),
//               itemBuilder: (context, i) {
//                 final r = _nominatimResults[i];
//                 return Material(
//                   color: Colors.transparent,
//                   child: InkWell(
//                     onTap: () => _selectNominatimResult(r, setDialogState),
//                     borderRadius: BorderRadius.circular(10),
//                     child: Padding(
//                       padding: const EdgeInsets.symmetric(
//                           horizontal: 14, vertical: 10),
//                       child: Row(
//                         children: [
//                           const Icon(Icons.location_on_rounded,
//                               color: AppColors.accent, size: 16),
//                           const SizedBox(width: 10),
//                           Expanded(
//                             child: Column(
//                               crossAxisAlignment: CrossAxisAlignment.start,
//                               children: [
//                                 Text(r.shortName,
//                                     style: GoogleFonts.poppins(
//                                         fontSize: 13,
//                                         fontWeight: FontWeight.w600,
//                                         color: AppColors.textPrimary),
//                                     maxLines: 1,
//                                     overflow: TextOverflow.ellipsis),
//                                 Text(r.displayName,
//                                     style: GoogleFonts.poppins(
//                                         fontSize: 10,
//                                         color: AppColors.textMuted),
//                                     maxLines: 1,
//                                     overflow: TextOverflow.ellipsis),
//                               ],
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ),
//                 );
//               },
//             ),
//           ),
//         ],
//         const SizedBox(height: 6),
//         Row(
//           children: [
//             const Icon(Icons.info_outline_rounded,
//                 size: 11, color: AppColors.textMuted),
//             const SizedBox(width: 4),
//             Expanded(
//               child: Text(
//                 'Type at least 3 chars • Select result to auto-fill • or use 🗺️ Pick on Map',
//                 style: GoogleFonts.poppins(
//                     fontSize: 10, color: AppColors.textMuted),
//               ),
//             ),
//           ],
//         ),
//       ],
//     );
//   }

//   // ==================== DIALOGS ====================

//   void _showAddStreetDialog() {
//     _clearDialogControllers();
//     showDialog(
//       context: context,
//       builder: (context) => StatefulBuilder(
//         builder: (ctx, setDialogState) => AlertDialog(
//           backgroundColor: AppColors.card,
//           shape:
//               RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
//           title: Row(
//             children: [
//               Container(
//                 padding: const EdgeInsets.all(8),
//                 decoration: const BoxDecoration(
//                   gradient: LinearGradient(
//                       colors: [AppColors.accent, AppColors.blue]),
//                   borderRadius: BorderRadius.all(Radius.circular(12)),
//                 ),
//                 child: const Icon(Icons.add_road_rounded,
//                     color: Colors.white, size: 20),
//               ),
//               const SizedBox(width: 12),
//               Text('Add New Street',
//                   style: GoogleFonts.poppins(
//                       fontSize: 20,
//                       fontWeight: FontWeight.w700,
//                       color: AppColors.textPrimary)),
//             ],
//           ),
//           content: Container(
//             width: 460,
//             padding: const EdgeInsets.symmetric(vertical: 10),
//             child: SingleChildScrollView(
//               child: Column(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   _buildLocationSearchField(setDialogState),
//                   const SizedBox(height: 16),
//                   Row(children: [
//                     Expanded(child: Divider(color: AppColors.border)),
//                     Padding(
//                         padding:
//                             const EdgeInsets.symmetric(horizontal: 10),
//                         child: Text('or fill manually',
//                             style: GoogleFonts.poppins(
//                                 fontSize: 11,
//                                 color: AppColors.textMuted))),
//                     Expanded(child: Divider(color: AppColors.border)),
//                   ]),
//                   const SizedBox(height: 16),
//                   _buildDialogField(
//                       controller: _streetNameController,
//                       label: 'Street Name *',
//                       icon: Icons.streetview_rounded,
//                       hint: 'e.g., Main Street'),
//                   const SizedBox(height: 14),
//                   _buildDialogField(
//                       controller: _areaController,
//                       label: 'Area / District *',
//                       icon: Icons.location_city_rounded,
//                       hint: 'e.g., Downtown'),
//                   const SizedBox(height: 14),
//                   _buildDialogField(
//                       controller: _cityController,
//                       label: 'City',
//                       icon: Icons.public_rounded,
//                       hint: 'e.g., New York'),
//                   const SizedBox(height: 14),
//                   Row(children: [
//                     Expanded(
//                         child: _buildDialogField(
//                             controller: _latController,
//                             label: 'Latitude',
//                             icon: Icons.pin_drop_rounded,
//                             hint: '24.8607')),
//                     const SizedBox(width: 10),
//                     Expanded(
//                         child: _buildDialogField(
//                             controller: _lngController,
//                             label: 'Longitude',
//                             icon: Icons.pin_drop_rounded,
//                             hint: '67.0011')),
//                   ]),
//                 ],
//               ),
//             ),
//           ),
//           actions: [
//             TextButton(
//               onPressed: () {
//                 _clearDialogControllers();
//                 Navigator.pop(context);
//               },
//               child: Text('Cancel',
//                   style:
//                       GoogleFonts.poppins(color: AppColors.textMuted)),
//             ),
//             Container(
//               decoration: const BoxDecoration(
//                 gradient: LinearGradient(
//                     colors: [AppColors.accent, AppColors.blue]),
//                 borderRadius: BorderRadius.all(Radius.circular(12)),
//               ),
//               child: TextButton(
//                 onPressed: _isAddingStreet ? null : _addStreetToFirebase,
//                 child: _isAddingStreet
//                     ? const SizedBox(
//                         width: 20,
//                         height: 20,
//                         child: CircularProgressIndicator(
//                             color: Colors.white, strokeWidth: 2))
//                     : Text('Add Street',
//                         style: GoogleFonts.poppins(
//                             color: Colors.white,
//                             fontWeight: FontWeight.w600)),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   void _showEditStreetDialog(Map<String, dynamic> street) {
//     _streetNameController.text = street['name'];
//     _areaController.text = street['area'];
//     _cityController.text = street['city'] ?? '';
//     _latController.text = street['coordinates']['lat'].toString();
//     _lngController.text = street['coordinates']['lng'].toString();
//     _locationSearchController.clear();
//     _nominatimResults = [];
//     _showDropdown = false;

//     showDialog(
//       context: context,
//       builder: (context) => StatefulBuilder(
//         builder: (ctx, setDialogState) => AlertDialog(
//           backgroundColor: AppColors.card,
//           shape:
//               RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
//           title: Row(
//             children: [
//               Container(
//                 padding: const EdgeInsets.all(8),
//                 decoration: const BoxDecoration(
//                   gradient: LinearGradient(
//                       colors: [AppColors.blue, AppColors.accent]),
//                   borderRadius: BorderRadius.all(Radius.circular(12)),
//                 ),
//                 child: const Icon(Icons.edit_rounded,
//                     color: Colors.white, size: 20),
//               ),
//               const SizedBox(width: 12),
//               Text('Edit Street',
//                   style: GoogleFonts.poppins(
//                       fontSize: 20,
//                       fontWeight: FontWeight.w700,
//                       color: AppColors.textPrimary)),
//             ],
//           ),
//           content: Container(
//             width: 460,
//             padding: const EdgeInsets.symmetric(vertical: 10),
//             child: SingleChildScrollView(
//               child: Column(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   _buildLocationSearchField(setDialogState),
//                   const SizedBox(height: 16),
//                   Row(children: [
//                     Expanded(child: Divider(color: AppColors.border)),
//                     Padding(
//                         padding:
//                             const EdgeInsets.symmetric(horizontal: 10),
//                         child: Text('or edit manually',
//                             style: GoogleFonts.poppins(
//                                 fontSize: 11,
//                                 color: AppColors.textMuted))),
//                     Expanded(child: Divider(color: AppColors.border)),
//                   ]),
//                   const SizedBox(height: 16),
//                   _buildDialogField(
//                       controller: _streetNameController,
//                       label: 'Street Name *',
//                       icon: Icons.streetview_rounded),
//                   const SizedBox(height: 14),
//                   _buildDialogField(
//                       controller: _areaController,
//                       label: 'Area / District *',
//                       icon: Icons.location_city_rounded),
//                   const SizedBox(height: 14),
//                   _buildDialogField(
//                       controller: _cityController,
//                       label: 'City',
//                       icon: Icons.public_rounded),
//                   const SizedBox(height: 14),
//                   Row(children: [
//                     Expanded(
//                         child: _buildDialogField(
//                             controller: _latController,
//                             label: 'Latitude',
//                             icon: Icons.pin_drop_rounded)),
//                     const SizedBox(width: 10),
//                     Expanded(
//                         child: _buildDialogField(
//                             controller: _lngController,
//                             label: 'Longitude',
//                             icon: Icons.pin_drop_rounded)),
//                   ]),
//                 ],
//               ),
//             ),
//           ),
//           actions: [
//             TextButton(
//               onPressed: () {
//                 _clearDialogControllers();
//                 Navigator.pop(context);
//               },
//               child: Text('Cancel',
//                   style:
//                       GoogleFonts.poppins(color: AppColors.textMuted)),
//             ),
//             Container(
//               decoration: const BoxDecoration(
//                 gradient: LinearGradient(
//                     colors: [AppColors.blue, AppColors.accent]),
//                 borderRadius: BorderRadius.all(Radius.circular(12)),
//               ),
//               child: TextButton(
//                 onPressed: () async {
//                   final name = _streetNameController.text.trim();
//                   final area = _areaController.text.trim();
//                   final city = _cityController.text.trim();
//                   final lat = double.tryParse(_latController.text) ??
//                       street['coordinates']['lat'];
//                   final lng = double.tryParse(_lngController.text) ??
//                       street['coordinates']['lng'];
//                   Navigator.pop(context);
//                   _clearDialogControllers();
//                   await _updateStreetInFirebase(street['id'], {
//                     'name': name,
//                     'area': area,
//                     'city': city,
//                     'coordinates': {'lat': lat, 'lng': lng},
//                   });
//                 },
//                 child: Text('Update Street',
//                     style: GoogleFonts.poppins(
//                         color: Colors.white,
//                         fontWeight: FontWeight.w600)),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Future<bool?> _showDeleteConfirmation(Map<String, dynamic> street) {
//     return showDialog<bool>(
//       context: context,
//       builder: (context) => AlertDialog(
//         backgroundColor: AppColors.card,
//         shape:
//             RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
//         title: Row(
//           children: [
//             Container(
//               padding: const EdgeInsets.all(8),
//               decoration: BoxDecoration(
//                   color: Colors.red.withOpacity(0.2),
//                   borderRadius: BorderRadius.circular(12)),
//               child: const Icon(Icons.warning_rounded,
//                   color: Colors.red, size: 20),
//             ),
//             const SizedBox(width: 12),
//             Text('Delete Street',
//                 style: GoogleFonts.poppins(
//                     fontSize: 20,
//                     fontWeight: FontWeight.w700,
//                     color: AppColors.textPrimary)),
//           ],
//         ),
//         content: Container(
//           width: 300,
//           padding: const EdgeInsets.symmetric(vertical: 10),
//           child: Column(
//             mainAxisSize: MainAxisSize.min,
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text('Are you sure you want to delete this street?',
//                   style: GoogleFonts.poppins(
//                       fontSize: 14, color: AppColors.textPrimary)),
//               const SizedBox(height: 10),
//               Container(
//                 padding: const EdgeInsets.all(12),
//                 decoration: BoxDecoration(
//                     color: Colors.black.withOpacity(0.2),
//                     borderRadius: BorderRadius.circular(12)),
//                 child: Column(
//                   children: [
//                     Text(street['name'],
//                         style: GoogleFonts.poppins(
//                             fontSize: 16,
//                             fontWeight: FontWeight.w600,
//                             color: Colors.red)),
//                     Text(
//                         '${street['area']} • ${street['customers']} customers',
//                         style: GoogleFonts.poppins(
//                             fontSize: 12, color: AppColors.textMuted)),
//                   ],
//                 ),
//               ),
//               const SizedBox(height: 8),
//               Text('This action cannot be undone!',
//                   style: GoogleFonts.poppins(
//                       fontSize: 12,
//                       color: Colors.red,
//                       fontStyle: FontStyle.italic)),
//             ],
//           ),
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context, false),
//             child: Text('Cancel',
//                 style: GoogleFonts.poppins(color: AppColors.textMuted)),
//           ),
//           Container(
//             decoration: BoxDecoration(
//                 color: Colors.red,
//                 borderRadius: BorderRadius.circular(12)),
//             child: TextButton(
//               onPressed: () => Navigator.pop(context, true),
//               child: Text('Delete',
//                   style: GoogleFonts.poppins(
//                       color: Colors.white,
//                       fontWeight: FontWeight.w600)),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   void _showSendNotificationDialog(Map<String, dynamic> street) {
//     final msgController = TextEditingController(
//       text:
//           '🚚 Driver is coming to ${street['name']} area! Get ready for your delivery.',
//     );
//     showDialog(
//       context: context,
//       builder: (context) => AlertDialog(
//         backgroundColor: AppColors.card,
//         shape:
//             RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
//         title: Row(
//           children: [
//             Container(
//               padding: const EdgeInsets.all(8),
//               decoration: const BoxDecoration(
//                 gradient: LinearGradient(
//                     colors: [AppColors.accent, AppColors.blue]),
//                 borderRadius: BorderRadius.all(Radius.circular(12)),
//               ),
//               child: const Icon(Icons.notifications_active_rounded,
//                   color: Colors.white, size: 20),
//             ),
//             const SizedBox(width: 12),
//             Expanded(
//               child: Text('Alert: ${street['name']}',
//                   style: GoogleFonts.poppins(
//                       fontSize: 18,
//                       fontWeight: FontWeight.w700,
//                       color: AppColors.textPrimary)),
//             ),
//           ],
//         ),
//         content: Container(
//           width: 400,
//           padding: const EdgeInsets.symmetric(vertical: 10),
//           child: Column(
//             mainAxisSize: MainAxisSize.min,
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Container(
//                 padding: const EdgeInsets.all(12),
//                 decoration: BoxDecoration(
//                     color: Colors.blue.withOpacity(0.1),
//                     borderRadius: BorderRadius.circular(12)),
//                 child: Column(
//                   children: [
//                     Row(children: [
//                       const Icon(Icons.people_rounded,
//                           size: 13, color: Colors.blue),
//                       const SizedBox(width: 8),
//                       Text(
//                           '${street['customers']} customers will be notified',
//                           style: GoogleFonts.poppins(
//                               fontSize: 12,
//                               color: AppColors.textPrimary)),
//                     ]),
//                     const SizedBox(height: 4),
//                     Row(children: [
//                       const Icon(Icons.local_shipping_rounded,
//                           size: 13, color: Colors.green),
//                       const SizedBox(width: 8),
//                       Text(
//                           '${street['activeDrivers']} active drivers in area',
//                           style: GoogleFonts.poppins(
//                               fontSize: 12,
//                               color: AppColors.textPrimary)),
//                     ]),
//                   ],
//                 ),
//               ),
//               const SizedBox(height: 14),
//               Text('Message',
//                   style: GoogleFonts.poppins(
//                       fontSize: 12, color: AppColors.textMuted)),
//               const SizedBox(height: 6),
//               Container(
//                 decoration: BoxDecoration(
//                     color: Colors.black.withOpacity(0.2),
//                     borderRadius: BorderRadius.circular(12),
//                     border: Border.all(color: AppColors.border)),
//                 child: TextFormField(
//                   controller: msgController,
//                   maxLines: 3,
//                   style: GoogleFonts.poppins(
//                       color: AppColors.textPrimary, fontSize: 13),
//                   decoration: const InputDecoration(
//                       border: InputBorder.none,
//                       contentPadding: EdgeInsets.all(12)),
//                 ),
//               ),
//             ],
//           ),
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context),
//             child: Text('Cancel',
//                 style: GoogleFonts.poppins(color: AppColors.textMuted)),
//           ),
//           Container(
//             decoration: const BoxDecoration(
//               gradient: LinearGradient(
//                   colors: [AppColors.accent, AppColors.blue]),
//               borderRadius: BorderRadius.all(Radius.circular(12)),
//             ),
//             child: TextButton(
//               onPressed: () {
//                 Navigator.pop(context);
//                 _sendNotificationToStreet(
//                     street['id'], msgController.text);
//               },
//               child: Text('Send Notification',
//                   style: GoogleFonts.poppins(
//                       color: Colors.white,
//                       fontWeight: FontWeight.w600)),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:whippy_bois/utlis/app_theme.dart';
import 'package:whippy_bois/utlis/customer_push_service.dart';
import 'package:whippy_bois/utlis/fcm_sender.dart';
import 'package:whippy_bois/web_admin/widgets/admin_shell.dart';

// ══════════════════════════════════════════════════════
//  Nominatim result model
// ══════════════════════════════════════════════════════
class NominatimResult {
  final String displayName;
  final double lat;
  final double lng;

  NominatimResult({
    required this.displayName,
    required this.lat,
    required this.lng,
  });

  factory NominatimResult.fromJson(Map<String, dynamic> json) {
    return NominatimResult(
      displayName: json['display_name'] ?? '',
      lat: double.tryParse(json['lat'] ?? '0') ?? 0,
      lng: double.tryParse(json['lon'] ?? '0') ?? 0,
    );
  }

  String get shortName {
    final parts = displayName.split(',');
    return parts.take(2).join(',').trim();
  }
}

// ══════════════════════════════════════════════════════
//  Menu Item Model
// ══════════════════════════════════════════════════════
class MenuItemModel {
  final String id;
  final String name;
  final String description;
  final bool isAvailable;
  final DateTime? createdAt;

  MenuItemModel({
    required this.id,
    required this.name,
    required this.description,
    required this.isAvailable,
    this.createdAt,
  });

  factory MenuItemModel.fromMap(Map<String, dynamic> data, String id) {
    return MenuItemModel(
      id: id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      isAvailable: data['isAvailable'] ?? true,
      createdAt: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'description': description,
    'isAvailable': isAvailable,
    'createdAt': FieldValue.serverTimestamp(),
  };
}

// ══════════════════════════════════════════════════════
//  Live Driver Model
// ══════════════════════════════════════════════════════
class LiveDriverModel {
  final String id;
  final String name;
  final String status;
  final String? currentRouteId;
  final LatLng? currentLocation;
  final DateTime? locationUpdatedAt;

  final String? currentStreet;
  final String? currentArea;
  final List<String> selectedStreetNames;
  final List<String> completedStreetIds;
  final int totalNotificationsSent;
  final int totalResponses;
  final DateTime? routeStartedAt;

  LiveDriverModel({
    required this.id,
    required this.name,
    required this.status,
    this.currentRouteId,
    this.currentLocation,
    this.locationUpdatedAt,
    this.currentStreet,
    this.currentArea,
    this.selectedStreetNames = const [],
    this.completedStreetIds = const [],
    this.totalNotificationsSent = 0,
    this.totalResponses = 0,
    this.routeStartedAt,
  });

  bool get isOnRoute => status == 'on_route';
  bool get isOnline => status == 'online' || status == 'on_route';

  String get initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}';
    return name.isNotEmpty ? name[0] : '?';
  }

  String get lastSeenText {
    if (locationUpdatedAt == null) return 'Unknown';
    final diff = DateTime.now().difference(locationUpdatedAt!);
    if (diff.inSeconds < 60) return '${diff.inSeconds}s ago';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    return '${diff.inHours}h ago';
  }

  int get remainingStreets =>
      selectedStreetNames.length - completedStreetIds.length;

  double get routeProgress => selectedStreetNames.isEmpty
      ? 0
      : completedStreetIds.length / selectedStreetNames.length;
}

class AdminStreetsAndRoutesScreen extends StatefulWidget {
  const AdminStreetsAndRoutesScreen({super.key});

  @override
  State<AdminStreetsAndRoutesScreen> createState() =>
      _AdminStreetsAndRoutesScreenState();
}

class _AdminStreetsAndRoutesScreenState
    extends State<AdminStreetsAndRoutesScreen>
    with SingleTickerProviderStateMixin {
  // ==================== FIREBASE ====================
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  late TabController _tabController;

  // Street form controllers
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _streetNameController = TextEditingController();
  final TextEditingController _areaController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _latController = TextEditingController();
  final TextEditingController _lngController = TextEditingController();

  // Nominatim search
  final TextEditingController _locationSearchController =
      TextEditingController();
  List<NominatimResult> _nominatimResults = [];
  bool _isSearchingLocation = false;
  Timer? _debounce;
  bool _showDropdown = false;

  // Loading states
  bool _isLoading = false;
  bool _isAddingStreet = false;

  List<Map<String, dynamic>> _streets = [];

  // ==================== MENU / GALLERY ====================
  List<MenuItemModel> _menuItems = [];
  bool _isLoadingMenu = false;
  bool _isAddingMenuItem = false;

  // Menu item form controllers
  final TextEditingController _menuNameController = TextEditingController();
  final TextEditingController _menuDescController = TextEditingController();
  final TextEditingController _menuSearchController = TextEditingController();

  // For route items selection (in add street dialog)
  List<String> _selectedMenuItemIds = [];

  // ==================== LIVE DRIVER TRACKING ====================
  List<LiveDriverModel> _liveDrivers = [];
  LiveDriverModel? _selectedDriver;
  bool _isLoadingDrivers = false;
  StreamSubscription<QuerySnapshot>? _driversSub;
  StreamSubscription<QuerySnapshot>? _routesSub;

  final Map<String, Map<String, dynamic>> _activeRoutesMap = {};

  final MapController _adminMapController = MapController();
  bool _mapReady = false;

  Timer? _uiRefreshTimer;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadStreetsFromFirebase();
    _loadMenuItemsFromFirebase();
    _startLiveDriverTracking();
    _searchController.addListener(() => setState(() {}));
    _menuSearchController.addListener(() => setState(() {}));

    _uiRefreshTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _streetNameController.dispose();
    _areaController.dispose();
    _cityController.dispose();
    _latController.dispose();
    _lngController.dispose();
    _locationSearchController.dispose();
    _menuNameController.dispose();
    _menuDescController.dispose();
    _menuSearchController.dispose();
    _debounce?.cancel();
    _driversSub?.cancel();
    _routesSub?.cancel();
    _uiRefreshTimer?.cancel();
    super.dispose();
  }

  // ==================== MENU / GALLERY FIREBASE ====================

  Future<void> _loadMenuItemsFromFirebase() async {
    setState(() => _isLoadingMenu = true);
    try {
      final snapshot = await _firestore
          .collection('menu_items')
          .orderBy('createdAt', descending: true)
          .get();

      setState(() {
        _menuItems = snapshot.docs
            .map((doc) => MenuItemModel.fromMap(doc.data(), doc.id))
            .toList();
        _isLoadingMenu = false;
      });
    } catch (e) {
      setState(() => _isLoadingMenu = false);
      _showSnackBar('Error loading menu: $e', isError: true);
    }
  }

  Future<void> _addMenuItemToFirebase() async {
    if (_menuNameController.text.trim().isEmpty) {
      _showSnackBar('Item name is required', isError: true);
      return;
    }
    setState(() => _isAddingMenuItem = true);
    try {
      final data = {
        'name': _menuNameController.text.trim(),
        'description': _menuDescController.text.trim(),
        'isAvailable': true,
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy': _auth.currentUser?.email ?? 'admin',
      };
      final docRef = await _firestore.collection('menu_items').add(data);
      final newItem = MenuItemModel(
        id: docRef.id,
        name: data['name'] as String,
        description: data['description'] as String,
        isAvailable: true,
        createdAt: DateTime.now(),
      );
      setState(() {
        _menuItems.insert(0, newItem);
        _isAddingMenuItem = false;
      });
      _menuNameController.clear();
      _menuDescController.clear();
      Navigator.pop(context);
      _showSnackBar('Menu item added successfully!');
    } catch (e) {
      setState(() => _isAddingMenuItem = false);
      _showSnackBar('Error: $e', isError: true);
    }
  }

  Future<void> _toggleMenuItemAvailability(MenuItemModel item) async {
    try {
      await _firestore.collection('menu_items').doc(item.id).update({
        'isAvailable': !item.isAvailable,
      });
      setState(() {
        final idx = _menuItems.indexWhere((m) => m.id == item.id);
        if (idx != -1) {
          _menuItems[idx] = MenuItemModel(
            id: item.id,
            name: item.name,
            description: item.description,
            isAvailable: !item.isAvailable,
            createdAt: item.createdAt,
          );
        }
      });
    } catch (e) {
      _showSnackBar('Error: $e', isError: true);
    }
  }

  Future<void> _deleteMenuItem(String id) async {
    try {
      await _firestore.collection('menu_items').doc(id).delete();
      setState(() => _menuItems.removeWhere((m) => m.id == id));
      _showSnackBar('Item deleted');
    } catch (e) {
      _showSnackBar('Error: $e', isError: true);
    }
  }

  List<MenuItemModel> get _filteredMenuItems {
    if (_menuSearchController.text.isEmpty) return _menuItems;
    final q = _menuSearchController.text.toLowerCase();
    return _menuItems
        .where(
          (m) =>
              m.name.toLowerCase().contains(q) ||
              m.description.toLowerCase().contains(q),
        )
        .toList();
  }

  // ==================== LIVE DRIVER TRACKING ====================

  void _startLiveDriverTracking() {
    setState(() => _isLoadingDrivers = true);

    _routesSub = _firestore
        .collection('active_routes')
        .where('status', isEqualTo: 'active')
        .snapshots()
        .listen((routeSnap) {
          _activeRoutesMap.clear();
          for (final doc in routeSnap.docs) {
            final data = doc.data();
            final driverId = data['driverId'] as String?;
            if (driverId != null) {
              _activeRoutesMap[driverId] = {...data, 'routeId': doc.id};
            }
          }
          _rebuildDriversList();
        });

    _driversSub = _firestore.collection('drivers').snapshots().listen((
      driverSnap,
    ) async {
      if (!mounted) return;

      final List<LiveDriverModel> drivers = [];

      for (final doc in driverSnap.docs) {
        final data = doc.data();
        final driverId = doc.id;

        LatLng? location;
        final rawLoc = data['currentLocation'];
        if (rawLoc is GeoPoint) {
          location = LatLng(rawLoc.latitude, rawLoc.longitude);
        }

        DateTime? locUpdatedAt;
        final rawUpdated = data['locationUpdatedAt'];
        if (rawUpdated is Timestamp) {
          locUpdatedAt = rawUpdated.toDate();
        }

        String driverName =
            data['name'] ??
            data['displayName'] ??
            data['email'] ??
            'Driver $driverId';

        final routeData = _activeRoutesMap[driverId];

        String? currentStreet;
        if (routeData != null) {
          final selectedNames = List<String>.from(
            routeData['selectedStreetNames'] ?? [],
          );
          final completedIds = List<String>.from(
            routeData['completedStreetIds'] ?? [],
          );
          final selectedIds = List<String>.from(
            routeData['selectedStreetIds'] ?? [],
          );

          for (int i = 0; i < selectedIds.length; i++) {
            if (!completedIds.contains(selectedIds[i])) {
              currentStreet = i < selectedNames.length
                  ? selectedNames[i]
                  : null;
              break;
            }
          }

          if (routeData['driverName'] != null &&
              routeData['driverName'].toString().isNotEmpty) {
            driverName = routeData['driverName'];
          }
        }

        drivers.add(
          LiveDriverModel(
            id: driverId,
            name: driverName,
            status: data['status'] ?? 'offline',
            currentRouteId: data['currentRouteId'],
            currentLocation: location,
            locationUpdatedAt: locUpdatedAt,
            currentStreet: currentStreet,
            selectedStreetNames: routeData != null
                ? List<String>.from(routeData['selectedStreetNames'] ?? [])
                : [],
            completedStreetIds: routeData != null
                ? List<String>.from(routeData['completedStreetIds'] ?? [])
                : [],
            totalNotificationsSent: routeData?['totalNotificationsSent'] ?? 0,
            totalResponses: routeData?['totalResponses'] ?? 0,
            routeStartedAt:
                routeData != null && routeData['startedAt'] is Timestamp
                ? (routeData['startedAt'] as Timestamp).toDate()
                : null,
          ),
        );
      }

      if (mounted) {
        setState(() {
          _liveDrivers = drivers;
          _isLoadingDrivers = false;
          if (_selectedDriver != null) {
            final updated = drivers.firstWhere(
              (d) => d.id == _selectedDriver!.id,
              orElse: () => _selectedDriver!,
            );
            _selectedDriver = updated;
          }
        });
      }
    });
  }

  void _rebuildDriversList() {
    if (mounted) setState(() {});
  }

  // ==================== NOMINATIM SEARCH ====================

  void _onLocationSearchChanged(String query, StateSetter setDialogState) {
    _debounce?.cancel();
    if (query.length < 3) {
      setDialogState(() {
        _nominatimResults = [];
        _showDropdown = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 600), () async {
      setDialogState(() => _isSearchingLocation = true);
      try {
        final uri = Uri.parse(
          'https://nominatim.openstreetmap.org/search'
          '?q=${Uri.encodeComponent(query)}'
          '&format=json&addressdetails=1&limit=6',
        );
        final response = await http.get(
          uri,
          headers: {
            'User-Agent': 'WhippyBoisAdminApp/1.0',
            'Accept-Language': 'en',
          },
        );
        if (response.statusCode == 200) {
          final List data = jsonDecode(response.body);
          setDialogState(() {
            _nominatimResults = data
                .map((e) => NominatimResult.fromJson(e))
                .toList();
            _showDropdown = _nominatimResults.isNotEmpty;
            _isSearchingLocation = false;
          });
        } else {
          setDialogState(() => _isSearchingLocation = false);
        }
      } catch (e) {
        setDialogState(() => _isSearchingLocation = false);
        _showSnackBar('Search error: $e', isError: true);
      }
    });
  }

  void _selectNominatimResult(
    NominatimResult result,
    StateSetter setDialogState,
  ) {
    final parts = result.displayName.split(',');
    final streetPart = parts.isNotEmpty ? parts[0].trim() : '';
    final areaPart = parts.length > 1 ? parts[1].trim() : '';
    final cityPart = parts.length > 2 ? parts[2].trim() : '';

    setDialogState(() {
      _locationSearchController.text = result.displayName;
      _streetNameController.text = streetPart;
      _areaController.text = areaPart;
      _cityController.text = cityPart;
      _latController.text = result.lat.toStringAsFixed(6);
      _lngController.text = result.lng.toStringAsFixed(6);
      _showDropdown = false;
      _nominatimResults = [];
    });

    _showMapPickerDialog(
      setDialogState,
      initial: LatLng(result.lat, result.lng),
    );
  }

  // ==================== FIREBASE: STREETS ====================

  Future<void> _loadStreetsFromFirebase() async {
    setState(() => _isLoading = true);
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('streets')
          .orderBy('createdAt', descending: true)
          .get();

      if (snapshot.docs.isEmpty) {
        _loadSampleData();
      } else {
        setState(() {
          _streets = snapshot.docs.map((doc) {
            var data = doc.data() as Map<String, dynamic>;
            data['id'] = doc.id;
            return data;
          }).toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      _loadSampleData();
    }
  }

  void _loadSampleData() {
    setState(() {
      _streets = [
        {
          'id': 'STR001',
          'name': 'Main Street',
          'area': 'Downtown',
          'city': 'New York',
          'customers': 45,
          'activeDrivers': 2,
          'lastNotification': '2024-02-28 09:30 AM',
          'status': 'active',
          'coordinates': {'lat': 40.7128, 'lng': -74.0060},
          'radius': 100,
          'menuItemIds': [],
        },
        {
          'id': 'STR002',
          'name': 'Oak Avenue',
          'area': 'Brooklyn Heights',
          'city': 'New York',
          'customers': 32,
          'activeDrivers': 1,
          'lastNotification': '2024-02-28 10:15 AM',
          'status': 'active',
          'coordinates': {'lat': 40.6782, 'lng': -73.9442},
          'radius': 100,
          'menuItemIds': [],
        },
        {
          'id': 'STR003',
          'name': 'Pine Road',
          'area': 'Forest Hills',
          'city': 'Queens',
          'customers': 28,
          'activeDrivers': 0,
          'lastNotification': '2024-02-27 02:30 PM',
          'status': 'inactive',
          'coordinates': {'lat': 40.7198, 'lng': -73.8460},
          'radius': 100,
          'menuItemIds': [],
        },
        {
          'id': 'STR004',
          'name': 'Lake Drive',
          'area': 'Staten Island',
          'city': 'New York',
          'customers': 19,
          'activeDrivers': 1,
          'lastNotification': '2024-02-28 08:45 AM',
          'status': 'active',
          'coordinates': {'lat': 40.5795, 'lng': -74.1502},
          'radius': 100,
          'menuItemIds': [],
        },
      ];
      _isLoading = false;
    });
  }

  Future<void> _addStreetToFirebase() async {
    if (_streetNameController.text.isEmpty || _areaController.text.isEmpty) {
      _showSnackBar('Please fill all required fields', isError: true);
      return;
    }
    setState(() => _isAddingStreet = true);
    try {
      String streetId = 'STR_${DateTime.now().millisecondsSinceEpoch}';
      double lat = double.tryParse(_latController.text) ?? 0.0;
      double lng = double.tryParse(_lngController.text) ?? 0.0;

      Map<String, dynamic> streetData = {
        'name': _streetNameController.text.trim(),
        'area': _areaController.text.trim(),
        'city': _cityController.text.trim().isEmpty
            ? 'Unknown'
            : _cityController.text.trim(),
        'customers': 0,
        'activeDrivers': 0,
        'lastNotification': null,
        'status': 'active',
        'coordinates': {'lat': lat, 'lng': lng},
        'radius': 100,
        'menuItemIds': _selectedMenuItemIds,
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy': _auth.currentUser?.email ?? 'admin@whippy.com',
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await _firestore.collection('streets').doc(streetId).set(streetData);
      streetData['id'] = streetId;
      streetData['createdAt'] = DateTime.now();

      setState(() => _streets.insert(0, streetData));

      _clearDialogControllers();
      Navigator.pop(context);
      _showSnackBar('Street added successfully!');
    } catch (e) {
      _showSnackBar('Error adding street: $e', isError: true);
    } finally {
      setState(() => _isAddingStreet = false);
    }
  }

  void _clearDialogControllers() {
    _streetNameController.clear();
    _areaController.clear();
    _cityController.clear();
    _latController.clear();
    _lngController.clear();
    _locationSearchController.clear();
    _nominatimResults = [];
    _showDropdown = false;
    _selectedMenuItemIds = [];
  }

  Future<void> _updateStreetInFirebase(
    String streetId,
    Map<String, dynamic> updatedData,
  ) async {
    try {
      updatedData['updatedAt'] = FieldValue.serverTimestamp();
      await _firestore.collection('streets').doc(streetId).update(updatedData);
      setState(() {
        int index = _streets.indexWhere((s) => s['id'] == streetId);
        if (index != -1) {
          _streets[index] = {..._streets[index], ...updatedData};
        }
      });
      _showSnackBar('Street updated successfully!');
    } catch (e) {
      _showSnackBar('Error updating street: $e', isError: true);
    }
  }

  Future<void> _deleteStreetFromFirebase(String streetId) async {
    try {
      await _firestore.collection('streets').doc(streetId).delete();
      setState(() => _streets.removeWhere((s) => s['id'] == streetId));
      _showSnackBar('Street deleted successfully!');
    } catch (e) {
      _showSnackBar('Error deleting street: $e', isError: true);
    }
  }

  Future<void> _toggleStreetStatus(Map<String, dynamic> street) async {
    String newStatus = street['status'] == 'active' ? 'inactive' : 'active';
    await _updateStreetInFirebase(street['id'], {'status': newStatus});
  }

  Future<void> _sendNotificationToStreet(
    String streetId,
    String message,
  ) async {
    try {
      var street = _streets.firstWhere((s) => s['id'] == streetId);
      final streetName = street['name']?.toString() ?? 'your street';
      final streetArea = street['area']?.toString() ?? '';
      final mapData = {
        'type': 'admin_notification',
        'targetType': 'street',
        'targetId': streetId,
        'targetName': streetName,
        'streetId': streetId,
        'streetName': streetName,
        'area': streetArea,
        'audience': 'customer',
      };

      // Direct token fan-out first; topic only as a fallback.
      final delivered = await CustomerPushService.sendToStreet(
        streetId: streetId,
        streetName: streetName,
        title: '🚚 Driver coming to $streetName',
        body: message,
        data: mapData,
        inbox: mapData,
      );
      var ok = delivered > 0;
      var deliveryMode = delivered > 0 ? 'token' : 'failed';
      if (!ok) {
        ok = await FcmSender.sendToTopic(
          topic: 'street_$streetId',
          title: '🚚 Driver coming to $streetName',
          body: message,
          data: mapData,
          channelId: FcmSender.customerChannel,
        );
        if (ok) deliveryMode = 'topic';
      }

      Map<String, dynamic> notificationData = {
        'streetId': streetId,
        'streetName': streetName,
        'area': streetArea,
        'targetType': 'street',
        'targetId': streetId,
        'targetName': streetName,
        'recipientCount': delivered > 0
            ? delivered
            : (street['customers'] is int ? street['customers'] : 0),
        'delivery': deliveryMode,
        'title': '🚚 Driver coming to $streetName',
        'body': message,
        'message': message,
        'audience': 'admin',
        'forAdmin': true,
        'forCustomer': false,
        'type': 'admin_notification',
        'source': 'admin_notification_control',
        'read': false,
        'sentAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
        'sentBy': _auth.currentUser?.email ?? 'admin',
        'status': ok ? 'sent' : 'failed',
      };
      await _firestore.collection('notifications').add(notificationData);
      String timeString = DateTime.now()
          .toString()
          .substring(0, 16)
          .replaceAll('T', ' ');
      await _updateStreetInFirebase(streetId, {'lastNotification': timeString});
      _showSnackBar(
        ok
            ? 'Notification sent to ${street['customers']} customers!'
            : 'Saved for customers, but push delivery failed',
      );
    } catch (e) {
      _showSnackBar('Error sending notification: $e', isError: true);
    }
  }

  // ==================== HELPERS ====================

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  List<Map<String, dynamic>> get _filteredStreets {
    if (_searchController.text.isEmpty) return _streets;
    return _streets.where((s) {
      final q = _searchController.text.toLowerCase();
      return (s['name'] as String).toLowerCase().contains(q) ||
          (s['area'] as String).toLowerCase().contains(q) ||
          (s['city']?.toLowerCase() ?? '').contains(q);
    }).toList();
  }

  int get _totalStreets => _streets.length;
  int get _activeStreets =>
      _streets.where((s) => s['status'] == 'active').length;
  int get _totalCustomers => _streets.fold(
    0,
    (sum, s) =>
        sum +
        (s['customers'] is int
            ? s['customers'] as int
            : int.tryParse('${s['customers']}') ?? 0),
  );
  int get _activeDriverCount => _streets.fold(
    0,
    (sum, s) =>
        sum +
        (s['activeDrivers'] is int
            ? s['activeDrivers'] as int
            : int.tryParse('${s['activeDrivers']}') ?? 0),
  );
  int get _onlineDrivers => _liveDrivers.where((d) => d.isOnline).length;
  int get _onRouteDrivers => _liveDrivers.where((d) => d.isOnRoute).length;

  // ==================== BUILD ====================

  @override
  Widget build(BuildContext context) {
    return AdminShell(
      currentIndex: 4,
      title: 'Streets & Routes',
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: TabBar(
              controller: _tabController,
              isScrollable: false,
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.accent, AppColors.blue],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              labelColor: Colors.white,
              unselectedLabelColor: AppColors.textMuted,
              labelPadding: const EdgeInsets.symmetric(horizontal: 4),
              labelStyle: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
              unselectedLabelStyle: GoogleFonts.poppins(fontSize: 13),
              dividerColor: Colors.transparent,
              tabs: [
                const Tab(
                  height: 46,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add_road_rounded, size: 18),
                      SizedBox(width: 6),
                      Text('Streets'),
                    ],
                  ),
                ),
                Tab(
                  height: 46,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.restaurant_menu_rounded, size: 18),
                      const SizedBox(width: 6),
                      const Text('Menu'),
                      if (_menuItems.isNotEmpty) ...[
                        const SizedBox(width: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.accent,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${_menuItems.length}',
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Tab(
                  height: 46,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.satellite_alt_rounded, size: 18),
                      const SizedBox(width: 6),
                      const Text('Routes'),
                      if (_onRouteDrivers > 0) ...[
                        const SizedBox(width: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '$_onRouteDrivers',
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildStreetsTab(),
                _buildMenuGalleryTab(),
                _buildRouteMonitoringTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==================== TAB 1: STREETS ====================

  Widget _buildStreetsTab() {
    if (_isLoading) {
      return Center(child: CircularProgressIndicator(color: AppColors.accent));
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 560;
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.all(isNarrow ? 16 : 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isNarrow) ...[
                Text(
                  'Manage Streets & Areas',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  '$_totalStreets streets • $_activeStreets active • $_totalCustomers customers',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _iconBtn(Icons.refresh_rounded, _loadStreetsFromFirebase),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        height: 44,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.accent, AppColors.blue],
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: _showAddStreetDialog,
                            borderRadius: BorderRadius.circular(14),
                            child: Center(
                              child: Text(
                                'Add Street',
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ] else
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Manage Streets & Areas',
                            style: GoogleFonts.poppins(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            '$_totalStreets streets • $_activeStreets active • $_totalCustomers customers',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _iconBtn(Icons.refresh_rounded, _loadStreetsFromFirebase),
                    const SizedBox(width: 10),
                    Container(
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.accent, AppColors.blue],
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: _showAddStreetDialog,
                          borderRadius: BorderRadius.circular(14),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.add_road_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Add Street',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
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
              const SizedBox(height: 20),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _statChip(
                      Icons.streetview_rounded,
                      '$_totalStreets',
                      'Streets',
                      AppColors.accent,
                    ),
                    const SizedBox(width: 12),
                    _statChip(
                      Icons.check_circle_rounded,
                      '$_activeStreets',
                      'Active',
                      Colors.green,
                    ),
                    const SizedBox(width: 12),
                    _statChip(
                      Icons.people_rounded,
                      '$_totalCustomers',
                      'Customers',
                      AppColors.blue,
                    ),
                    const SizedBox(width: 12),
                    _statChip(
                      Icons.local_shipping_rounded,
                      '$_activeDriverCount',
                      'Drivers on Route',
                      Colors.orange,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Container(
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: TextField(
                  controller: _searchController,
                  style: GoogleFonts.poppins(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Search streets or areas...',
                    hintStyle: GoogleFonts.poppins(
                      color: AppColors.textMuted,
                      fontSize: 14,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppColors.textMuted,
                      size: 20,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _filteredStreets.isEmpty
                  ? _emptyState()
                  : LayoutBuilder(
                      builder: (context, gridConstraints) {
                        final cols = gridConstraints.maxWidth < 560
                            ? 1
                            : gridConstraints.maxWidth < 900
                            ? 2
                            : 3;

                        // Fixed aspect ratio clips card content on phones —
                        // use a list of intrinsic-height cards instead.
                        if (cols == 1) {
                          return Column(
                            children: [
                              for (final street in _filteredStreets) ...[
                                _buildStreetCard(street),
                                const SizedBox(height: 16),
                              ],
                            ],
                          );
                        }

                        return GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: cols,
                                crossAxisSpacing: 16,
                                mainAxisSpacing: 16,
                                childAspectRatio: cols == 2 ? 1.05 : 1.15,
                              ),
                          itemCount: _filteredStreets.length,
                          itemBuilder: (context, i) =>
                              _buildStreetCard(_filteredStreets[i]),
                        );
                      },
                    ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  // ==================== TAB 2: MENU / GALLERY ====================

  Widget _buildMenuGalleryTab() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Menu / Gallery',
                    style: GoogleFonts.poppins(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    '${_menuItems.length} items • These appear in the van for each route',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              _iconBtn(Icons.refresh_rounded, _loadMenuItemsFromFirebase),
              const SizedBox(width: 10),
              Container(
                height: 48,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.accent, AppColors.blue],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _showAddMenuItemDialog,
                    borderRadius: BorderRadius.circular(14),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.add_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Add Item',
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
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
          const SizedBox(height: 12),

          // Info banner
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.blue.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.blue.withValues(alpha: 0.25)),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_rounded, color: AppColors.blue, size: 16),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Menu items only — no stock management. '
                    'These items are selected when adding a route '
                    'so the driver knows what to load in the van.',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Search
          Container(
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: TextField(
              controller: _menuSearchController,
              style: GoogleFonts.poppins(
                color: AppColors.textPrimary,
                fontSize: 14,
              ),
              decoration: InputDecoration(
                hintText: 'Search menu items...',
                hintStyle: GoogleFonts.poppins(
                  color: AppColors.textMuted,
                  fontSize: 14,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppColors.textMuted,
                  size: 20,
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Loading state
          if (_isLoadingMenu)
            const Center(
              child: CircularProgressIndicator(color: AppColors.accent),
            )
          else if (_filteredMenuItems.isEmpty)
            _emptyMenuState()
          else
            // List view (no images — just name + description cards)
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _filteredMenuItems.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) =>
                  _buildMenuItemCard(_filteredMenuItems[i]),
            ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildMenuItemCard(MenuItemModel item) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: item.isAvailable
              ? AppColors.accent.withValues(alpha: 0.3)
              : AppColors.border,
        ),
      ),
      child: Row(
        children: [
          // Icon placeholder (no image)
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: item.isAvailable
                  ? AppColors.accent.withValues(alpha: 0.12)
                  : Colors.grey.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: item.isAvailable
                    ? AppColors.accent.withValues(alpha: 0.3)
                    : Colors.grey.withValues(alpha: 0.2),
              ),
            ),
            child: Icon(
              Icons.fastfood_rounded,
              size: 22,
              color: item.isAvailable ? AppColors.accent : Colors.grey,
            ),
          ),
          const SizedBox(width: 14),

          // Name + description
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (item.description.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    item.description,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () => _toggleMenuItemAvailability(item),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: item.isAvailable
                          ? Colors.green.withValues(alpha: 0.12)
                          : Colors.grey.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: item.isAvailable
                            ? Colors.green.withValues(alpha: 0.3)
                            : Colors.grey.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      item.isAvailable ? 'Available' : 'Unavailable',
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: item.isAvailable ? Colors.green : Colors.grey,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Status dot + actions
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: item.isAvailable ? Colors.green : Colors.grey,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(height: 10),
              PopupMenuButton(
                icon: Icon(
                  Icons.more_vert_rounded,
                  color: AppColors.textMuted,
                  size: 18,
                ),
                color: AppColors.card,
                onSelected: (value) async {
                  if (value == 'toggle') {
                    await _toggleMenuItemAvailability(item);
                  } else if (value == 'delete') {
                    final confirm = await _showDeleteMenuConfirm(item);
                    if (confirm == true) _deleteMenuItem(item.id);
                  }
                },
                itemBuilder: (context) => [
                  _popupItem(
                    'toggle',
                    item.isAvailable
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                    item.isAvailable ? 'Mark Unavailable' : 'Mark Available',
                    item.isAvailable ? Colors.orange : Colors.green,
                  ),
                  _popupItem(
                    'delete',
                    Icons.delete_rounded,
                    'Delete',
                    Colors.red,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _emptyMenuState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(50),
        child: Column(
          children: [
            Icon(
              Icons.restaurant_menu_rounded,
              size: 80,
              color: AppColors.textMuted.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            Text(
              'No menu items yet',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              'Add items that will go in the van for each route',
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== TAB 3: LIVE ROUTE MONITORING ====================

  Widget _buildRouteMonitoringTab() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 720;

        final driverList = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Live Drivers',
                        style: GoogleFonts.poppins(
                          fontSize: isNarrow ? 16 : 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            margin: const EdgeInsets.only(right: 5),
                            decoration: const BoxDecoration(
                              color: Colors.green,
                              shape: BoxShape.circle,
                            ),
                          ),
                          Text(
                            'LIVE',
                            style: GoogleFonts.poppins(
                              fontSize: 9,
                              color: Colors.green,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              '$_onRouteDrivers on route • ${_liveDrivers.length} total',
                              style: GoogleFonts.poppins(
                                fontSize: 11,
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
            const SizedBox(height: 16),
            if (_isLoadingDrivers)
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(color: AppColors.accent),
                      const SizedBox(height: 12),
                      Text(
                        'Connecting to live data...',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else if (_liveDrivers.isEmpty)
              Expanded(child: _buildNoDriversState())
            else
              Expanded(
                child: ListView.separated(
                  itemCount: _liveDrivers.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) =>
                      _buildLiveDriverTile(_liveDrivers[i]),
                ),
              ),
          ],
        );

        if (isNarrow) {
          // Phone: full-width list, or full-width detail when a driver is selected
          if (_selectedDriver != null) {
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => setState(() => _selectedDriver = null),
                      icon: const Icon(Icons.arrow_back_rounded, size: 18),
                      label: const Text('Back to drivers'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.accent,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    child: _buildLiveDriverDetailPanel(_selectedDriver!),
                  ),
                ),
              ],
            );
          }

          return Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            child: driverList,
          );
        }

        // Wide: side-by-side list + detail
        return Row(
          children: [
            Container(
              width: 300,
              margin: const EdgeInsets.fromLTRB(24, 20, 0, 24),
              child: driverList,
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Container(
                margin: const EdgeInsets.fromLTRB(0, 20, 24, 24),
                child: _selectedDriver == null
                    ? _buildSelectDriverHint()
                    : _buildLiveDriverDetailPanel(_selectedDriver!),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildNoDriversState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.local_shipping_outlined,
            size: 56,
            color: AppColors.textMuted.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 12),
          Text(
            'No drivers found',
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Drivers will appear here\nonce they are registered',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLiveDriverTile(LiveDriverModel driver) {
    final isSelected = _selectedDriver?.id == driver.id;

    return GestureDetector(
      onTap: () {
        setState(() => _selectedDriver = driver);
        if (driver.currentLocation != null && _mapReady) {
          _adminMapController.move(driver.currentLocation!, 15.0);
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.accent.withValues(alpha: 0.15)
              : AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? AppColors.accent.withValues(alpha: 0.5)
                : driver.isOnRoute
                ? Colors.green.withValues(alpha: 0.3)
                : AppColors.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Stack(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: driver.isOnRoute
                      ? AppColors.accent.withValues(alpha: 0.2)
                      : driver.isOnline
                      ? Colors.blue.withValues(alpha: 0.2)
                      : Colors.grey.withValues(alpha: 0.2),
                  child: Text(
                    driver.initials,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: driver.isOnRoute
                          ? AppColors.accent
                          : driver.isOnline
                          ? Colors.blue
                          : Colors.grey,
                    ),
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(
                      color: driver.isOnRoute
                          ? Colors.green
                          : driver.isOnline
                          ? Colors.blue
                          : Colors.grey,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.card, width: 1.5),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    driver.name,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  if (driver.isOnRoute && driver.currentStreet != null)
                    Row(
                      children: [
                        const Icon(
                          Icons.navigation_rounded,
                          size: 10,
                          color: Colors.green,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            driver.currentStreet!,
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              color: Colors.green,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    )
                  else
                    Text(
                      driver.isOnRoute
                          ? 'On Route'
                          : driver.isOnline
                          ? 'Online'
                          : 'Offline',
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: AppColors.textMuted,
                      ),
                    ),
                  if (driver.locationUpdatedAt != null)
                    Text(
                      driver.lastSeenText,
                      style: GoogleFonts.poppins(
                        fontSize: 9,
                        color: AppColors.textMuted.withValues(alpha: 0.6),
                      ),
                    ),
                ],
              ),
            ),

            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (driver.isOnRoute)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'ON ROUTE',
                      style: GoogleFonts.poppins(
                        fontSize: 8,
                        color: Colors.green,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                else if (!driver.isOnline)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'OFFLINE',
                      style: GoogleFonts.poppins(
                        fontSize: 8,
                        color: Colors.grey,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                const SizedBox(height: 4),
                if (driver.currentLocation != null)
                  const Icon(
                    Icons.gps_fixed_rounded,
                    size: 12,
                    color: Colors.green,
                  )
                else
                  const Icon(
                    Icons.gps_off_rounded,
                    size: 12,
                    color: Colors.grey,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectDriverHint() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.satellite_alt_rounded,
                size: 56,
                color: AppColors.textMuted.withValues(alpha: 0.3),
              ),
              const SizedBox(height: 16),
              Text(
                'Select a driver to view live route & location',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 8),
              if (_onRouteDrivers > 0)
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.green.withValues(alpha: 0.3),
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
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          '$_onRouteDrivers driver(s) on route now',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: Colors.green,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLiveDriverDetailPanel(LiveDriverModel driver) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDriverHeaderCard(driver),
          const SizedBox(height: 14),
          _buildLiveMap(driver),
          const SizedBox(height: 14),
          if (driver.isOnRoute) _buildRouteProgressCard(driver),
          if (driver.isOnRoute) const SizedBox(height: 14),
          if (driver.selectedStreetNames.isNotEmpty)
            _buildDriverStreetsCard(driver),
        ],
      ),
    );
  }

  Widget _buildDriverHeaderCard(LiveDriverModel driver) {
    final isNarrow = MediaQuery.sizeOf(context).width < 720;
    final statusColor = driver.isOnRoute
        ? Colors.green
        : driver.isOnline
        ? AppColors.blue
        : Colors.grey;

    final statusBadge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: statusColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            driver.isOnRoute
                ? 'ON ROUTE'
                : driver.isOnline
                ? 'ONLINE'
                : 'OFFLINE',
            style: GoogleFonts.poppins(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: statusColor,
            ),
          ),
        ],
      ),
    );

    final statsRow = isNarrow
        ? Row(
            children: [
              Expanded(
                child: _liveStatBadge(
                  Icons.notifications_rounded,
                  '${driver.totalNotificationsSent}',
                  'Sent',
                ),
              ),
              Expanded(
                child: _liveStatBadge(
                  Icons.reply_rounded,
                  '${driver.totalResponses}',
                  'Responses',
                ),
              ),
              Expanded(
                child: _liveStatBadge(
                  Icons.route_rounded,
                  '${driver.remainingStreets}',
                  'Remaining',
                ),
              ),
            ],
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _liveStatBadge(
                Icons.notifications_rounded,
                '${driver.totalNotificationsSent}',
                'Sent',
              ),
              const SizedBox(width: 14),
              _liveStatBadge(
                Icons.reply_rounded,
                '${driver.totalResponses}',
                'Responses',
              ),
              const SizedBox(width: 14),
              _liveStatBadge(
                Icons.route_rounded,
                '${driver.remainingStreets}',
                'Remaining',
              ),
            ],
          );

    return Container(
      padding: EdgeInsets.all(isNarrow ? 14 : 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: driver.isOnRoute
              ? [
                  Colors.green.withValues(alpha: 0.15),
                  AppColors.accent.withValues(alpha: 0.08),
                ]
              : driver.isOnline
              ? [
                  AppColors.blue.withValues(alpha: 0.15),
                  AppColors.accent.withValues(alpha: 0.05),
                ]
              : [
                  Colors.grey.withValues(alpha: 0.1),
                  Colors.grey.withValues(alpha: 0.05),
                ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: driver.isOnRoute
              ? Colors.green.withValues(alpha: 0.3)
              : driver.isOnline
              ? AppColors.blue.withValues(alpha: 0.3)
              : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: isNarrow ? 24 : 30,
                backgroundColor: statusColor.withValues(alpha: 0.2),
                child: Text(
                  driver.initials,
                  style: GoogleFonts.poppins(
                    fontSize: isNarrow ? 16 : 20,
                    fontWeight: FontWeight.w800,
                    color: statusColor,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      driver.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: isNarrow ? 16 : 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    statusBadge,
                    const SizedBox(height: 6),
                    Text(
                      'Last seen: ${driver.lastSeenText}',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                    if (driver.currentLocation != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.gps_fixed_rounded,
                            size: 11,
                            color: Colors.green,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              '${driver.currentLocation!.latitude.toStringAsFixed(5)}, '
                              '${driver.currentLocation!.longitude.toStringAsFixed(5)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (!isNarrow) ...[const SizedBox(width: 12), statsRow],
            ],
          ),
          if (isNarrow) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: statsRow,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLiveMap(LiveDriverModel driver) {
    final defaultCenter =
        driver.currentLocation ?? const LatLng(24.8607, 67.0011);

    return Container(
      height: 300,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: driver.isOnRoute
              ? Colors.green.withValues(alpha: 0.4)
              : AppColors.border,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            FlutterMap(
              mapController: _adminMapController,
              options: MapOptions(
                initialCenter: defaultCenter,
                initialZoom: 15.0,
                onMapReady: () => setState(() => _mapReady = true),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.whippybois.admin',
                ),
                MarkerLayer(markers: []),
                if (driver.currentLocation != null) ...[
                  CircleLayer(
                    circles: [
                      CircleMarker(
                        point: driver.currentLocation!,
                        radius: 80,
                        useRadiusInMeter: true,
                        color: Colors.green.withValues(alpha: 0.1),
                        borderColor: Colors.green.withValues(alpha: 0.4),
                        borderStrokeWidth: 2,
                      ),
                    ],
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: driver.currentLocation!,
                        width: 56,
                        height: 66,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.green,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.green.withValues(alpha: 0.6),
                                    blurRadius: 16,
                                    spreadRadius: 3,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.local_shipping_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            Container(
                              width: 2,
                              height: 10,
                              color: Colors.green,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
            Positioned(
              top: 12,
              left: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: driver.isOnRoute
                        ? Colors.green.withValues(alpha: 0.5)
                        : AppColors.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (driver.isOnRoute) ...[
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: Colors.green,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    const Icon(
                      Icons.local_shipping_rounded,
                      color: Colors.white,
                      size: 13,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      driver.name,
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 12,
              right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColors.accent.withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.lock_rounded,
                      color: AppColors.accent,
                      size: 11,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'Admin View Only',
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: AppColors.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (driver.currentLocation == null)
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.gps_off_rounded,
                        color: Colors.orange,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        driver.isOnRoute
                            ? 'Waiting for GPS signal...'
                            : 'Driver is offline — no location',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Positioned(
              bottom: 16,
              right: 16,
              child: Column(
                children: [
                  if (driver.currentLocation != null)
                    _mapControlBtn(Icons.my_location_rounded, () {
                      _adminMapController.move(driver.currentLocation!, 15.0);
                    }),
                  const SizedBox(height: 6),
                  _mapControlBtn(Icons.add_rounded, () {
                    _adminMapController.move(
                      _adminMapController.camera.center,
                      _adminMapController.camera.zoom + 1,
                    );
                  }),
                  const SizedBox(height: 6),
                  _mapControlBtn(Icons.remove_rounded, () {
                    _adminMapController.move(
                      _adminMapController.camera.center,
                      _adminMapController.camera.zoom - 1,
                    );
                  }),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                color: Colors.black54,
                child: Text(
                  '© OpenStreetMap contributors',
                  style: GoogleFonts.poppins(
                    fontSize: 9,
                    color: Colors.white54,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRouteProgressCard(LiveDriverModel driver) {
    final completed = driver.completedStreetIds.length;
    final total = driver.selectedStreetNames.length;
    final progress = driver.routeProgress;

    return Container(
      padding: const EdgeInsets.all(16),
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
              const Icon(Icons.route_rounded, color: Colors.green, size: 16),
              const SizedBox(width: 8),
              Text(
                'Route Progress',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                '$completed / $total streets',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Stack(
            children: [
              Container(
                height: 8,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              FractionallySizedBox(
                widthFactor: progress.clamp(0.0, 1.0),
                child: Container(
                  height: 8,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Colors.green, Colors.teal],
                    ),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${(progress * 100).toStringAsFixed(0)}% complete',
                style: GoogleFonts.poppins(fontSize: 11, color: Colors.green),
              ),
              if (driver.routeStartedAt != null)
                Text(
                  'Started: ${_formatTime(driver.routeStartedAt!)}',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDriverStreetsCard(LiveDriverModel driver) {
    return Container(
      padding: const EdgeInsets.all(16),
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
                Icons.streetview_rounded,
                color: AppColors.blue,
                size: 16,
              ),
              const SizedBox(width: 8),
              Text(
                'Assigned Streets',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...driver.selectedStreetNames.asMap().entries.map((entry) {
            final i = entry.key;
            final streetName = entry.value;
            final isCompleted = i < driver.completedStreetIds.length;
            final isLast = i == driver.selectedStreetNames.length - 1;
            return _buildRouteStopItem(streetName, isCompleted, isLast);
          }),
        ],
      ),
    );
  }

  Widget _buildRouteStopItem(String streetName, bool isCompleted, bool isLast) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: isCompleted ? Colors.green : AppColors.accent,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isCompleted
                      ? Colors.green.withValues(alpha: 0.4)
                      : AppColors.accent.withValues(alpha: 0.4),
                  width: 2,
                ),
              ),
              child: isCompleted
                  ? const Icon(
                      Icons.check_rounded,
                      size: 7,
                      color: Colors.white,
                    )
                  : null,
            ),
            if (!isLast)
              Container(width: 1.5, height: 32, color: AppColors.border),
          ],
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    streetName,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: isCompleted
                          ? AppColors.textMuted
                          : AppColors.textPrimary,
                      decoration: isCompleted
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                ),
                if (isCompleted)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Done',
                      style: GoogleFonts.poppins(
                        fontSize: 9,
                        color: Colors.green,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  // ==================== REUSABLE WIDGETS ====================

  Widget _liveStatBadge(IconData icon, String value, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: AppColors.textMuted),
        const SizedBox(height: 2),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(fontSize: 9, color: AppColors.textMuted),
        ),
      ],
    );
  }

  Widget _mapControlBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(icon, color: Colors.white, size: 18),
      ),
    );
  }

  // ==================== STREET CARD ====================

  Widget _buildStreetCard(Map<String, dynamic> street) {
    final isActive = street['status'] == 'active';
    final streetId = street['id'];
    final menuIds = List<String>.from(street['menuItemIds'] ?? []);

    final assignedItems = _menuItems
        .where((m) => menuIds.contains(m.id))
        .toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isActive
              ? AppColors.accent.withValues(alpha: 0.3)
              : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isActive
                        ? [AppColors.accent, AppColors.blue]
                        : [Colors.grey, Colors.grey.shade700],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.streetview_rounded,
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
                      '${street['name'] ?? ''}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '${street['area']}, ${street['city'] ?? ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    GestureDetector(
                      onTap: () => _toggleStreetStatus(street),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: isActive
                              ? Colors.green.withValues(alpha: 0.2)
                              : Colors.grey.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isActive
                                ? Colors.green.withValues(alpha: 0.4)
                                : Colors.grey.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Text(
                          isActive ? 'Active' : 'Inactive',
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: isActive ? Colors.green : Colors.grey,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton(
                icon: Icon(
                  Icons.more_vert_rounded,
                  color: AppColors.textMuted,
                  size: 18,
                ),
                color: AppColors.card,
                onSelected: (value) async {
                  if (value == 'edit') {
                    _showEditStreetDialog(street);
                  } else if (value == 'notify') {
                    _showSendNotificationDialog(street);
                  } else if (value == 'delete') {
                    bool? confirm = await _showDeleteConfirmation(street);
                    if (confirm == true) {
                      _deleteStreetFromFirebase(streetId);
                    }
                  }
                },
                itemBuilder: (context) => [
                  _popupItem(
                    'edit',
                    Icons.edit_rounded,
                    'Edit',
                    AppColors.blue,
                  ),
                  _popupItem(
                    'notify',
                    Icons.notifications_rounded,
                    'Send Notification',
                    AppColors.accent,
                  ),
                  _popupItem(
                    'delete',
                    Icons.delete_rounded,
                    'Delete',
                    Colors.red,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Van items chips for this street
          if (assignedItems.isNotEmpty) ...[
            Row(
              children: [
                const Icon(
                  Icons.local_shipping_rounded,
                  size: 11,
                  color: AppColors.accent,
                ),
                const SizedBox(width: 5),
                Text(
                  'Van items:',
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    color: AppColors.accent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Wrap(
              spacing: 5,
              runSpacing: 4,
              children:
                  assignedItems
                      .take(3)
                      .map(
                        (item) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.accent.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: AppColors.accent.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Text(
                            item.name,
                            style: GoogleFonts.poppins(
                              fontSize: 9,
                              color: AppColors.accent,
                            ),
                          ),
                        ),
                      )
                      .toList()
                    ..addAll(
                      assignedItems.length > 3
                          ? [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.textMuted.withValues(
                                    alpha: 0.1,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '+${assignedItems.length - 3} more',
                                  style: GoogleFonts.poppins(
                                    fontSize: 9,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                            ]
                          : [],
                    ),
            ),
            const SizedBox(height: 8),
          ] else ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.withValues(alpha: 0.2)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    size: 11,
                    color: Colors.orange,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'No van items assigned',
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: Colors.orange,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],

          Row(
            children: [
              Expanded(
                child: _streetStat(
                  Icons.people_rounded,
                  '${street['customers']}',
                  'Customers',
                  Colors.green,
                ),
              ),
              Expanded(
                child: _streetStat(
                  Icons.local_shipping_rounded,
                  '${street['activeDrivers']}',
                  'Drivers',
                  AppColors.blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.notifications_rounded,
                  size: 11,
                  color: street['lastNotification'] == null
                      ? Colors.grey
                      : AppColors.accent,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    street['lastNotification'] ?? 'No notifications yet',
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: AppColors.textMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _actionBtn(
                  'Send Alert',
                  Icons.notifications_active_rounded,
                  AppColors.accent,
                  () => _showSendNotificationDialog(street),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _actionBtn(
                  'Route View',
                  Icons.satellite_alt_rounded,
                  AppColors.blue,
                  () => _tabController.animateTo(2),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  PopupMenuItem _popupItem(
    String value,
    IconData icon,
    String label,
    Color color,
  ) {
    return PopupMenuItem(
      value: value,
      child: ListTile(
        leading: Icon(icon, color: color, size: 18),
        title: Text(
          label,
          style: GoogleFonts.poppins(
            color: AppColors.textPrimary,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _streetStat(IconData icon, String value, String label, Color color) {
    return Row(
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 4),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 9,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _actionBtn(
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Container(
      height: 30,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 12),
              const SizedBox(width: 4),
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  color: color,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _iconBtn(IconData icon, VoidCallback onTap) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Icon(icon, color: AppColors.textMuted, size: 18),
        ),
      ),
    );
  }

  Widget _statChip(IconData icon, String value, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 15),
          const SizedBox(width: 6),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(50),
        child: Column(
          children: [
            Icon(
              Icons.map_rounded,
              size: 80,
              color: AppColors.textMuted.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            Text(
              'No streets found',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              'Add your first street to get started',
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== DIALOG FIELD ====================

  Widget _buildDialogField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(fontSize: 12, color: AppColors.textMuted),
        ),
        const SizedBox(height: 4),
        Container(
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: TextFormField(
            controller: controller,
            style: GoogleFonts.poppins(
              color: AppColors.textPrimary,
              fontSize: 14,
            ),
            decoration: InputDecoration(
              prefixIcon: Icon(icon, color: AppColors.accent, size: 18),
              hintText: hint,
              hintStyle: GoogleFonts.poppins(
                color: AppColors.textMuted,
                fontSize: 13,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
      ],
    );
  }

  // ==================== ADD MENU ITEM DIALOG ====================

  void _showAddMenuItemDialog() {
    _menuNameController.clear();
    _menuDescController.clear();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.accent, AppColors.blue],
                  ),
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                ),
                child: const Icon(
                  Icons.add_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Add Menu Item',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildDialogField(
                    controller: _menuNameController,
                    label: 'Item Name *',
                    icon: Icons.fastfood_rounded,
                    hint: 'e.g., Vanilla Ice Cream',
                  ),
                  const SizedBox(height: 14),
                  _buildDialogField(
                    controller: _menuDescController,
                    label: 'Description',
                    icon: Icons.description_rounded,
                    hint: 'Short description of the item',
                  ),
                  const SizedBox(height: 10),
                  // Info note
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.blue.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.blue.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.info_rounded,
                          size: 13,
                          color: AppColors.blue,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'No stock or quantity tracking — name and description only.',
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
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Cancel',
                style: GoogleFonts.poppins(color: AppColors.textMuted),
              ),
            ),
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.accent, AppColors.blue],
                ),
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
              child: TextButton(
                onPressed: _isAddingMenuItem ? null : _addMenuItemToFirebase,
                child: _isAddingMenuItem
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Text(
                        'Add Item',
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== MENU ITEMS SELECTOR (in Add/Edit Street dialog) ====================

  Widget _buildMenuItemsSelector(StateSetter setDialogState) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.local_shipping_rounded,
              color: AppColors.accent,
              size: 15,
            ),
            const SizedBox(width: 6),
            Text(
              'Van Items for this Route',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '(What goes in the van?)',
              style: GoogleFonts.poppins(
                fontSize: 10,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_menuItems.isEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.orange.withValues(alpha: 0.25)),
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
                    'Add items in the Menu / Gallery tab first',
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
          Container(
            constraints: const BoxConstraints(maxHeight: 180),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _menuItems.length,
              itemBuilder: (context, i) {
                final item = _menuItems[i];
                final isSelected = _selectedMenuItemIds.contains(item.id);
                return InkWell(
                  onTap: () {
                    setDialogState(() {
                      if (isSelected) {
                        _selectedMenuItemIds.remove(item.id);
                      } else {
                        _selectedMenuItemIds.add(item.id);
                      }
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.accent.withValues(alpha: 0.12)
                          : Colors.transparent,
                      border: Border(
                        bottom: i < _menuItems.length - 1
                            ? BorderSide(
                                color: AppColors.border.withValues(alpha: 0.5),
                              )
                            : BorderSide.none,
                      ),
                    ),
                    child: Row(
                      children: [
                        // Checkbox style
                        Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.accent
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.accent
                                  : AppColors.border,
                              width: 1.5,
                            ),
                          ),
                          child: isSelected
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 12,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                        const SizedBox(width: 10),
                        // Item icon (no image)
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.accent.withValues(alpha: 0.15)
                                : AppColors.accent.withValues(alpha: 0.07),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Icon(
                            Icons.fastfood_rounded,
                            size: 16,
                            color: isSelected
                                ? AppColors.accent
                                : AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            item.name,
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: isSelected
                                  ? AppColors.textPrimary
                                  : AppColors.textMuted,
                            ),
                          ),
                        ),
                        if (!item.isAvailable)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.red.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Unavailable',
                              style: GoogleFonts.poppins(
                                fontSize: 9,
                                color: Colors.red,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        if (_selectedMenuItemIds.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            '${_selectedMenuItemIds.length} item(s) selected for this route',
            style: GoogleFonts.poppins(fontSize: 11, color: Colors.green),
          ),
        ],
      ],
    );
  }

  // ==================== DELETE MENU CONFIRM ====================

  Future<bool?> _showDeleteMenuConfirm(MenuItemModel item) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Delete Item?',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        content: Text(
          'Delete "${item.name}" from the menu?',
          style: GoogleFonts.poppins(fontSize: 14, color: AppColors.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.poppins(color: AppColors.textMuted),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: Colors.red,
              borderRadius: BorderRadius.circular(10),
            ),
            child: TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                'Delete',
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

  // ══════════════════════════════════════════════════════
  //  MAP PICKER DIALOG
  // ══════════════════════════════════════════════════════

  void _showMapPickerDialog(StateSetter setDialogState, {LatLng? initial}) {
    final existingLat = double.tryParse(_latController.text.trim());
    final existingLng = double.tryParse(_lngController.text.trim());
    final saved =
        (existingLat != null &&
            existingLng != null &&
            existingLat != 0 &&
            existingLng != 0)
        ? LatLng(existingLat, existingLng)
        : null;
    LatLng pickedLocation = initial ?? saved ?? const LatLng(24.8607, 67.0011);
    String pickedAddress = initial != null
        ? _locationSearchController.text.trim()
        : '';
    bool isFetchingAddress = false;
    final MapController mapController = MapController();

    Future<void> reverseGeocode(LatLng latlng, StateSetter setMapState) async {
      setMapState(() => isFetchingAddress = true);
      try {
        final uri = Uri.parse(
          'https://nominatim.openstreetmap.org/reverse'
          '?lat=${latlng.latitude}&lon=${latlng.longitude}'
          '&format=json',
        );
        final response = await http.get(
          uri,
          headers: {
            'User-Agent': 'WhippyBoisAdminApp/1.0',
            'Accept-Language': 'en',
          },
        );
        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          setMapState(() {
            pickedAddress = data['display_name'] ?? '';
            isFetchingAddress = false;
          });
        } else {
          setMapState(() => isFetchingAddress = false);
        }
      } catch (_) {
        setMapState(() => isFetchingAddress = false);
      }
    }

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setMapState) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(24),
          child: Container(
            width: 720,
            height: 620,
            decoration: BoxDecoration(
              color: const Color(0xFF0A0F1E),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: AppColors.accent.withValues(alpha: 0.4),
              ),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.accent.withValues(alpha: 0.18),
                        AppColors.blue.withValues(alpha: 0.08),
                      ],
                    ),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                    border: Border(bottom: BorderSide(color: AppColors.border)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF1a6b3a), Color(0xFF22943f)],
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.map_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pick Location on Map',
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              'Tap anywhere on the map to drop a pin',
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Stack(
                    children: [
                      FlutterMap(
                        mapController: mapController,
                        options: MapOptions(
                          initialCenter: pickedLocation,
                          initialZoom: 13,
                          onTap: (tapPosition, latlng) {
                            setMapState(() {
                              pickedLocation = latlng;
                              pickedAddress = '';
                            });
                            reverseGeocode(latlng, setMapState);
                          },
                        ),
                        children: [
                          TileLayer(
                            urlTemplate:
                                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.whippybois.admin',
                          ),
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: pickedLocation,
                                width: 48,
                                height: 58,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: AppColors.accent,
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppColors.accent.withValues(
                                              alpha: 0.55,
                                            ),
                                            blurRadius: 14,
                                          ),
                                        ],
                                      ),
                                      child: const Icon(
                                        Icons.location_on_rounded,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                    ),
                                    Container(
                                      width: 2,
                                      height: 12,
                                      color: AppColors.accent,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      if (pickedAddress.isEmpty && !isFetchingAddress)
                        Positioned(
                          top: 14,
                          left: 0,
                          right: 0,
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.65),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.touch_app_rounded,
                                    color: Colors.white70,
                                    size: 14,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Tap the map to drop a pin',
                                    style: GoogleFonts.poppins(
                                      fontSize: 11,
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          color: Colors.black54,
                          child: Text(
                            '© OpenStreetMap contributors',
                            style: GoogleFonts.poppins(
                              fontSize: 9,
                              color: Colors.white54,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0D1824),
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(24),
                    ),
                    border: Border(top: BorderSide(color: AppColors.border)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.pin_drop_rounded,
                                  color: AppColors.accent,
                                  size: 14,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${pickedLocation.latitude.toStringAsFixed(6)},  '
                                  '${pickedLocation.longitude.toStringAsFixed(6)}',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.accent,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            if (isFetchingAddress)
                              Row(
                                children: [
                                  SizedBox(
                                    width: 12,
                                    height: 12,
                                    child: CircularProgressIndicator(
                                      color: AppColors.textMuted,
                                      strokeWidth: 1.5,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Getting address...',
                                    style: GoogleFonts.poppins(
                                      fontSize: 11,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              )
                            else if (pickedAddress.isNotEmpty)
                              Text(
                                pickedAddress,
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              )
                            else
                              Text(
                                'Tap the map to pick a location',
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      GestureDetector(
                        onTap: isFetchingAddress
                            ? null
                            : () {
                                final parts = pickedAddress.split(',');
                                setDialogState(() {
                                  if (pickedAddress.isNotEmpty) {
                                    _locationSearchController.text =
                                        pickedAddress;
                                  }
                                  if (_streetNameController.text
                                      .trim()
                                      .isEmpty) {
                                    _streetNameController.text =
                                        parts.isNotEmpty ? parts[0].trim() : '';
                                  }
                                  if (_areaController.text.trim().isEmpty) {
                                    _areaController.text = parts.length > 1
                                        ? parts[1].trim()
                                        : '';
                                  }
                                  if (_cityController.text.trim().isEmpty) {
                                    _cityController.text = parts.length > 2
                                        ? parts[2].trim()
                                        : '';
                                  }
                                  _latController.text = pickedLocation.latitude
                                      .toStringAsFixed(7);
                                  _lngController.text = pickedLocation.longitude
                                      .toStringAsFixed(7);
                                  _showDropdown = false;
                                  _nominatimResults = [];
                                });
                                Navigator.pop(ctx);
                                _showSnackBar('Location picked from map!');
                              },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 22,
                            vertical: 13,
                          ),
                          decoration: BoxDecoration(
                            gradient: isFetchingAddress
                                ? null
                                : const LinearGradient(
                                    colors: [AppColors.accent, AppColors.blue],
                                  ),
                            color: isFetchingAddress ? AppColors.border : null,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_circle_rounded,
                                color: isFetchingAddress
                                    ? AppColors.textMuted
                                    : Colors.white,
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Use This Location',
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: isFetchingAddress
                                      ? AppColors.textMuted
                                      : Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════
  //  LOCATION SEARCH FIELD
  // ══════════════════════════════════════════════════════

  Widget _buildLocationSearchField(StateSetter setDialogState) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.travel_explore_rounded,
              color: AppColors.accent,
              size: 15,
            ),
            const SizedBox(width: 6),
            Text(
              'Search Address / Location',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'Free · Worldwide',
                style: GoogleFonts.poppins(fontSize: 9, color: Colors.green),
              ),
            ),
            const Spacer(),
            GestureDetector(
              onTap: () => _showMapPickerDialog(setDialogState),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1a6b3a), Color(0xFF22943f)],
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.map_rounded,
                      color: Colors.white,
                      size: 13,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'Pick on Map',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: AppColors.accent.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.accent.withValues(alpha: 0.4)),
          ),
          child: TextFormField(
            controller: _locationSearchController,
            style: GoogleFonts.poppins(
              color: AppColors.textPrimary,
              fontSize: 14,
            ),
            onChanged: (v) => _onLocationSearchChanged(v, setDialogState),
            decoration: InputDecoration(
              prefixIcon: _isSearchingLocation
                  ? Padding(
                      padding: const EdgeInsets.all(12),
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          color: AppColors.accent,
                          strokeWidth: 2,
                        ),
                      ),
                    )
                  : const Icon(
                      Icons.search_rounded,
                      color: AppColors.accent,
                      size: 20,
                    ),
              hintText: 'e.g. Tariq Road Karachi  or  Oxford Street London',
              hintStyle: GoogleFonts.poppins(
                color: AppColors.textMuted,
                fontSize: 12,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              suffixIcon: _locationSearchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(
                        Icons.clear_rounded,
                        color: AppColors.textMuted,
                        size: 16,
                      ),
                      onPressed: () {
                        setDialogState(() {
                          _locationSearchController.clear();
                          _nominatimResults = [];
                          _showDropdown = false;
                        });
                      },
                    )
                  : null,
            ),
          ),
        ),
        if (_showDropdown && _nominatimResults.isNotEmpty) ...[
          const SizedBox(height: 4),
          Container(
            constraints: const BoxConstraints(maxHeight: 220),
            decoration: BoxDecoration(
              color: const Color(0xFF0D1824),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.accent.withValues(alpha: 0.3),
              ),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 6),
              itemCount: _nominatimResults.length,
              separatorBuilder: (_, __) => Divider(
                height: 1,
                color: AppColors.border.withValues(alpha: 0.5),
              ),
              itemBuilder: (context, i) {
                final r = _nominatimResults[i];
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => _selectNominatimResult(r, setDialogState),
                    borderRadius: BorderRadius.circular(10),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.location_on_rounded,
                            color: AppColors.accent,
                            size: 16,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  r.shortName,
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  r.displayName,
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
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
        const SizedBox(height: 6),
        Row(
          children: [
            const Icon(
              Icons.info_outline_rounded,
              size: 11,
              color: AppColors.textMuted,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                'Type at least 3 characters • Select a result to auto-fill • or use Pick on Map',
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ==================== DIALOGS ====================

  void _showAddStreetDialog() {
    _clearDialogControllers();
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.accent, AppColors.blue],
                  ),
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                ),
                child: const Icon(
                  Icons.add_road_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Add New Street',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          content: Container(
            width: 480,
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildLocationSearchField(setDialogState),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: Divider(color: AppColors.border)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Text(
                          'or fill manually',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                      Expanded(child: Divider(color: AppColors.border)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildDialogField(
                    controller: _streetNameController,
                    label: 'Street Name *',
                    icon: Icons.streetview_rounded,
                    hint: 'e.g., Main Street',
                  ),
                  const SizedBox(height: 14),
                  _buildDialogField(
                    controller: _areaController,
                    label: 'Area / District *',
                    icon: Icons.location_city_rounded,
                    hint: 'e.g., Downtown',
                  ),
                  const SizedBox(height: 14),
                  _buildDialogField(
                    controller: _cityController,
                    label: 'City',
                    icon: Icons.public_rounded,
                    hint: 'e.g., New York',
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _buildDialogField(
                          controller: _latController,
                          label: 'Latitude',
                          icon: Icons.pin_drop_rounded,
                          hint: '24.8607',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildDialogField(
                          controller: _lngController,
                          label: 'Longitude',
                          icon: Icons.pin_drop_rounded,
                          hint: '67.0011',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Divider(color: AppColors.border),
                  const SizedBox(height: 14),
                  _buildMenuItemsSelector(setDialogState),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                _clearDialogControllers();
                Navigator.pop(context);
              },
              child: Text(
                'Cancel',
                style: GoogleFonts.poppins(color: AppColors.textMuted),
              ),
            ),
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.accent, AppColors.blue],
                ),
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
              child: TextButton(
                onPressed: _isAddingStreet ? null : _addStreetToFirebase,
                child: _isAddingStreet
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Text(
                        'Add Street',
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditStreetDialog(Map<String, dynamic> street) {
    _streetNameController.text = street['name'];
    _areaController.text = street['area'];
    _cityController.text = street['city'] ?? '';
    _latController.text = street['coordinates']['lat'].toString();
    _lngController.text = street['coordinates']['lng'].toString();
    _locationSearchController.clear();
    _nominatimResults = [];
    _showDropdown = false;
    _selectedMenuItemIds = List<String>.from(street['menuItemIds'] ?? []);

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.blue, AppColors.accent],
                  ),
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                ),
                child: const Icon(
                  Icons.edit_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Edit Street',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          content: Container(
            width: 480,
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildLocationSearchField(setDialogState),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: Divider(color: AppColors.border)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Text(
                          'or edit manually',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                      Expanded(child: Divider(color: AppColors.border)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildDialogField(
                    controller: _streetNameController,
                    label: 'Street Name *',
                    icon: Icons.streetview_rounded,
                  ),
                  const SizedBox(height: 14),
                  _buildDialogField(
                    controller: _areaController,
                    label: 'Area / District *',
                    icon: Icons.location_city_rounded,
                  ),
                  const SizedBox(height: 14),
                  _buildDialogField(
                    controller: _cityController,
                    label: 'City',
                    icon: Icons.public_rounded,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _buildDialogField(
                          controller: _latController,
                          label: 'Latitude',
                          icon: Icons.pin_drop_rounded,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildDialogField(
                          controller: _lngController,
                          label: 'Longitude',
                          icon: Icons.pin_drop_rounded,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Divider(color: AppColors.border),
                  const SizedBox(height: 14),
                  _buildMenuItemsSelector(setDialogState),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                _clearDialogControllers();
                Navigator.pop(context);
              },
              child: Text(
                'Cancel',
                style: GoogleFonts.poppins(color: AppColors.textMuted),
              ),
            ),
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.blue, AppColors.accent],
                ),
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
              child: TextButton(
                onPressed: () async {
                  final name = _streetNameController.text.trim();
                  final area = _areaController.text.trim();
                  final city = _cityController.text.trim();
                  final lat =
                      double.tryParse(_latController.text) ??
                      street['coordinates']['lat'];
                  final lng =
                      double.tryParse(_lngController.text) ??
                      street['coordinates']['lng'];
                  Navigator.pop(context);
                  _clearDialogControllers();
                  await _updateStreetInFirebase(street['id'], {
                    'name': name,
                    'area': area,
                    'city': city,
                    'coordinates': {'lat': lat, 'lng': lng},
                    'menuItemIds': _selectedMenuItemIds,
                  });
                },
                child: Text(
                  'Update Street',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool?> _showDeleteConfirmation(Map<String, dynamic> street) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.warning_rounded,
                color: Colors.red,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Delete Street',
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        content: Container(
          width: 300,
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Are you sure you want to delete this street?',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Text(
                      street['name'],
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.red,
                      ),
                    ),
                    Text(
                      '${street['area']} • ${street['customers']} customers',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'This action cannot be undone!',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: Colors.red,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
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
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                'Delete',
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

  void _showSendNotificationDialog(Map<String, dynamic> street) {
    final msgController = TextEditingController(
      text:
          'Driver is coming to ${street['name']} area! Get ready for your delivery.',
    );
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.accent, AppColors.blue],
                ),
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
              child: const Icon(
                Icons.notifications_active_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Alert: ${street['name']}',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        content: Container(
          width: 400,
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.people_rounded,
                          size: 13,
                          color: Colors.blue,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${street['customers']} customers will be notified',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.local_shipping_rounded,
                          size: 13,
                          color: Colors.green,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${street['activeDrivers']} active drivers in area',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Message',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: TextFormField(
                  controller: msgController,
                  maxLines: 3,
                  style: GoogleFonts.poppins(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                  ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.all(12),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: GoogleFonts.poppins(color: AppColors.textMuted),
            ),
          ),
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.accent, AppColors.blue],
              ),
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
            child: TextButton(
              onPressed: () {
                Navigator.pop(context);
                _sendNotificationToStreet(street['id'], msgController.text);
              },
              child: Text(
                'Send Notification',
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
}
