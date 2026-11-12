import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:whippy_bois/utlis/app_theme.dart';
import 'package:whippy_bois/web_admin/widgets/admin_shell.dart';

// ══════════════════════════════════════════════════════
//  MODELS
// ══════════════════════════════════════════════════════

class CustomerRequest {
  final String id;
  final String customerId;
  final String customerName;
  final String customerPhone;
  final String area;
  final String streetId;
  final String streetName;
  final String city;
  final String status; // 'pending', 'assigned', 'completed', 'cancelled'
  final String? assignedDriverId;
  final String? assignedDriverName;
  final String? note;
  final LatLng? location;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? routeId;
  final String? preferredTime;

  CustomerRequest({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    required this.area,
    required this.streetId,
    required this.streetName,
    required this.city,
    required this.status,
    this.assignedDriverId,
    this.assignedDriverName,
    this.note,
    this.location,
    required this.createdAt,
    this.updatedAt,
    this.routeId,
    this.preferredTime,
  });

  factory CustomerRequest.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;

    LatLng? loc;
    final rawLoc = d['location'];
    if (rawLoc is GeoPoint) {
      loc = LatLng(rawLoc.latitude, rawLoc.longitude);
    } else if (rawLoc is Map) {
      loc = LatLng(
        (rawLoc['lat'] as num).toDouble(),
        (rawLoc['lng'] as num).toDouble(),
      );
    }

    return CustomerRequest(
      id: doc.id,
      customerId: d['customerId'] ?? d['userId'] ?? '',
      customerName: d['customerName'] ?? d['name'] ?? 'Unknown',
      customerPhone: d['customerPhone'] ?? d['phone'] ?? '',
      area: d['area'] ?? '',
      streetId: d['streetId'] ?? '',
      streetName: d['streetName'] ?? '',
      city: d['city'] ?? '',
      status: d['status'] ?? 'pending',
      assignedDriverId: d['assignedDriverId'],
      assignedDriverName: d['assignedDriverName'],
      note: d['note'] ?? d['message'],
      location: loc,
      createdAt: d['createdAt'] is Timestamp
          ? (d['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      updatedAt: d['updatedAt'] is Timestamp
          ? (d['updatedAt'] as Timestamp).toDate()
          : null,
      routeId: d['routeId'],
      preferredTime: d['preferredTime'],
    );
  }

  String get initials {
    final parts = customerName.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}';
    return customerName.isNotEmpty ? customerName[0].toUpperCase() : '?';
  }

  Color get statusColor {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'assigned':
        return Colors.blue;
      case 'completed':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData get statusIcon {
    switch (status) {
      case 'pending':
        return Icons.hourglass_empty_rounded;
      case 'assigned':
        return Icons.local_shipping_rounded;
      case 'completed':
        return Icons.check_circle_rounded;
      case 'cancelled':
        return Icons.cancel_rounded;
      default:
        return Icons.help_rounded;
    }
  }
}

class DriverOption {
  final String id;
  final String name;
  final String status;
  final String? currentArea;

  DriverOption({
    required this.id,
    required this.name,
    required this.status,
    this.currentArea,
  });
}

// ══════════════════════════════════════════════════════
//  SCREEN
// ══════════════════════════════════════════════════════

class AdminCustomerRequestsScreen extends StatefulWidget {
  const AdminCustomerRequestsScreen({super.key});

  @override
  State<AdminCustomerRequestsScreen> createState() =>
      _AdminCustomerRequestsScreenState();
}

class _AdminCustomerRequestsScreenState
    extends State<AdminCustomerRequestsScreen>
    with SingleTickerProviderStateMixin {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  late TabController _tabController;

  // Streams
  StreamSubscription<QuerySnapshot>? _requestsSub;
  StreamSubscription<QuerySnapshot>? _driversSub;

  // Data
  List<CustomerRequest> _allRequests = [];
  List<DriverOption> _availableDrivers = [];
  CustomerRequest? _selectedRequest;

  // Filters
  String _statusFilter = 'all';
  String _searchQuery = '';
  String _areaFilter = 'all';
  final TextEditingController _searchCtrl = TextEditingController();

  // Loading
  bool _isLoading = true;
  bool _isAssigning = false;

  // Stats
  int get _pendingCount =>
      _allRequests.where((r) => r.status == 'pending').length;
  int get _assignedCount =>
      _allRequests.where((r) => r.status == 'assigned').length;
  int get _completedCount =>
      _allRequests.where((r) => r.status == 'completed').length;
  int get _totalToday {
    final today = DateTime.now();
    return _allRequests
        .where((r) =>
            r.createdAt.year == today.year &&
            r.createdAt.month == today.month &&
            r.createdAt.day == today.day)
        .length;
  }

  Set<String> get _uniqueAreas =>
      _allRequests.map((r) => r.area).toSet();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _startListening();
    _searchCtrl.addListener(() {
      setState(() => _searchQuery = _searchCtrl.text.toLowerCase());
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _requestsSub?.cancel();
    _driversSub?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  // ── FIREBASE LISTENERS ──

  void _startListening() {
    // Listen to customer requests — from 'customer_requests' collection
    // Also checks 'route_responses' for backward compat
    _requestsSub = _firestore
        .collection('customer_requests')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen((snap) {
      if (!mounted) return;
      setState(() {
        _allRequests =
            snap.docs.map(CustomerRequest.fromFirestore).toList();
        _isLoading = false;
      });
    }, onError: (_) {
      // Fallback: try route_responses
      _requestsSub = _firestore
          .collection('route_responses')
          .orderBy('respondedAt', descending: true)
          .snapshots()
          .listen((snap) {
        if (!mounted) return;
        setState(() {
          _allRequests = snap.docs
              .map((doc) {
                final d = doc.data();
                // Map route_responses fields to CustomerRequest
                LatLng? loc;
                if (d['location'] is GeoPoint) {
                  final gp = d['location'] as GeoPoint;
                  loc = LatLng(gp.latitude, gp.longitude);
                }
                return CustomerRequest(
                  id: doc.id,
                  customerId: d['customerId'] ?? d['userId'] ?? '',
                  customerName: d['customerName'] ?? 'Unknown',
                  customerPhone: d['phone'] ?? '',
                  area: d['area'] ?? '',
                  streetId: d['streetId'] ?? '',
                  streetName: d['streetName'] ?? '',
                  city: d['city'] ?? '',
                  status: d['status'] == 'interested' ? 'pending' : (d['status'] ?? 'pending'),
                  assignedDriverId: d['assignedDriverId'],
                  assignedDriverName: d['assignedDriverName'],
                  note: d['note'],
                  location: loc,
                  createdAt: d['respondedAt'] is Timestamp
                      ? (d['respondedAt'] as Timestamp).toDate()
                      : DateTime.now(),
                  routeId: d['routeId'],
                  preferredTime: d['preferredTime'],
                );
              })
              .toList();
          _isLoading = false;
        });
      });
    });

    // Listen to drivers
    _driversSub = _firestore
        .collection('drivers')
        .snapshots()
        .listen((snap) {
      if (!mounted) return;
      setState(() {
        _availableDrivers = snap.docs.map((doc) {
          final d = doc.data();
          return DriverOption(
            id: doc.id,
            name: d['name'] ?? d['displayName'] ?? 'Driver',
            status: d['status'] ?? 'offline',
            currentArea: d['currentArea'],
          );
        }).toList();
      });
    });
  }

  // ── FILTERED LIST ──

  List<CustomerRequest> get _filteredRequests {
    return _allRequests.where((r) {
      final matchStatus =
          _statusFilter == 'all' || r.status == _statusFilter;
      final matchArea = _areaFilter == 'all' || r.area == _areaFilter;
      final matchSearch = _searchQuery.isEmpty ||
          r.customerName.toLowerCase().contains(_searchQuery) ||
          r.area.toLowerCase().contains(_searchQuery) ||
          r.streetName.toLowerCase().contains(_searchQuery);
      return matchStatus && matchArea && matchSearch;
    }).toList();
  }

  // ── ASSIGN DRIVER ──

  Future<void> _assignDriver(
      CustomerRequest request, DriverOption driver) async {
    setState(() => _isAssigning = true);
    try {
      await _firestore
          .collection('customer_requests')
          .doc(request.id)
          .update({
        'status': 'assigned',
        'assignedDriverId': driver.id,
        'assignedDriverName': driver.name,
        'assignedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'assignedBy': _auth.currentUser?.email ?? 'admin',
      });

      // Also notify driver via drivers collection
      await _firestore.collection('drivers').doc(driver.id).update({
        'pendingRequests': FieldValue.arrayUnion([request.id]),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      _showSnack('✅ Assigned to ${driver.name}');
      Navigator.pop(context);
    } catch (e) {
      _showSnack('Error: $e', isError: true);
    } finally {
      setState(() => _isAssigning = false);
    }
  }

  Future<void> _updateStatus(
      CustomerRequest request, String newStatus) async {
    try {
      await _firestore
          .collection('customer_requests')
          .doc(request.id)
          .update({
        'status': newStatus,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': _auth.currentUser?.email ?? 'admin',
      });
      _showSnack('Status updated to $newStatus');
    } catch (e) {
      _showSnack('Error: $e', isError: true);
    }
  }

  Future<void> _deleteRequest(String requestId) async {
    try {
      await _firestore
          .collection('customer_requests')
          .doc(requestId)
          .delete();
      if (_selectedRequest?.id == requestId) {
        setState(() => _selectedRequest = null);
      }
      _showSnack('Request deleted');
    } catch (e) {
      _showSnack('Error: $e', isError: true);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.poppins(fontSize: 13)),
      backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    ));
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  // ══════════════════════════════════════════════════════
  //  BUILD
  // ══════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    return AdminShell(
      currentIndex: 6,
      title: 'Customer Requests',
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(color: AppColors.accent))
          : _buildBody(),
    );
  }

  Widget _buildBody() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 720;

        // Mobile: full-width list, or full-width detail when selected
        if (isNarrow) {
          if (_selectedRequest != null) {
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () =>
                          setState(() => _selectedRequest = null),
                      icon: const Icon(Icons.arrow_back_rounded, size: 18),
                      label: const Text('Back to list'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.accent,
                      ),
                    ),
                  ),
                ),
                Expanded(child: _buildRequestDetail(_selectedRequest!)),
              ],
            );
          }
          return Column(
            children: [
              _buildLeftHeader(),
              _buildFiltersBar(),
              Expanded(child: _buildRequestsList()),
            ],
          );
        }

        return Row(
          children: [
            Container(
              width: 420,
              decoration: BoxDecoration(
                border: Border(
                    right: BorderSide(color: AppColors.border)),
              ),
              child: Column(
                children: [
                  _buildLeftHeader(),
                  _buildFiltersBar(),
                  Expanded(child: _buildRequestsList()),
                ],
              ),
            ),
            Expanded(
              child: _selectedRequest == null
                  ? _buildEmptyDetail()
                  : _buildRequestDetail(_selectedRequest!),
            ),
          ],
        );
      },
    );
  }

  // ── LEFT HEADER ──

  Widget _buildLeftHeader() {
    final isMobile = MediaQuery.sizeOf(context).width < 720;
    return Container(
      padding: EdgeInsets.fromLTRB(
          isMobile ? 12 : 20, isMobile ? 12 : 20, isMobile ? 12 : 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Requests',
                  style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary)),
              const SizedBox(width: 8),
              if (_pendingCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: Colors.orange.withValues(alpha: 0.4)),
                  ),
                  child: Text('$_pendingCount new',
                      style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: Colors.orange,
                          fontWeight: FontWeight.w600)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          // Always 2x2 on phone so the last card never clips
          LayoutBuilder(
            builder: (context, constraints) {
              final useGrid = constraints.maxWidth < 480 || isMobile;
              final gap = 8.0;
              final stats = [
                _miniStat('$_totalToday', 'Today', AppColors.accent),
                _miniStat('$_pendingCount', 'Pending', Colors.orange),
                _miniStat('$_assignedCount', 'Assigned', Colors.blue),
                _miniStat('$_completedCount', 'Done', Colors.green),
              ];
              if (useGrid) {
                final cellW = (constraints.maxWidth - gap) / 2;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: stats
                      .map((w) => SizedBox(width: cellW, child: w))
                      .toList(),
                );
              }
              return Row(
                children: [
                  for (int i = 0; i < stats.length; i++) ...[
                    if (i > 0) SizedBox(width: gap),
                    Expanded(child: stats[i]),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          Container(
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: TextField(
              controller: _searchCtrl,
              style: GoogleFonts.poppins(
                  color: AppColors.textPrimary, fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Search by name, area...',
                hintStyle: GoogleFonts.poppins(
                    color: AppColors.textMuted, fontSize: 13),
                prefixIcon: const Icon(Icons.search_rounded,
                    color: AppColors.textMuted, size: 18),
                border: InputBorder.none,
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 12),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded,
                            size: 16, color: AppColors.textMuted),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniStat(String value, String label, Color color) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Text(value,
              style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: color)),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                  fontSize: 9, color: AppColors.textMuted)),
        ],
      ),
    );
  }

  // ── FILTERS BAR ──

  Widget _buildFiltersBar() {
    final isMobile = MediaQuery.sizeOf(context).width < 720;
    return Container(
      padding: EdgeInsets.fromLTRB(
          isMobile ? 12 : 20, 0, isMobile ? 12 : 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status filter chips — wrap on mobile so none clip
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _filterChip('all', 'All', Icons.list_rounded),
              _filterChip('pending', 'Pending',
                  Icons.hourglass_empty_rounded,
                  color: Colors.orange),
              _filterChip('assigned', 'Assigned',
                  Icons.local_shipping_rounded,
                  color: Colors.blue),
              _filterChip('completed', 'Completed',
                  Icons.check_circle_rounded,
                  color: Colors.green),
              _filterChip('cancelled', 'Cancelled',
                  Icons.cancel_rounded,
                  color: Colors.red),
            ],
          ),
          const SizedBox(height: 8),
          // Area filter
          if (_uniqueAreas.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _areaChip('all', '🗺️ All Areas'),
                  ..._uniqueAreas.map(
                      (area) => _areaChip(area, '📍 $area')),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _filterChip(String value, String label, IconData icon,
      {Color? color}) {
    final isSelected = _statusFilter == value;
    final chipColor = color ?? AppColors.accent;
    return GestureDetector(
      onTap: () => setState(() => _statusFilter = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected
              ? chipColor.withValues(alpha: 0.2)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? chipColor.withValues(alpha: 0.6)
                : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 12,
                color: isSelected ? chipColor : AppColors.textMuted),
            const SizedBox(width: 4),
            Text(label,
                style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: isSelected ? chipColor : AppColors.textMuted,
                    fontWeight: isSelected
                        ? FontWeight.w600
                        : FontWeight.w400)),
          ],
        ),
      ),
    );
  }

  Widget _areaChip(String value, String label) {
    final isSelected = _areaFilter == value;
    return GestureDetector(
      onTap: () => setState(() => _areaFilter = value),
      child: Container(
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.blue.withValues(alpha: 0.15)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? AppColors.blue.withValues(alpha: 0.5)
                : AppColors.border,
          ),
        ),
        child: Text(label,
            style: GoogleFonts.poppins(
                fontSize: 10,
                color: isSelected ? AppColors.blue : AppColors.textMuted,
                fontWeight:
                    isSelected ? FontWeight.w600 : FontWeight.w400)),
      ),
    );
  }

  // ── REQUESTS LIST ──

  Widget _buildRequestsList() {
    final filtered = _filteredRequests;
    if (filtered.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox_rounded,
                size: 56,
                color: AppColors.textMuted.withValues(alpha: 0.3)),
            const SizedBox(height: 12),
            Text('No requests found',
                style: GoogleFonts.poppins(
                    fontSize: 14, color: AppColors.textMuted)),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      itemCount: filtered.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, i) => _buildRequestTile(filtered[i]),
    );
  }

  Widget _buildRequestTile(CustomerRequest req) {
    final isSelected = _selectedRequest?.id == req.id;
    final statusColor = req.statusColor;

    return GestureDetector(
      onTap: () => setState(() => _selectedRequest = req),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.accent.withValues(alpha: 0.08)
              : AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? AppColors.accent.withValues(alpha: 0.4)
                : req.status == 'pending'
                    ? Colors.orange.withValues(alpha: 0.25)
                    : AppColors.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            // Avatar
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(req.initials,
                    style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: statusColor)),
              ),
            ),
            const SizedBox(width: 12),

            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(req.customerName,
                      style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(Icons.location_on_rounded,
                          size: 10, color: AppColors.textMuted),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          '${req.streetName}, ${req.area}',
                          style: GoogleFonts.poppins(
                              fontSize: 10,
                              color: AppColors.textMuted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  if (req.assignedDriverName != null) ...[
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(Icons.local_shipping_rounded,
                            size: 10, color: Colors.blue),
                        const SizedBox(width: 3),
                        Text(req.assignedDriverName!,
                            style: GoogleFonts.poppins(
                                fontSize: 10, color: Colors.blue)),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            // Right: status + time
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(req.statusIcon,
                          size: 9, color: statusColor),
                      const SizedBox(width: 3),
                      Text(
                        req.status[0].toUpperCase() +
                            req.status.substring(1),
                        style: GoogleFonts.poppins(
                            fontSize: 9,
                            color: statusColor,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(_timeAgo(req.createdAt),
                    style: GoogleFonts.poppins(
                        fontSize: 9,
                        color: AppColors.textMuted
                            .withValues(alpha: 0.6))),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── EMPTY DETAIL ──

  Widget _buildEmptyDetail() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.touch_app_rounded,
              size: 64,
              color: AppColors.textMuted.withValues(alpha: 0.25)),
          const SizedBox(height: 16),
          Text('Select a request to view details',
              style: GoogleFonts.poppins(
                  fontSize: 15, color: AppColors.textMuted)),
          const SizedBox(height: 6),
          Text(
            '${_allRequests.length} total requests • $_pendingCount pending',
            style: GoogleFonts.poppins(
                fontSize: 12, color: AppColors.textMuted.withValues(alpha: 0.6)),
          ),
        ],
      ),
    );
  }

  // ── REQUEST DETAIL PANEL ──

  Widget _buildRequestDetail(CustomerRequest req) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          _buildDetailHeader(req),
          const SizedBox(height: 20),

          // Customer info card
          _buildCustomerInfoCard(req),
          const SizedBox(height: 16),

          // Location map (if available)
          if (req.location != null) ...[
            _buildLocationMapCard(req),
            const SizedBox(height: 16),
          ],

          // Request details
          _buildRequestDetailsCard(req),
          const SizedBox(height: 16),

          // Driver assignment card
          _buildAssignDriverCard(req),
          const SizedBox(height: 16),

          // Actions
          _buildActionButtons(req),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildDetailHeader(CustomerRequest req) {
    return Row(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: req.statusColor.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: req.statusColor.withValues(alpha: 0.3)),
          ),
          child: Center(
            child: Text(req.initials,
                style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: req.statusColor)),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(req.customerName,
                  style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary)),
              Text('Request #${req.id.substring(0, 8).toUpperCase()}',
                  style: GoogleFonts.poppins(
                      fontSize: 11, color: AppColors.textMuted)),
            ],
          ),
        ),
        // Status badge
        Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: req.statusColor.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(20),
            border:
                Border.all(color: req.statusColor.withValues(alpha: 0.4)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(req.statusIcon, size: 14, color: req.statusColor),
              const SizedBox(width: 6),
              Text(
                req.status[0].toUpperCase() + req.status.substring(1),
                style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: req.statusColor,
                    fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        // Close button
        GestureDetector(
          onTap: () => setState(() => _selectedRequest = null),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(Icons.close_rounded,
                size: 16, color: AppColors.textMuted),
          ),
        ),
      ],
    );
  }

  Widget _buildCustomerInfoCard(CustomerRequest req) {
    return _detailCard(
      icon: Icons.person_rounded,
      title: 'Customer Info',
      color: AppColors.accent,
      child: Column(
        children: [
          _infoRow(Icons.person_outline_rounded, 'Name',
              req.customerName),
          if (req.customerPhone.isNotEmpty)
            _infoRow(
                Icons.phone_rounded, 'Phone', req.customerPhone),
          _infoRow(Icons.access_time_rounded, 'Requested',
              _timeAgo(req.createdAt)),
          if (req.preferredTime != null)
            _infoRow(Icons.schedule_rounded, 'Preferred Time',
                req.preferredTime!),
        ],
      ),
    );
  }

  Widget _buildLocationMapCard(CustomerRequest req) {
    return _detailCard(
      icon: Icons.location_on_rounded,
      title: 'Customer Location',
      color: Colors.green,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _infoRow(Icons.streetview_rounded, 'Street', req.streetName),
          _infoRow(Icons.location_city_rounded, 'Area', req.area),
          if (req.city.isNotEmpty)
            _infoRow(Icons.public_rounded, 'City', req.city),
          const SizedBox(height: 12),
          // Mini map
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 180,
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: req.location!,
                  initialZoom: 15.0,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.none,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.whippybois.admin',
                  ),
                  MarkerLayer(markers: [
                    Marker(
                      point: req.location!,
                      width: 48,
                      height: 58,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.green,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      Colors.green.withValues(alpha: 0.5),
                                  blurRadius: 12,
                                ),
                              ],
                            ),
                            child: const Icon(Icons.person_rounded,
                                color: Colors.white, size: 16),
                          ),
                          Container(
                              width: 2,
                              height: 10,
                              color: Colors.green),
                        ],
                      ),
                    ),
                  ]),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRequestDetailsCard(CustomerRequest req) {
    return _detailCard(
      icon: Icons.receipt_long_rounded,
      title: 'Request Details',
      color: AppColors.blue,
      child: Column(
        children: [
          if (req.note != null && req.note!.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(req.note!,
                  style: GoogleFonts.poppins(
                      fontSize: 13, color: AppColors.textPrimary)),
            )
          else
            Text('No additional note',
                style: GoogleFonts.poppins(
                    fontSize: 12, color: AppColors.textMuted)),
          if (req.routeId != null) ...[
            const SizedBox(height: 8),
            _infoRow(Icons.route_rounded, 'Route ID',
                req.routeId!.substring(0, 12)),
          ],
        ],
      ),
    );
  }

  Widget _buildAssignDriverCard(CustomerRequest req) {
    return _detailCard(
      icon: Icons.local_shipping_rounded,
      title: 'Driver Assignment',
      color: Colors.orange,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (req.assignedDriverName != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: Colors.blue.withValues(alpha: 0.25)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.blue.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.local_shipping_rounded,
                        color: Colors.blue, size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(req.assignedDriverName!,
                            style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary)),
                        Text('Assigned Driver',
                            style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: AppColors.textMuted)),
                      ],
                    ),
                  ),
                  if (req.status != 'completed')
                    GestureDetector(
                      onTap: () =>
                          _showAssignDriverDialog(req),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.orange.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color:
                                  Colors.orange.withValues(alpha: 0.4)),
                        ),
                        child: Text('Change',
                            style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: Colors.orange,
                                fontWeight: FontWeight.w600)),
                      ),
                    ),
                ],
              ),
            ),
          ] else ...[
            Text('No driver assigned yet',
                style: GoogleFonts.poppins(
                    fontSize: 12, color: AppColors.textMuted)),
            const SizedBox(height: 12),
            if (req.status != 'completed' &&
                req.status != 'cancelled')
              GestureDetector(
                onTap: () => _showAssignDriverDialog(req),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.accent, AppColors.blue],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.person_add_rounded,
                          color: Colors.white, size: 16),
                      const SizedBox(width: 8),
                      Text('Assign a Driver',
                          style: GoogleFonts.poppins(
                              fontSize: 13,
                              color: Colors.white,
                              fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildActionButtons(CustomerRequest req) {
    return Row(
      children: [
        if (req.status == 'pending') ...[
          Expanded(
            child: _actionBtn(
              'Mark Assigned',
              Icons.local_shipping_rounded,
              Colors.blue,
              () => _updateStatus(req, 'assigned'),
            ),
          ),
          const SizedBox(width: 10),
        ],
        if (req.status == 'assigned') ...[
          Expanded(
            child: _actionBtn(
              'Mark Complete',
              Icons.check_circle_rounded,
              Colors.green,
              () => _updateStatus(req, 'completed'),
            ),
          ),
          const SizedBox(width: 10),
        ],
        if (req.status != 'cancelled' && req.status != 'completed')
          Expanded(
            child: _actionBtn(
              'Cancel',
              Icons.cancel_rounded,
              Colors.red,
              () => _updateStatus(req, 'cancelled'),
            ),
          ),
        const SizedBox(width: 10),
        _squareBtn(
          Icons.delete_rounded,
          Colors.red,
          () async {
            final confirm = await _showDeleteConfirm();
            if (confirm == true) _deleteRequest(req.id);
          },
        ),
      ],
    );
  }

  // ── ASSIGN DRIVER DIALOG ──

  void _showAssignDriverDialog(CustomerRequest req) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [AppColors.accent, AppColors.blue]),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.person_add_rounded,
                  color: Colors.white, size: 20),
            ),
            const SizedBox(width: 12),
            Text('Assign Driver',
                style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary)),
          ],
        ),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.person_rounded,
                        color: AppColors.textMuted, size: 14),
                    const SizedBox(width: 8),
                    Text(
                      '${req.customerName} • ${req.area}',
                      style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text('Select Driver:',
                  style: GoogleFonts.poppins(
                      fontSize: 12, color: AppColors.textMuted)),
              const SizedBox(height: 8),
              if (_availableDrivers.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text('No drivers available',
                        style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: AppColors.textMuted)),
                  ),
                )
              else
                ...(_availableDrivers.map((driver) {
                  final isOnRoute = driver.status == 'on_route';
                  return GestureDetector(
                    onTap: _isAssigning
                        ? null
                        : () => _assignDriver(req, driver),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isOnRoute
                            ? Colors.green.withValues(alpha: 0.05)
                            : AppColors.card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isOnRoute
                              ? Colors.green.withValues(alpha: 0.3)
                              : AppColors.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: isOnRoute
                                  ? Colors.green.withValues(alpha: 0.15)
                                  : Colors.grey.withValues(alpha: 0.1),
                              borderRadius:
                                  BorderRadius.circular(10),
                            ),
                            child: Center(
                              child: Text(
                                driver.name
                                    .split(' ')
                                    .map((e) => e[0])
                                    .take(2)
                                    .join(),
                                style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: isOnRoute
                                        ? Colors.green
                                        : Colors.grey),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(driver.name,
                                    style: GoogleFonts.poppins(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color:
                                            AppColors.textPrimary)),
                                Text(
                                  isOnRoute
                                      ? '🟢 On Route${driver.currentArea != null ? " • ${driver.currentArea}" : ""}'
                                      : driver.status == 'offline'
                                          ? '⚫ Offline'
                                          : '🔵 Available',
                                  style: GoogleFonts.poppins(
                                      fontSize: 10,
                                      color: AppColors.textMuted),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 12,
                              color: AppColors.textMuted),
                        ],
                      ),
                    ),
                  );
                })),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel',
                style:
                    GoogleFonts.poppins(color: AppColors.textMuted)),
          ),
        ],
      ),
    );
  }

  Future<bool?> _showDeleteConfirm() => showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.card,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20)),
          title: Text('Delete Request?',
              style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
          content: Text('This cannot be undone.',
              style: GoogleFonts.poppins(
                  fontSize: 13, color: AppColors.textMuted)),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('Cancel',
                    style: GoogleFonts.poppins(
                        color: AppColors.textMuted))),
            Container(
              decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(10)),
              child: TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text('Delete',
                      style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontWeight: FontWeight.w600))),
            ),
          ],
        ),
      );

  // ── REUSABLE WIDGETS ──

  Widget _detailCard({
    required IconData icon,
    required String title,
    required Color color,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 8),
              Text(title,
                  style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary)),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 13, color: AppColors.textMuted),
          const SizedBox(width: 8),
          Text('$label: ',
              style: GoogleFonts.poppins(
                  fontSize: 12, color: AppColors.textMuted)),
          Expanded(
            child: Text(value,
                style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w500),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }

  Widget _actionBtn(
      String label, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 15),
            const SizedBox(width: 6),
            Text(label,
                style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: color,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _squareBtn(
      IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Icon(icon, color: color, size: 18),
      ),
    );
  }
}