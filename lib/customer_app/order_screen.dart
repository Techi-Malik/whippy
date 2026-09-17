// import 'dart:async';
// import 'package:flutter/material.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:intl/intl.dart';
// import 'package:whippy_bois/utlis/app_theme.dart';

// enum OrderStatus { all, pending, approved, completed, cancelled }

// class EventOrder {
//   final String id;
//   final String eventType;
//   final DateTime eventDate;
//   final String location;
//   final int guestCount;
//   final String status;
//   final double? adminQuote;
//   final double? estimatedPrice;
//   final String? adminNotes;
//   final DateTime createdAt;
//   final DateTime? updatedAt;
//   final String userName;
//   final String userEmail;
//   final String userPhone;
//   final String specialRequests;

//   EventOrder({
//     required this.id,
//     required this.eventType,
//     required this.eventDate,
//     required this.location,
//     required this.guestCount,
//     required this.status,
//     this.adminQuote,
//     this.estimatedPrice,
//     this.adminNotes,
//     required this.createdAt,
//     this.updatedAt,
//     required this.userName,
//     required this.userEmail,
//     required this.userPhone,
//     required this.specialRequests,
//   });

//   factory EventOrder.fromFirestore(DocumentSnapshot doc) {
//     final d = doc.data() as Map<String, dynamic>;

//     String locationStr = '';
//     if (d['location'] is Map) {
//       locationStr = (d['location'] as Map)['address'] ?? '';
//     } else {
//       locationStr = d['location']?.toString() ?? '';
//     }

//     return EventOrder(
//       id: doc.id,
//       eventType: d['eventType'] ?? 'Event',
//       eventDate: d['eventDate'] != null
//           ? (d['eventDate'] as Timestamp).toDate()
//           : DateTime.now(),
//       location: locationStr,
//       guestCount: d['numberOfPeople'] ?? 0,
//       // ✅ FIX: status ko trim + lowercase karo taake mismatch na ho
//       status: (d['status'] ?? 'pending').toString().trim().toLowerCase(),
//       adminQuote: d['adminQuote'] != null
//           ? (d['adminQuote'] as num).toDouble()
//           : null,
//       estimatedPrice: d['estimatedPrice'] != null
//           ? (d['estimatedPrice'] as num).toDouble()
//           : null,
//       adminNotes: d['adminNotes'],
//       createdAt: d['createdAt'] != null
//           ? (d['createdAt'] as Timestamp).toDate()
//           : DateTime.now(),
//       updatedAt: d['updatedAt'] != null
//           ? (d['updatedAt'] as Timestamp).toDate()
//           : null,
//       userName: d['userName'] ?? '',
//       userEmail: d['userEmail'] ?? '',
//       userPhone: d['userPhone'] ?? '',
//       specialRequests: d['specialRequests'] ?? '',
//     );
//   }

//   bool matchesFilter(OrderStatus filter) {
//     if (filter == OrderStatus.all) return true;
//     return filter.name == status;
//   }
// }

// // ============================================================
// //  FIREBASE SERVICE
// //  ✅ orderBy hata diya — composite index ki zaroorat nahi
// //  Sorting ab Dart side mein hoti hai
// // ============================================================
// class OrdersFirebaseService {
//   static final _db = FirebaseFirestore.instance;
//   static final _auth = FirebaseAuth.instance;

//   static Stream<List<EventOrder>> ordersStream() {
//     final uid = _auth.currentUser?.uid;
//     if (uid == null) return Stream.value([]);

//     return _db
//         .collection('eventBookings')
//         .where('userId', isEqualTo: uid)
//         .snapshots()
//         .map((snap) {
//       final orders = snap.docs.map(EventOrder.fromFirestore).toList();
//       // ✅ Latest orders pehle
//       orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
//       return orders;
//     });
//   }

//   static Future<void> cancelOrder(String orderId) async {
//     await _db.collection('eventBookings').doc(orderId).update({
//       'status': 'cancelled',
//       'updatedAt': FieldValue.serverTimestamp(),
//     });
//   }
// }

// // ============================================================
// //  ORDERS SCREEN
// // ============================================================
// class OrdersScreen extends StatefulWidget {
//   const OrdersScreen({super.key});

//   @override
//   State<OrdersScreen> createState() => _OrdersScreenState();
// }

// class _OrdersScreenState extends State<OrdersScreen>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _animCtrl;
//   late Animation<double> _fadeAnim;
//   late Animation<Offset> _slideAnim;

//   OrderStatus _selectedFilter = OrderStatus.all;
//   List<EventOrder> _allOrders = [];
//   bool _isLoading = true;
//   String? _errorMsg;
//   StreamSubscription<List<EventOrder>>? _ordersSub;

//   @override
//   void initState() {
//     super.initState();
//     _animCtrl = AnimationController(
//         vsync: this, duration: const Duration(milliseconds: 700));
//     _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
//         CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
//     _slideAnim =
//         Tween<Offset>(begin: const Offset(0, 0.25), end: Offset.zero)
//             .animate(
//                 CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
//     _animCtrl.forward();
//     _listenToOrders();
//   }

//   @override
//   void dispose() {
//     _animCtrl.dispose();
//     _ordersSub?.cancel();
//     super.dispose();
//   }

//   void _listenToOrders() {
//     _ordersSub = OrdersFirebaseService.ordersStream().listen(
//       (orders) {
//         if (mounted) {
//           setState(() {
//             _allOrders = orders;
//             _isLoading = false;
//             _errorMsg = null;
//           });
//         }
//       },
//       onError: (e) {
//         if (mounted) {
//           setState(() {
//             _isLoading = false;
//             _errorMsg = e.toString();
//           });
//         }
//       },
//     );
//   }

//   List<EventOrder> get _filteredOrders =>
//       _allOrders.where((o) => o.matchesFilter(_selectedFilter)).toList();

//   int _countByStatus(OrderStatus status) {
//     if (status == OrderStatus.all) return _allOrders.length;
//     return _allOrders.where((o) => o.status == status.name).length;
//   }

//   Future<void> _cancelOrder(EventOrder order) async {
//     final confirm = await _showCancelDialog(order);
//     if (confirm != true) return;
//     try {
//       await OrdersFirebaseService.cancelOrder(order.id);
//       _showSnack('Order cancel ho gaya!');
//     } catch (_) {
//       _showSnack('Order cancel nahi hua, dobara try karo', isError: true);
//     }
//   }

//   void _showSnack(String msg, {bool isError = false}) {
//     if (!mounted) return;
//     ScaffoldMessenger.of(context).showSnackBar(SnackBar(
//       content: Text(msg, style: GoogleFonts.poppins(fontSize: 13)),
//       backgroundColor:
//           isError ? Colors.red.shade700 : Colors.green.shade700,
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
//                 top: -100,
//                 left: -100,
//                 color: AppColors.accent.withOpacity(0.10),
//                 size: 320),
//             _glow(
//                 bottom: -80,
//                 right: -80,
//                 color: AppColors.blue.withOpacity(0.08),
//                 size: 280),
//             SafeArea(
//               child: FadeTransition(
//                 opacity: _fadeAnim,
//                 child: SlideTransition(
//                   position: _slideAnim,
//                   child: Column(
//                     children: [
//                       _buildHeader(),
//                       const SizedBox(height: 16),
//                       _buildFilterButtons(),
//                       const SizedBox(height: 16),
//                       Expanded(
//                         child: _isLoading
//                             ? _buildLoader()
//                             : _errorMsg != null
//                                 ? _buildErrorState()
//                                 : _filteredOrders.isEmpty
//                                     ? _buildEmptyState()
//                                     : _buildOrdersList(),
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

//   // ==================== HEADER ====================
//   Widget _buildHeader() {
//     return Padding(
//       padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
//       child: Row(
//         children: [
//           GestureDetector(
//             onTap: () => Navigator.pop(context),
//             child: Container(
//               width: 44,
//               height: 44,
//               decoration: BoxDecoration(
//                 color: AppColors.card,
//                 borderRadius: BorderRadius.circular(14),
//                 border: Border.all(color: AppColors.border),
//               ),
//               child: const Icon(Icons.arrow_back_rounded,
//                   color: AppColors.textPrimary, size: 22),
//             ),
//           ),
//           const SizedBox(width: 14),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text('My Orders',
//                     style: GoogleFonts.poppins(
//                         fontSize: 20,
//                         fontWeight: FontWeight.w700,
//                         color: AppColors.textPrimary)),
//                 Text('${_allOrders.length} total bookings',
//                     style: GoogleFonts.poppins(
//                         fontSize: 11, color: AppColors.textMuted)),
//               ],
//             ),
//           ),
//           // ✅ NEW: Quote indicator — agar koi pending quote hai toh badge show karo
//           Builder(builder: (_) {
//             final pendingQuotes =
//                 _allOrders.where((o) => o.adminQuote != null && o.status == 'approved').length;
//             if (pendingQuotes == 0) return const SizedBox.shrink();
//             return Container(
//               padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
//               decoration: BoxDecoration(
//                 gradient: const LinearGradient(
//                     colors: [AppColors.accent, AppColors.blue]),
//                 borderRadius: BorderRadius.circular(20),
//               ),
//               child: Row(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   const Icon(Icons.receipt_long_rounded,
//                       color: Colors.white, size: 13),
//                   const SizedBox(width: 5),
//                   Text('$pendingQuotes Quote${pendingQuotes > 1 ? 's' : ''}',
//                       style: GoogleFonts.poppins(
//                           fontSize: 11,
//                           fontWeight: FontWeight.w700,
//                           color: Colors.white)),
//                 ],
//               ),
//             );
//           }),
//         ],
//       ),
//     );
//   }

//   // ==================== FILTER BUTTONS ====================
//   Widget _buildFilterButtons() {
//     final filters = [
//       (OrderStatus.all, 'All', Icons.grid_view_rounded),
//       (OrderStatus.pending, 'Pending', Icons.hourglass_empty_rounded),
//       (OrderStatus.approved, 'Approved', Icons.verified_rounded),
//       (OrderStatus.completed, 'Completed', Icons.check_circle_rounded),
//       (OrderStatus.cancelled, 'Cancelled', Icons.cancel_rounded),
//     ];

//     return SizedBox(
//       height: 44,
//       child: ListView.separated(
//         scrollDirection: Axis.horizontal,
//         padding: const EdgeInsets.symmetric(horizontal: 20),
//         itemCount: filters.length,
//         separatorBuilder: (_, __) => const SizedBox(width: 8),
//         itemBuilder: (_, i) {
//           final (status, label, icon) = filters[i];
//           final isSelected = _selectedFilter == status;
//           final count = _countByStatus(status);

//           return GestureDetector(
//             onTap: () => setState(() => _selectedFilter = status),
//             child: AnimatedContainer(
//               duration: const Duration(milliseconds: 220),
//               padding:
//                   const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
//               decoration: BoxDecoration(
//                 gradient: isSelected
//                     ? const LinearGradient(
//                         colors: [AppColors.accent, AppColors.blue])
//                     : null,
//                 color: isSelected ? null : AppColors.card,
//                 borderRadius: BorderRadius.circular(22),
//                 border: Border.all(
//                   color: isSelected ? Colors.transparent : AppColors.border,
//                 ),
//                 boxShadow: isSelected
//                     ? [
//                         BoxShadow(
//                             color: AppColors.accent.withOpacity(0.3),
//                             blurRadius: 12,
//                             offset: const Offset(0, 4))
//                       ]
//                     : [],
//               ),
//               child: Row(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   Icon(icon,
//                       size: 14,
//                       color: isSelected
//                           ? Colors.white
//                           : _statusColor(status.name)),
//                   const SizedBox(width: 6),
//                   Text(label,
//                       style: GoogleFonts.poppins(
//                           fontSize: 12,
//                           fontWeight: isSelected
//                               ? FontWeight.w600
//                               : FontWeight.w400,
//                           color: isSelected
//                               ? Colors.white
//                               : AppColors.textMuted)),
//                   if (count > 0) ...[
//                     const SizedBox(width: 5),
//                     Container(
//                       padding: const EdgeInsets.symmetric(
//                           horizontal: 6, vertical: 1),
//                       decoration: BoxDecoration(
//                         color: isSelected
//                             ? Colors.white.withOpacity(0.25)
//                             : _statusColor(status.name).withOpacity(0.15),
//                         borderRadius: BorderRadius.circular(10),
//                       ),
//                       child: Text('$count',
//                           style: GoogleFonts.poppins(
//                               fontSize: 10,
//                               fontWeight: FontWeight.w700,
//                               color: isSelected
//                                   ? Colors.white
//                                   : _statusColor(status.name))),
//                     ),
//                   ],
//                 ],
//               ),
//             ),
//           );
//         },
//       ),
//     );
//   }

//   // ==================== ORDERS LIST ====================
//   Widget _buildOrdersList() {
//     return ListView.separated(
//       physics: const BouncingScrollPhysics(),
//       padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
//       itemCount: _filteredOrders.length,
//       separatorBuilder: (_, __) => const SizedBox(height: 14),
//       itemBuilder: (_, i) {
//         final order = _filteredOrders[i];
//         return TweenAnimationBuilder<double>(
//           tween: Tween(begin: 0, end: 1),
//           duration: Duration(milliseconds: 300 + (i * 60)),
//           builder: (_, v, child) => Opacity(
//             opacity: v,
//             child: Transform.translate(
//                 offset: Offset(0, 20 * (1 - v)), child: child),
//           ),
//           child: _buildOrderCard(order),
//         );
//       },
//     );
//   }

//   Widget _buildOrderCard(EventOrder order) {
//     final statusColor = _statusColor(order.status);
//     final statusIcon = _statusIcon(order.status);
//     final canCancel =
//         order.status == 'pending' || order.status == 'approved';
//     final hasQuote = order.adminQuote != null;

//     return GestureDetector(
//       onTap: () => _showOrderDetailSheet(order),
//       child: Container(
//         decoration: BoxDecoration(
//           color: AppColors.card,
//           borderRadius: BorderRadius.circular(24),
//           border: Border.all(
//             // ✅ Approved orders ko highlight border
//             color: order.status == 'approved'
//                 ? AppColors.accent.withOpacity(0.5)
//                 : AppColors.border,
//             width: order.status == 'approved' ? 1.5 : 1.0,
//           ),
//           boxShadow: [
//             BoxShadow(
//                 color: order.status == 'approved'
//                     ? AppColors.accent.withOpacity(0.15)
//                     : Colors.black.withOpacity(0.3),
//                 blurRadius: 20,
//                 offset: const Offset(0, 8)),
//           ],
//         ),
//         child: Column(
//           children: [
//             // ── Top: event type + status ──
//             Padding(
//               padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
//               child: Row(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Container(
//                     width: 48,
//                     height: 48,
//                     decoration: BoxDecoration(
//                       color: statusColor.withOpacity(0.12),
//                       borderRadius: BorderRadius.circular(14),
//                     ),
//                     child: Center(
//                       child: Text(
//                         _eventEmoji(order.eventType),
//                         style: const TextStyle(fontSize: 22),
//                       ),
//                     ),
//                   ),
//                   const SizedBox(width: 12),
//                   Expanded(
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Text(order.eventType,
//                             style: GoogleFonts.poppins(
//                                 fontSize: 15,
//                                 fontWeight: FontWeight.w700,
//                                 color: AppColors.textPrimary)),
//                         const SizedBox(height: 3),
//                         Text(
//                           'Booked ${DateFormat('dd MMM yyyy').format(order.createdAt)}',
//                           style: GoogleFonts.poppins(
//                               fontSize: 11, color: AppColors.textMuted),
//                         ),
//                       ],
//                     ),
//                   ),
//                   // Status badge
//                   Container(
//                     padding: const EdgeInsets.symmetric(
//                         horizontal: 10, vertical: 5),
//                     decoration: BoxDecoration(
//                       color: statusColor.withOpacity(0.12),
//                       borderRadius: BorderRadius.circular(20),
//                       border:
//                           Border.all(color: statusColor.withOpacity(0.3)),
//                     ),
//                     child: Row(
//                       mainAxisSize: MainAxisSize.min,
//                       children: [
//                         Icon(statusIcon, size: 11, color: statusColor),
//                         const SizedBox(width: 4),
//                         Text(
//                           _statusLabel(order.status),
//                           style: GoogleFonts.poppins(
//                               fontSize: 10,
//                               fontWeight: FontWeight.w600,
//                               color: statusColor),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ],
//               ),
//             ),

//             const SizedBox(height: 14),
//             Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 16),
//               child: Container(height: 1, color: AppColors.border),
//             ),
//             const SizedBox(height: 14),

//             // ── Details grid ──
//             Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 16),
//               child: Row(
//                 children: [
//                   Expanded(
//                       child: _detailItem(
//                           Icons.calendar_today_rounded,
//                           'Event Date',
//                           DateFormat('dd MMM yyyy')
//                               .format(order.eventDate),
//                           AppColors.blue)),
//                   const SizedBox(width: 8),
//                   Expanded(
//                       child: _detailItem(Icons.people_rounded, 'Guests',
//                           '${order.guestCount} people', Colors.orange)),
//                 ],
//               ),
//             ),
//             const SizedBox(height: 10),
//             Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 16),
//               child: _detailItem(Icons.location_on_rounded, 'Location',
//                   order.location, Colors.green),
//             ),

//             // ══════════════════════════════════════════
//             // ✅ QUOTE / STATUS SECTION — FULLY IMPROVED
//             // ══════════════════════════════════════════

//             // CASE 1: APPROVED + Quote hai
//             if (order.status == 'approved' && hasQuote) ...[
//               const SizedBox(height: 14),
//               Padding(
//                 padding: const EdgeInsets.symmetric(horizontal: 16),
//                 child: Container(
//                   padding: const EdgeInsets.all(16),
//                   decoration: BoxDecoration(
//                     gradient: LinearGradient(colors: [
//                       AppColors.accent.withOpacity(0.18),
//                       AppColors.blue.withOpacity(0.12),
//                     ]),
//                     borderRadius: BorderRadius.circular(16),
//                     border: Border.all(
//                         color: AppColors.accent.withOpacity(0.5)),
//                   ),
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Row(children: [
//                         Container(
//                           padding: const EdgeInsets.all(8),
//                           decoration: BoxDecoration(
//                             color: AppColors.accent.withOpacity(0.2),
//                             borderRadius: BorderRadius.circular(10),
//                           ),
//                           child: const Icon(Icons.verified_rounded,
//                               color: AppColors.accent, size: 16),
//                         ),
//                         const SizedBox(width: 10),
//                         Expanded(
//                           child: Text('Admin ne Approve kar diya! 🎉',
//                               style: GoogleFonts.poppins(
//                                   fontSize: 12,
//                                   fontWeight: FontWeight.w700,
//                                   color: AppColors.accent)),
//                         ),
//                         if (order.adminNotes != null &&
//                             order.adminNotes!.isNotEmpty)
//                           GestureDetector(
//                             onTap: () => _showAdminNoteDialog(order),
//                             child: Container(
//                               padding: const EdgeInsets.symmetric(
//                                   horizontal: 10, vertical: 5),
//                               decoration: BoxDecoration(
//                                 color: AppColors.blue.withOpacity(0.15),
//                                 borderRadius: BorderRadius.circular(8),
//                                 border: Border.all(
//                                     color: AppColors.blue.withOpacity(0.3)),
//                               ),
//                               child: Text('Note',
//                                   style: GoogleFonts.poppins(
//                                       fontSize: 10,
//                                       color: AppColors.blue,
//                                       fontWeight: FontWeight.w600)),
//                             ),
//                           ),
//                       ]),
//                       const SizedBox(height: 12),
//                       // ✅ QUOTE PROMINENTLY DISPLAYED
//                       Container(
//                         padding: const EdgeInsets.symmetric(
//                             horizontal: 14, vertical: 10),
//                         decoration: BoxDecoration(
//                           color: Colors.black.withOpacity(0.2),
//                           borderRadius: BorderRadius.circular(12),
//                         ),
//                         child: Row(children: [
//                           const Icon(Icons.receipt_long_rounded,
//                               color: AppColors.accent, size: 18),
//                           const SizedBox(width: 10),
//                           Expanded(
//                             child: Column(
//                               crossAxisAlignment: CrossAxisAlignment.start,
//                               children: [
//                                 Text('Admin ka Quote',
//                                     style: GoogleFonts.poppins(
//                                         fontSize: 10,
//                                         color: AppColors.textMuted)),
//                                 Text(
//                                   'Rs. ${order.adminQuote!.toStringAsFixed(0)}',
//                                   style: GoogleFonts.poppins(
//                                       fontSize: 22,
//                                       fontWeight: FontWeight.w900,
//                                       color: AppColors.accent),
//                                   overflow: TextOverflow.ellipsis,
//                                 ),
//                               ],
//                             ),
//                           ),
//                           const SizedBox(width: 8),
//                           Container(
//                             padding: const EdgeInsets.symmetric(
//                                 horizontal: 8, vertical: 5),
//                             decoration: BoxDecoration(
//                               color: Colors.green.withOpacity(0.15),
//                               borderRadius: BorderRadius.circular(8),
//                               border: Border.all(
//                                   color: Colors.green.withOpacity(0.3)),
//                             ),
//                             child: Text('✓ Done',
//                                 style: GoogleFonts.poppins(
//                                     fontSize: 10,
//                                     color: Colors.green,
//                                     fontWeight: FontWeight.w600)),
//                           ),
//                         ]),
//                       ),
//                     ],
//                   ),
//                 ),
//               ),
//             ]

//             // CASE 2: APPROVED lekin quote nahi aya abhi
//             else if (order.status == 'approved' && !hasQuote) ...[
//               const SizedBox(height: 14),
//               Padding(
//                 padding: const EdgeInsets.symmetric(horizontal: 16),
//                 child: Container(
//                   padding: const EdgeInsets.all(14),
//                   decoration: BoxDecoration(
//                     gradient: LinearGradient(colors: [
//                       AppColors.accent.withOpacity(0.15),
//                       AppColors.blue.withOpacity(0.10),
//                     ]),
//                     borderRadius: BorderRadius.circular(16),
//                     border: Border.all(
//                         color: AppColors.accent.withOpacity(0.4)),
//                   ),
//                   child: Row(children: [
//                     Container(
//                       padding: const EdgeInsets.all(8),
//                       decoration: BoxDecoration(
//                         color: AppColors.accent.withOpacity(0.2),
//                         borderRadius: BorderRadius.circular(10),
//                       ),
//                       child: const Icon(Icons.verified_rounded,
//                           color: AppColors.accent, size: 18),
//                     ),
//                     const SizedBox(width: 12),
//                     Expanded(
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           Text('Admin ne Approve kar diya! 🎉',
//                               style: GoogleFonts.poppins(
//                                   fontSize: 12,
//                                   fontWeight: FontWeight.w700,
//                                   color: AppColors.accent)),
//                           Text('Quote jald aa jayega...',
//                               style: GoogleFonts.poppins(
//                                   fontSize: 11,
//                                   color: AppColors.textMuted)),
//                         ],
//                       ),
//                     ),
//                   ]),
//                 ),
//               ),
//             ]

//             // CASE 3: Quote hai (kisi bhi status mein) — approved ke ilawa
//             else if (hasQuote && order.status != 'approved') ...[
//               const SizedBox(height: 14),
//               Padding(
//                 padding: const EdgeInsets.symmetric(horizontal: 16),
//                 child: Container(
//                   padding: const EdgeInsets.all(14),
//                   decoration: BoxDecoration(
//                     gradient: LinearGradient(colors: [
//                       AppColors.accent.withOpacity(0.12),
//                       AppColors.blue.withOpacity(0.08),
//                     ]),
//                     borderRadius: BorderRadius.circular(16),
//                     border: Border.all(
//                         color: AppColors.accent.withOpacity(0.3)),
//                   ),
//                   child: Row(children: [
//                     Container(
//                       padding: const EdgeInsets.all(8),
//                       decoration: BoxDecoration(
//                         color: AppColors.accent.withOpacity(0.15),
//                         borderRadius: BorderRadius.circular(10),
//                       ),
//                       child: const Icon(Icons.receipt_long_rounded,
//                           color: AppColors.accent, size: 18),
//                     ),
//                     const SizedBox(width: 12),
//                     Expanded(
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           Text('Quote from Admin',
//                               style: GoogleFonts.poppins(
//                                   fontSize: 11, color: AppColors.textMuted)),
//                           Text(
//                             'Rs. ${order.adminQuote!.toStringAsFixed(0)}',
//                             style: GoogleFonts.poppins(
//                                 fontSize: 20,
//                                 fontWeight: FontWeight.w800,
//                                 color: AppColors.accent),
//                           ),
//                         ],
//                       ),
//                     ),
//                     if (order.adminNotes != null &&
//                         order.adminNotes!.isNotEmpty)
//                       GestureDetector(
//                         onTap: () => _showAdminNoteDialog(order),
//                         child: Container(
//                           padding: const EdgeInsets.symmetric(
//                               horizontal: 10, vertical: 6),
//                           decoration: BoxDecoration(
//                             color: AppColors.blue.withOpacity(0.15),
//                             borderRadius: BorderRadius.circular(10),
//                           ),
//                           child: Text('View Note',
//                               style: GoogleFonts.poppins(
//                                   fontSize: 11,
//                                   color: AppColors.blue,
//                                   fontWeight: FontWeight.w600)),
//                         ),
//                       ),
//                   ]),
//                 ),
//               ),
//             ]

//             // CASE 4: Pending — quote ka wait
//             else if (order.status == 'pending') ...[
//               const SizedBox(height: 14),
//               Padding(
//                 padding: const EdgeInsets.symmetric(horizontal: 16),
//                 child: Container(
//                   padding: const EdgeInsets.all(12),
//                   decoration: BoxDecoration(
//                     color: Colors.orange.withOpacity(0.08),
//                     borderRadius: BorderRadius.circular(14),
//                     border: Border.all(
//                         color: Colors.orange.withOpacity(0.25)),
//                   ),
//                   child: Row(children: [
//                     const Icon(Icons.hourglass_empty_rounded,
//                         size: 16, color: Colors.orange),
//                     const SizedBox(width: 8),
//                     Expanded(
//                       child: Text(
//                         'Admin se price quote ka wait hai...',
//                         style: GoogleFonts.poppins(
//                             fontSize: 11, color: Colors.orange),
//                       ),
//                     ),
//                   ]),
//                 ),
//               ),
//             ],

//             // ── Tap for details hint ──
//             const SizedBox(height: 10),
//             Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 16),
//               child: Row(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   Icon(Icons.touch_app_rounded,
//                       size: 12,
//                       color: AppColors.textMuted.withOpacity(0.5)),
//                   const SizedBox(width: 4),
//                   Text('Tap for full details',
//                       style: GoogleFonts.poppins(
//                           fontSize: 10,
//                           color: AppColors.textMuted.withOpacity(0.5))),
//                 ],
//               ),
//             ),

//             // ── Cancel button ──
//             if (canCancel) ...[
//               const SizedBox(height: 10),
//               Padding(
//                 padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
//                 child: GestureDetector(
//                   onTap: () => _cancelOrder(order),
//                   child: Container(
//                     width: double.infinity,
//                     padding: const EdgeInsets.symmetric(vertical: 12),
//                     decoration: BoxDecoration(
//                       color: Colors.red.withOpacity(0.08),
//                       borderRadius: BorderRadius.circular(14),
//                       border:
//                           Border.all(color: Colors.red.withOpacity(0.3)),
//                     ),
//                     child: Row(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         const Icon(Icons.cancel_rounded,
//                             color: Colors.red, size: 16),
//                         const SizedBox(width: 8),
//                         Text('Cancel Booking',
//                             style: GoogleFonts.poppins(
//                                 fontSize: 13,
//                                 color: Colors.red,
//                                 fontWeight: FontWeight.w500)),
//                       ],
//                     ),
//                   ),
//                 ),
//               ),
//             ] else
//               const SizedBox(height: 16),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _detailItem(
//       IconData icon, String label, String value, Color color) {
//     return Container(
//       padding: const EdgeInsets.all(10),
//       decoration: BoxDecoration(
//         color: color.withOpacity(0.06),
//         borderRadius: BorderRadius.circular(12),
//         border: Border.all(color: color.withOpacity(0.15)),
//       ),
//       child: Row(
//         children: [
//           Icon(icon, size: 14, color: color),
//           const SizedBox(width: 6),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(label,
//                     style: GoogleFonts.poppins(
//                         fontSize: 9, color: AppColors.textMuted)),
//                 Text(value,
//                     style: GoogleFonts.poppins(
//                         fontSize: 11,
//                         fontWeight: FontWeight.w600,
//                         color: AppColors.textPrimary),
//                     maxLines: 2,
//                     overflow: TextOverflow.ellipsis),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   // ==================== FULL DETAIL SHEET ====================
//   void _showOrderDetailSheet(EventOrder order) {
//     final statusColor = _statusColor(order.status);

//     showModalBottomSheet(
//       context: context,
//       backgroundColor: Colors.transparent,
//       isScrollControlled: true,
//       builder: (_) => DraggableScrollableSheet(
//         initialChildSize: 0.85,
//         maxChildSize: 0.95,
//         minChildSize: 0.5,
//         builder: (_, scrollCtrl) => Container(
//           decoration: BoxDecoration(
//             color: const Color(0xFF0D1824),
//             borderRadius:
//                 const BorderRadius.vertical(top: Radius.circular(28)),
//             border: Border.all(color: AppColors.border),
//           ),
//           child: ListView(
//             controller: scrollCtrl,
//             padding: const EdgeInsets.all(24),
//             children: [
//               Center(
//                 child: Container(
//                   width: 40,
//                   height: 4,
//                   decoration: BoxDecoration(
//                       color: AppColors.border,
//                       borderRadius: BorderRadius.circular(2)),
//                 ),
//               ),
//               const SizedBox(height: 20),

//               Row(children: [
//                 Container(
//                   width: 52,
//                   height: 52,
//                   decoration: BoxDecoration(
//                     color: statusColor.withOpacity(0.15),
//                     borderRadius: BorderRadius.circular(16),
//                   ),
//                   child: Center(
//                     child: Text(_eventEmoji(order.eventType),
//                         style: const TextStyle(fontSize: 26)),
//                   ),
//                 ),
//                 const SizedBox(width: 14),
//                 Expanded(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text(order.eventType,
//                           style: GoogleFonts.poppins(
//                               fontSize: 18,
//                               fontWeight: FontWeight.w700,
//                               color: AppColors.textPrimary)),
//                       Text(
//                           'Booked on ${DateFormat('dd MMM yyyy, hh:mm a').format(order.createdAt)}',
//                           style: GoogleFonts.poppins(
//                               fontSize: 11, color: AppColors.textMuted)),
//                     ],
//                   ),
//                 ),
//                 Container(
//                   padding: const EdgeInsets.symmetric(
//                       horizontal: 12, vertical: 6),
//                   decoration: BoxDecoration(
//                     color: statusColor.withOpacity(0.15),
//                     borderRadius: BorderRadius.circular(20),
//                     border:
//                         Border.all(color: statusColor.withOpacity(0.4)),
//                   ),
//                   child: Row(
//                     mainAxisSize: MainAxisSize.min,
//                     children: [
//                       Icon(_statusIcon(order.status),
//                           size: 13, color: statusColor),
//                       const SizedBox(width: 5),
//                       Text(_statusLabel(order.status),
//                           style: GoogleFonts.poppins(
//                               fontSize: 11,
//                               fontWeight: FontWeight.w700,
//                               color: statusColor)),
//                     ],
//                   ),
//                 ),
//               ]),

//               const SizedBox(height: 24),
//               _sheetDivider('Event Details'),
//               const SizedBox(height: 12),

//               _sheetRow(Icons.calendar_today_rounded, 'Event Date',
//                   DateFormat('EEEE, dd MMMM yyyy').format(order.eventDate),
//                   AppColors.blue),
//               const SizedBox(height: 10),
//               _sheetRow(Icons.people_rounded, 'Number of Guests',
//                   '${order.guestCount} people', Colors.orange),
//               const SizedBox(height: 10),
//               _sheetRow(Icons.location_on_rounded, 'Location',
//                   order.location, Colors.green),

//               if (order.specialRequests.isNotEmpty) ...[
//                 const SizedBox(height: 10),
//                 _sheetRow(Icons.note_alt_rounded, 'Special Requests',
//                     order.specialRequests, Colors.purple),
//               ],

//               const SizedBox(height: 20),
//               _sheetDivider('Customer Info'),
//               const SizedBox(height: 12),

//               _sheetRow(
//                   Icons.person_rounded, 'Name', order.userName, AppColors.accent),
//               const SizedBox(height: 10),
//               _sheetRow(
//                   Icons.email_rounded, 'Email', order.userEmail, AppColors.blue),
//               const SizedBox(height: 10),
//               _sheetRow(
//                   Icons.phone_rounded, 'Phone', order.userPhone, Colors.green),

//               const SizedBox(height: 20),
//               _sheetDivider('Pricing & Quote'),
//               const SizedBox(height: 12),

//               if (order.estimatedPrice != null) ...[
//                 _sheetRow(
//                     Icons.calculate_rounded,
//                     'Estimated Price',
//                     'Rs. ${order.estimatedPrice!.toStringAsFixed(0)}',
//                     Colors.orange),
//                 const SizedBox(height: 10),
//               ],

//               // ✅ QUOTE — Full detail sheet mein bhi clearly dikhao
//               if (order.adminQuote != null) ...[
//                 Container(
//                   padding: const EdgeInsets.all(18),
//                   decoration: BoxDecoration(
//                     gradient: LinearGradient(colors: [
//                       AppColors.accent.withOpacity(0.18),
//                       AppColors.blue.withOpacity(0.12),
//                     ]),
//                     borderRadius: BorderRadius.circular(18),
//                     border: Border.all(
//                         color: AppColors.accent.withOpacity(0.5)),
//                   ),
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Row(children: [
//                         Container(
//                           padding: const EdgeInsets.all(10),
//                           decoration: BoxDecoration(
//                             color: AppColors.accent.withOpacity(0.2),
//                             borderRadius: BorderRadius.circular(12),
//                           ),
//                           child: const Icon(Icons.verified_rounded,
//                               color: AppColors.accent, size: 20),
//                         ),
//                         const SizedBox(width: 12),
//                         Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Text('Admin ka Final Quote',
//                                 style: GoogleFonts.poppins(
//                                     fontSize: 11,
//                                     color: AppColors.textMuted)),
//                             Text(
//                               'Rs. ${order.adminQuote!.toStringAsFixed(0)}',
//                               style: GoogleFonts.poppins(
//                                   fontSize: 28,
//                                   fontWeight: FontWeight.w900,
//                                   color: AppColors.accent),
//                             ),
//                           ],
//                         ),
//                       ]),
//                       if (order.estimatedPrice != null) ...[
//                         const SizedBox(height: 10),
//                         Container(
//                           padding: const EdgeInsets.symmetric(
//                               horizontal: 12, vertical: 8),
//                           decoration: BoxDecoration(
//                             color: Colors.black.withOpacity(0.2),
//                             borderRadius: BorderRadius.circular(10),
//                           ),
//                           child: Row(children: [
//                             const Icon(Icons.compare_arrows_rounded,
//                                 size: 14, color: AppColors.textMuted),
//                             const SizedBox(width: 8),
//                             Text(
//                               'Estimated tha: Rs. ${order.estimatedPrice!.toStringAsFixed(0)}',
//                               style: GoogleFonts.poppins(
//                                   fontSize: 11, color: AppColors.textMuted),
//                             ),
//                             const Spacer(),
//                             Builder(builder: (_) {
//                               final diff =
//                                   order.adminQuote! - order.estimatedPrice!;
//                               final isMore = diff > 0;
//                               return Text(
//                                 '${isMore ? '+' : ''}Rs. ${diff.abs().toStringAsFixed(0)}',
//                                 style: GoogleFonts.poppins(
//                                     fontSize: 11,
//                                     fontWeight: FontWeight.w600,
//                                     color: isMore
//                                         ? Colors.red
//                                         : Colors.green),
//                               );
//                             }),
//                           ]),
//                         ),
//                       ],
//                     ],
//                   ),
//                 ),
//               ] else if (order.status == 'pending') ...[
//                 Container(
//                   padding: const EdgeInsets.all(14),
//                   decoration: BoxDecoration(
//                     color: Colors.orange.withOpacity(0.08),
//                     borderRadius: BorderRadius.circular(14),
//                     border: Border.all(
//                         color: Colors.orange.withOpacity(0.25)),
//                   ),
//                   child: Row(children: [
//                     const Icon(Icons.hourglass_empty_rounded,
//                         size: 18, color: Colors.orange),
//                     const SizedBox(width: 10),
//                     Expanded(
//                       child: Text(
//                         'Admin ki taraf se quote abhi pending hai...',
//                         style: GoogleFonts.poppins(
//                             fontSize: 12, color: Colors.orange),
//                       ),
//                     ),
//                   ]),
//                 ),
//               ],

//               // Admin Note
//               if (order.adminNotes != null &&
//                   order.adminNotes!.isNotEmpty) ...[
//                 const SizedBox(height: 20),
//                 _sheetDivider('Admin Note'),
//                 const SizedBox(height: 12),
//                 Container(
//                   width: double.infinity,
//                   padding: const EdgeInsets.all(14),
//                   decoration: BoxDecoration(
//                     color: AppColors.card,
//                     borderRadius: BorderRadius.circular(14),
//                     border: Border.all(color: AppColors.border),
//                   ),
//                   child: Text(
//                     order.adminNotes!,
//                     style: GoogleFonts.poppins(
//                         fontSize: 13,
//                         color: AppColors.textPrimary,
//                         height: 1.6),
//                   ),
//                 ),
//               ],

//               const SizedBox(height: 28),
//               Container(
//                 width: double.infinity,
//                 height: 50,
//                 decoration: BoxDecoration(
//                   gradient: const LinearGradient(
//                       colors: [AppColors.accent, AppColors.blue]),
//                   borderRadius: BorderRadius.circular(14),
//                 ),
//                 child: ElevatedButton(
//                   onPressed: () => Navigator.pop(context),
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: Colors.transparent,
//                     shadowColor: Colors.transparent,
//                     shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(14)),
//                   ),
//                   child: Text('Close',
//                       style: GoogleFonts.poppins(
//                           fontSize: 14,
//                           fontWeight: FontWeight.w600,
//                           color: Colors.white)),
//                 ),
//               ),
//               const SizedBox(height: 8),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _sheetDivider(String title) {
//     return Row(children: [
//       Text(title,
//           style: GoogleFonts.poppins(
//               fontSize: 12,
//               fontWeight: FontWeight.w600,
//               color: AppColors.textMuted)),
//       const SizedBox(width: 10),
//       Expanded(child: Container(height: 1, color: AppColors.border)),
//     ]);
//   }

//   Widget _sheetRow(
//       IconData icon, String label, String value, Color color) {
//     return Container(
//       padding: const EdgeInsets.all(12),
//       decoration: BoxDecoration(
//         color: color.withOpacity(0.06),
//         borderRadius: BorderRadius.circular(12),
//         border: Border.all(color: color.withOpacity(0.15)),
//       ),
//       child: Row(children: [
//         Icon(icon, size: 16, color: color),
//         const SizedBox(width: 10),
//         Expanded(
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text(label,
//                   style: GoogleFonts.poppins(
//                       fontSize: 10, color: AppColors.textMuted)),
//               Text(value,
//                   style: GoogleFonts.poppins(
//                       fontSize: 13,
//                       fontWeight: FontWeight.w600,
//                       color: AppColors.textPrimary)),
//             ],
//           ),
//         ),
//       ]),
//     );
//   }

//   // ==================== EMPTY STATE ====================
//   Widget _buildEmptyState() {
//     final isFiltered = _selectedFilter != OrderStatus.all;
//     return Center(
//       child: Padding(
//         padding: const EdgeInsets.all(40),
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Container(
//               width: 80,
//               height: 80,
//               decoration: BoxDecoration(
//                 color: AppColors.card,
//                 shape: BoxShape.circle,
//                 border: Border.all(color: AppColors.border),
//               ),
//               child: Center(
//                 child: Text(
//                   isFiltered ? '🔍' : '📋',
//                   style: const TextStyle(fontSize: 32),
//                 ),
//               ),
//             ),
//             const SizedBox(height: 20),
//             Text(
//               isFiltered
//                   ? 'No ${_statusLabel(_selectedFilter.name)} orders'
//                   : 'No orders yet',
//               style: GoogleFonts.poppins(
//                   fontSize: 18,
//                   fontWeight: FontWeight.w700,
//                   color: AppColors.textPrimary),
//             ),
//             const SizedBox(height: 8),
//             Text(
//               isFiltered
//                   ? 'Try selecting a different filter'
//                   : 'Book an event from the home screen\nto see your orders here.',
//               textAlign: TextAlign.center,
//               style: GoogleFonts.poppins(
//                   fontSize: 13, color: AppColors.textMuted),
//             ),
//             if (isFiltered) ...[
//               const SizedBox(height: 20),
//               GestureDetector(
//                 onTap: () =>
//                     setState(() => _selectedFilter = OrderStatus.all),
//                 child: Container(
//                   padding: const EdgeInsets.symmetric(
//                       horizontal: 24, vertical: 12),
//                   decoration: BoxDecoration(
//                     gradient: const LinearGradient(
//                         colors: [AppColors.accent, AppColors.blue]),
//                     borderRadius: BorderRadius.circular(30),
//                   ),
//                   child: Text('Show All Orders',
//                       style: GoogleFonts.poppins(
//                           fontSize: 13,
//                           color: Colors.white,
//                           fontWeight: FontWeight.w600)),
//                 ),
//               ),
//             ],
//           ],
//         ),
//       ),
//     );
//   }

//   // ==================== ERROR STATE ====================
//   Widget _buildErrorState() {
//     return Center(
//       child: Padding(
//         padding: const EdgeInsets.all(40),
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Container(
//               width: 80,
//               height: 80,
//               decoration: BoxDecoration(
//                 color: Colors.red.withOpacity(0.1),
//                 shape: BoxShape.circle,
//                 border: Border.all(color: Colors.red.withOpacity(0.3)),
//               ),
//               child: const Center(
//                 child: Icon(Icons.error_outline, color: Colors.red, size: 36),
//               ),
//             ),
//             const SizedBox(height: 20),
//             Text('Kuch masla aa gaya',
//                 style: GoogleFonts.poppins(
//                     fontSize: 18,
//                     fontWeight: FontWeight.w700,
//                     color: AppColors.textPrimary)),
//             const SizedBox(height: 8),
//             Text(
//               _errorMsg ?? 'Orders load nahi ho sake',
//               textAlign: TextAlign.center,
//               style: GoogleFonts.poppins(
//                   fontSize: 11, color: AppColors.textMuted),
//             ),
//             const SizedBox(height: 20),
//             GestureDetector(
//               onTap: () {
//                 setState(() {
//                   _isLoading = true;
//                   _errorMsg = null;
//                 });
//                 _ordersSub?.cancel();
//                 _listenToOrders();
//               },
//               child: Container(
//                 padding: const EdgeInsets.symmetric(
//                     horizontal: 24, vertical: 12),
//                 decoration: BoxDecoration(
//                   gradient: const LinearGradient(
//                       colors: [AppColors.accent, AppColors.blue]),
//                   borderRadius: BorderRadius.circular(30),
//                 ),
//                 child: Text('Dobara Try Karo',
//                     style: GoogleFonts.poppins(
//                         fontSize: 13,
//                         color: Colors.white,
//                         fontWeight: FontWeight.w600)),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   // ==================== DIALOGS ====================
//   void _showAdminNoteDialog(EventOrder order) {
//     showModalBottomSheet(
//       context: context,
//       backgroundColor: Colors.transparent,
//       builder: (_) => Container(
//         padding: const EdgeInsets.all(24),
//         decoration: BoxDecoration(
//           color: const Color(0xFF0D1824),
//           borderRadius:
//               const BorderRadius.vertical(top: Radius.circular(28)),
//           border: Border.all(color: AppColors.border),
//         ),
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Container(
//                 width: 40,
//                 height: 4,
//                 margin: const EdgeInsets.only(bottom: 20),
//                 decoration: BoxDecoration(
//                     color: AppColors.border,
//                     borderRadius: BorderRadius.circular(2))),
//             Row(children: [
//               const Icon(Icons.admin_panel_settings_rounded,
//                   color: AppColors.accent, size: 20),
//               const SizedBox(width: 8),
//               Text('Note from Admin',
//                   style: GoogleFonts.poppins(
//                       fontSize: 16,
//                       fontWeight: FontWeight.w700,
//                       color: AppColors.textPrimary)),
//             ]),
//             const SizedBox(height: 16),
//             Container(
//               width: double.infinity,
//               padding: const EdgeInsets.all(16),
//               decoration: BoxDecoration(
//                 color: AppColors.card,
//                 borderRadius: BorderRadius.circular(16),
//                 border: Border.all(color: AppColors.border),
//               ),
//               child: Text(
//                 order.adminNotes ?? '',
//                 style: GoogleFonts.poppins(
//                     fontSize: 14,
//                     color: AppColors.textPrimary,
//                     height: 1.6),
//               ),
//             ),
//             const SizedBox(height: 20),
//             Container(
//               width: double.infinity,
//               height: 50,
//               decoration: BoxDecoration(
//                 gradient: const LinearGradient(
//                     colors: [AppColors.accent, AppColors.blue]),
//                 borderRadius: BorderRadius.circular(14),
//               ),
//               child: ElevatedButton(
//                 onPressed: () => Navigator.pop(context),
//                 style: ElevatedButton.styleFrom(
//                   backgroundColor: Colors.transparent,
//                   shadowColor: Colors.transparent,
//                   shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(14)),
//                 ),
//                 child: Text('Got it',
//                     style: GoogleFonts.poppins(
//                         fontSize: 14,
//                         fontWeight: FontWeight.w600,
//                         color: Colors.white)),
//               ),
//             ),
//             const SizedBox(height: 8),
//           ],
//         ),
//       ),
//     );
//   }

//   Future<bool?> _showCancelDialog(EventOrder order) {
//     return showDialog<bool>(
//       context: context,
//       builder: (ctx) => AlertDialog(
//         backgroundColor: AppColors.card,
//         shape:
//             RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
//         title: Row(children: [
//           Container(
//             padding: const EdgeInsets.all(8),
//             decoration: BoxDecoration(
//                 color: Colors.red.withOpacity(0.15),
//                 borderRadius: BorderRadius.circular(12)),
//             child: const Icon(Icons.warning_rounded,
//                 color: Colors.red, size: 20),
//           ),
//           const SizedBox(width: 12),
//           Text('Cancel Booking?',
//               style: GoogleFonts.poppins(
//                   fontSize: 17,
//                   fontWeight: FontWeight.w700,
//                   color: AppColors.textPrimary)),
//         ]),
//         content: Text(
//           'Are you sure you want to cancel your ${order.eventType} booking on '
//           '${DateFormat('dd MMM yyyy').format(order.eventDate)}?',
//           style: GoogleFonts.poppins(
//               fontSize: 13, color: AppColors.textMuted),
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(ctx, false),
//             child: Text('Keep it',
//                 style: GoogleFonts.poppins(color: AppColors.textMuted)),
//           ),
//           Container(
//             decoration: BoxDecoration(
//                 color: Colors.red,
//                 borderRadius: BorderRadius.circular(10)),
//             child: TextButton(
//               onPressed: () => Navigator.pop(ctx, true),
//               child: Text('Yes, Cancel',
//                   style: GoogleFonts.poppins(
//                       color: Colors.white,
//                       fontWeight: FontWeight.w600)),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   // ==================== HELPERS ====================
//   Widget _buildLoader() {
//     return Center(
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           const CircularProgressIndicator(color: AppColors.accent),
//           const SizedBox(height: 16),
//           Text('Loading orders...',
//               style: GoogleFonts.poppins(
//                   fontSize: 13, color: AppColors.textMuted)),
//         ],
//       ),
//     );
//   }

//   Color _statusColor(String status) {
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

//   IconData _statusIcon(String status) {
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

//   String _statusLabel(String status) {
//     switch (status) {
//       case 'pending':
//         return 'Pending';
//       case 'approved':
//         return 'Approved';
//       case 'completed':
//         return 'Completed';
//       case 'cancelled':
//         return 'Cancelled';
//       case 'all':
//         return 'All';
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
import 'package:intl/intl.dart';
import 'package:whippy_bois/utlis/app_theme.dart';

enum OrderStatus { all, pending, approved, completed, cancelled }

// ============================================================
//  CURRENCY HELPER
// ============================================================
class CurrencyHelper {
  static const Map<String, _CurrencyInfo> _countryMap = {
    'pakistan': _CurrencyInfo('PKR', 'Rs.'),
    'united kingdom': _CurrencyInfo('GBP', '£'),
    'england': _CurrencyInfo('GBP', '£'),
    'scotland': _CurrencyInfo('GBP', '£'),
    'wales': _CurrencyInfo('GBP', '£'),
    ' uk': _CurrencyInfo('GBP', '£'),
    'united states': _CurrencyInfo('USD', '\$'),
    'usa': _CurrencyInfo('USD', '\$'),
    'united arab emirates': _CurrencyInfo('AED', 'AED'),
    'uae': _CurrencyInfo('AED', 'AED'),
    'dubai': _CurrencyInfo('AED', 'AED'),
    'abu dhabi': _CurrencyInfo('AED', 'AED'),
    'saudi arabia': _CurrencyInfo('SAR', 'SAR'),
    'riyadh': _CurrencyInfo('SAR', 'SAR'),
    'jeddah': _CurrencyInfo('SAR', 'SAR'),
    'india': _CurrencyInfo('INR', '₹'),
    'canada': _CurrencyInfo('CAD', 'CA\$'),
    'australia': _CurrencyInfo('AUD', 'A\$'),
    'germany': _CurrencyInfo('EUR', '€'),
    'france': _CurrencyInfo('EUR', '€'),
    'italy': _CurrencyInfo('EUR', '€'),
    'spain': _CurrencyInfo('EUR', '€'),
    'netherlands': _CurrencyInfo('EUR', '€'),
  };

  static String getSymbol(String location) {
    final lower = location.toLowerCase();
    for (final entry in _countryMap.entries) {
      if (lower.contains(entry.key.trim())) {
        return entry.value.symbol;
      }
    }
    return 'Rs.';
  }

  static String format(String location, double amount) {
    final symbol = getSymbol(location);
    final formatted = amount.toStringAsFixed(0);
    if (symbol == '£' ||
        symbol == '\$' ||
        symbol == '€' ||
        symbol == '₹' ||
        symbol == 'CA\$' ||
        symbol == 'A\$') {
      return '$symbol$formatted';
    }
    return '$symbol $formatted';
  }
}

class _CurrencyInfo {
  final String code;
  final String symbol;
  const _CurrencyInfo(this.code, this.symbol);
}

// ============================================================
//  EVENT ORDER MODEL
// ============================================================
class EventOrder {
  final String id;
  final String eventType;
  final DateTime eventDate;
  final String location;
  final int guestCount;
  final String status;
  final double? adminQuote;
  final double? estimatedPrice;
  final String? adminNotes;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String userName;
  final String userEmail;
  final String userPhone;
  final String specialRequests;
  final String quoteResponse; // 'none' | 'accepted' | 'rejected' | 'revision'
  final String? revisionNote;

  EventOrder({
    required this.id,
    required this.eventType,
    required this.eventDate,
    required this.location,
    required this.guestCount,
    required this.status,
    this.adminQuote,
    this.estimatedPrice,
    this.adminNotes,
    required this.createdAt,
    this.updatedAt,
    required this.userName,
    required this.userEmail,
    required this.userPhone,
    required this.specialRequests,
    this.quoteResponse = 'none',
    this.revisionNote,
  });

  factory EventOrder.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;

    String locationStr = '';
    if (d['location'] is Map) {
      locationStr = (d['location'] as Map)['address']?.toString() ?? '';
    } else {
      locationStr = d['location']?.toString() ?? '';
    }

    DateTime readDate(dynamic value, {DateTime? fallback}) {
      if (value is Timestamp) return value.toDate();
      return fallback ?? DateTime.now();
    }

    return EventOrder(
      id: doc.id,
      eventType: d['eventType']?.toString() ?? 'Event',
      eventDate: readDate(d['eventDate']),
      location: locationStr,
      guestCount: (d['numberOfPeople'] is num)
          ? (d['numberOfPeople'] as num).toInt()
          : int.tryParse('${d['numberOfPeople'] ?? 0}') ?? 0,
      status: (d['status'] ?? 'pending').toString().trim().toLowerCase(),
      adminQuote: d['adminQuote'] != null
          ? (d['adminQuote'] as num).toDouble()
          : null,
      estimatedPrice: d['estimatedPrice'] != null
          ? (d['estimatedPrice'] as num).toDouble()
          : null,
      adminNotes: d['adminNotes']?.toString(),
      createdAt: readDate(d['createdAt']),
      updatedAt: d['updatedAt'] != null ? readDate(d['updatedAt']) : null,
      userName: d['userName']?.toString() ?? '',
      userEmail: d['userEmail']?.toString() ?? '',
      userPhone: d['userPhone']?.toString() ?? '',
      specialRequests: d['specialRequests']?.toString() ?? '',
      quoteResponse: (d['quoteResponse'] ?? 'none')
          .toString()
          .trim()
          .toLowerCase(),
      revisionNote: d['revisionNote']?.toString(),
    );
  }

  bool matchesFilter(OrderStatus filter) {
    if (filter == OrderStatus.all) return true;
    return filter.name == status;
  }

  bool get needsQuoteDecision =>
      status == 'approved' && adminQuote != null && quoteResponse == 'none';
}

// ============================================================
//  FIREBASE SERVICE
// ============================================================
class OrdersFirebaseService {
  static final _db = FirebaseFirestore.instance;
  static final _auth = FirebaseAuth.instance;

  static Stream<List<EventOrder>> ordersStream() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream.value([]);

    return _db
        .collection('eventBookings')
        .where('userId', isEqualTo: uid)
        .snapshots()
        .map((snap) {
          final orders = <EventOrder>[];
          for (final doc in snap.docs) {
            try {
              orders.add(EventOrder.fromFirestore(doc));
            } catch (_) {
              // Skip malformed booking docs so the list still loads
            }
          }
          orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return orders;
        });
  }

  static Future<void> cancelOrder(String orderId) async {
    await _db.collection('eventBookings').doc(orderId).update({
      'status': 'cancelled',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> acceptQuote(String orderId) async {
    await _db.collection('eventBookings').doc(orderId).update({
      'quoteResponse': 'accepted',
      'status': 'completed',
      'customerRespondedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> rejectQuote(String orderId) async {
    await _db.collection('eventBookings').doc(orderId).update({
      'quoteResponse': 'rejected',
      'status': 'cancelled',
      'customerRespondedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> requestRevision(String orderId, String note) async {
    await _db.collection('eventBookings').doc(orderId).update({
      'quoteResponse': 'revision',
      'revisionNote': note,
      'status': 'pending',
      'adminQuote': null,
      'customerRespondedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}

// ============================================================
//  ORDERS SCREEN
// ============================================================
class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  OrderStatus _selectedFilter = OrderStatus.all;
  List<EventOrder> _allOrders = [];
  bool _isLoading = true;
  String? _errorMsg;
  StreamSubscription<List<EventOrder>>? _ordersSub;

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
    _listenToOrders();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _ordersSub?.cancel();
    super.dispose();
  }

  void _listenToOrders() {
    _ordersSub = OrdersFirebaseService.ordersStream().listen(
      (orders) {
        if (mounted)
          setState(() {
            _allOrders = orders;
            _isLoading = false;
            _errorMsg = null;
          });
      },
      onError: (e) {
        if (mounted)
          setState(() {
            _isLoading = false;
            _errorMsg = e.toString();
          });
      },
    );
  }

  List<EventOrder> get _filteredOrders =>
      _allOrders.where((o) => o.matchesFilter(_selectedFilter)).toList();

  int _countByStatus(OrderStatus status) {
    if (status == OrderStatus.all) return _allOrders.length;
    return _allOrders.where((o) => o.status == status.name).length;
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

  Future<void> _cancelOrder(EventOrder order) async {
    final confirm = await _showConfirmDialog(
      title: 'Cancel Booking?',
      icon: Icons.warning_rounded,
      iconColor: Colors.red,
      message:
          'Are you sure you want to cancel your ${order.eventType} booking on '
          '${DateFormat('dd MMM yyyy').format(order.eventDate)}?',
      confirmText: 'Yes, Cancel',
      confirmColor: Colors.red,
    );
    if (confirm != true) return;
    try {
      await OrdersFirebaseService.cancelOrder(order.id);
      _showSnack('Booking cancelled successfully.');
    } catch (_) {
      _showSnack('Could not cancel. Please try again.', isError: true);
    }
  }

  Future<void> _acceptQuote(EventOrder order) async {
    final confirm = await _showConfirmDialog(
      title: 'Accept Quote?',
      icon: Icons.check_circle_rounded,
      iconColor: Colors.green,
      message:
          'Do you want to accept the quote of ${CurrencyHelper.format(order.location, order.adminQuote!)}? '
          'Your booking will be confirmed.',
      confirmText: 'Yes, Accept ✅',
      confirmColor: Colors.green,
    );
    if (confirm != true) return;
    try {
      await OrdersFirebaseService.acceptQuote(order.id);
      if (mounted) Navigator.pop(context);
      _showSnack('Quote accepted! Booking confirmed! 🎉');
    } catch (_) {
      _showSnack('Something went wrong. Please try again.', isError: true);
    }
  }

  Future<void> _rejectQuote(EventOrder order) async {
    final confirm = await _showConfirmDialog(
      title: 'Reject Quote?',
      icon: Icons.cancel_rounded,
      iconColor: Colors.red,
      message:
          'Are you sure you want to reject this quote? The order will be cancelled.',
      confirmText: 'Yes, Reject ❌',
      confirmColor: Colors.red,
    );
    if (confirm != true) return;
    try {
      await OrdersFirebaseService.rejectQuote(order.id);
      if (mounted) Navigator.pop(context);
      _showSnack('Quote rejected.');
    } catch (_) {
      _showSnack('Something went wrong. Please try again.', isError: true);
    }
  }

  Future<void> _requestRevision(EventOrder order) async {
    final note = await _showRevisionDialog(order);
    if (note == null) return;
    try {
      await OrdersFirebaseService.requestRevision(order.id, note);
      if (mounted) Navigator.pop(context);
      _showSnack('Revision request sent! Admin will review it. 📝');
    } catch (_) {
      _showSnack('Something went wrong. Please try again.', isError: true);
    }
  }

  // ============================================================
  //  BUILD
  // ============================================================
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
              color: AppColors.accent.withOpacity(0.10),
              size: 320,
            ),
            _glow(
              bottom: -80,
              right: -80,
              color: AppColors.blue.withOpacity(0.08),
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
                      const SizedBox(height: 16),
                      _buildFilterButtons(),
                      const SizedBox(height: 16),
                      Expanded(
                        child: _isLoading
                            ? _buildLoader()
                            : _errorMsg != null
                            ? _buildErrorState()
                            : _filteredOrders.isEmpty
                            ? _buildEmptyState()
                            : _buildOrdersList(),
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

  // ==================== HEADER ====================
  Widget _buildHeader() {
    final pendingDecisions = _allOrders
        .where((o) => o.needsQuoteDecision)
        .length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        children: [
          if (Navigator.canPop(context)) ...[
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Icon(
                  Icons.arrow_back_rounded,
                  color: AppColors.textPrimary,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 14),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'My Orders',
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${_allOrders.length} total bookings',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (pendingDecisions > 0) ...[
            const SizedBox(width: 8),
            Flexible(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 160),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.accent, AppColors.blue],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.notifications_active_rounded,
                      color: Colors.white,
                      size: 13,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        '$pendingDecisions Quote${pendingDecisions > 1 ? 's' : ''} Pending',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ==================== FILTER BUTTONS ====================
  Widget _buildFilterButtons() {
    final filters = [
      (OrderStatus.all, 'All', Icons.grid_view_rounded),
      (OrderStatus.pending, 'Pending', Icons.hourglass_empty_rounded),
      (OrderStatus.approved, 'Approved', Icons.verified_rounded),
      (OrderStatus.completed, 'Completed', Icons.check_circle_rounded),
      (OrderStatus.cancelled, 'Cancelled', Icons.cancel_rounded),
    ];
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final (status, label, icon) = filters[i];
          final isSelected = _selectedFilter == status;
          final count = _countByStatus(status);
          return GestureDetector(
            onTap: () => setState(() => _selectedFilter = status),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                gradient: isSelected
                    ? const LinearGradient(
                        colors: [AppColors.accent, AppColors.blue],
                      )
                    : null,
                color: isSelected ? null : AppColors.card,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: isSelected ? Colors.transparent : AppColors.border,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: AppColors.accent.withOpacity(0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : [],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 14,
                    color: isSelected
                        ? Colors.white
                        : _statusColor(status.name),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: isSelected ? Colors.white : AppColors.textMuted,
                    ),
                  ),
                  if (count > 0) ...[
                    const SizedBox(width: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.white.withOpacity(0.25)
                            : _statusColor(status.name).withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$count',
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: isSelected
                              ? Colors.white
                              : _statusColor(status.name),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ==================== ORDERS LIST ====================
  Widget _buildOrdersList() {
    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      itemCount: _filteredOrders.length,
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (_, i) {
        final order = _filteredOrders[i];
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 300 + (i * 60)),
          builder: (_, v, child) => Opacity(
            opacity: v,
            child: Transform.translate(
              offset: Offset(0, 20 * (1 - v)),
              child: child,
            ),
          ),
          child: _buildOrderCard(order),
        );
      },
    );
  }

  Widget _buildOrderCard(EventOrder order) {
    final statusColor = _statusColor(order.status);
    final hasQuote = order.adminQuote != null;
    final currencyFormatted = hasQuote
        ? CurrencyHelper.format(order.location, order.adminQuote!)
        : '';

    return GestureDetector(
      onTap: () => _showOrderDetailSheet(order),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: order.needsQuoteDecision
                ? AppColors.accent.withOpacity(0.7)
                : order.status == 'approved'
                ? AppColors.accent.withOpacity(0.4)
                : AppColors.border,
            width: order.needsQuoteDecision ? 2.0 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: order.needsQuoteDecision
                  ? AppColors.accent.withOpacity(0.2)
                  : Colors.black.withOpacity(0.3),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          children: [
            // Top
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Center(
                      child: Text(
                        _eventEmoji(order.eventType),
                        style: const TextStyle(fontSize: 22),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order.eventType,
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Booked ${DateFormat('dd MMM yyyy').format(order.createdAt)}',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: statusColor.withOpacity(0.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _statusIcon(order.status),
                          size: 11,
                          color: statusColor,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _statusLabel(order.status),
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: statusColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(height: 1, color: AppColors.border),
            ),
            const SizedBox(height: 14),

            // Details
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: _detailItem(
                      Icons.calendar_today_rounded,
                      'Event Date',
                      DateFormat('dd MMM yyyy').format(order.eventDate),
                      AppColors.blue,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _detailItem(
                      Icons.people_rounded,
                      'Guests',
                      '${order.guestCount} people',
                      Colors.orange,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _detailItem(
                Icons.location_on_rounded,
                'Location',
                order.location,
                Colors.green,
              ),
            ),

            // Quote Banner
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildQuoteBannerCard(order, currencyFormatted),
            ),

            // Tap hint
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.touch_app_rounded,
                  size: 12,
                  color: order.needsQuoteDecision
                      ? AppColors.accent.withOpacity(0.8)
                      : AppColors.textMuted.withOpacity(0.5),
                ),
                const SizedBox(width: 4),
                Text(
                  order.needsQuoteDecision
                      ? 'Tap to Accept / Reject / Request Revision'
                      : 'Tap for full details',
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    fontWeight: order.needsQuoteDecision
                        ? FontWeight.w600
                        : FontWeight.normal,
                    color: order.needsQuoteDecision
                        ? AppColors.accent.withOpacity(0.8)
                        : AppColors.textMuted.withOpacity(0.5),
                  ),
                ),
              ],
            ),

            // Cancel button
            if ((order.status == 'pending' || order.status == 'approved') &&
                !order.needsQuoteDecision) ...[
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: GestureDetector(
                  onTap: () => _cancelOrder(order),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.red.withOpacity(0.3)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.cancel_rounded,
                          color: Colors.red,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Cancel Booking',
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: Colors.red,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ] else
              const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildQuoteBannerCard(EventOrder order, String currencyFormatted) {
    if (order.needsQuoteDecision) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.accent.withOpacity(0.18),
              AppColors.blue.withOpacity(0.12),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.accent.withOpacity(0.6)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.accent.withOpacity(0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.receipt_long_rounded,
                color: AppColors.accent,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Quote Received! Tap to Respond 👆',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.accent,
                    ),
                  ),
                  Text(
                    currencyFormatted,
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: AppColors.accent,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.withOpacity(0.4)),
              ),
              child: Text(
                'Action\nNeeded',
                style: GoogleFonts.poppins(
                  fontSize: 9,
                  color: Colors.orange,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      );
    }

    if (order.quoteResponse == 'accepted') {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.green.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.green.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.check_circle_rounded,
              color: Colors.green,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Booking Confirmed ✅',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.green,
                    ),
                  ),
                  if (order.adminQuote != null)
                    Text(
                      currencyFormatted,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.green,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (order.quoteResponse == 'rejected') {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.red.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.cancel_rounded, color: Colors.red, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Quote Rejected — Booking Cancelled',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: Colors.red,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (order.quoteResponse == 'revision') {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.purple.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.purple.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.rate_review_rounded,
              color: Colors.purple,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Revision Requested 📝\nWaiting for admin to update quote...',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: Colors.purple,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (order.status == 'approved' && order.adminQuote == null) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.accent.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.accent.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.verified_rounded,
              color: AppColors.accent,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Approved! 🎉',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.accent,
                    ),
                  ),
                  Text(
                    'Quote will arrive shortly...',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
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

    if (order.status == 'pending') {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.orange.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.orange.withOpacity(0.25)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.hourglass_empty_rounded,
              size: 16,
              color: Colors.orange,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Waiting for admin to send a price quote...',
                style: GoogleFonts.poppins(fontSize: 11, color: Colors.orange),
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _detailItem(IconData icon, String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.15)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontSize: 9,
                    color: AppColors.textMuted,
                  ),
                ),
                Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==================== DETAIL SHEET ====================
  void _showOrderDetailSheet(EventOrder order) {
    final statusColor = _statusColor(order.status);
    final hasQuote = order.adminQuote != null;
    final currencyFormatted = hasQuote
        ? CurrencyHelper.format(order.location, order.adminQuote!)
        : '';
    final estimatedFormatted = order.estimatedPrice != null
        ? CurrencyHelper.format(order.location, order.estimatedPrice!)
        : '';

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.88,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        builder: (_, scrollCtrl) => Container(
          decoration: BoxDecoration(
            color: const Color(0xFF0D1824),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: AppColors.border),
          ),
          child: ListView(
            controller: scrollCtrl,
            padding: const EdgeInsets.all(24),
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Header
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: Text(
                        _eventEmoji(order.eventType),
                        style: const TextStyle(fontSize: 26),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order.eventType,
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Booked ${DateFormat('dd MMM yyyy, hh:mm a').format(order.createdAt)}',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: statusColor.withOpacity(0.4)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _statusIcon(order.status),
                          size: 13,
                          color: statusColor,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _statusLabel(order.status),
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: statusColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),
              _sheetDivider('Event Details'),
              const SizedBox(height: 12),
              _sheetRow(
                Icons.calendar_today_rounded,
                'Event Date',
                DateFormat('EEEE, dd MMMM yyyy').format(order.eventDate),
                AppColors.blue,
              ),
              const SizedBox(height: 10),
              _sheetRow(
                Icons.people_rounded,
                'Guests',
                '${order.guestCount} people',
                Colors.orange,
              ),
              const SizedBox(height: 10),
              _sheetRow(
                Icons.location_on_rounded,
                'Location',
                order.location,
                Colors.green,
              ),
              if (order.specialRequests.isNotEmpty) ...[
                const SizedBox(height: 10),
                _sheetRow(
                  Icons.note_alt_rounded,
                  'Special Requests',
                  order.specialRequests,
                  Colors.purple,
                ),
              ],

              const SizedBox(height: 20),
              _sheetDivider('Customer Info'),
              const SizedBox(height: 12),
              _sheetRow(
                Icons.person_rounded,
                'Name',
                order.userName,
                AppColors.accent,
              ),
              const SizedBox(height: 10),
              _sheetRow(
                Icons.email_rounded,
                'Email',
                order.userEmail,
                AppColors.blue,
              ),
              const SizedBox(height: 10),
              _sheetRow(
                Icons.phone_rounded,
                'Phone',
                order.userPhone,
                Colors.green,
              ),

              const SizedBox(height: 20),
              _sheetDivider('Pricing & Quote'),
              const SizedBox(height: 12),

              if (order.estimatedPrice != null) ...[
                _sheetRow(
                  Icons.calculate_rounded,
                  'Estimated Price',
                  estimatedFormatted,
                  Colors.orange,
                ),
                const SizedBox(height: 12),
              ],

              // QUOTE BLOCK
              if (hasQuote) ...[
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.accent.withOpacity(0.18),
                        AppColors.blue.withOpacity(0.12),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.accent.withOpacity(0.5),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Amount
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.accent.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.receipt_long_rounded,
                              color: AppColors.accent,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Admin\'s Final Quote',
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              Text(
                                currencyFormatted,
                                style: GoogleFonts.poppins(
                                  fontSize: 30,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.accent,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                      // ✅ FIX 1 — Estimated diff Row (overflow fixed)
                      if (order.estimatedPrice != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.compare_arrows_rounded,
                                size: 14,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'Estimated: $estimatedFormatted',
                                  style: GoogleFonts.poppins(
                                    fontSize: 11,
                                    color: AppColors.textMuted,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Builder(
                                builder: (_) {
                                  final diff =
                                      order.adminQuote! - order.estimatedPrice!;
                                  final isMore = diff > 0;
                                  final diffStr = CurrencyHelper.format(
                                    order.location,
                                    diff.abs(),
                                  );
                                  return Text(
                                    '${isMore ? '+' : '-'}$diffStr',
                                    style: GoogleFonts.poppins(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: isMore
                                          ? Colors.red
                                          : Colors.green,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ],

                      // ACTION BUTTONS
                      if (order.needsQuoteDecision) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            children: [
                              Text(
                                'What would you like to do?',
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 14),

                              // Accept + Reject
                              Row(
                                children: [
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () => _rejectQuote(order),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 14,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.red.withOpacity(0.12),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          border: Border.all(
                                            color: Colors.red.withOpacity(0.4),
                                          ),
                                        ),
                                        child: Column(
                                          children: [
                                            const Icon(
                                              Icons.close_rounded,
                                              color: Colors.red,
                                              size: 22,
                                            ),
                                            const SizedBox(height: 5),
                                            Text(
                                              'Reject',
                                              style: GoogleFonts.poppins(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w700,
                                                color: Colors.red,
                                              ),
                                            ),
                                            Text(
                                              '❌ Cancel booking',
                                              style: GoogleFonts.poppins(
                                                fontSize: 9,
                                                color: Colors.red.withOpacity(
                                                  0.7,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () => _acceptQuote(order),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 14,
                                        ),
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            colors: [
                                              Colors.green,
                                              Color(0xFF00C853),
                                            ],
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.green.withOpacity(
                                                0.35,
                                              ),
                                              blurRadius: 12,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: Column(
                                          children: [
                                            const Icon(
                                              Icons.check_rounded,
                                              color: Colors.white,
                                              size: 22,
                                            ),
                                            const SizedBox(height: 5),
                                            Text(
                                              'Accept',
                                              style: GoogleFonts.poppins(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w700,
                                                color: Colors.white,
                                              ),
                                            ),
                                            Text(
                                              '✅ Confirm booking',
                                              style: GoogleFonts.poppins(
                                                fontSize: 9,
                                                color: Colors.white.withOpacity(
                                                  0.8,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 10),

                              // Revision — full width
                              GestureDetector(
                                onTap: () => _requestRevision(order),
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.purple.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.purple.withOpacity(0.4),
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          const Icon(
                                            Icons.rate_review_rounded,
                                            color: Colors.purple,
                                            size: 20,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            'Request Revision',
                                            style: GoogleFonts.poppins(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: Colors.purple,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        '📝 Ask admin to revise the quote',
                                        style: GoogleFonts.poppins(
                                          fontSize: 10,
                                          color: Colors.purple.withOpacity(0.7),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ] else if (order.quoteResponse == 'accepted') ...[
                        const SizedBox(height: 12),
                        // ✅ FIX 2 — "You accepted this quote" Row (overflow fixed)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.green.withOpacity(0.3),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.check_circle_rounded,
                                color: Colors.green,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'You accepted this quote ✅ Booking Confirmed!',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    color: Colors.green,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ] else if (order.quoteResponse == 'revision') ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.purple.withOpacity(0.10),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.purple.withOpacity(0.3),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.rate_review_rounded,
                                    color: Colors.purple,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Revision Request Sent 📝',
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      color: Colors.purple,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              if (order.revisionNote != null &&
                                  order.revisionNote!.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  'Your note: "${order.revisionNote}"',
                                  style: GoogleFonts.poppins(
                                    fontSize: 11,
                                    color: Colors.purple.withOpacity(0.8),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ] else if (order.quoteResponse == 'rejected') ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.red.withOpacity(0.10),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.red.withOpacity(0.3),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.cancel_rounded,
                                color: Colors.red,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'You rejected this quote — Booking Cancelled',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    color: Colors.red,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ] else if (order.status == 'pending') ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.orange.withOpacity(0.25)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.hourglass_empty_rounded,
                        size: 18,
                        color: Colors.orange,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Waiting for admin to send a quote...',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: Colors.orange,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Admin Note
              if (order.adminNotes != null && order.adminNotes!.isNotEmpty) ...[
                const SizedBox(height: 20),
                _sheetDivider('Admin Note'),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    order.adminNotes!,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: AppColors.textPrimary,
                      height: 1.6,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 28),
              Container(
                width: double.infinity,
                height: 50,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.accent, AppColors.blue],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'Close',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sheetDivider(String title) {
    return Row(
      children: [
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: Container(height: 1, color: AppColors.border)),
      ],
    );
  }

  Widget _sheetRow(IconData icon, String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.15)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 10),
          Expanded(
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
                Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==================== DIALOGS ====================
  Future<bool?> _showConfirmDialog({
    required String title,
    required IconData icon,
    required Color iconColor,
    required String message,
    required String confirmText,
    required Color confirmColor,
  }) {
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
                color: iconColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          message,
          style: GoogleFonts.poppins(fontSize: 13, color: AppColors.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Go Back',
              style: GoogleFonts.poppins(color: AppColors.textMuted),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: confirmColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(
                confirmText,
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

  Future<String?> _showRevisionDialog(EventOrder order) async {
    final controller = TextEditingController();
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF0D1824),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.purple.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.rate_review_rounded,
                      color: Colors.purple,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Request Revision',
                    style: GoogleFonts.poppins(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Tell the admin what you would like changed:',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.purple.withOpacity(0.4)),
                ),
                child: TextField(
                  controller: controller,
                  maxLines: 4,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: AppColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText:
                        'e.g. "Please lower the price" or "Change the package"...',
                    hintStyle: GoogleFonts.poppins(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.all(14),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(ctx, null),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Center(
                          child: Text(
                            'Cancel',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: GestureDetector(
                      onTap: () {
                        final note = controller.text.trim();
                        Navigator.pop(
                          ctx,
                          note.isEmpty ? 'Revision requested' : note,
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Colors.purple, Color(0xFF9C27B0)],
                          ),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.purple.withOpacity(0.3),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            'Send Revision 📝',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  // ==================== EMPTY / ERROR / LOADER ====================
  Widget _buildEmptyState() {
    final isFiltered = _selectedFilter != OrderStatus.all;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.card,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border),
              ),
              child: Center(
                child: Text(
                  isFiltered ? '🔍' : '📋',
                  style: const TextStyle(fontSize: 32),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              isFiltered
                  ? 'No ${_statusLabel(_selectedFilter.name)} orders'
                  : 'No orders yet',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isFiltered
                  ? 'Try selecting a different filter'
                  : 'Book an event from the home screen\nto see your orders here.',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: AppColors.textMuted,
              ),
            ),
            if (isFiltered) ...[
              const SizedBox(height: 20),
              GestureDetector(
                onTap: () => setState(() => _selectedFilter = OrderStatus.all),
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
                    'Show All Orders',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.red.withOpacity(0.3)),
              ),
              child: const Center(
                child: Icon(Icons.error_outline, color: Colors.red, size: 36),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Something went wrong',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMsg ?? 'Could not load orders',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 11,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: () {
                setState(() {
                  _isLoading = true;
                  _errorMsg = null;
                });
                _ordersSub?.cancel();
                _listenToOrders();
              },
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
                  'Try Again',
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
            'Loading orders...',
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  // ==================== HELPERS ====================
  Color _statusColor(String status) {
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

  IconData _statusIcon(String status) {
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

  String _statusLabel(String status) {
    switch (status) {
      case 'pending':
        return 'Pending';
      case 'approved':
        return 'Approved';
      case 'completed':
        return 'Completed';
      case 'cancelled':
        return 'Cancelled';
      case 'all':
        return 'All';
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