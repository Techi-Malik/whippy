// import 'dart:async';
// import 'package:flutter/material.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:intl/intl.dart';
// import 'package:whippy_bois/utlis/app_theme.dart';

// // ============================================================
// //  DRIVER NOTIFICATION MODEL
// // ============================================================
// class DriverNotification {
//   final String id;
//   final String type;      // customer | event | admin | route | payment
//   final String title;
//   final String message;
//   final bool isRead;
//   final DateTime createdAt;
//   final Map<String, dynamic> extra;

//   DriverNotification({
//     required this.id,
//     required this.type,
//     required this.title,
//     required this.message,
//     required this.isRead,
//     required this.createdAt,
//     required this.extra,
//   });

//   // ✅ Global notifications collection — driverId field se match karo
//   factory DriverNotification.fromFirestore(DocumentSnapshot doc) {
//     final d = doc.data() as Map<String, dynamic>;

//     // type detect karo — title/body se
//     String rawType = (d['type'] ?? 'general').toString().trim().toLowerCase();
//     String mappedType = rawType;

//     if (rawType == 'driver_notification' || rawType == 'general') {
//       final title = (d['title'] ?? '').toString().toLowerCase();
//       final body  = (d['body']  ?? d['message'] ?? '').toString().toLowerCase();
//       if (title.contains('customer') || body.contains('customer') || body.contains('order')) {
//         mappedType = 'customer';
//       } else if (title.contains('event') || body.contains('event') || body.contains('wedding') || body.contains('party')) {
//         mappedType = 'event';
//       } else if (title.contains('route')) {
//         mappedType = 'route';
//       } else if (title.contains('payment') || title.contains('earning')) {
//         mappedType = 'payment';
//       } else {
//         mappedType = 'admin';
//       }
//     }

//     Map<String, dynamic> extra = {};
//     if (d['bookingId']   != null) extra['bookingId']   = d['bookingId'];
//     if (d['customerId']  != null) extra['customerId']  = d['customerId'];
//     if (d['customerName']!= null) extra['customerName']= d['customerName'];
//     if (d['address']     != null) extra['address']     = d['address'];
//     if (d['eventType']   != null) extra['eventType']   = d['eventType'];
//     if (d['amount']      != null) extra['amount']      = d['amount'];
//     if (d['priority']    != null) extra['priority']    = d['priority'];
//     if (d['adminName']   != null) extra['adminName']   = d['adminName'];

//     if (!extra.containsKey('amount')) {
//       final body = d['body']?.toString() ?? d['message']?.toString() ?? '';
//       final match = RegExp(r'(?:Rs\.?|£|\$|€)\s*(\d+)').firstMatch(body);
//       if (match != null) extra['amount'] = int.tryParse(match.group(1) ?? '') ?? 0;
//     }

//     return DriverNotification(
//       id: doc.id,
//       type: mappedType,
//       title: d['title'] ?? '',
//       message: d['body'] ?? d['message'] ?? '',
//       isRead: d['read'] ?? d['isRead'] ?? false,
//       createdAt: d['createdAt'] != null
//           ? (d['createdAt'] as Timestamp).toDate()
//           : DateTime.now(),
//       extra: extra,
//     );
//   }

//   // ── Visual helpers ──
//   Color get color {
//     switch (type) {
//       case 'customer': return Colors.green;
//       case 'event':    return AppColors.accent;
//       case 'route':    return Colors.orange;
//       case 'payment':  return Colors.amber;
//       case 'admin':    return AppColors.blue;
//       default:         return AppColors.textMuted;
//     }
//   }

//   IconData get icon {
//     switch (type) {
//       case 'customer': return Icons.person_add_rounded;
//       case 'event':    return Icons.event_available_rounded;
//       case 'route':    return Icons.alt_route_rounded;
//       case 'payment':  return Icons.payments_rounded;
//       case 'admin':    return Icons.admin_panel_settings_rounded;
//       default:         return Icons.notifications_rounded;
//     }
//   }

//   String get typeLabel {
//     switch (type) {
//       case 'customer': return 'CUSTOMER';
//       case 'event':    return 'EVENT';
//       case 'route':    return 'ROUTE';
//       case 'payment':  return 'PAYMENT';
//       case 'admin':    return 'ADMIN';
//       default:         return 'ALERT';
//     }
//   }

//   String get timeAgo {
//     final diff = DateTime.now().difference(createdAt);
//     if (diff.inSeconds < 60)  return 'Just now';
//     if (diff.inMinutes < 60)  return '${diff.inMinutes} min ago';
//     if (diff.inHours < 24)    return '${diff.inHours} hr ago';
//     if (diff.inDays == 1)     return 'Yesterday';
//     if (diff.inDays < 7)      return '${diff.inDays} days ago';
//     return DateFormat('dd MMM yyyy').format(createdAt);
//   }

//   bool get isUrgent =>
//       (extra['priority']?.toString().toLowerCase() == 'high') ||
//       type == 'route';
// }

// // ============================================================
// //  FIREBASE SERVICE
// //
// //  Firestore structure:
// //    notifications/{notifId}
// //      driverId:  "abc123"   ← driver ki uid
// //      title:     "New Customer"
// //      body:      "John wants an order..."
// //      type:      "driver_notification"
// //      read:      false
// //      createdAt: Timestamp
// //
// //  ✅ driverId se directly filter karo — koi join nahi chahiye
// // ============================================================
// class DriverNotificationsService {
//   static final _db   = FirebaseFirestore.instance;
//   static final _auth = FirebaseAuth.instance;

//   static String? get _uid => _auth.currentUser?.uid;

//   static Stream<List<DriverNotification>> stream() {
//     final uid = _uid;
//     if (uid == null) return Stream.value([]);

//     return _db
//         .collection('notifications')
//         .where('driverId', isEqualTo: uid)
//         .snapshots()
//         .map((snap) {
//           final list = snap.docs
//               .map(DriverNotification.fromFirestore)
//               .toList();
//           list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
//           return list;
//         });
//   }

//   static Future<void> markRead(String notifId) async {
//     await _db
//         .collection('notifications')
//         .doc(notifId)
//         .update({'read': true});
//   }

//   static Future<void> markAllRead(List<DriverNotification> list) async {
//     final batch = _db.batch();
//     for (final n in list.where((n) => !n.isRead)) {
//       batch.update(
//         _db.collection('notifications').doc(n.id),
//         {'read': true},
//       );
//     }
//     await batch.commit();
//   }

//   static Future<void> delete(String notifId) async {
//     await _db.collection('notifications').doc(notifId).delete();
//   }
// }

// // ============================================================
// //  DRIVER NOTIFICATIONS SCREEN
// // ============================================================
// class DriverNotificationsScreen extends StatefulWidget {
//   const DriverNotificationsScreen({super.key});

//   @override
//   State<DriverNotificationsScreen> createState() =>
//       _DriverNotificationsScreenState();
// }

// class _DriverNotificationsScreenState
//     extends State<DriverNotificationsScreen>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _animController;
//   late Animation<double> _fadeAnim;
//   late Animation<Offset> _slideAnim;

//   List<DriverNotification> _all = [];
//   bool _isLoading = true;
//   String? _error;
//   StreamSubscription<List<DriverNotification>>? _sub;

//   String _filter = 'all'; // all | customer | event | admin | route | payment

//   @override
//   void initState() {
//     super.initState();
//     _animController = AnimationController(
//         vsync: this, duration: const Duration(milliseconds: 800));
//     _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
//         CurvedAnimation(parent: _animController, curve: Curves.easeOut));
//     _slideAnim =
//         Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(
//             CurvedAnimation(parent: _animController, curve: Curves.easeOut));
//     _animController.forward();
//     _listen();
//   }

//   @override
//   void dispose() {
//     _animController.dispose();
//     _sub?.cancel();
//     super.dispose();
//   }

//   void _listen() {
//     _sub = DriverNotificationsService.stream().listen(
//       (list) {
//         if (mounted) {
//           setState(() {
//             _all = list;
//             _isLoading = false;
//             _error = null;
//           });
//         }
//       },
//       onError: (e) {
//         if (mounted) setState(() { _isLoading = false; _error = e.toString(); });
//       },
//     );
//   }

//   // ── Filtered list ──
//   List<DriverNotification> get _filtered {
//     if (_filter == 'all') return _all;
//     return _all.where((n) => n.type == _filter).toList();
//   }

//   int _countByType(String type) =>
//       type == 'all' ? _all.length : _all.where((n) => n.type == type).length;

//   int get _unreadCount => _all.where((n) => !n.isRead).length;

//   Future<void> _markRead(DriverNotification n) async {
//     if (n.isRead) return;
//     await DriverNotificationsService.markRead(n.id);
//   }

//   Future<void> _markAllRead() async {
//     try {
//       await DriverNotificationsService.markAllRead(_all);
//       _showSnack('Sab notifications read ho gayi ✓');
//     } catch (_) {
//       _showSnack('Kuch masla aa gaya', isError: true);
//     }
//   }

//   void _showSnack(String msg, {bool isError = false}) {
//     if (!mounted) return;
//     ScaffoldMessenger.of(context).showSnackBar(SnackBar(
//       content: Text(msg, style: GoogleFonts.poppins(fontSize: 13)),
//       backgroundColor: isError ? Colors.red.shade700 : AppColors.accent,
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
//             _glow(top: -120, left: -120,
//                 color: AppColors.accent.withOpacity(0.12), size: 350),
//             _glow(bottom: -100, right: -100,
//                 color: AppColors.blue.withOpacity(0.08), size: 300),
//             SafeArea(
//               child: FadeTransition(
//                 opacity: _fadeAnim,
//                 child: SlideTransition(
//                   position: _slideAnim,
//                   child: Column(
//                     children: [
//                       _buildHeader(),
//                       _buildFilterChips(),
//                       const SizedBox(height: 4),
//                       Expanded(
//                         child: _isLoading
//                             ? _buildLoader()
//                             : _error != null
//                                 ? _buildError()
//                                 : _filtered.isEmpty
//                                     ? _buildEmpty()
//                                     : _buildList(),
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

//   // ── HEADER ──
//   Widget _buildHeader() {
//     return Padding(
//       padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
//       child: Row(
//         children: [
//           GestureDetector(
//             onTap: () => Navigator.pop(context),
//             child: Container(
//               width: 44, height: 44,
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
//                 Text('Notifications',
//                     style: GoogleFonts.poppins(
//                         fontSize: 20,
//                         fontWeight: FontWeight.w700,
//                         color: AppColors.textPrimary)),
//                 Text('${_all.length} total',
//                     style: GoogleFonts.poppins(
//                         fontSize: 11, color: AppColors.textMuted)),
//               ],
//             ),
//           ),
//           if (_unreadCount > 0)
//             GestureDetector(
//               onTap: _markAllRead,
//               child: Container(
//                 padding:
//                     const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
//                 decoration: BoxDecoration(
//                   gradient: const LinearGradient(
//                       colors: [AppColors.accent, AppColors.blue]),
//                   borderRadius: BorderRadius.circular(20),
//                 ),
//                 child: Row(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     const Icon(Icons.done_all_rounded,
//                         color: Colors.white, size: 13),
//                     const SizedBox(width: 5),
//                     Text('$_unreadCount new',
//                         style: GoogleFonts.poppins(
//                             fontSize: 11,
//                             color: Colors.white,
//                             fontWeight: FontWeight.w600)),
//                   ],
//                 ),
//               ),
//             ),
//         ],
//       ),
//     );
//   }

//   // ── FILTER CHIPS ──
//   Widget _buildFilterChips() {
//     final filters = [
//       ('all',     'All',      Icons.grid_view_rounded),
//       ('customer','Customers',Icons.person_rounded),
//       ('event',   'Events',   Icons.event_rounded),
//       ('route',   'Route',    Icons.alt_route_rounded),
//       ('payment', 'Payment',  Icons.payments_rounded),
//       ('admin',   'Admin',    Icons.admin_panel_settings_rounded),
//     ];

//     return SizedBox(
//       height: 42,
//       child: ListView.separated(
//         scrollDirection: Axis.horizontal,
//         padding: const EdgeInsets.symmetric(horizontal: 20),
//         itemCount: filters.length,
//         separatorBuilder: (_, __) => const SizedBox(width: 8),
//         itemBuilder: (_, i) {
//           final (key, label, icon) = filters[i];
//           final isSelected = _filter == key;
//           final count = _countByType(key);

//           return GestureDetector(
//             onTap: () => setState(() => _filter = key),
//             child: AnimatedContainer(
//               duration: const Duration(milliseconds: 200),
//               padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//               decoration: BoxDecoration(
//                 gradient: isSelected
//                     ? const LinearGradient(
//                         colors: [AppColors.accent, AppColors.blue])
//                     : null,
//                 color: isSelected ? null : AppColors.card,
//                 borderRadius: BorderRadius.circular(20),
//                 border: Border.all(
//                     color:
//                         isSelected ? Colors.transparent : AppColors.border),
//                 boxShadow: isSelected
//                     ? [
//                         BoxShadow(
//                             color: AppColors.accent.withOpacity(0.3),
//                             blurRadius: 10,
//                             offset: const Offset(0, 3))
//                       ]
//                     : [],
//               ),
//               child: Row(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   Icon(icon,
//                       size: 13,
//                       color:
//                           isSelected ? Colors.white : AppColors.textMuted),
//                   const SizedBox(width: 5),
//                   Text(label,
//                       style: GoogleFonts.poppins(
//                           fontSize: 11,
//                           fontWeight: isSelected
//                               ? FontWeight.w600
//                               : FontWeight.w400,
//                           color: isSelected
//                               ? Colors.white
//                               : AppColors.textMuted)),
//                   if (count > 0) ...[
//                     const SizedBox(width: 4),
//                     Container(
//                       padding: const EdgeInsets.symmetric(
//                           horizontal: 5, vertical: 1),
//                       decoration: BoxDecoration(
//                         color: isSelected
//                             ? Colors.white.withOpacity(0.25)
//                             : AppColors.accent.withOpacity(0.15),
//                         borderRadius: BorderRadius.circular(8),
//                       ),
//                       child: Text('$count',
//                           style: GoogleFonts.poppins(
//                               fontSize: 9,
//                               fontWeight: FontWeight.w700,
//                               color: isSelected
//                                   ? Colors.white
//                                   : AppColors.accent)),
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

//   // ── LIST ──
//   Widget _buildList() {
//     return ListView.builder(
//       physics: const BouncingScrollPhysics(),
//       padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
//       itemCount: _filtered.length,
//       itemBuilder: (_, i) {
//         final n = _filtered[i];
//         return TweenAnimationBuilder<double>(
//           tween: Tween(begin: 0, end: 1),
//           duration: Duration(milliseconds: 250 + (i * 50)),
//           builder: (_, v, child) => Opacity(
//             opacity: v,
//             child: Transform.translate(
//                 offset: Offset(0, 16 * (1 - v)), child: child),
//           ),
//           child: _buildCard(n),
//         );
//       },
//     );
//   }

//   Widget _buildCard(DriverNotification n) {
//     return Dismissible(
//       key: Key(n.id),
//       direction: DismissDirection.endToStart,
//       background: Container(
//         alignment: Alignment.centerRight,
//         margin: const EdgeInsets.only(bottom: 12),
//         padding: const EdgeInsets.only(right: 20),
//         decoration: BoxDecoration(
//           color: Colors.red.withOpacity(0.15),
//           borderRadius: BorderRadius.circular(20),
//           border: Border.all(color: Colors.red.withOpacity(0.3)),
//         ),
//         child: const Icon(Icons.delete_outline_rounded,
//             color: Colors.red, size: 22),
//       ),
//       onDismissed: (_) => DriverNotificationsService.delete(n.id),
//       child: GestureDetector(
//         onTap: () => _markRead(n),
//         child: Container(
//           margin: const EdgeInsets.only(bottom: 12),
//           decoration: BoxDecoration(
//             color: !n.isRead ? n.color.withOpacity(0.05) : AppColors.card,
//             borderRadius: BorderRadius.circular(20),
//             border: Border.all(
//               color: !n.isRead
//                   ? n.color.withOpacity(0.35)
//                   : AppColors.border,
//               width: !n.isRead ? 1.2 : 1.0,
//             ),
//             boxShadow: [
//               BoxShadow(
//                   color: !n.isRead
//                       ? n.color.withOpacity(0.1)
//                       : Colors.black.withOpacity(0.2),
//                   blurRadius: 16,
//                   offset: const Offset(0, 5)),
//             ],
//           ),
//           child: Padding(
//             padding: const EdgeInsets.all(14),
//             child: Column(
//               children: [
//                 Row(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     // Icon
//                     Container(
//                       width: 46, height: 46,
//                       decoration: BoxDecoration(
//                         gradient: LinearGradient(colors: [
//                           n.color.withOpacity(0.2),
//                           n.color.withOpacity(0.08),
//                         ]),
//                         borderRadius: BorderRadius.circular(14),
//                       ),
//                       child: Icon(n.icon, color: n.color, size: 22),
//                     ),
//                     const SizedBox(width: 12),

//                     Expanded(
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           // Title row
//                           Row(children: [
//                             Expanded(
//                               child: Text(n.title,
//                                   style: GoogleFonts.poppins(
//                                       fontSize: 14,
//                                       fontWeight: !n.isRead
//                                           ? FontWeight.w700
//                                           : FontWeight.w500,
//                                       color: AppColors.textPrimary)),
//                             ),
//                             if (!n.isRead)
//                               Container(
//                                 width: 8, height: 8,
//                                 decoration: BoxDecoration(
//                                     color: n.color,
//                                     shape: BoxShape.circle),
//                               ),
//                           ]),
//                           const SizedBox(height: 4),
//                           Text(n.message,
//                               style: GoogleFonts.poppins(
//                                   fontSize: 12, color: AppColors.textMuted),
//                               maxLines: 2,
//                               overflow: TextOverflow.ellipsis),

//                           // ── Extra details card ──
//                           if (n.extra.isNotEmpty) ...[
//                             const SizedBox(height: 8),
//                             _buildExtraCard(n),
//                           ],

//                           const SizedBox(height: 8),

//                           // Time + type tag + urgent
//                           Row(children: [
//                             Icon(Icons.access_time_rounded,
//                                 size: 11,
//                                 color: AppColors.textMuted.withOpacity(0.6)),
//                             const SizedBox(width: 4),
//                             Text(n.timeAgo,
//                                 style: GoogleFonts.poppins(
//                                     fontSize: 10,
//                                     color: AppColors.textMuted
//                                         .withOpacity(0.6))),
//                             const SizedBox(width: 10),
//                             Container(
//                               padding: const EdgeInsets.symmetric(
//                                   horizontal: 7, vertical: 2),
//                               decoration: BoxDecoration(
//                                 color: n.color.withOpacity(0.12),
//                                 borderRadius: BorderRadius.circular(8),
//                               ),
//                               child: Text(n.typeLabel,
//                                   style: GoogleFonts.poppins(
//                                       fontSize: 9,
//                                       color: n.color,
//                                       fontWeight: FontWeight.w700)),
//                             ),
//                             if (n.isUrgent) ...[
//                               const SizedBox(width: 6),
//                               Container(
//                                 padding: const EdgeInsets.symmetric(
//                                     horizontal: 6, vertical: 2),
//                                 decoration: BoxDecoration(
//                                   color: Colors.red.withOpacity(0.12),
//                                   borderRadius: BorderRadius.circular(8),
//                                 ),
//                                 child: Text('URGENT',
//                                     style: GoogleFonts.poppins(
//                                         fontSize: 8,
//                                         color: Colors.red,
//                                         fontWeight: FontWeight.w700)),
//                               ),
//                             ],
//                           ]),
//                         ],
//                       ),
//                     ),
//                   ],
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }

//   // ── Extra info based on type ──
//   Widget _buildExtraCard(DriverNotification n) {
//     switch (n.type) {
//       case 'customer':
//         return Container(
//           padding: const EdgeInsets.all(10),
//           decoration: BoxDecoration(
//             color: Colors.black.withOpacity(0.2),
//             borderRadius: BorderRadius.circular(12),
//           ),
//           child: Row(children: [
//             Container(
//               width: 30, height: 30,
//               decoration: BoxDecoration(
//                 gradient: const LinearGradient(
//                     colors: [AppColors.accent, AppColors.blue]),
//                 borderRadius: BorderRadius.circular(8),
//               ),
//               child: Center(
//                 child: Text(
//                   (n.extra['customerName']?.toString() ?? '?')
//                       .substring(0, 1)
//                       .toUpperCase(),
//                   style: const TextStyle(
//                       color: Colors.white,
//                       fontWeight: FontWeight.bold,
//                       fontSize: 14),
//                 ),
//               ),
//             ),
//             const SizedBox(width: 10),
//             Expanded(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   if (n.extra['customerName'] != null)
//                     Text(n.extra['customerName'],
//                         style: GoogleFonts.poppins(
//                             fontSize: 12,
//                             fontWeight: FontWeight.w600,
//                             color: AppColors.textPrimary)),
//                   if (n.extra['address'] != null)
//                     Text(n.extra['address'],
//                         style: GoogleFonts.poppins(
//                             fontSize: 10, color: AppColors.textMuted)),
//                 ],
//               ),
//             ),
//             Container(
//               padding:
//                   const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//               decoration: BoxDecoration(
//                 color: Colors.green.withOpacity(0.2),
//                 borderRadius: BorderRadius.circular(10),
//               ),
//               child: Text('Interested',
//                   style: GoogleFonts.poppins(
//                       fontSize: 9,
//                       color: Colors.green,
//                       fontWeight: FontWeight.w600)),
//             ),
//           ]),
//         );

//       case 'event':
//         return Container(
//           padding: const EdgeInsets.all(10),
//           decoration: BoxDecoration(
//             color: Colors.black.withOpacity(0.2),
//             borderRadius: BorderRadius.circular(12),
//           ),
//           child: Row(children: [
//             Container(
//               padding: const EdgeInsets.all(6),
//               decoration: BoxDecoration(
//                 color: AppColors.accent.withOpacity(0.2),
//                 borderRadius: BorderRadius.circular(8),
//               ),
//               child: const Icon(Icons.event_rounded,
//                   color: AppColors.accent, size: 16),
//             ),
//             const SizedBox(width: 10),
//             Expanded(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   if (n.extra['eventType'] != null)
//                     Text(n.extra['eventType'],
//                         style: GoogleFonts.poppins(
//                             fontSize: 12,
//                             fontWeight: FontWeight.w600,
//                             color: AppColors.textPrimary)),
//                   if (n.extra['amount'] != null)
//                     Text('Rs. ${n.extra['amount']}',
//                         style: GoogleFonts.poppins(
//                             fontSize: 11,
//                             fontWeight: FontWeight.w700,
//                             color: Colors.green)),
//                 ],
//               ),
//             ),
//           ]),
//         );

//       case 'payment':
//         return Container(
//           padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
//           decoration: BoxDecoration(
//             color: Colors.amber.withOpacity(0.08),
//             borderRadius: BorderRadius.circular(12),
//             border: Border.all(color: Colors.amber.withOpacity(0.2)),
//           ),
//           child: Row(children: [
//             const Icon(Icons.payments_rounded,
//                 color: Colors.amber, size: 16),
//             const SizedBox(width: 8),
//             if (n.extra['amount'] != null)
//               Text('Rs. ${n.extra['amount']}',
//                   style: GoogleFonts.poppins(
//                       fontSize: 13,
//                       fontWeight: FontWeight.w700,
//                       color: Colors.amber)),
//           ]),
//         );

//       case 'route':
//         return Container(
//           padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
//           decoration: BoxDecoration(
//             color: Colors.orange.withOpacity(0.08),
//             borderRadius: BorderRadius.circular(12),
//             border: Border.all(color: Colors.orange.withOpacity(0.2)),
//           ),
//           child: Row(children: [
//             const Icon(Icons.alt_route_rounded,
//                 color: Colors.orange, size: 16),
//             const SizedBox(width: 8),
//             Text('Route update available',
//                 style: GoogleFonts.poppins(
//                     fontSize: 11,
//                     color: Colors.orange,
//                     fontWeight: FontWeight.w500)),
//           ]),
//         );

//       case 'admin':
//         return Container(
//           padding: const EdgeInsets.all(10),
//           decoration: BoxDecoration(
//             color: Colors.black.withOpacity(0.2),
//             borderRadius: BorderRadius.circular(12),
//           ),
//           child: Row(children: [
//             Container(
//               padding: const EdgeInsets.all(6),
//               decoration: BoxDecoration(
//                 color: AppColors.blue.withOpacity(0.2),
//                 borderRadius: BorderRadius.circular(8),
//               ),
//               child: const Icon(Icons.admin_panel_settings_rounded,
//                   color: AppColors.blue, size: 16),
//             ),
//             const SizedBox(width: 10),
//             Text(
//               'From: ${n.extra['adminName'] ?? 'Admin Team'}',
//               style: GoogleFonts.poppins(
//                   fontSize: 11,
//                   fontWeight: FontWeight.w500,
//                   color: AppColors.textPrimary),
//             ),
//           ]),
//         );

//       default:
//         return const SizedBox.shrink();
//     }
//   }

//   // ── EMPTY ──
//   Widget _buildEmpty() {
//     return Center(
//       child: Padding(
//         padding: const EdgeInsets.all(40),
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Container(
//               width: 80, height: 80,
//               decoration: BoxDecoration(
//                 color: AppColors.card,
//                 shape: BoxShape.circle,
//                 border: Border.all(color: AppColors.border),
//               ),
//               child: const Icon(Icons.notifications_off_rounded,
//                   color: AppColors.textMuted, size: 36),
//             ),
//             const SizedBox(height: 20),
//             Text(
//               _filter == 'all' ? 'Koi notification nahi' : 'Is category mein kuch nahi',
//               style: GoogleFonts.poppins(
//                   fontSize: 16,
//                   fontWeight: FontWeight.w700,
//                   color: AppColors.textPrimary),
//             ),
//             const SizedBox(height: 6),
//             Text(
//               _filter == 'all'
//                   ? "Jab koi activity hogi toh yahan dikhegi"
//                   : 'Doosra filter try karo',
//               textAlign: TextAlign.center,
//               style: GoogleFonts.poppins(
//                   fontSize: 12, color: AppColors.textMuted),
//             ),
//             if (_filter != 'all') ...[
//               const SizedBox(height: 16),
//               GestureDetector(
//                 onTap: () => setState(() => _filter = 'all'),
//                 child: Container(
//                   padding: const EdgeInsets.symmetric(
//                       horizontal: 20, vertical: 10),
//                   decoration: BoxDecoration(
//                     gradient: const LinearGradient(
//                         colors: [AppColors.accent, AppColors.blue]),
//                     borderRadius: BorderRadius.circular(24),
//                   ),
//                   child: Text('Sab Dikhao',
//                       style: GoogleFonts.poppins(
//                           fontSize: 12,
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

//   // ── LOADER ──
//   Widget _buildLoader() {
//     return Center(
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           const CircularProgressIndicator(color: AppColors.accent),
//           const SizedBox(height: 14),
//           Text('Notifications load ho rahi hain...',
//               style: GoogleFonts.poppins(
//                   fontSize: 13, color: AppColors.textMuted)),
//         ],
//       ),
//     );
//   }

//   // ── ERROR ──
//   Widget _buildError() {
//     return Center(
//       child: Padding(
//         padding: const EdgeInsets.all(40),
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Container(
//               width: 70, height: 70,
//               decoration: BoxDecoration(
//                 color: Colors.red.withOpacity(0.1),
//                 shape: BoxShape.circle,
//                 border: Border.all(color: Colors.red.withOpacity(0.3)),
//               ),
//               child: const Icon(Icons.error_outline,
//                   color: Colors.red, size: 32),
//             ),
//             const SizedBox(height: 16),
//             Text('Kuch masla aa gaya',
//                 style: GoogleFonts.poppins(
//                     fontSize: 16,
//                     fontWeight: FontWeight.w700,
//                     color: AppColors.textPrimary)),
//             const SizedBox(height: 6),
//             Text(_error ?? '',
//                 textAlign: TextAlign.center,
//                 style: GoogleFonts.poppins(
//                     fontSize: 10, color: AppColors.textMuted)),
//             const SizedBox(height: 16),
//             GestureDetector(
//               onTap: () {
//                 setState(() { _isLoading = true; _error = null; });
//                 _sub?.cancel();
//                 _listen();
//               },
//               child: Container(
//                 padding: const EdgeInsets.symmetric(
//                     horizontal: 20, vertical: 10),
//                 decoration: BoxDecoration(
//                   gradient: const LinearGradient(
//                       colors: [AppColors.accent, AppColors.blue]),
//                   borderRadius: BorderRadius.circular(24),
//                 ),
//                 child: Text('Dobara Try Karo',
//                     style: GoogleFonts.poppins(
//                         fontSize: 12,
//                         color: Colors.white,
//                         fontWeight: FontWeight.w600)),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _glow({double? top, double? bottom, double? left, double? right,
//       required Color color, required double size}) {
//     return Positioned(
//       top: top, bottom: bottom, left: left, right: right,
//       child: Container(
//         width: size, height: size,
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
import 'package:whippy_bois/driver_app/main_screen.dart';
import 'package:whippy_bois/utlis/app_theme.dart';

// ============================================================
//  DRIVER NOTIFICATION MODEL
// ============================================================
class DriverNotification {
  final String id;
  final String type;      // customer | event | admin | route | payment
  final String title;
  final String message;
  final bool isRead;
  final DateTime createdAt;
  final Map<String, dynamic> extra;

  DriverNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.isRead,
    required this.createdAt,
    required this.extra,
  });

  // Global notifications collection — filter by driverId field
  factory DriverNotification.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;

    // Detect type from title/body
    String rawType = (d['type'] ?? 'general').toString().trim().toLowerCase();
    String mappedType = rawType;

    if (rawType == 'driver_notification' || rawType == 'general') {
      final title = (d['title'] ?? '').toString().toLowerCase();
      final body  = (d['body']  ?? d['message'] ?? '').toString().toLowerCase();
      if (title.contains('customer') || body.contains('customer') || body.contains('order')) {
        mappedType = 'customer';
      } else if (title.contains('event') || body.contains('event') || body.contains('wedding') || body.contains('party')) {
        mappedType = 'event';
      } else if (title.contains('route')) {
        mappedType = 'route';
      } else if (title.contains('payment') || title.contains('earning')) {
        mappedType = 'payment';
      } else {
        mappedType = 'admin';
      }
    }

    Map<String, dynamic> extra = {};
    if (d['bookingId']   != null) extra['bookingId']   = d['bookingId'];
    if (d['customerId']  != null) extra['customerId']  = d['customerId'];
    if (d['customerName']!= null) extra['customerName']= d['customerName'];
    if (d['address']     != null) extra['address']     = d['address'];
    if (d['eventType']   != null) extra['eventType']   = d['eventType'];
    if (d['amount']      != null) extra['amount']      = d['amount'];
    if (d['priority']    != null) extra['priority']    = d['priority'];
    if (d['adminName']   != null) extra['adminName']   = d['adminName'];
    extra['audience'] = d['audience'];
    extra['rawType'] = rawType;
    extra['forCustomer'] = d['forCustomer'] == true;
    extra['driverId'] = d['driverId'];

    if (!extra.containsKey('amount')) {
      final body = d['body']?.toString() ?? d['message']?.toString() ?? '';
      final match = RegExp(r'(?:Rs\.?|£|\$|€)\s*(\d+)').firstMatch(body);
      if (match != null) extra['amount'] = int.tryParse(match.group(1) ?? '') ?? 0;
    }

    return DriverNotification(
      id: doc.id,
      type: mappedType,
      title: d['title'] ?? '',
      message: d['body'] ?? d['message'] ?? '',
      isRead: d['read'] ?? d['isRead'] ?? false,
      createdAt: d['createdAt'] != null
          ? (d['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      extra: extra,
    );
  }

  // Visual helpers
  Color get color {
    switch (type) {
      case 'customer': return Colors.green;
      case 'event':    return AppColors.accent;
      case 'route':    return Colors.orange;
      case 'payment':  return Colors.amber;
      case 'admin':    return AppColors.blue;
      default:         return AppColors.textMuted;
    }
  }

  IconData get icon {
    switch (type) {
      case 'customer': return Icons.person_add_rounded;
      case 'event':    return Icons.event_available_rounded;
      case 'route':    return Icons.alt_route_rounded;
      case 'payment':  return Icons.payments_rounded;
      case 'admin':    return Icons.admin_panel_settings_rounded;
      default:         return Icons.notifications_rounded;
    }
  }

  String get typeLabel {
    switch (type) {
      case 'customer': return 'CUSTOMER';
      case 'event':    return 'EVENT';
      case 'route':    return 'ROUTE';
      case 'payment':  return 'PAYMENT';
      case 'admin':    return 'ADMIN';
      default:         return 'ALERT';
    }
  }

  String get timeAgo {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inSeconds < 60)  return 'Just now';
    if (diff.inMinutes < 60)  return '${diff.inMinutes} min ago';
    if (diff.inHours < 24)    return '${diff.inHours} hr ago';
    if (diff.inDays == 1)     return 'Yesterday';
    if (diff.inDays < 7)      return '${diff.inDays} days ago';
    return DateFormat('dd MMM yyyy').format(createdAt);
  }

  bool get isUrgent =>
      (extra['priority']?.toString().toLowerCase() == 'high') ||
      type == 'route';
}

// ============================================================
//  FIREBASE SERVICE
//
//  Firestore structure:
//    notifications/{notifId}
//      driverId:  "abc123"   ← driver's uid
//      title:     "New Customer"
//      body:      "John wants an order..."
//      type:      "driver_notification"
//      read:      false
//      createdAt: Timestamp
//
//  Filter directly by driverId — no join needed
// ============================================================
class DriverNotificationsService {
  static final _db   = FirebaseFirestore.instance;
  static final _auth = FirebaseAuth.instance;

  static String? get _uid => _auth.currentUser?.uid;

  static Stream<List<DriverNotification>> stream() {
    final uid = _uid;
    if (uid == null) return Stream.value([]);

    return _db
        .collection('notifications')
        .where('driverId', isEqualTo: uid)
        .snapshots()
        .map((snap) {
          final list = snap.docs
              .map(DriverNotification.fromFirestore)
              .where((n) {
                final audience = n.extra['audience']?.toString();
                final rawType = n.extra['rawType']?.toString();
                if (audience == 'customer') return false;
                if (rawType == 'driver_coming') return false;
                if (n.extra['forCustomer'] == true) return false;
                return true;
              })
              .toList();
          list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return list;
        });
  }

  static Future<void> markRead(String notifId) async {
    await _db
        .collection('notifications')
        .doc(notifId)
        .update({'read': true});
  }

  static Future<void> markAllRead(List<DriverNotification> list) async {
    final batch = _db.batch();
    for (final n in list.where((n) => !n.isRead)) {
      batch.update(
        _db.collection('notifications').doc(n.id),
        {'read': true},
      );
    }
    await batch.commit();
  }

  static Future<void> delete(String notifId) async {
    await _db.collection('notifications').doc(notifId).delete();
  }
}

// ============================================================
//  DRIVER NOTIFICATIONS SCREEN
// ============================================================
class DriverNotificationsScreen extends StatefulWidget {
  const DriverNotificationsScreen({super.key});

  @override
  State<DriverNotificationsScreen> createState() =>
      _DriverNotificationsScreenState();
}

class _DriverNotificationsScreenState
    extends State<DriverNotificationsScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  List<DriverNotification> _all = [];
  bool _isLoading = true;
  String? _error;
  StreamSubscription<List<DriverNotification>>? _sub;

  String _filter = 'all'; // all | customer | event | admin | route | payment

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));
    _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _slideAnim =
        Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(
            CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
    _listen();
  }

  @override
  void dispose() {
    _animController.dispose();
    _sub?.cancel();
    super.dispose();
  }

  void _listen() {
    _sub = DriverNotificationsService.stream().listen(
      (list) {
        if (mounted) {
          setState(() {
            _all = list;
            _isLoading = false;
            _error = null;
          });
        }
      },
      onError: (e) {
        if (mounted) setState(() { _isLoading = false; _error = e.toString(); });
      },
    );
  }

  // Filtered list
  List<DriverNotification> get _filtered {
    if (_filter == 'all') return _all;
    return _all.where((n) => n.type == _filter).toList();
  }

  int _countByType(String type) =>
      type == 'all' ? _all.length : _all.where((n) => n.type == type).length;

  int get _unreadCount => _all.where((n) => !n.isRead).length;

  Future<void> _markRead(DriverNotification n) async {
    if (n.isRead) return;
    await DriverNotificationsService.markRead(n.id);
  }

  Future<void> _markAllRead() async {
    try {
      await DriverNotificationsService.markAllRead(_all);
      _showSnack('All notifications marked as read ✓');
    } catch (_) {
      _showSnack('Something went wrong', isError: true);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.poppins(fontSize: 13)),
      backgroundColor: isError ? Colors.red.shade700 : AppColors.accent,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    ));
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
            _glow(top: -120, left: -120,
                color: AppColors.accent.withValues(alpha: 0.12), size: 350),
            _glow(bottom: -100, right: -100,
                color: AppColors.blue.withValues(alpha: 0.08), size: 300),
            SafeArea(
              child: FadeTransition(
                opacity: _fadeAnim,
                child: SlideTransition(
                  position: _slideAnim,
                  child: Column(
                    children: [
                      _buildHeader(),
                      _buildFilterChips(),
                      const SizedBox(height: 4),
                      Expanded(
                        child: _isLoading
                            ? _buildLoader()
                            : _error != null
                                ? _buildError()
                                : _filtered.isEmpty
                                    ? _buildEmpty()
                                    : _buildList(),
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

  // HEADER
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => DriverMainScreen.goToTab(context, 0),
            child: Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(Icons.arrow_back_rounded,
                  color: AppColors.textPrimary, size: 22),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Notifications',
                    style: GoogleFonts.poppins(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary)),
                Text('${_all.length} total',
                    style: GoogleFonts.poppins(
                        fontSize: 11, color: AppColors.textMuted)),
              ],
            ),
          ),
          if (_unreadCount > 0)
            GestureDetector(
              onTap: _markAllRead,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [AppColors.accent, AppColors.blue]),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.done_all_rounded,
                        color: Colors.white, size: 13),
                    const SizedBox(width: 5),
                    Text('$_unreadCount new',
                        style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: Colors.white,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // FILTER CHIPS
  Widget _buildFilterChips() {
    final filters = [
      ('all',     'All',      Icons.grid_view_rounded),
      ('customer','Customers',Icons.person_rounded),
      ('event',   'Events',   Icons.event_rounded),
      ('route',   'Route',    Icons.alt_route_rounded),
      ('payment', 'Payment',  Icons.payments_rounded),
      ('admin',   'Admin',    Icons.admin_panel_settings_rounded),
    ];

    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final (key, label, icon) = filters[i];
          final isSelected = _filter == key;
          final count = _countByType(key);

          return GestureDetector(
            onTap: () => setState(() => _filter = key),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                gradient: isSelected
                    ? const LinearGradient(
                        colors: [AppColors.accent, AppColors.blue])
                    : null,
                color: isSelected ? null : AppColors.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color:
                        isSelected ? Colors.transparent : AppColors.border),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                            color: AppColors.accent.withValues(alpha: 0.3),
                            blurRadius: 10,
                            offset: const Offset(0, 3))
                      ]
                    : [],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon,
                      size: 13,
                      color:
                          isSelected ? Colors.white : AppColors.textMuted),
                  const SizedBox(width: 5),
                  Text(label,
                      style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: isSelected
                              ? Colors.white
                              : AppColors.textMuted)),
                  if (count > 0) ...[
                    const SizedBox(width: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.white.withValues(alpha: 0.25)
                            : AppColors.accent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text('$count',
                          style: GoogleFonts.poppins(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: isSelected
                                  ? Colors.white
                                  : AppColors.accent)),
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

  // LIST
  Widget _buildList() {
    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      itemCount: _filtered.length,
      itemBuilder: (_, i) {
        final n = _filtered[i];
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 250 + (i * 50)),
          builder: (_, v, child) => Opacity(
            opacity: v,
            child: Transform.translate(
                offset: Offset(0, 16 * (1 - v)), child: child),
          ),
          child: _buildCard(n),
        );
      },
    );
  }

  Widget _buildCard(DriverNotification n) {
    return Dismissible(
      key: Key(n.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
        ),
        child: const Icon(Icons.delete_outline_rounded,
            color: Colors.red, size: 22),
      ),
      onDismissed: (_) => DriverNotificationsService.delete(n.id),
      child: GestureDetector(
        onTap: () => _markRead(n),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: !n.isRead ? n.color.withValues(alpha: 0.05) : AppColors.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: !n.isRead
                  ? n.color.withValues(alpha: 0.35)
                  : AppColors.border,
              width: !n.isRead ? 1.2 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                  color: !n.isRead
                      ? n.color.withValues(alpha: 0.1)
                      : Colors.black.withValues(alpha: 0.2),
                  blurRadius: 16,
                  offset: const Offset(0, 5)),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Icon
                    Container(
                      width: 46, height: 46,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [
                          n.color.withValues(alpha: 0.2),
                          n.color.withValues(alpha: 0.08),
                        ]),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(n.icon, color: n.color, size: 22),
                    ),
                    const SizedBox(width: 12),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Title row
                          Row(children: [
                            Expanded(
                              child: Text(n.title,
                                  style: GoogleFonts.poppins(
                                      fontSize: 14,
                                      fontWeight: !n.isRead
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: AppColors.textPrimary)),
                            ),
                            if (!n.isRead)
                              Container(
                                width: 8, height: 8,
                                decoration: BoxDecoration(
                                    color: n.color,
                                    shape: BoxShape.circle),
                              ),
                          ]),
                          const SizedBox(height: 4),
                          Text(n.message,
                              style: GoogleFonts.poppins(
                                  fontSize: 12, color: AppColors.textMuted),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis),

                          // Extra details card
                          if (n.extra.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            _buildExtraCard(n),
                          ],

                          const SizedBox(height: 8),

                          // Time + type tag + urgent
                          Row(children: [
                            Icon(Icons.access_time_rounded,
                                size: 11,
                                color: AppColors.textMuted.withValues(alpha: 0.6)),
                            const SizedBox(width: 4),
                            Text(n.timeAgo,
                                style: GoogleFonts.poppins(
                                    fontSize: 10,
                                    color: AppColors.textMuted
                                        .withValues(alpha: 0.6))),
                            const SizedBox(width: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: n.color.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(n.typeLabel,
                                  style: GoogleFonts.poppins(
                                      fontSize: 9,
                                      color: n.color,
                                      fontWeight: FontWeight.w700)),
                            ),
                            if (n.isUrgent) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.red.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text('URGENT',
                                    style: GoogleFonts.poppins(
                                        fontSize: 8,
                                        color: Colors.red,
                                        fontWeight: FontWeight.w700)),
                              ),
                            ],
                          ]),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Extra info based on type
  Widget _buildExtraCard(DriverNotification n) {
    switch (n.type) {
      case 'customer':
        return Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(children: [
            Container(
              width: 30, height: 30,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [AppColors.accent, AppColors.blue]),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Text(
                  (n.extra['customerName']?.toString() ?? '?')
                      .substring(0, 1)
                      .toUpperCase(),
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (n.extra['customerName'] != null)
                    Text(n.extra['customerName'],
                        style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary)),
                  if (n.extra['address'] != null)
                    Text(n.extra['address'],
                        style: GoogleFonts.poppins(
                            fontSize: 10, color: AppColors.textMuted)),
                ],
              ),
            ),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('Interested',
                  style: GoogleFonts.poppins(
                      fontSize: 9,
                      color: Colors.green,
                      fontWeight: FontWeight.w600)),
            ),
          ]),
        );

      case 'event':
        return Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.event_rounded,
                  color: AppColors.accent, size: 16),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (n.extra['eventType'] != null)
                    Text(n.extra['eventType'],
                        style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary)),
                  if (n.extra['amount'] != null)
                    Text('£${n.extra['amount']}',
                        style: GoogleFonts.poppins(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.green)),
                ],
              ),
            ),
          ]),
        );

      case 'payment':
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.amber.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.amber.withValues(alpha: 0.2)),
          ),
          child: Row(children: [
            const Icon(Icons.payments_rounded,
                color: Colors.amber, size: 16),
            const SizedBox(width: 8),
            if (n.extra['amount'] != null)
              Text('£${n.extra['amount']}',
                  style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.amber)),
          ]),
        );

      case 'route':
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.orange.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.orange.withValues(alpha: 0.2)),
          ),
          child: Row(children: [
            const Icon(Icons.alt_route_rounded,
                color: Colors.orange, size: 16),
            const SizedBox(width: 8),
            Text('Route update available',
                style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: Colors.orange,
                    fontWeight: FontWeight.w500)),
          ]),
        );

      case 'admin':
        return Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.blue.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.admin_panel_settings_rounded,
                  color: AppColors.blue, size: 16),
            ),
            const SizedBox(width: 10),
            Text(
              'From: ${n.extra['adminName'] ?? 'Admin Team'}',
              style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary),
            ),
          ]),
        );

      default:
        return const SizedBox.shrink();
    }
  }

  // EMPTY STATE
  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                color: AppColors.card,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(Icons.notifications_off_rounded,
                  color: AppColors.textMuted, size: 36),
            ),
            const SizedBox(height: 20),
            Text(
              _filter == 'all' ? 'No notifications' : 'Nothing in this category',
              style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary),
            ),
            const SizedBox(height: 6),
            Text(
              _filter == 'all'
                  ? "You'll see notifications here when there is activity"
                  : 'Try a different filter',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                  fontSize: 12, color: AppColors.textMuted),
            ),
            if (_filter != 'all') ...[
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () => setState(() => _filter = 'all'),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [AppColors.accent, AppColors.blue]),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Text('Show All',
                      style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.white,
                          fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // LOADER
  Widget _buildLoader() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: AppColors.accent),
          const SizedBox(height: 14),
          Text('Loading notifications...',
              style: GoogleFonts.poppins(
                  fontSize: 13, color: AppColors.textMuted)),
        ],
      ),
    );
  }

  // ERROR
  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 70, height: 70,
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
              ),
              child: const Icon(Icons.error_outline,
                  color: Colors.red, size: 32),
            ),
            const SizedBox(height: 16),
            Text('Something went wrong',
                style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary)),
            const SizedBox(height: 6),
            Text(_error ?? '',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                    fontSize: 10, color: AppColors.textMuted)),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: () {
                setState(() { _isLoading = true; _error = null; });
                _sub?.cancel();
                _listen();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [AppColors.accent, AppColors.blue]),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Text('Try Again',
                    style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.white,
                        fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _glow({double? top, double? bottom, double? left, double? right,
      required Color color, required double size}) {
    return Positioned(
      top: top, bottom: bottom, left: left, right: right,
      child: Container(
        width: size, height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, Colors.transparent]),
        ),
      ),
    );
  }
}