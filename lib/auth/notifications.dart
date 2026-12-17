// import 'dart:async';
// import 'package:flutter/material.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:intl/intl.dart';
// import 'package:whippy_bois/utlis/app_theme.dart';

// // ============================================================
// //  NOTIFICATION MODEL
// // ============================================================
// class AppNotification {
//   final String id;
//   final String type;
//   final String title;
//   final String message;
//   final bool isRead;
//   final DateTime createdAt;
//   final Map<String, dynamic> extra; // orderId, driverName etc

//   AppNotification({
//     required this.id,
//     required this.type,
//     required this.title,
//     required this.message,
//     required this.isRead,
//     required this.createdAt,
//     required this.extra,
//   });

//   factory AppNotification.fromFirestore(DocumentSnapshot doc) {
//     final d = doc.data() as Map<String, dynamic>;
//     return AppNotification(
//       id: doc.id,
//       type: (d['type'] ?? 'general').toString().trim().toLowerCase(),
//       title: d['title'] ?? '',
//       message: d['message'] ?? '',
//       isRead: d['isRead'] ?? false,
//       createdAt: d['createdAt'] != null
//           ? (d['createdAt'] as Timestamp).toDate()
//           : DateTime.now(),
//       extra: Map<String, dynamic>.from(d['extra'] ?? {}),
//     );
//   }

//   // ✅ Global notifications collection ke liye
//   // Admin ke fields: title, body, type, read, bookingId, createdAt
//   factory AppNotification.fromGlobalFirestore(DocumentSnapshot doc) {
//     final d = doc.data() as Map<String, dynamic>;

//     // type mapping — admin ka "booking_update" → proper type
//     String rawType = (d['type'] ?? 'general').toString().trim().toLowerCase();
//     String mappedType = rawType;

//     if (rawType == 'booking_update') {
//       final title = (d['title'] ?? '').toString().toLowerCase();
//       if (title.contains('quote')) {
//         mappedType = 'quote_received';
//       } else if (title.contains('approved') || title.contains('approve')) {
//         mappedType = 'booking_approved';
//       } else if (title.contains('reject') || title.contains('cancel')) {
//         mappedType = 'booking_cancelled';
//       }
//     }

//     // Amount nikalo body se
//     final body = d['body']?.toString() ?? '';
//     Map<String, dynamic> extra = {};
//     if (d['bookingId'] != null) extra['bookingId'] = d['bookingId'];

//     final amountMatch = RegExp(r'(?:Rs\.?|£|\$|€)\s*(\d+)').firstMatch(body);
//     if (amountMatch != null) {
//       extra['amount'] = int.tryParse(amountMatch.group(1) ?? '') ?? 0;
//     }

//     return AppNotification(
//       id: doc.id,
//       type: mappedType,
//       title: d['title'] ?? '',
//       // Admin ne 'body' save kiya hai, 'message' nahi
//       message: d['body'] ?? d['message'] ?? '',
//       // Admin ne 'read' save kiya hai, 'isRead' nahi
//       isRead: d['read'] ?? d['isRead'] ?? false,
//       createdAt: d['createdAt'] != null
//           ? (d['createdAt'] as Timestamp).toDate()
//           : DateTime.now(),
//       extra: extra,
//     );
//   }

//   // ─── Notification types ka config ───
//   Color get color {
//     switch (type) {
//       case 'driver_accepted':   return AppColors.accent;
//       case 'driver_coming':     return AppColors.accent;
//       case 'driver_arrived':    return Colors.orange;
//       case 'driver_outside':    return Colors.orange;
//       case 'booking_approved':  return Colors.green;
//       case 'quote_received':    return Colors.green;
//       case 'booking_cancelled': return Colors.red;
//       case 'booking_completed': return Colors.tealAccent;
//       case 'payment':           return Colors.amber;
//       default:                  return AppColors.blue;
//     }
//   }

//   IconData get icon {
//     switch (type) {
//       case 'driver_accepted':   return Icons.how_to_reg_rounded;
//       case 'driver_coming':     return Icons.local_shipping_rounded;
//       case 'driver_arrived':    return Icons.location_on_rounded;
//       case 'driver_outside':    return Icons.person_pin_circle_rounded;
//       case 'booking_approved':  return Icons.verified_rounded;
//       case 'quote_received':    return Icons.receipt_long_rounded;
//       case 'booking_cancelled': return Icons.cancel_rounded;
//       case 'booking_completed': return Icons.check_circle_rounded;
//       case 'payment':           return Icons.payments_rounded;
//       default:                  return Icons.notifications_rounded;
//     }
//   }

//   String get typeLabel {
//     switch (type) {
//       case 'driver_accepted':   return 'DRIVER';
//       case 'driver_coming':     return 'ON WAY';
//       case 'driver_arrived':    return 'ARRIVED';
//       case 'driver_outside':    return 'OUTSIDE';
//       case 'booking_approved':  return 'APPROVED';
//       case 'quote_received':    return 'QUOTE';
//       case 'booking_cancelled': return 'CANCELLED';
//       case 'booking_completed': return 'DONE';
//       case 'payment':           return 'PAYMENT';
//       default:                  return 'ALERT';
//     }
//   }

//   String get timeAgo {
//     final diff = DateTime.now().difference(createdAt);
//     if (diff.inSeconds < 60)   return 'Just now';
//     if (diff.inMinutes < 60)   return '${diff.inMinutes} min ago';
//     if (diff.inHours < 24)     return '${diff.inHours} hr ago';
//     if (diff.inDays < 7)       return '${diff.inDays} days ago';
//     return DateFormat('dd MMM yyyy').format(createdAt);
//   }
// }

// // ============================================================
// //  FIREBASE SERVICE
// //
// //  Firestore structure (jo already exist karta hai):
// //    notifications/{notifId}
// //      bookingId: "lCVHiuOgnFGOQJV5kOpS"
// //      title:     "Quote Received!"
// //      body:      "Admin has sent you a quote of Rs. 9000..."
// //      type:      "booking_update"
// //      read:      false
// //      forCustomer: true
// //      createdAt: Timestamp
// //
// //  Flow:
// //    1. Current user ki saari eventBookings fetch karo → bookingIds list
// //    2. notifications collection mein woh bookingIds match karo
// //    3. Sirf us user ki notifications dikhao
// // ============================================================
// class NotificationsService {
//   static final _db   = FirebaseFirestore.instance;
//   static final _auth = FirebaseAuth.instance;

//   static String? get _uid => _auth.currentUser?.uid;

//   // ─── Step 1: User ki booking IDs fetch karo ───
//   static Future<List<String>> _getUserBookingIds(String uid) async {
//     final snap = await _db
//         .collection('eventBookings')
//         .where('userId', isEqualTo: uid)
//         .get();
//     return snap.docs.map((d) => d.id).toList();
//   }

//   // ─── Real-time stream ───
//   // Firestore 'in' query max 30 items support karti hai
//   // Agar zyada bookings hoon toh batches mein fetch karo
//   static Stream<List<AppNotification>> stream() {
//     final uid = _uid;
//     if (uid == null) return Stream.value([]);

//     // StreamController se dynamic stream banate hain
//     // kyunki pehle bookingIds async fetch karni hain
//     final controller = StreamController<List<AppNotification>>();

//     _setupStream(uid, controller);

//     return controller.stream;
//   }

//   static Future<void> _setupStream(
//     String uid,
//     StreamController<List<AppNotification>> controller,
//   ) async {
//     try {
//       // Step 1: User ki booking IDs lo
//       final bookingIds = await _getUserBookingIds(uid);

//       if (bookingIds.isEmpty) {
//         controller.add([]);
//         return;
//       }

//       // Step 2: Firestore 'in' max 30 — pehle 30 lo
//       final batch = bookingIds.take(30).toList();

//       // Step 3: notifications collection mein listen karo
//       _db
//           .collection('notifications')
//           .where('bookingId', whereIn: batch)
//           .snapshots()
//           .listen(
//         (snap) {
//           final list = snap.docs
//               .map((doc) => AppNotification.fromGlobalFirestore(doc))
//               .toList();
//           list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
//           if (!controller.isClosed) controller.add(list);
//         },
//         onError: (e) {
//           if (!controller.isClosed) controller.addError(e);
//         },
//       );
//     } catch (e) {
//       if (!controller.isClosed) controller.addError(e);
//     }
//   }

//   /// Mark single notification as read
//   /// Global collection mein 'read' field update karo
//   static Future<void> markRead(String notifId) async {
//     await _db
//         .collection('notifications')
//         .doc(notifId)
//         .update({'read': true});
//   }

//   /// Mark all as read
//   static Future<void> markAllRead(List<AppNotification> list) async {
//     final batch = _db.batch();
//     for (final n in list.where((n) => !n.isRead)) {
//       batch.update(
//         _db.collection('notifications').doc(n.id),
//         {'read': true},
//       );
//     }
//     await batch.commit();
//   }

//   /// Delete a notification
//   static Future<void> delete(String notifId) async {
//     await _db.collection('notifications').doc(notifId).delete();
//   }
// }

// // ============================================================
// //  NOTIFICATIONS SCREEN
// // ============================================================
// class NotificationsScreen extends StatefulWidget {
//   const NotificationsScreen({super.key});

//   @override
//   State<NotificationsScreen> createState() => _NotificationsScreenState();
// }

// class _NotificationsScreenState extends State<NotificationsScreen>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _animController;
//   late Animation<double> _fadeAnim;
//   late Animation<Offset> _slideAnim;

//   List<AppNotification> _all = [];
//   bool _isLoading = true;
//   String? _error;
//   StreamSubscription<List<AppNotification>>? _sub;

//   // Filter
//   String _filter = 'all'; // all | unread | driver | booking | quote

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
//     _sub = NotificationsService.stream().listen(
//       (list) {
//         if (mounted) setState(() { _all = list; _isLoading = false; _error = null; });
//       },
//       onError: (e) {
//         if (mounted) setState(() { _isLoading = false; _error = e.toString(); });
//       },
//     );
//   }

//   List<AppNotification> get _filtered {
//     switch (_filter) {
//       case 'unread':  return _all.where((n) => !n.isRead).toList();
//       case 'driver':  return _all.where((n) => n.type.contains('driver')).toList();
//       case 'booking': return _all.where((n) =>
//           n.type.contains('booking') || n.type == 'quote_received').toList();
//       default:        return _all;
//     }
//   }

//   int get _unreadCount => _all.where((n) => !n.isRead).length;

//   Future<void> _markRead(AppNotification n) async {
//     if (n.isRead) return;
//     await NotificationsService.markRead(n.id);
//   }

//   Future<void> _markAllRead() async {
//     try {
//       await NotificationsService.markAllRead(_all);
//       _showSnack('Sab notifications read ho gayi ✓');
//     } catch (_) {
//       _showSnack('Kuch masla aa gaya', isError: true);
//     }
//   }

//   Future<void> _deleteNotif(AppNotification n) async {
//     await NotificationsService.delete(n.id);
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
//                       const SizedBox(height: 16),
//                       _buildStatsRow(),
//                       const SizedBox(height: 12),
//                       _buildFilterChips(),
//                       const SizedBox(height: 12),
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
//       padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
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
//           // Mark all read button
//           if (_unreadCount > 0)
//             GestureDetector(
//               onTap: _markAllRead,
//               child: Container(
//                 padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
//                 decoration: BoxDecoration(
//                   gradient: const LinearGradient(
//                       colors: [AppColors.accent, AppColors.blue]),
//                   borderRadius: BorderRadius.circular(20),
//                 ),
//                 child: Row(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     const Icon(Icons.done_all_rounded,
//                         color: Colors.white, size: 14),
//                     const SizedBox(width: 5),
//                     Text('Sab Read',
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

//   // ── STATS ──
//   Widget _buildStatsRow() {
//     return Padding(
//       padding: const EdgeInsets.symmetric(horizontal: 20),
//       child: Row(
//         children: [
//           // Unread badge
//           Container(
//             padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
//             decoration: BoxDecoration(
//               color: _unreadCount > 0
//                   ? AppColors.accent.withOpacity(0.12)
//                   : AppColors.card,
//               borderRadius: BorderRadius.circular(30),
//               border: Border.all(
//                   color: _unreadCount > 0
//                       ? AppColors.accent.withOpacity(0.4)
//                       : AppColors.border),
//             ),
//             child: Row(
//               children: [
//                 Container(
//                   width: 8, height: 8,
//                   decoration: BoxDecoration(
//                     color: _unreadCount > 0 ? AppColors.accent : Colors.grey,
//                     shape: BoxShape.circle,
//                   ),
//                 ),
//                 const SizedBox(width: 8),
//                 Text(
//                   _unreadCount > 0
//                       ? '$_unreadCount unread'
//                       : 'All read ✓',
//                   style: GoogleFonts.poppins(
//                       fontSize: 12,
//                       color: _unreadCount > 0
//                           ? AppColors.accent
//                           : AppColors.textMuted,
//                       fontWeight: FontWeight.w600),
//                 ),
//               ],
//             ),
//           ),
//           const Spacer(),
//           // Total count
//           Text(
//             '${_all.length} notifications',
//             style: GoogleFonts.poppins(
//                 fontSize: 11, color: AppColors.textMuted),
//           ),
//         ],
//       ),
//     );
//   }

//   // ── FILTER CHIPS ──
//   Widget _buildFilterChips() {
//     final filters = [
//       ('all', 'All', Icons.grid_view_rounded),
//       ('unread', 'Unread', Icons.circle_notifications_rounded),
//       ('driver', 'Driver', Icons.local_shipping_rounded),
//       ('booking', 'Bookings', Icons.event_rounded),
//     ];

//     return SizedBox(
//       height: 38,
//       child: ListView.separated(
//         scrollDirection: Axis.horizontal,
//         padding: const EdgeInsets.symmetric(horizontal: 20),
//         itemCount: filters.length,
//         separatorBuilder: (_, __) => const SizedBox(width: 8),
//         itemBuilder: (_, i) {
//           final (key, label, icon) = filters[i];
//           final isSelected = _filter == key;
//           final count = key == 'all'
//               ? _all.length
//               : key == 'unread'
//                   ? _unreadCount
//                   : key == 'driver'
//                       ? _all.where((n) => n.type.contains('driver')).length
//                       : _all
//                           .where((n) =>
//                               n.type.contains('booking') ||
//                               n.type == 'quote_received')
//                           .length;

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
//                       color: isSelected ? Colors.white : AppColors.textMuted),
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

//   // ── NOTIFICATIONS LIST ──
//   Widget _buildList() {
//     return ListView.builder(
//       physics: const BouncingScrollPhysics(),
//       padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
//       itemCount: _filtered.length,
//       itemBuilder: (_, i) {
//         final n = _filtered[i];
//         return TweenAnimationBuilder<double>(
//           tween: Tween(begin: 0, end: 1),
//           duration: Duration(milliseconds: 250 + (i * 50)),
//           builder: (_, v, child) => Opacity(
//             opacity: v,
//             child:
//                 Transform.translate(offset: Offset(0, 16 * (1 - v)), child: child),
//           ),
//           child: _buildNotifCard(n),
//         );
//       },
//     );
//   }

//   Widget _buildNotifCard(AppNotification n) {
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
//       onDismissed: (_) => _deleteNotif(n),
//       child: GestureDetector(
//         onTap: () => _markRead(n),
//         child: Container(
//           margin: const EdgeInsets.only(bottom: 12),
//           decoration: BoxDecoration(
//             color: !n.isRead
//                 ? n.color.withOpacity(0.05)
//                 : AppColors.card,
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
//             child: Row(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 // Icon
//                 Container(
//                   width: 46,
//                   height: 46,
//                   decoration: BoxDecoration(
//                     gradient: LinearGradient(colors: [
//                       n.color.withOpacity(0.2),
//                       n.color.withOpacity(0.08),
//                     ]),
//                     borderRadius: BorderRadius.circular(14),
//                   ),
//                   child: Icon(n.icon, color: n.color, size: 22),
//                 ),
//                 const SizedBox(width: 12),

//                 // Content
//                 Expanded(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Row(children: [
//                         Expanded(
//                           child: Text(n.title,
//                               style: GoogleFonts.poppins(
//                                   fontSize: 14,
//                                   fontWeight: !n.isRead
//                                       ? FontWeight.w700
//                                       : FontWeight.w500,
//                                   color: AppColors.textPrimary)),
//                         ),
//                         // Unread dot
//                         if (!n.isRead)
//                           Container(
//                             width: 8,
//                             height: 8,
//                             decoration: BoxDecoration(
//                               color: n.color,
//                               shape: BoxShape.circle,
//                             ),
//                           ),
//                       ]),
//                       const SizedBox(height: 4),
//                       Text(n.message,
//                           style: GoogleFonts.poppins(
//                               fontSize: 12, color: AppColors.textMuted),
//                           maxLines: 2,
//                           overflow: TextOverflow.ellipsis),

//                       // ── Extra info (quote amount, driver name etc) ──
//                       if (n.extra.isNotEmpty) ...[
//                         const SizedBox(height: 8),
//                         _buildExtraInfo(n),
//                       ],

//                       const SizedBox(height: 8),
//                       Row(children: [
//                         Icon(Icons.access_time_rounded,
//                             size: 11,
//                             color: AppColors.textMuted.withOpacity(0.6)),
//                         const SizedBox(width: 4),
//                         Text(n.timeAgo,
//                             style: GoogleFonts.poppins(
//                                 fontSize: 10,
//                                 color:
//                                     AppColors.textMuted.withOpacity(0.6))),
//                         const SizedBox(width: 10),
//                         Container(
//                           padding: const EdgeInsets.symmetric(
//                               horizontal: 7, vertical: 2),
//                           decoration: BoxDecoration(
//                             color: n.color.withOpacity(0.12),
//                             borderRadius: BorderRadius.circular(8),
//                           ),
//                           child: Text(n.typeLabel,
//                               style: GoogleFonts.poppins(
//                                   fontSize: 9,
//                                   color: n.color,
//                                   fontWeight: FontWeight.w700)),
//                         ),
//                       ]),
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

//   /// Extra info box — quote amount, driver name etc dikhao
//   Widget _buildExtraInfo(AppNotification n) {
//     final extra = n.extra;

//     // Quote amount
//     if (extra.containsKey('amount') || extra.containsKey('quote')) {
//       final amount = extra['amount'] ?? extra['quote'];
//       return Container(
//         padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
//         decoration: BoxDecoration(
//           color: Colors.green.withOpacity(0.08),
//           borderRadius: BorderRadius.circular(10),
//           border: Border.all(color: Colors.green.withOpacity(0.2)),
//         ),
//         child: Row(children: [
//           const Icon(Icons.receipt_long_rounded,
//               size: 13, color: Colors.green),
//           const SizedBox(width: 6),
//           Text('Quote: £$amount',
//               style: GoogleFonts.poppins(
//                   fontSize: 12,
//                   fontWeight: FontWeight.w700,
//                   color: Colors.green)),
//         ]),
//       );
//     }

//     // Driver name + ETA
//     if (extra.containsKey('driverName') || extra.containsKey('eta')) {
//       return Container(
//         padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
//         decoration: BoxDecoration(
//           color: AppColors.accent.withOpacity(0.08),
//           borderRadius: BorderRadius.circular(10),
//           border: Border.all(color: AppColors.accent.withOpacity(0.2)),
//         ),
//         child: Row(children: [
//           if (extra.containsKey('driverName')) ...[
//             const Icon(Icons.person_rounded,
//                 size: 13, color: AppColors.accent),
//             const SizedBox(width: 5),
//             Text(extra['driverName'],
//                 style: GoogleFonts.poppins(
//                     fontSize: 12,
//                     fontWeight: FontWeight.w600,
//                     color: AppColors.textPrimary)),
//           ],
//           if (extra.containsKey('eta')) ...[
//             const SizedBox(width: 10),
//             const Icon(Icons.timer_rounded,
//                 size: 13, color: Colors.orange),
//             const SizedBox(width: 4),
//             Text('${extra['eta']} min',
//                 style: GoogleFonts.poppins(
//                     fontSize: 12,
//                     fontWeight: FontWeight.w600,
//                     color: Colors.orange)),
//           ],
//         ]),
//       );
//     }

//     // Event type
//     if (extra.containsKey('eventType')) {
//       return Container(
//         padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
//         decoration: BoxDecoration(
//           color: AppColors.blue.withOpacity(0.08),
//           borderRadius: BorderRadius.circular(10),
//           border: Border.all(color: AppColors.blue.withOpacity(0.2)),
//         ),
//         child: Row(children: [
//           const Icon(Icons.event_rounded, size: 13, color: AppColors.blue),
//           const SizedBox(width: 6),
//           Text(extra['eventType'],
//               style: GoogleFonts.poppins(
//                   fontSize: 12,
//                   fontWeight: FontWeight.w600,
//                   color: AppColors.textPrimary)),
//         ]),
//       );
//     }

//     return const SizedBox.shrink();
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
//               width: 80,
//               height: 80,
//               decoration: BoxDecoration(
//                 color: AppColors.card,
//                 shape: BoxShape.circle,
//                 border: Border.all(color: AppColors.border),
//               ),
//               child: const Center(
//                   child: Text('🔔', style: TextStyle(fontSize: 32))),
//             ),
//             const SizedBox(height: 20),
//             Text('no one notifications',
//                 style: GoogleFonts.poppins(
//                     fontSize: 16,
//                     fontWeight: FontWeight.w700,
//                     color: AppColors.textPrimary)),
//             const SizedBox(height: 8),
//             Text(
//               _filter == 'all'
//                   ? 'Jab koi activity hogi toh yahan dikhegi'
//                   : 'Is category mein koi notification nahi',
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
//               width: 70,
//               height: 70,
//               decoration: BoxDecoration(
//                   color: Colors.red.withOpacity(0.1),
//                   shape: BoxShape.circle,
//                   border:
//                       Border.all(color: Colors.red.withOpacity(0.3))),
//               child: const Icon(Icons.error_outline,
//                   color: Colors.red, size: 32),
//             ),
//             const SizedBox(height: 16),
//             Text('Something Wrong',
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
//                 child: Text('Try again',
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
import 'package:whippy_bois/customer_app/cus_main_screen.dart';
import 'package:whippy_bois/loyalty/voucher_qr_screen.dart';
import 'package:whippy_bois/utlis/app_theme.dart';

// ============================================================
//  NOTIFICATION MODEL
// ============================================================
class AppNotification {
  final String id;
  final String type;
  final String title;
  final String message;
  final bool isRead;
  final DateTime createdAt;
  final Map<String, dynamic> extra; // orderId, driverName etc

  AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.isRead,
    required this.createdAt,
    required this.extra,
  });

  factory AppNotification.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return AppNotification(
      id: doc.id,
      type: (d['type'] ?? 'general').toString().trim().toLowerCase(),
      title: d['title'] ?? '',
      message: d['message'] ?? '',
      isRead: d['isRead'] ?? false,
      createdAt: d['createdAt'] != null
          ? (d['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      extra: Map<String, dynamic>.from(d['extra'] ?? {}),
    );
  }

  // Global notifications collection handler
  // Admin fields: title, body, type, read, bookingId, createdAt
  factory AppNotification.fromGlobalFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;

    // type mapping — admin's "booking_update" → proper type
    String rawType = (d['type'] ?? 'general').toString().trim().toLowerCase();
    String mappedType = rawType;

    if (rawType == 'booking_update') {
      final title = (d['title'] ?? '').toString().toLowerCase();
      if (title.contains('quote')) {
        mappedType = 'quote_received';
      } else if (title.contains('approved') || title.contains('approve')) {
        mappedType = 'booking_approved';
      } else if (title.contains('reject') || title.contains('cancel')) {
        mappedType = 'booking_cancelled';
      }
    }

    // Extract amount from body
    final body = d['body']?.toString() ?? d['message']?.toString() ?? '';
    Map<String, dynamic> extra = {};
    if (d['bookingId'] != null) extra['bookingId'] = d['bookingId'];
    if (d['streetId'] != null) extra['streetId'] = d['streetId'];
    if (d['userId'] != null) extra['userId'] = d['userId'];
    if (d['customerId'] != null) extra['customerId'] = d['customerId'];
    if (d['code'] != null) extra['code'] = d['code'];
    if (d['voucherId'] != null) extra['voucherId'] = d['voucherId'];
    if (d['issueId'] != null) extra['issueId'] = d['issueId'];
    if (d['rewardId'] != null) extra['rewardId'] = d['rewardId'];
    if (d['referenceId'] != null) extra['referenceId'] = d['referenceId'];

    final amountMatch = RegExp(r'(?:Rs\.?|£|\$|€)\s*(\d+)').firstMatch(body);
    if (amountMatch != null) {
      extra['amount'] = int.tryParse(amountMatch.group(1) ?? '') ?? 0;
    }

    DateTime createdAt = DateTime.now();
    final rawCreated = d['createdAt'] ?? d['sentAt'];
    if (rawCreated is Timestamp) {
      createdAt = rawCreated.toDate();
    }

    return AppNotification(
      id: doc.id,
      type: mappedType,
      title: d['title'] ?? '',
      // Admin saved 'body', not 'message'
      message: d['body'] ?? d['message'] ?? '',
      // Admin saved 'read', not 'isRead'
      isRead: d['read'] == true || d['isRead'] == true,
      createdAt: createdAt,
      extra: extra,
    );
  }

  /// The promo/voucher code this alert points at, if any.
  String? get voucherCode {
    final value = extra['code']?.toString().trim() ?? '';
    return value.isEmpty ? null : value;
  }

  /// Copy of this alert forced to the read state.
  AppNotification asRead() {
    return AppNotification(
      id: id,
      type: type,
      title: title,
      message: message,
      isRead: true,
      createdAt: createdAt,
      extra: extra,
    );
  }

  // ─── Notification types config ───
  Color get color {
    switch (type) {
      case 'driver_accepted':
        return AppColors.accent;
      case 'driver_coming':
        return AppColors.accent;
      case 'driver_arrived':
        return Colors.orange;
      case 'driver_outside':
        return Colors.orange;
      case 'booking_approved':
        return Colors.green;
      case 'quote_received':
        return Colors.green;
      case 'booking_cancelled':
        return Colors.red;
      case 'booking_completed':
        return Colors.tealAccent;
      case 'payment':
        return Colors.amber;
      default:
        return AppColors.blue;
    }
  }

  IconData get icon {
    switch (type) {
      case 'driver_accepted':
        return Icons.how_to_reg_rounded;
      case 'driver_coming':
        return Icons.local_shipping_rounded;
      case 'driver_arrived':
        return Icons.location_on_rounded;
      case 'driver_outside':
        return Icons.person_pin_circle_rounded;
      case 'booking_approved':
        return Icons.verified_rounded;
      case 'quote_received':
        return Icons.receipt_long_rounded;
      case 'booking_cancelled':
        return Icons.cancel_rounded;
      case 'booking_completed':
        return Icons.check_circle_rounded;
      case 'payment':
        return Icons.payments_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }

  String get typeLabel {
    switch (type) {
      case 'driver_accepted':
        return 'DRIVER';
      case 'driver_coming':
        return 'ON WAY';
      case 'driver_arrived':
        return 'ARRIVED';
      case 'driver_outside':
        return 'OUTSIDE';
      case 'booking_approved':
        return 'APPROVED';
      case 'quote_received':
        return 'QUOTE';
      case 'booking_cancelled':
        return 'CANCELLED';
      case 'booking_completed':
        return 'DONE';
      case 'payment':
        return 'PAYMENT';
      default:
        return 'ALERT';
    }
  }

  String get timeAgo {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} hr ago';
    if (diff.inDays < 7) return '${diff.inDays} days ago';
    return DateFormat('dd MMM yyyy').format(createdAt);
  }
}

// ============================================================
//  FIREBASE SERVICE
//
//  Firestore structure (already exists):
//    notifications/{notifId}
//      bookingId: "lCVHiuOgnFGOQJV5kOpS"
//      title:     "Quote Received!"
//      body:      "Admin has sent you a quote of Rs. 9000..."
//      type:      "booking_update"
//      read:      false
//      forCustomer: true
//      createdAt: Timestamp
//
//  Flow:
//    1. Fetch all eventBookings for current user → bookingIds list
//    2. Match those bookingIds in notifications collection
//    3. Show only user's notifications
// ============================================================
class NotificationsService {
  static final _db = FirebaseFirestore.instance;
  static final _auth = FirebaseAuth.instance;

  static String? get _uid => _auth.currentUser?.uid;

  // ─── Step 1: Fetch user's booking IDs ───
  static Future<List<String>> _getUserBookingIds(String uid) async {
    final snap = await _db
        .collection('eventBookings')
        .where('userId', isEqualTo: uid)
        .get();
    return snap.docs.map((d) => d.id).toList();
  }

  /// Street alerts use the customer's single saved primary street only.
  static Future<List<String>> _getUserStreetIds(String uid) async {
    final ids = <String>{};
    try {
      final customer = await _db.collection('customers').doc(uid).get();
      if (customer.exists) {
        final d = customer.data() ?? {};
        final primaryId = (d['streetId']?.toString() ?? '').trim();
        final legacyIds = d['streetIds'];
        final singleLegacyId = legacyIds is List && legacyIds.length == 1
            ? (legacyIds.first?.toString() ?? '').trim()
            : '';
        final streetId = primaryId.isNotEmpty ? primaryId : singleLegacyId;
        if (streetId.isNotEmpty) {
          ids.add(streetId);
        } else {
          // Resolve the saved free-text street name to its document id so
          // street-targeted alerts also appear on older profiles.
          final streetName = (d['street'] ?? d['streetName'] ?? '')
              .toString()
              .trim();
          if (streetName.isNotEmpty) {
            final snap = await _db
                .collection('streets')
                .where('name', isEqualTo: streetName)
                .limit(1)
                .get();
            if (snap.docs.isNotEmpty) ids.add(snap.docs.first.id);
          }
        }
      }
      if (ids.isEmpty) {
        final user = await _db.collection('users').doc(uid).get();
        if (user.exists) {
          final legacyIds = user.data()?['streetIds'];
          if (legacyIds is List && legacyIds.length == 1) {
            final id = (legacyIds.first?.toString() ?? '').trim();
            if (id.isNotEmpty) ids.add(id);
          }
        }
      }
    } catch (_) {}
    return ids.toList();
  }

  static String _norm(String value) =>
      value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  /// Area names this customer belongs to (profile area/city + street's area).
  static Future<Set<String>> _getUserAreas(String uid) async {
    final areas = <String>{};
    try {
      final customer = await _db.collection('customers').doc(uid).get();
      final d = customer.data() ?? <String, dynamic>{};
      for (final value in [d['area'], d['city'], d['streetArea']]) {
        final area = _norm((value ?? '').toString());
        if (area.isNotEmpty) areas.add(area);
      }
      final user = await _db.collection('users').doc(uid).get();
      final u = user.data() ?? <String, dynamic>{};
      for (final value in [u['area'], u['city']]) {
        final area = _norm((value ?? '').toString());
        if (area.isNotEmpty) areas.add(area);
      }
    } catch (_) {}
    return areas;
  }

  /// Only keep alerts that belong to this customer.
  /// Excludes admin-only logs and other users' notifications.
  static bool _belongsToUser(
    Map<String, dynamic> data,
    String uid,
    Set<String> bookingIds,
    Set<String> streetIds,
    Set<String> areaNames,
  ) {
    if (data['audience'] == 'driver' || data['forDriver'] == true) {
      return false;
    }
    if (data['audience'] == 'admin') return false;
    // Admin-only items (e.g. "New Event Booking Request") must never leak
    // into a customer's inbox through the bookingId query.
    if (data['forAdmin'] == true) return false;

    final userId = data['userId']?.toString();
    final customerId = data['customerId']?.toString();
    if (userId == uid || customerId == uid) return true;

    // Also exclude notifications targeted at OTHER users even if other
    // fields (bookingId/streetId) happen to overlap.
    if (userId != null || customerId != null) return false;

    final bookingId = data['bookingId']?.toString();
    if (bookingId != null &&
        bookingId.isNotEmpty &&
        bookingIds.contains(bookingId)) {
      return true;
    }

    // Street-targeted alerts are scoped by the streetId query, so a match
    // here is always for one of this customer's own streets.
    final streetId = data['streetId']?.toString();
    if (streetId != null &&
        streetId.isNotEmpty &&
        streetIds.contains(streetId)) {
      return true;
    }

    // Admin broadcasts: "all customers" or one of this customer's areas.
    final targetType = data['targetType']?.toString();
    if (targetType == 'all' && data['audience'] == 'customer') return true;
    if (targetType == 'area') {
      final area = _norm((data['area'] ?? data['targetName'] ?? '').toString());
      return area.isNotEmpty && areaNames.contains(area);
    }

    return false;
  }

  // ─── Real-time stream (current user only) ───
  static Stream<List<AppNotification>> stream() {
    final uid = _uid;
    if (uid == null) return Stream.value([]);

    final subs = <StreamSubscription>[];
    late final StreamController<List<AppNotification>> controller;
    controller = StreamController<List<AppNotification>>(
      onCancel: () async {
        for (final s in subs) {
          await s.cancel();
        }
      },
    );

    _setupStream(uid, controller, subs);
    return controller.stream;
  }

  static Future<void> _setupStream(
    String uid,
    StreamController<List<AppNotification>> controller,
    List<StreamSubscription> subs,
  ) async {
    try {
      final bookingIds = (await _getUserBookingIds(uid)).toSet();
      final streetIds = (await _getUserStreetIds(uid)).toSet();
      final areaNames = await _getUserAreas(uid);

      // Raw docs stay here so per-user read/hidden receipts can re-render the
      // list without re-querying notifications.
      final rawById = <String, QueryDocumentSnapshot>{};
      // Keep raw docs per query key so removals from one query don't wipe others
      final byQuery = <String, Set<String>>{};
      final readIds = <String>{};
      final hiddenIds = <String>{};

      void emit() {
        final list = <AppNotification>[];
        for (final doc in rawById.values) {
          if (hiddenIds.contains(doc.id)) continue;
          try {
            final notif = AppNotification.fromGlobalFirestore(doc);
            // Never render a blank card (old admin fan-out docs were written
            // without title/body/message).
            if (notif.title.trim().isEmpty && notif.message.trim().isEmpty) {
              continue;
            }
            list.add(readIds.contains(doc.id) ? notif.asRead() : notif);
          } catch (_) {
            // Skip malformed notification docs
          }
        }
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        if (!controller.isClosed) controller.add(list);
      }

      void upsertQuery(String queryKey, Iterable<QueryDocumentSnapshot> docs) {
        final nextIds = <String>{};
        for (final doc in docs) {
          final data = doc.data() as Map<String, dynamic>?;
          if (data == null) continue;
          if (!_belongsToUser(data, uid, bookingIds, streetIds, areaNames)) {
            continue;
          }
          rawById[doc.id] = doc;
          nextIds.add(doc.id);
        }
        final prevIds = byQuery[queryKey] ?? <String>{};
        for (final id in prevIds.difference(nextIds)) {
          // Only remove if no other query still references it
          final stillUsed = byQuery.entries.any(
            (e) => e.key != queryKey && e.value.contains(id),
          );
          if (!stillUsed) rawById.remove(id);
        }
        byQuery[queryKey] = nextIds;
        emit();
      }

      // Per-user read/hide state — shared broadcast documents must not change
      // state for every other customer on the street.
      subs.add(
        _db
            .collection('notification_receipts')
            .where('userId', isEqualTo: uid)
            .snapshots()
            .listen((snap) {
              readIds.clear();
              hiddenIds.clear();
              for (final doc in snap.docs) {
                final data = doc.data();
                final notifId = data['notificationId']?.toString() ?? '';
                if (notifId.isEmpty) continue;
                if (data['hidden'] == true) hiddenIds.add(notifId);
                if (data['read'] == true) readIds.add(notifId);
              }
              emit();
            }, onError: (_) {}),
      );

      void listenQuery(String key, Query query) {
        subs.add(
          query.snapshots().listen(
            (snap) => upsertQuery(key, snap.docs),
            onError: (_) {
              // Don't fail the whole feed if one query is denied/missing index
              if (rawById.isEmpty && !controller.isClosed) emit();
            },
          ),
        );
      }

      listenQuery(
        'userId',
        _db.collection('notifications').where('userId', isEqualTo: uid),
      );
      listenQuery(
        'customerId',
        _db.collection('notifications').where('customerId', isEqualTo: uid),
      );

      // Legacy shared street alerts written before the per-recipient fan-out
      // still carry only a streetId. Query them too so historical route
      // announcements are visible in the app. Duplicate docs are impossible:
      // the stream keeps one entry per document id, and docs with someone
      // else's userId/customerId are filtered out by _belongsToUser.
      if (streetIds.isNotEmpty) {
        listenQuery(
          'streetId',
          _db
              .collection('notifications')
              .where('streetId', whereIn: streetIds.take(30).toList()),
        );
      }

      // Booking/broadcast alerts are written as one inbox doc per recipient
      // (userId/customerId == uid), so only the queries above are needed.
      // The streetId query is a read-only fallback for legacy shared alerts.

      // Emit empty immediately so UI doesn't stay on a stale badge/list
      emit();
    } catch (e) {
      if (!controller.isClosed) controller.add([]);
    }
  }

  static bool _isPersonal(Map<String, dynamic> data, String uid) {
    return data['userId']?.toString() == uid ||
        data['customerId']?.toString() == uid;
  }

  /// Mark single notification as read.
  /// Personal alerts update the shared doc; broadcast alerts store a
  /// per-customer receipt so other customers keep their unread state.
  static Future<void> markRead(String notifId) async {
    final uid = _uid;
    if (uid == null) return;
    final snap = await _db.collection('notifications').doc(notifId).get();
    final data = snap.data() ?? <String, dynamic>{};
    if (_isPersonal(data, uid)) {
      await snap.reference.update({'read': true});
      return;
    }
    await _db.collection('notification_receipts').doc('${uid}_$notifId').set({
      'userId': uid,
      'notificationId': notifId,
      'read': true,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Mark all as read
  static Future<void> markAllRead(List<AppNotification> list) async {
    final uid = _uid;
    if (uid == null) return;
    final batch = _db.batch();
    for (final n in list.where((n) => !n.isRead)) {
      if (_isPersonal(n.extra, uid)) {
        batch.update(_db.collection('notifications').doc(n.id), {'read': true});
      } else {
        batch.set(
          _db.collection('notification_receipts').doc('${uid}_${n.id}'),
          {
            'userId': uid,
            'notificationId': n.id,
            'read': true,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
      }
    }
    await batch.commit();
  }

  /// Delete a notification. Shared broadcasts are hidden for this customer
  /// only so they don't disappear for everyone else.
  static Future<void> delete(String notifId) async {
    final uid = _uid;
    if (uid == null) return;
    final snap = await _db.collection('notifications').doc(notifId).get();
    final data = snap.data() ?? <String, dynamic>{};
    if (_isPersonal(data, uid)) {
      await snap.reference.delete();
      return;
    }
    await _db.collection('notification_receipts').doc('${uid}_$notifId').set({
      'userId': uid,
      'notificationId': notifId,
      'hidden': true,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}

// ============================================================
//  NOTIFICATIONS SCREEN
// ============================================================
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  List<AppNotification> _all = [];
  bool _isLoading = true;
  String? _error;
  StreamSubscription<List<AppNotification>>? _sub;

  // Filter
  String _filter = 'all'; // all | unread | driver | booking | quote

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
    _listen();
  }

  @override
  void dispose() {
    _animController.dispose();
    _sub?.cancel();
    super.dispose();
  }

  void _listen() {
    _sub = NotificationsService.stream().listen(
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
        if (mounted) {
          setState(() {
            _isLoading = false;
            _error = e.toString();
          });
        }
      },
    );
  }

  List<AppNotification> get _filtered {
    switch (_filter) {
      case 'unread':
        return _all.where((n) => !n.isRead).toList();
      case 'driver':
        return _all.where((n) => n.type.contains('driver')).toList();
      case 'booking':
        return _all
            .where(
              (n) => n.type.contains('booking') || n.type == 'quote_received',
            )
            .toList();
      default:
        return _all;
    }
  }

  int get _unreadCount => _all.where((n) => !n.isRead).length;

  Future<void> _markRead(AppNotification n) async {
    if (n.isRead) return;
    await NotificationsService.markRead(n.id);
  }

  Future<void> _handleTap(AppNotification n) async {
    await _markRead(n);
    if (!mounted) return;
    final code = n.voucherCode;
    if (code != null) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => VoucherQrScreen(code: code)),
      );
      return;
    }
    const loyaltyTypes = {
      'reward_unlocked',
      'reward_claimed',
      'referral_bonus',
      'voucher_issued',
      'voucher_redeemed',
    };
    const driverTypes = {
      'driver_notification',
      'route_time_slot',
      'proximity_notification',
      'driver_coming',
    };
    if (driverTypes.contains(n.type)) {
      CustomerMainScreen.goToTab(context, 0);
      return;
    }
    if (loyaltyTypes.contains(n.type)) {
      CustomerMainScreen.goToTab(context, 2);
    }
  }

  Future<void> _markAllRead() async {
    try {
      await NotificationsService.markAllRead(_all);
      _showSnack('All notifications marked as read ✓');
    } catch (_) {
      _showSnack('Something went wrong', isError: true);
    }
  }

  Future<void> _deleteNotif(AppNotification n) async {
    await NotificationsService.delete(n.id);
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.poppins(fontSize: 13)),
        backgroundColor: isError ? Colors.red.shade700 : AppColors.accent,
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
              top: -120,
              left: -120,
              color: AppColors.accent.withValues(alpha: 0.12),
              size: 350,
            ),
            _glow(
              bottom: -100,
              right: -100,
              color: AppColors.blue.withValues(alpha: 0.08),
              size: 300,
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
                      _buildStatsRow(),
                      const SizedBox(height: 12),
                      _buildFilterChips(),
                      const SizedBox(height: 12),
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

  // ── HEADER ──
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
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
                  'Notifications',
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  '${_all.length} total',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          // Mark all read button
          if (_unreadCount > 0)
            GestureDetector(
              onTap: _markAllRead,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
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
                      Icons.done_all_rounded,
                      color: Colors.white,
                      size: 14,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'Mark All Read',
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
        ],
      ),
    );
  }

  // ── STATS ──
  Widget _buildStatsRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          // Unread badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: _unreadCount > 0
                  ? AppColors.accent.withValues(alpha: 0.12)
                  : AppColors.card,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: _unreadCount > 0
                    ? AppColors.accent.withValues(alpha: 0.4)
                    : AppColors.border,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _unreadCount > 0 ? AppColors.accent : Colors.grey,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  _unreadCount > 0 ? '$_unreadCount unread' : 'All read ✓',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: _unreadCount > 0
                        ? AppColors.accent
                        : AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          // Total count
          Text(
            '${_all.length} notifications',
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  // ── FILTER CHIPS ──
  Widget _buildFilterChips() {
    final filters = [
      ('all', 'All', Icons.grid_view_rounded),
      ('unread', 'Unread', Icons.circle_notifications_rounded),
      ('driver', 'Driver', Icons.local_shipping_rounded),
      ('booking', 'Bookings', Icons.event_rounded),
    ];

    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final (key, label, icon) = filters[i];
          final isSelected = _filter == key;
          final count = key == 'all'
              ? _all.length
              : key == 'unread'
              ? _unreadCount
              : key == 'driver'
              ? _all.where((n) => n.type.contains('driver')).length
              : _all
                    .where(
                      (n) =>
                          n.type.contains('booking') ||
                          n.type == 'quote_received',
                    )
                    .length;

          return GestureDetector(
            onTap: () => setState(() => _filter = key),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                gradient: isSelected
                    ? const LinearGradient(
                        colors: [AppColors.accent, AppColors.blue],
                      )
                    : null,
                color: isSelected ? null : AppColors.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected ? Colors.transparent : AppColors.border,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: AppColors.accent.withValues(alpha: 0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : [],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 13,
                    color: isSelected ? Colors.white : AppColors.textMuted,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    label,
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: isSelected ? Colors.white : AppColors.textMuted,
                    ),
                  ),
                  if (count > 0) ...[
                    const SizedBox(width: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.white.withValues(alpha: 0.25)
                            : AppColors.accent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$count',
                        style: GoogleFonts.poppins(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: isSelected ? Colors.white : AppColors.accent,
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

  // ── NOTIFICATIONS LIST ──
  Widget _buildList() {
    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      itemCount: _filtered.length,
      itemBuilder: (_, i) {
        final n = _filtered[i];
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 250 + (i * 50)),
          builder: (_, v, child) => Opacity(
            opacity: v,
            child: Transform.translate(
              offset: Offset(0, 16 * (1 - v)),
              child: child,
            ),
          ),
          child: _buildNotifCard(n),
        );
      },
    );
  }

  Widget _buildNotifCard(AppNotification n) {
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
        child: const Icon(
          Icons.delete_outline_rounded,
          color: Colors.red,
          size: 22,
        ),
      ),
      onDismissed: (_) => _deleteNotif(n),
      child: GestureDetector(
        onTap: () => _handleTap(n),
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
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icon
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        n.color.withValues(alpha: 0.2),
                        n.color.withValues(alpha: 0.08),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(n.icon, color: n.color, size: 22),
                ),
                const SizedBox(width: 12),

                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              n.title,
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: !n.isRead
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          // Unread dot
                          if (!n.isRead)
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: n.color,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        n.message,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),

                      // ── Extra info (quote amount, driver name etc) ──
                      if (n.extra.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        _buildExtraInfo(n),
                      ],

                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            Icons.access_time_rounded,
                            size: 11,
                            color: AppColors.textMuted.withValues(alpha: 0.6),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            n.timeAgo,
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              color: AppColors.textMuted.withValues(alpha: 0.6),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: n.color.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              n.typeLabel,
                              style: GoogleFonts.poppins(
                                fontSize: 9,
                                color: n.color,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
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

  /// Extra info box — show quote amount, driver name etc
  Widget _buildExtraInfo(AppNotification n) {
    final extra = n.extra;

    // Quote amount
    if (extra.containsKey('amount') || extra.containsKey('quote')) {
      final amount = extra['amount'] ?? extra['quote'];
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.green.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.green.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.receipt_long_rounded,
              size: 13,
              color: Colors.green,
            ),
            const SizedBox(width: 6),
            Text(
              'Quote: £$amount',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Colors.green,
              ),
            ),
          ],
        ),
      );
    }

    // Driver name + ETA
    if (extra.containsKey('driverName') || extra.containsKey('eta')) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.accent.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.accent.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            if (extra.containsKey('driverName')) ...[
              const Icon(
                Icons.person_rounded,
                size: 13,
                color: AppColors.accent,
              ),
              const SizedBox(width: 5),
              Text(
                extra['driverName'],
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
            if (extra.containsKey('eta')) ...[
              const SizedBox(width: 10),
              const Icon(Icons.timer_rounded, size: 13, color: Colors.orange),
              const SizedBox(width: 4),
              Text(
                '${extra['eta']} min',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.orange,
                ),
              ),
            ],
          ],
        ),
      );
    }

    // Event type
    if (extra.containsKey('eventType')) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.blue.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.blue.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            const Icon(Icons.event_rounded, size: 13, color: AppColors.blue),
            const SizedBox(width: 6),
            Text(
              extra['eventType'],
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  // ── EMPTY ──
  Widget _buildEmpty() {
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
              child: const Center(
                child: Text('🔔', style: TextStyle(fontSize: 32)),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'No Notifications',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _filter == 'all'
                  ? 'You\'ll see notifications here when there is activity'
                  : 'No notifications in this category',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: AppColors.textMuted,
              ),
            ),
            if (_filter != 'all') ...[
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () => setState(() => _filter = 'all'),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.accent, AppColors.blue],
                    ),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Text(
                    'Show All',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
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

  // ── LOADER ──
  Widget _buildLoader() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: AppColors.accent),
          const SizedBox(height: 14),
          Text(
            'Loading notifications...',
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  // ── ERROR ──
  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
              ),
              child: const Icon(
                Icons.error_outline,
                color: Colors.red,
                size: 32,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Something Went Wrong',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _error ?? '',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 10,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: () {
                setState(() {
                  _isLoading = true;
                  _error = null;
                });
                _sub?.cancel();
                _listen();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.accent, AppColors.blue],
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Text(
                  'Try Again',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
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
