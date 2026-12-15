// import 'package:flutter/material.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:whippy_bois/utlis/app_theme.dart';
// import 'package:whippy_bois/web_admin/widgets/admin_sidebar.dart';
// import 'package:whippy_bois/web_admin/widgets/admin_header.dart';
// import 'package:intl/intl.dart';

// class AdminEventRequestsScreen extends StatefulWidget {
//   const AdminEventRequestsScreen({super.key});

//   @override
//   State<AdminEventRequestsScreen> createState() => _AdminEventRequestsScreenState();
// }

// class _AdminEventRequestsScreenState extends State<AdminEventRequestsScreen> {
//   // ==================== FIREBASE INIT ====================
//   final FirebaseFirestore _firestore = FirebaseFirestore.instance;
//   final FirebaseAuth _auth = FirebaseAuth.instance;

//   // Search controller
//   final TextEditingController _searchController = TextEditingController();

//   // Filter options
//   String _selectedFilter = 'all'; // all, pending, approved, rejected, quoted

//   // Loading state
//   bool _isLoading = false;

//   // Stream for real-time updates
//   Stream<QuerySnapshot>? _bookingsStream;

//   @override
//   void initState() {
//     super.initState();
//     _initializeStream();
//     _searchController.addListener(() => setState(() {}));
//   }

//   @override
//   void dispose() {
//     _searchController.dispose();
//     super.dispose();
//   }

//   // ==================== INITIALIZE STREAM ====================
//   void _initializeStream() {
//     setState(() {
//       _bookingsStream = _firestore
//           .collection('eventBookings')
//           .orderBy('createdAt', descending: true)
//           .snapshots();
//     });
//   }

//   // ==================== UPDATE BOOKING STATUS ====================
//   Future<void> _updateBookingStatus(String docId, String status, {int? quotePrice, String? notes}) async {
//     try {
//       Map<String, dynamic> updateData = {
//         'status': status,
//         'updatedAt': FieldValue.serverTimestamp(),
//       };

//       if (quotePrice != null) {
//         updateData['adminQuote'] = quotePrice;
//         updateData['quotedAt'] = FieldValue.serverTimestamp();
//       }

//       if (notes != null && notes.isNotEmpty) {
//         updateData['adminNotes'] = notes;
//       }

//       await _firestore.collection('eventBookings').doc(docId).update(updateData);

//       // Send notification to customer
//       await _sendNotificationToCustomer(docId, status, quotePrice);

//       _showSnackBar('Booking ${_getStatusMessage(status)}',
//           isError: status == 'rejected');

//     } catch (e) {
//       _showSnackBar('Error updating booking: $e', isError: true);
//     }
//   }

//   // ==================== SEND NOTIFICATION TO CUSTOMER ====================
//   Future<void> _sendNotificationToCustomer(String bookingId, String status, int? quotePrice) async {
//     try {
//       String title = '';
//       String body = '';

//       switch (status) {
//         case 'quoted':
//           title = 'Quote Received!';
//           body = 'Admin has sent you a quote of £$quotePrice for your event.';
//           break;
//         case 'approved':
//           title = 'Booking Approved!';
//           body = 'Your event booking has been approved.';
//           break;
//         case 'rejected':
//           title = 'Booking Update';
//           body = 'Your event booking request could not be processed at this time.';
//           break;
//         default:
//           return;
//       }

//       await _firestore.collection('notifications').add({
//         'bookingId': bookingId,
//         'title': title,
//         'body': body,
//         'type': 'booking_update',
//         'read': false,
//         'createdAt': FieldValue.serverTimestamp(),
//         'forCustomer': true,
//       });

//     } catch (e) {
//       print('Error sending notification: $e');
//     }
//   }

//   // ==================== DELETE BOOKING ====================
//   Future<void> _deleteBooking(String docId) async {
//     try {
//       await _firestore.collection('eventBookings').doc(docId).delete();
//       _showSnackBar('Booking deleted successfully');
//     } catch (e) {
//       _showSnackBar('Error deleting booking: $e', isError: true);
//     }
//   }

//   String _getStatusMessage(String status) {
//     switch (status) {
//       case 'quoted': return 'quoted successfully';
//       case 'approved': return 'approved successfully';
//       case 'rejected': return 'rejected';
//       default: return 'updated';
//     }
//   }

//   void _showSnackBar(String message, {bool isError = false}) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Text(message),
//         backgroundColor: isError ? Colors.red : Colors.green,
//         behavior: SnackBarBehavior.floating,
//         shape: RoundedRectangleBorder(
//           borderRadius: BorderRadius.circular(12),
//         ),
//       ),
//     );
//   }

//   // Status color helper
//   Color _getStatusColor(String status) {
//     switch (status) {
//       case 'pending':
//         return Colors.orange;
//       case 'quoted':
//         return AppColors.blue;
//       case 'approved':
//         return Colors.green;
//       case 'rejected':
//         return Colors.red;
//       default:
//         return AppColors.textMuted;
//     }
//   }

//   // Status icon helper
//   IconData _getStatusIcon(String status) {
//     switch (status) {
//       case 'pending':
//         return Icons.access_time_rounded;
//       case 'quoted':
//         return Icons.currency_pound;
//       case 'approved':
//         return Icons.check_circle_rounded;
//       case 'rejected':
//         return Icons.cancel_rounded;
//       default:
//         return Icons.help_rounded;
//     }
//   }

//   // Format date
//   String _formatDate(Timestamp? timestamp) {
//     if (timestamp == null) return 'N/A';
//     DateTime date = timestamp.toDate();
//     return DateFormat('dd MMM yyyy, hh:mm a').format(date);
//   }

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
//             // Sidebar
//             const AdminSidebar(currentIndex: 3), // 3 for Events tab

//             // Main content
//             Expanded(
//               child: Column(
//                 children: [
//                   const AdminHeader(title: 'Event Booking Requests'),

//                   Expanded(
//                     child: StreamBuilder<QuerySnapshot>(
//                       stream: _bookingsStream,
//                       builder: (context, snapshot) {
//                         if (snapshot.hasError) {
//                           return Center(
//                             child: Column(
//                               mainAxisAlignment: MainAxisAlignment.center,
//                               children: [
//                                 Icon(
//                                   Icons.error_outline_rounded,
//                                   size: 60,
//                                   color: Colors.red.withOpacity(0.5),
//                                 ),
//                                 const SizedBox(height: 16),
//                                 Text(
//                                   'Error loading bookings',
//                                   style: GoogleFonts.poppins(
//                                     fontSize: 18,
//                                     color: Colors.red,
//                                   ),
//                                 ),
//                                 const SizedBox(height: 20),
//                                 ElevatedButton(
//                                   onPressed: _initializeStream,
//                                   child: Text('Retry'),
//                                 ),
//                               ],
//                             ),
//                           );
//                         }

//                         if (snapshot.connectionState == ConnectionState.waiting) {
//                           return Center(
//                             child: CircularProgressIndicator(
//                               color: AppColors.accent,
//                             ),
//                           );
//                         }

//                         var bookings = snapshot.data!.docs.map((doc) {
//                           var data = doc.data() as Map<String, dynamic>;
//                           data['id'] = doc.id;
//                           return data;
//                         }).toList();

//                         // Calculate stats
//                         int pendingCount = bookings.where((b) => b['status'] == 'pending').length;
//                         int quotedCount = bookings.where((b) => b['status'] == 'quoted').length;
//                         int approvedCount = bookings.where((b) => b['status'] == 'approved').length;
//                         int rejectedCount = bookings.where((b) => b['status'] == 'rejected').length;

//                         // Apply filters
//                         var filteredBookings = bookings.where((booking) {
//                           // Status filter
//                           if (_selectedFilter != 'all' && booking['status'] != _selectedFilter) {
//                             return false;
//                           }

//                           // Search filter
//                           if (_searchController.text.isNotEmpty) {
//                             String query = _searchController.text.toLowerCase();
//                             return (booking['userName']?.toLowerCase() ?? '').contains(query) ||
//                                    (booking['eventType']?.toLowerCase() ?? '').contains(query) ||
//                                    (booking['id']?.toLowerCase() ?? '').contains(query) ||
//                                    (booking['location']?['address']?.toLowerCase() ?? '').contains(query);
//                           }

//                           return true;
//                         }).toList();

//                         return SingleChildScrollView(
//                           physics: const BouncingScrollPhysics(),
//                           padding: const EdgeInsets.all(24),
//                           child: Column(
//                             crossAxisAlignment: CrossAxisAlignment.start,
//                             children: [
//                               // Header with stats
//                               Row(
//                                 children: [
//                                   Column(
//                                     crossAxisAlignment: CrossAxisAlignment.start,
//                                     children: [
//                                       Text(
//                                         'Event Requests',
//                                         style: GoogleFonts.poppins(
//                                           fontSize: 24,
//                                           fontWeight: FontWeight.w700,
//                                           color: AppColors.textPrimary,
//                                         ),
//                                       ),
//                                       Text(
//                                         '${bookings.length} total • $pendingCount pending • $quotedCount quoted • $approvedCount approved • $rejectedCount rejected',
//                                         style: GoogleFonts.poppins(
//                                           fontSize: 14,
//                                           color: AppColors.textMuted,
//                                         ),
//                                       ),
//                                     ],
//                                   ),
//                                   const Spacer(),

//                                   // Export button
//                                   Container(
//                                     height: 45,
//                                     decoration: BoxDecoration(
//                                       gradient: LinearGradient(
//                                         colors: [AppColors.accent.withOpacity(0.2), AppColors.blue.withOpacity(0.1)],
//                                       ),
//                                       borderRadius: BorderRadius.circular(12),
//                                       border: Border.all(color: AppColors.border),
//                                     ),
//                                     child: Material(
//                                       color: Colors.transparent,
//                                       child: InkWell(
//                                         onTap: () => _exportReport(bookings),
//                                         borderRadius: BorderRadius.circular(12),
//                                         child: Container(
//                                           padding: const EdgeInsets.symmetric(horizontal: 16),
//                                           child: Row(
//                                             children: [
//                                               const Icon(
//                                                 Icons.download_rounded,
//                                                 color: AppColors.accent,
//                                                 size: 18,
//                                               ),
//                                               const SizedBox(width: 8),
//                                               Text(
//                                                 'Export Report',
//                                                 style: GoogleFonts.poppins(
//                                                   color: AppColors.accent,
//                                                   fontSize: 13,
//                                                   fontWeight: FontWeight.w500,
//                                                 ),
//                                               ),
//                                             ],
//                                           ),
//                                         ),
//                                       ),
//                                     ),
//                                   ),
//                                 ],
//                               ),

//                               const SizedBox(height: 24),

//                               // Search and filters
//                               Row(
//                                 children: [
//                                   // Search bar
//                                   Expanded(
//                                     flex: 2,
//                                     child: Container(
//                                       height: 50,
//                                       decoration: BoxDecoration(
//                                         color: AppColors.card,
//                                         borderRadius: BorderRadius.circular(14),
//                                         border: Border.all(color: AppColors.border),
//                                       ),
//                                       child: TextField(
//                                         controller: _searchController,
//                                         onChanged: (value) => setState(() {}),
//                                         style: GoogleFonts.poppins(
//                                           color: AppColors.textPrimary,
//                                           fontSize: 14,
//                                         ),
//                                         decoration: InputDecoration(
//                                           hintText: 'Search by customer, event type, location...',
//                                           hintStyle: GoogleFonts.poppins(
//                                             color: AppColors.textMuted,
//                                             fontSize: 14,
//                                           ),
//                                           prefixIcon: const Icon(
//                                             Icons.search_rounded,
//                                             color: AppColors.textMuted,
//                                             size: 20,
//                                           ),
//                                           border: InputBorder.none,
//                                           contentPadding: const EdgeInsets.symmetric(vertical: 14),
//                                         ),
//                                       ),
//                                     ),
//                                   ),
//                                   const SizedBox(width: 12),

//                                   // Status filter
//                                   Container(
//                                     width: 160,
//                                     height: 50,
//                                     padding: const EdgeInsets.symmetric(horizontal: 12),
//                                     decoration: BoxDecoration(
//                                       color: AppColors.card,
//                                       borderRadius: BorderRadius.circular(14),
//                                       border: Border.all(color: AppColors.border),
//                                     ),
//                                     child: DropdownButton<String>(
//                                       value: _selectedFilter,
//                                       dropdownColor: AppColors.card,
//                                       isExpanded: true,
//                                       underline: const SizedBox(),
//                                       icon: const Icon(Icons.arrow_drop_down_rounded, color: AppColors.textMuted),
//                                       style: GoogleFonts.poppins(
//                                         color: AppColors.textPrimary,
//                                         fontSize: 13,
//                                       ),
//                                       items: const [
//                                         DropdownMenuItem(value: 'all', child: Text('All Requests')),
//                                         DropdownMenuItem(value: 'pending', child: Text('Pending')),
//                                         DropdownMenuItem(value: 'quoted', child: Text('Quoted')),
//                                         DropdownMenuItem(value: 'approved', child: Text('Approved')),
//                                         DropdownMenuItem(value: 'rejected', child: Text('Rejected')),
//                                       ],
//                                       onChanged: (value) {
//                                         if (value != null) {
//                                           setState(() {
//                                             _selectedFilter = value;
//                                           });
//                                         }
//                                       },
//                                     ),
//                                   ),
//                                 ],
//                               ),

//                               const SizedBox(height: 24),

//                               // Results count
//                               Padding(
//                                 padding: const EdgeInsets.only(left: 4),
//                                 child: Text(
//                                   '${filteredBookings.length} requests found',
//                                   style: GoogleFonts.poppins(
//                                     fontSize: 13,
//                                     color: AppColors.textMuted,
//                                   ),
//                                 ),
//                               ),

//                               const SizedBox(height: 16),

//                               // Event Requests List
//                               ...filteredBookings.map((booking) => _buildEventRequestCard(booking)),

//                               if (filteredBookings.isEmpty)
//                                 Center(
//                                   child: Padding(
//                                     padding: const EdgeInsets.all(50),
//                                     child: Column(
//                                       children: [
//                                         Icon(
//                                           Icons.event_busy_rounded,
//                                           size: 80,
//                                           color: AppColors.textMuted.withOpacity(0.3),
//                                         ),
//                                         const SizedBox(height: 16),
//                                         Text(
//                                           'No event requests found',
//                                           style: GoogleFonts.poppins(
//                                             fontSize: 18,
//                                             fontWeight: FontWeight.w600,
//                                             color: AppColors.textPrimary,
//                                           ),
//                                         ),
//                                         Text(
//                                           'Try adjusting your filters',
//                                           style: GoogleFonts.poppins(
//                                             fontSize: 14,
//                                             color: AppColors.textMuted,
//                                           ),
//                                         ),
//                                       ],
//                                     ),
//                                   ),
//                                 ),

//                               const SizedBox(height: 20),
//                             ],
//                           ),
//                         );
//                       },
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

//   void _exportReport(List<Map<String, dynamic>> bookings) {
//     // TODO: Implement CSV export
//     _showSnackBar('Export feature coming soon');
//   }

// // Event Request Card mein location handle karo
// Widget _buildEventRequestCard(Map<String, dynamic> booking) {
//   final statusColor = _getStatusColor(booking['status']);
//   final statusIcon = _getStatusIcon(booking['status']);

//   // SAFELY handle location data
//   String locationAddress = 'No address provided';
//   dynamic locationData = booking['location'];

//   if (locationData != null) {
//     if (locationData is Map) {
//       locationAddress = locationData['address'] ?? 'No address provided';
//     } else if (locationData is String) {
//       locationAddress = locationData;
//     }
//   }

//   // SAFELY handle special requests
//   String specialRequests = '';
//   if (booking['specialRequests'] != null) {
//     specialRequests = booking['specialRequests'].toString();
//   }

//   // SAFELY handle admin notes
//   String adminNotes = '';
//   if (booking['adminNotes'] != null) {
//     adminNotes = booking['adminNotes'].toString();
//   }

//   // SAFELY handle price
//   int estimatedPrice = 0;
//   if (booking['estimatedPrice'] != null) {
//     if (booking['estimatedPrice'] is int) {
//       estimatedPrice = booking['estimatedPrice'];
//     } else if (booking['estimatedPrice'] is String) {
//       estimatedPrice = int.tryParse(booking['estimatedPrice']) ?? 0;
//     }
//   }

//   return Container(
//     margin: const EdgeInsets.only(bottom: 16),
//     padding: const EdgeInsets.all(20),
//     decoration: BoxDecoration(
//       color: AppColors.card,
//       borderRadius: BorderRadius.circular(20),
//       border: Border.all(
//         color: statusColor.withOpacity(0.3),
//       ),
//     ),
//     child: Column(
//       children: [
//         // Header with ID and status
//         Row(
//           children: [
//             Container(
//               padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
//               decoration: BoxDecoration(
//                 color: statusColor.withOpacity(0.1),
//                 borderRadius: BorderRadius.circular(12),
//               ),
//               child: Row(
//                 children: [
//                   Icon(statusIcon, color: statusColor, size: 14),
//                   const SizedBox(width: 4),
//                   Text(
//                     booking['id']?.substring(0, 8) ?? 'N/A',
//                     style: GoogleFonts.poppins(
//                       fontSize: 12,
//                       color: statusColor,
//                       fontWeight: FontWeight.w600,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//             const SizedBox(width: 10),
//             Container(
//               padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
//               decoration: BoxDecoration(
//                 color: statusColor.withOpacity(0.1),
//                 borderRadius: BorderRadius.circular(12),
//               ),
//               child: Text(
//                 booking['status']?.toUpperCase() ?? 'UNKNOWN',
//                 style: GoogleFonts.poppins(
//                   fontSize: 11,
//                   color: statusColor,
//                   fontWeight: FontWeight.w600,
//                 ),
//               ),
//             ),
//             const Spacer(),
//             Text(
//               'Submitted: ${_formatDate(booking['createdAt'])}',
//               style: GoogleFonts.poppins(
//                 fontSize: 11,
//                 color: AppColors.textMuted,
//               ),
//             ),
//           ],
//         ),

//         const SizedBox(height: 16),

//         // Customer info
//         Row(
//           children: [
//             Container(
//               width: 45,
//               height: 45,
//               decoration: BoxDecoration(
//                 gradient: const LinearGradient(
//                   colors: [AppColors.accent, AppColors.blue],
//                 ),
//                 borderRadius: BorderRadius.circular(14),
//               ),
//               child: Center(
//                 child: Text(
//                   (booking['userName'] ?? '?').split(' ').map((n) => n.isNotEmpty ? n[0] : '').take(2).join(),
//                   style: const TextStyle(
//                     color: Colors.white,
//                     fontSize: 16,
//                     fontWeight: FontWeight.bold,
//                   ),
//                 ),
//               ),
//             ),
//             const SizedBox(width: 14),
//             Expanded(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(
//                     booking['userName'] ?? 'Unknown',
//                     style: GoogleFonts.poppins(
//                       fontSize: 15,
//                       fontWeight: FontWeight.w600,
//                       color: AppColors.textPrimary,
//                     ),
//                   ),
//                   const SizedBox(height: 2),
//                   Text(
//                     booking['userEmail'] ?? 'No email',
//                     style: GoogleFonts.poppins(
//                       fontSize: 12,
//                       color: AppColors.textMuted,
//                     ),
//                   ),
//                   Text(
//                     booking['userPhone'] ?? 'No phone',
//                     style: GoogleFonts.poppins(
//                       fontSize: 12,
//                       color: AppColors.textMuted,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ],
//         ),

//         const SizedBox(height: 16),

//         // Event details card
//         Container(
//           padding: const EdgeInsets.all(16),
//           decoration: BoxDecoration(
//             color: Colors.black.withOpacity(0.2),
//             borderRadius: BorderRadius.circular(16),
//             border: Border.all(color: AppColors.border),
//           ),
//           child: Column(
//             children: [
//               Row(
//                 children: [
//                   Expanded(
//                     child: _buildDetailItem(
//                       icon: Icons.event_rounded,
//                       label: 'Event Type',
//                       value: booking['eventType'] ?? 'N/A',
//                     ),
//                   ),
//                   Expanded(
//                     child: _buildDetailItem(
//                       icon: Icons.people_rounded,
//                       label: 'Guests',
//                       value: '${booking['numberOfPeople'] ?? 0} people',
//                     ),
//                   ),
//                 ],
//               ),
//               const SizedBox(height: 12),
//               Row(
//                 children: [
//                   Expanded(
//                     child: _buildDetailItem(
//                       icon: Icons.calendar_today_rounded,
//                       label: 'Date/Time',
//                       value: booking['eventDate'] != null
//                           ? _formatDate(booking['eventDate'])
//                           : 'Not set',
//                     ),
//                   ),
//                 ],
//               ),
//               const SizedBox(height: 12),
//               Row(
//                 children: [
//                   Expanded(
//                     child: _buildDetailItem(
//                       icon: Icons.location_on_rounded,
//                       label: 'Location',
//                       value: locationAddress,
//                     ),
//                   ),
//                   Expanded(
//                     child: _buildDetailItem(
//                       icon: Icons.currency_pound,
//                       label: 'Est. Price',
//                       value: '£$estimatedPrice',
//                     ),
//                   ),
//                 ],
//               ),
//             ],
//           ),
//         ),

//         // Special requests if any
//         if (specialRequests.isNotEmpty) ...[
//           const SizedBox(height: 12),
//           Container(
//             padding: const EdgeInsets.all(12),
//             decoration: BoxDecoration(
//               color: Colors.blue.withOpacity(0.1),
//               borderRadius: BorderRadius.circular(12),
//               border: Border.all(color: Colors.blue.withOpacity(0.3)),
//             ),
//             child: Row(
//               children: [
//                 const Icon(
//                   Icons.info_outline_rounded,
//                   color: Colors.blue,
//                   size: 16,
//                 ),
//                 const SizedBox(width: 8),
//                 Expanded(
//                   child: Text(
//                     specialRequests,
//                     style: GoogleFonts.poppins(
//                       fontSize: 12,
//                       color: AppColors.textMuted,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ],

//         // Quote info if quoted
//         if (booking['adminQuote'] != null) ...[
//           const SizedBox(height: 12),
//           Container(
//             padding: const EdgeInsets.all(12),
//             decoration: BoxDecoration(
//               color: Colors.green.withOpacity(0.1),
//               borderRadius: BorderRadius.circular(12),
//               border: Border.all(color: Colors.green.withOpacity(0.3)),
//             ),
//             child: Row(
//               children: [
//                 const Icon(
//                   Icons.currency_pound,
//                   color: Colors.green,
//                   size: 16,
//                 ),
//                 const SizedBox(width: 8),
//                 Text(
//                   'Quote sent: £${booking['adminQuote']}',
//                   style: GoogleFonts.poppins(
//                     fontSize: 13,
//                     fontWeight: FontWeight.w600,
//                     color: Colors.green,
//                   ),
//                 ),
//                 const SizedBox(width: 8),
//                 Container(
//                   width: 1,
//                   height: 14,
//                   color: Colors.green.withOpacity(0.3),
//                 ),
//                 const SizedBox(width: 8),
//                 Icon(
//                   Icons.access_time_rounded,
//                   size: 12,
//                   color: Colors.green.withOpacity(0.7),
//                 ),
//                 const SizedBox(width: 4),
//                 Text(
//                   booking['quotedAt'] != null
//                       ? _formatDate(booking['quotedAt'])
//                       : 'Just now',
//                   style: GoogleFonts.poppins(
//                     fontSize: 11,
//                     color: Colors.green.withOpacity(0.7),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ],

//         // Admin notes if any
//         if (adminNotes.isNotEmpty) ...[
//           const SizedBox(height: 12),
//           Container(
//             padding: const EdgeInsets.all(12),
//             decoration: BoxDecoration(
//               color: AppColors.card,
//               borderRadius: BorderRadius.circular(12),
//               border: Border.all(color: AppColors.border),
//             ),
//             child: Row(
//               children: [
//                 const Icon(
//                   Icons.note_rounded,
//                   color: AppColors.accent,
//                   size: 16,
//                 ),
//                 const SizedBox(width: 8),
//                 Expanded(
//                   child: Text(
//                     adminNotes,
//                     style: GoogleFonts.poppins(
//                       fontSize: 12,
//                       color: AppColors.textMuted,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ],

//         const SizedBox(height: 16),

//         // Action buttons based on status
//         if (booking['status'] == 'pending')
//           Row(
//             children: [
//               Expanded(
//                 child: _buildActionButton(
//                   label: 'View & Quote',
//                   icon: Icons.currency_pound,
//                   color: AppColors.accent,
//                   onTap: () => _showQuoteDialog(booking),
//                 ),
//               ),
//               const SizedBox(width: 10),
//               Expanded(
//                 child: _buildActionButton(
//                   label: 'Reject',
//                   icon: Icons.close_rounded,
//                   color: Colors.red,
//                   onTap: () => _showRejectDialog(booking),
//                 ),
//               ),
//             ],
//           ),

//         if (booking['status'] == 'quoted')
//           Row(
//             children: [
//               Expanded(
//                 child: _buildActionButton(
//                   label: 'Approve',
//                   icon: Icons.check_rounded,
//                   color: Colors.green,
//                   onTap: () => _updateBookingStatus(booking['id'], 'approved', notes: 'Approved by admin'),
//                 ),
//               ),
//               const SizedBox(width: 10),
//               Expanded(
//                 child: _buildActionButton(
//                   label: 'Reject',
//                   icon: Icons.close_rounded,
//                   color: Colors.red,
//                   onTap: () => _showRejectDialog(booking),
//                 ),
//               ),
//             ],
//           ),

//         if (booking['status'] == 'approved' || booking['status'] == 'rejected')
//           Row(
//             children: [
//               Expanded(
//                 child: _buildActionButton(
//                   label: 'View Details',
//                   icon: Icons.visibility_rounded,
//                   color: AppColors.blue,
//                   onTap: () => _showEventDetails(booking),
//                 ),
//               ),
//               const SizedBox(width: 10),
//               Expanded(
//                 child: _buildActionButton(
//                   label: 'Contact',
//                   icon: Icons.message_rounded,
//                   color: AppColors.accent,
//                   onTap: () => _showContactDialog(booking),
//                 ),
//               ),
//             ],
//           ),

//         // Delete button (always available)
//         const SizedBox(height: 8),
//         Align(
//           alignment: Alignment.centerRight,
//           child: TextButton.icon(
//             onPressed: () => _showDeleteConfirmation(booking),
//             icon: Icon(Icons.delete_outline_rounded, size: 16, color: Colors.red.withOpacity(0.7)),
//             label: Text(
//               'Delete',
//               style: GoogleFonts.poppins(
//                 fontSize: 11,
//                 color: Colors.red.withOpacity(0.7),
//               ),
//             ),
//           ),
//         ),
//       ],
//     ),
//   );
// }
//   Widget _buildDetailItem({
//     required IconData icon,
//     required String label,
//     required String value,
//   }) {
//     return Row(
//       children: [
//         Icon(icon, size: 14, color: AppColors.textMuted),
//         const SizedBox(width: 6),
//         Expanded(
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text(
//                 label,
//                 style: GoogleFonts.poppins(
//                   fontSize: 10,
//                   color: AppColors.textMuted,
//                 ),
//               ),
//               Text(
//                 value,
//                 style: GoogleFonts.poppins(
//                   fontSize: 12,
//                   fontWeight: FontWeight.w500,
//                   color: AppColors.textPrimary,
//                 ),
//                 maxLines: 1,
//                 overflow: TextOverflow.ellipsis,
//               ),
//             ],
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _buildActionButton({
//     required String label,
//     required IconData icon,
//     required Color color,
//     required VoidCallback onTap,
//   }) {
//     return Container(
//       height: 40,
//       decoration: BoxDecoration(
//         gradient: LinearGradient(
//           colors: [color.withOpacity(0.2), color.withOpacity(0.1)],
//         ),
//         borderRadius: BorderRadius.circular(10),
//         border: Border.all(color: color.withOpacity(0.3)),
//       ),
//       child: Material(
//         color: Colors.transparent,
//         child: InkWell(
//           onTap: onTap,
//           borderRadius: BorderRadius.circular(10),
//           child: Row(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               Icon(icon, color: color, size: 16),
//               const SizedBox(width: 6),
//               Text(
//                 label,
//                 style: GoogleFonts.poppins(
//                   fontSize: 12,
//                   color: color,
//                   fontWeight: FontWeight.w500,
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   // ==================== QUOTE DIALOG ====================
//   void _showQuoteDialog(Map<String, dynamic> booking) {
//     final priceController = TextEditingController();
//     final notesController = TextEditingController();

//     showDialog(
//       context: context,
//       builder: (context) => AlertDialog(
//         backgroundColor: AppColors.card,
//         shape: RoundedRectangleBorder(
//           borderRadius: BorderRadius.circular(24),
//         ),
//         title: Row(
//           children: [
//             Container(
//               padding: const EdgeInsets.all(8),
//               decoration: BoxDecoration(
//                 gradient: const LinearGradient(
//                   colors: [AppColors.accent, AppColors.blue],
//                 ),
//                 borderRadius: BorderRadius.circular(12),
//               ),
//               child: const Icon(
//                 Icons.currency_pound,
//                 color: Colors.white,
//                 size: 20,
//               ),
//             ),
//             const SizedBox(width: 12),
//             Text(
//               'Send Quote',
//               style: GoogleFonts.poppins(
//                 fontSize: 20,
//                 fontWeight: FontWeight.w700,
//                 color: AppColors.textPrimary,
//               ),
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
//               // Event summary
//               Container(
//                 padding: const EdgeInsets.all(12),
//                 decoration: BoxDecoration(
//                   color: Colors.black.withOpacity(0.2),
//                   borderRadius: BorderRadius.circular(12),
//                 ),
//                 child: Column(
//                   children: [
//                     Row(
//                       children: [
//                         Icon(Icons.event_rounded, size: 14, color: AppColors.accent),
//                         const SizedBox(width: 8),
//                         Text(
//                           '${booking['eventType']} • ${booking['numberOfPeople']} guests',
//                           style: GoogleFonts.poppins(
//                             fontSize: 13,
//                             color: AppColors.textPrimary,
//                           ),
//                         ),
//                       ],
//                     ),
//                     const SizedBox(height: 4),
//                     Row(
//                       children: [
//                         Icon(Icons.calendar_today_rounded, size: 14, color: AppColors.textMuted),
//                         const SizedBox(width: 8),
//                         Text(
//                           booking['eventDate'] != null
//                               ? _formatDate(booking['eventDate'])
//                               : 'Date not set',
//                           style: GoogleFonts.poppins(
//                             fontSize: 12,
//                             color: AppColors.textMuted,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ],
//                 ),
//               ),

//               const SizedBox(height: 16),

//               // Price input
//               Text(
//                 'Quote Price (£)',
//                 style: GoogleFonts.poppins(
//                   fontSize: 13,
//                   fontWeight: FontWeight.w500,
//                   color: AppColors.textMuted,
//                 ),
//               ),
//               const SizedBox(height: 6),
//               Container(
//                 decoration: BoxDecoration(
//                   color: Colors.black.withOpacity(0.2),
//                   borderRadius: BorderRadius.circular(12),
//                   border: Border.all(color: AppColors.border),
//                 ),
//                 child: TextFormField(
//                   controller: priceController,
//                   keyboardType: TextInputType.number,
//                   style: GoogleFonts.poppins(
//                     color: AppColors.textPrimary,
//                     fontSize: 14,
//                   ),
//                   decoration: InputDecoration(
//                     prefixIcon: const Icon(Icons.currency_pound, color: AppColors.accent),
//                     hintText: 'Enter amount',
//                     hintStyle: GoogleFonts.poppins(
//                       color: AppColors.textMuted,
//                       fontSize: 13,
//                     ),
//                     border: InputBorder.none,
//                     contentPadding: const EdgeInsets.symmetric(vertical: 12),
//                   ),
//                 ),
//               ),

//               const SizedBox(height: 16),

//               // Notes
//               Text(
//                 'Additional Notes (Optional)',
//                 style: GoogleFonts.poppins(
//                   fontSize: 13,
//                   fontWeight: FontWeight.w500,
//                   color: AppColors.textMuted,
//                 ),
//               ),
//               const SizedBox(height: 6),
//               Container(
//                 decoration: BoxDecoration(
//                   color: Colors.black.withOpacity(0.2),
//                   borderRadius: BorderRadius.circular(12),
//                   border: Border.all(color: AppColors.border),
//                 ),
//                 child: TextFormField(
//                   controller: notesController,
//                   maxLines: 3,
//                   style: GoogleFonts.poppins(
//                     color: AppColors.textPrimary,
//                     fontSize: 13,
//                   ),
//                   decoration: InputDecoration(
//                     hintText: 'Add any notes or special instructions...',
//                     hintStyle: GoogleFonts.poppins(
//                       color: AppColors.textMuted,
//                       fontSize: 12,
//                     ),
//                     border: InputBorder.none,
//                     contentPadding: const EdgeInsets.all(12),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context),
//             child: Text(
//               'Cancel',
//               style: GoogleFonts.poppins(
//                 color: AppColors.textMuted,
//               ),
//             ),
//           ),
//           Container(
//             decoration: BoxDecoration(
//               gradient: const LinearGradient(
//                 colors: [AppColors.accent, AppColors.blue],
//               ),
//               borderRadius: BorderRadius.circular(12),
//             ),
//             child: TextButton(
//               onPressed: () {
//                 if (priceController.text.isNotEmpty) {
//                   int quotePrice = int.tryParse(priceController.text) ?? 0;
//                   _updateBookingStatus(
//                     booking['id'],
//                     'quoted',
//                     quotePrice: quotePrice,
//                     notes: notesController.text,
//                   );
//                   Navigator.pop(context);
//                 }
//               },
//               child: Text(
//                 'Send Quote',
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

//   // ==================== REJECT DIALOG ====================
//   void _showRejectDialog(Map<String, dynamic> booking) {
//     final reasonController = TextEditingController();

//     showDialog(
//       context: context,
//       builder: (context) => AlertDialog(
//         backgroundColor: AppColors.card,
//         shape: RoundedRectangleBorder(
//           borderRadius: BorderRadius.circular(24),
//         ),
//         title: Row(
//           children: [
//             Container(
//               padding: const EdgeInsets.all(8),
//               decoration: BoxDecoration(
//                 color: Colors.red.withOpacity(0.1),
//                 borderRadius: BorderRadius.circular(12),
//               ),
//               child: const Icon(
//                 Icons.warning_rounded,
//                 color: Colors.red,
//                 size: 20,
//               ),
//             ),
//             const SizedBox(width: 12),
//             Text(
//               'Reject Request',
//               style: GoogleFonts.poppins(
//                 fontSize: 20,
//                 fontWeight: FontWeight.w700,
//                 color: AppColors.textPrimary,
//               ),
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
//               Text(
//                 'Are you sure you want to reject this event request?',
//                 style: GoogleFonts.poppins(
//                   fontSize: 14,
//                   color: AppColors.textMuted,
//                 ),
//               ),
//               const SizedBox(height: 16),
//               Text(
//                 'Reason (Optional)',
//                 style: GoogleFonts.poppins(
//                   fontSize: 13,
//                   fontWeight: FontWeight.w500,
//                   color: AppColors.textMuted,
//                 ),
//               ),
//               const SizedBox(height: 6),
//               Container(
//                 decoration: BoxDecoration(
//                   color: Colors.black.withOpacity(0.2),
//                   borderRadius: BorderRadius.circular(12),
//                   border: Border.all(color: AppColors.border),
//                 ),
//                 child: TextFormField(
//                   controller: reasonController,
//                   maxLines: 3,
//                   style: GoogleFonts.poppins(
//                     color: AppColors.textPrimary,
//                     fontSize: 13,
//                   ),
//                   decoration: InputDecoration(
//                     hintText: 'Enter rejection reason...',
//                     hintStyle: GoogleFonts.poppins(
//                       color: AppColors.textMuted,
//                       fontSize: 12,
//                     ),
//                     border: InputBorder.none,
//                     contentPadding: const EdgeInsets.all(12),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context),
//             child: Text(
//               'Cancel',
//               style: GoogleFonts.poppins(
//                 color: AppColors.textMuted,
//               ),
//             ),
//           ),
//           Container(
//             decoration: BoxDecoration(
//               gradient: const LinearGradient(
//                 colors: [Colors.red, Color(0xFFFF6B6B)],
//               ),
//               borderRadius: BorderRadius.circular(12),
//             ),
//             child: TextButton(
//               onPressed: () {
//                 _updateBookingStatus(
//                   booking['id'],
//                   'rejected',
//                   notes: reasonController.text,
//                 );
//                 Navigator.pop(context);
//               },
//               child: Text(
//                 'Reject',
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

//   // ==================== DELETE CONFIRMATION ====================
//   void _showDeleteConfirmation(Map<String, dynamic> booking) {
//     showDialog(
//       context: context,
//       builder: (context) => AlertDialog(
//         backgroundColor: AppColors.card,
//         shape: RoundedRectangleBorder(
//           borderRadius: BorderRadius.circular(24),
//         ),
//         title: Row(
//           children: [
//             Container(
//               padding: const EdgeInsets.all(8),
//               decoration: BoxDecoration(
//                 color: Colors.red.withOpacity(0.1),
//                 borderRadius: BorderRadius.circular(12),
//               ),
//               child: const Icon(
//                 Icons.delete_rounded,
//                 color: Colors.red,
//                 size: 20,
//               ),
//             ),
//             const SizedBox(width: 12),
//             Text(
//               'Delete Booking',
//               style: GoogleFonts.poppins(
//                 fontSize: 20,
//                 fontWeight: FontWeight.w700,
//                 color: AppColors.textPrimary,
//               ),
//             ),
//           ],
//         ),
//         content: Text(
//           'Are you sure you want to delete this booking? This action cannot be undone.',
//           style: GoogleFonts.poppins(
//             fontSize: 14,
//             color: AppColors.textMuted,
//           ),
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context),
//             child: Text(
//               'Cancel',
//               style: GoogleFonts.poppins(
//                 color: AppColors.textMuted,
//               ),
//             ),
//           ),
//           Container(
//             decoration: BoxDecoration(
//               color: Colors.red,
//               borderRadius: BorderRadius.circular(12),
//             ),
//             child: TextButton(
//               onPressed: () {
//                 _deleteBooking(booking['id']);
//                 Navigator.pop(context);
//               },
//               child: Text(
//                 'Delete',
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

//  // ==================== EVENT DETAILS DIALOG ====================
// void _showEventDetails(Map<String, dynamic> booking) {
//   // SAFELY handle location data
//   String locationAddress = 'No address provided';
//   dynamic locationData = booking['location'];
//   double? lat;
//   double? lng;

//   if (locationData != null) {
//     if (locationData is Map) {
//       locationAddress = locationData['address'] ?? 'No address provided';
//       lat = locationData['lat'] is double ? locationData['lat'] : null;
//       lng = locationData['lng'] is double ? locationData['lng'] : null;
//     } else if (locationData is String) {
//       locationAddress = locationData;
//     }
//   }

//   // SAFELY handle special requests
//   String specialRequests = '';
//   if (booking['specialRequests'] != null) {
//     specialRequests = booking['specialRequests'].toString();
//   }

//   // SAFELY handle admin notes
//   String adminNotes = '';
//   if (booking['adminNotes'] != null) {
//     adminNotes = booking['adminNotes'].toString();
//   }

//   // SAFELY handle price
//   int estimatedPrice = 0;
//   if (booking['estimatedPrice'] != null) {
//     if (booking['estimatedPrice'] is int) {
//       estimatedPrice = booking['estimatedPrice'];
//     } else if (booking['estimatedPrice'] is String) {
//       estimatedPrice = int.tryParse(booking['estimatedPrice']) ?? 0;
//     }
//   }

//   showDialog(
//     context: context,
//     builder: (context) => Dialog(
//       backgroundColor: AppColors.card,
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.circular(24),
//       ),
//       child: Container(
//         width: 600,
//         padding: const EdgeInsets.all(24),
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             // Header
//             Row(
//               children: [
//                 Container(
//                   width: 60,
//                   height: 60,
//                   decoration: BoxDecoration(
//                     gradient: const LinearGradient(
//                       colors: [AppColors.accent, AppColors.blue],
//                     ),
//                     borderRadius: BorderRadius.circular(16),
//                   ),
//                   child: Center(
//                     child: Text(
//                       booking['id']?.substring(0, 4) ?? '?',
//                       style: const TextStyle(
//                         color: Colors.white,
//                         fontSize: 16,
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                   ),
//                 ),
//                 const SizedBox(width: 16),
//                 Expanded(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text(
//                         booking['eventType'] ?? 'Unknown Event',
//                         style: GoogleFonts.poppins(
//                           fontSize: 20,
//                           fontWeight: FontWeight.w700,
//                           color: AppColors.textPrimary,
//                         ),
//                       ),
//                       Text(
//                         'Request ID: ${booking['id']?.substring(0, 8) ?? 'N/A'}',
//                         style: GoogleFonts.poppins(
//                           fontSize: 13,
//                           color: AppColors.textMuted,
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//                 Container(
//                   padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//                   decoration: BoxDecoration(
//                     color: _getStatusColor(booking['status']).withOpacity(0.2),
//                     borderRadius: BorderRadius.circular(20),
//                   ),
//                   child: Text(
//                     booking['status']?.toUpperCase() ?? 'UNKNOWN',
//                     style: GoogleFonts.poppins(
//                       fontSize: 12,
//                       color: _getStatusColor(booking['status']),
//                       fontWeight: FontWeight.w600,
//                     ),
//                   ),
//                 ),
//               ],
//             ),

//             const SizedBox(height: 24),

//             // Customer Info
//             _buildDetailSection(
//               title: 'Customer Information',
//               icon: Icons.person_rounded,
//               children: [
//                 _buildDetailRow('Name', booking['userName'] ?? 'N/A'),
//                 _buildDetailRow('Email', booking['userEmail'] ?? 'N/A'),
//                 _buildDetailRow('Phone', booking['userPhone'] ?? 'N/A'),
//               ],
//             ),

//             const SizedBox(height: 16),

//             // Event Details
//             _buildDetailSection(
//               title: 'Event Details',
//               icon: Icons.event_rounded,
//               children: [
//                 _buildDetailRow('Type', booking['eventType'] ?? 'N/A'),
//                 _buildDetailRow('Date/Time', booking['eventDate'] != null
//                     ? _formatDate(booking['eventDate'])
//                     : 'Not set'),
//                 _buildDetailRow('Guests', '${booking['numberOfPeople'] ?? 0} people'),
//                 _buildDetailRow('Location', locationAddress),
//                 if (lat != null && lng != null)
//                   _buildDetailRow('Coordinates',
//                       '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}'),
//                 _buildDetailRow('Est. Price', '£$estimatedPrice'),
//               ],
//             ),

//             const SizedBox(height: 16),

//             // Special Requests
//             if (specialRequests.isNotEmpty)
//               _buildDetailSection(
//                 title: 'Special Requests',
//                 icon: Icons.info_outline_rounded,
//                 children: [
//                   Container(
//                     padding: const EdgeInsets.all(12),
//                     decoration: BoxDecoration(
//                       color: Colors.black.withOpacity(0.2),
//                       borderRadius: BorderRadius.circular(12),
//                     ),
//                     child: Text(
//                       specialRequests,
//                       style: GoogleFonts.poppins(
//                         fontSize: 13,
//                         color: AppColors.textMuted,
//                       ),
//                     ),
//                   ),
//                 ],
//               ),

//             const SizedBox(height: 16),

//             // Quote Info if available
//             if (booking['adminQuote'] != null)
//               _buildDetailSection(
//                 title: 'Quote Information',
//                 icon: Icons.currency_pound,
//                 children: [
//                   _buildDetailRow('Quoted Price', '£${booking['adminQuote']}'),
//                   _buildDetailRow('Quoted At', booking['quotedAt'] != null
//                       ? _formatDate(booking['quotedAt'])
//                       : 'N/A'),
//                   if (adminNotes.isNotEmpty)
//                     _buildDetailRow('Notes', adminNotes),
//                 ],
//               ),

//             const SizedBox(height: 24),

//             // Close button
//             Center(
//               child: Container(
//                 width: 200,
//                 height: 45,
//                 decoration: BoxDecoration(
//                   gradient: const LinearGradient(
//                     colors: [AppColors.accent, AppColors.blue],
//                   ),
//                   borderRadius: BorderRadius.circular(12),
//                 ),
//                 child: Material(
//                   color: Colors.transparent,
//                   child: InkWell(
//                     onTap: () => Navigator.pop(context),
//                     borderRadius: BorderRadius.circular(12),
//                     child: Center(
//                       child: Text(
//                         'Close',
//                         style: GoogleFonts.poppins(
//                           color: Colors.white,
//                           fontSize: 14,
//                           fontWeight: FontWeight.w600,
//                         ),
//                       ),
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     ),
//   );
// }

//   Widget _buildDetailSection({
//     required String title,
//     required IconData icon,
//     required List<Widget> children,
//   }) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Row(
//           children: [
//             Icon(icon, color: AppColors.accent, size: 16),
//             const SizedBox(width: 8),
//             Text(
//               title,
//               style: GoogleFonts.poppins(
//                 fontSize: 15,
//                 fontWeight: FontWeight.w600,
//                 color: AppColors.textPrimary,
//               ),
//             ),
//           ],
//         ),
//         const SizedBox(height: 10),
//         ...children,
//       ],
//     );
//   }

//   Widget _buildDetailRow(String label, String value) {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 6),
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           SizedBox(
//             width: 80,
//             child: Text(
//               label,
//               style: GoogleFonts.poppins(
//                 fontSize: 12,
//                 color: AppColors.textMuted,
//               ),
//             ),
//           ),
//           Expanded(
//             child: Text(
//               value,
//               style: GoogleFonts.poppins(
//                 fontSize: 12,
//                 fontWeight: FontWeight.w500,
//                 color: AppColors.textPrimary,
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   // ==================== CONTACT DIALOG ====================
//   void _showContactDialog(Map<String, dynamic> booking) {
//     showDialog(
//       context: context,
//       builder: (context) => AlertDialog(
//         backgroundColor: AppColors.card,
//         shape: RoundedRectangleBorder(
//           borderRadius: BorderRadius.circular(24),
//         ),
//         title: Row(
//           children: [
//             Container(
//               padding: const EdgeInsets.all(8),
//               decoration: BoxDecoration(
//                 gradient: const LinearGradient(
//                   colors: [AppColors.accent, AppColors.blue],
//                 ),
//                 borderRadius: BorderRadius.circular(12),
//               ),
//               child: const Icon(
//                 Icons.message_rounded,
//                 color: Colors.white,
//                 size: 20,
//               ),
//             ),
//             const SizedBox(width: 12),
//             Text(
//               'Contact Customer',
//               style: GoogleFonts.poppins(
//                 fontSize: 20,
//                 fontWeight: FontWeight.w700,
//                 color: AppColors.textPrimary,
//               ),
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
//               ListTile(
//                 leading: Icon(Icons.email_rounded, color: AppColors.accent),
//                 title: Text(
//                   booking['userEmail'] ?? 'No email',
//                   style: GoogleFonts.poppins(
//                     fontSize: 14,
//                     color: AppColors.textPrimary,
//                   ),
//                 ),
//                 subtitle: Text(
//                   'Email',
//                   style: GoogleFonts.poppins(
//                     fontSize: 11,
//                     color: AppColors.textMuted,
//                   ),
//                 ),
//               ),
//               ListTile(
//                 leading: Icon(Icons.phone_rounded, color: AppColors.blue),
//                 title: Text(
//                   booking['userPhone'] ?? 'No phone',
//                   style: GoogleFonts.poppins(
//                     fontSize: 14,
//                     color: AppColors.textPrimary,
//                   ),
//                 ),
//                 subtitle: Text(
//                   'Phone',
//                   style: GoogleFonts.poppins(
//                     fontSize: 11,
//                     color: AppColors.textMuted,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context),
//             child: Text(
//               'Close',
//               style: GoogleFonts.poppins(
//                 color: AppColors.textMuted,
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:whippy_bois/utlis/app_theme.dart';
import 'package:whippy_bois/utlis/fcm_sender.dart';
import 'package:whippy_bois/web_admin/widgets/admin_shell.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class AdminEventRequestsScreen extends StatefulWidget {
  const AdminEventRequestsScreen({super.key});

  @override
  State<AdminEventRequestsScreen> createState() =>
      _AdminEventRequestsScreenState();
}

class _AdminEventRequestsScreenState extends State<AdminEventRequestsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter =
      'all'; // all, pending, approved, rejected, quoted, accepted, revision
  int _currentPage = 1;
  static const int _pageSize = 10;
  Stream<QuerySnapshot>? _bookingsStream;

  static const String _publicSiteUrl = 'https://whippybois.co.uk';

  String _generateResponseToken() {
    final random = Random.secure();
    final bytes = List<int>.generate(24, (_) => random.nextInt(256));
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '$hex${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}';
  }

  String _responseLink(String bookingId, String action, String token) {
    final encoded = Uri.encodeComponent(token);
    return '$_publicSiteUrl/quote-response/$bookingId'
        '?action=$action&token=$encoded';
  }

  String _quoteMailto(Map<String, dynamic> booking, String token) {
    final email = booking['userEmail']?.toString() ?? '';
    if (email.isEmpty) return '';
    final id = booking['id']?.toString() ?? '';
    final reference = (booking['referenceId'] ?? booking['reference_id'] ?? id)
        .toString();
    final name = booking['userName']?.toString().trim() ?? '';
    final amount = booking['adminQuote'] == null
        ? ''
        : '£${(booking['adminQuote'] as num).toStringAsFixed(2)}';
    final notes = booking['adminNotes']?.toString().trim() ?? '';
    final accept = _responseLink(id, 'accept', token);
    final reject = _responseLink(id, 'reject', token);
    final subject = 'Your Whippy Bois quote - $reference';
    final body = [
      'Hi ${name.isEmpty ? 'there' : name},',
      '',
      'Thanks for your patience - your quote is ready.',
      '',
      'Reference: $reference',
      if (amount.isNotEmpty) 'Quoted amount: $amount',
      if (notes.isNotEmpty) 'Notes: $notes',
      '',
      'Accept your quote:',
      accept,
      '',
      'Decline your quote:',
      reject,
      '',
      'If you have any questions, just reply to this email.',
      '',
      'Whippy Bois',
    ].join('\n');
    return 'mailto:$email?subject=${Uri.encodeComponent(subject)}'
        '&body=${Uri.encodeComponent(body)}';
  }

  Future<bool> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  Future<void> _copyText(String value, String label) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (mounted) {
      _showSnackBar('$label copied');
    }
  }

  Future<String?> _ensureResponseToken(Map<String, dynamic> booking) async {
    final id = booking['id']?.toString() ?? '';
    if (id.isEmpty) return null;
    final existing = booking['responseToken']?.toString().trim() ?? '';
    final legacyApproved = booking['status'] == 'approved';
    if (existing.isNotEmpty && !legacyApproved) return existing;

    final token = existing.isNotEmpty ? existing : _generateResponseToken();
    try {
      await _firestore.collection('eventBookings').doc(id).update({
        'responseToken': token,
        if (legacyApproved) 'status': 'quoted',
        if (legacyApproved) 'quoteSentAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      booking['responseToken'] = token;
      if (legacyApproved) booking['status'] = 'quoted';
      return token;
    } catch (e) {
      if (mounted) {
        _showSnackBar('Could not create response link: $e', isError: true);
      }
      return null;
    }
  }

  Future<void> _addHistory({
    required String bookingId,
    required Map<String, dynamic> current,
    required String toStatus,
    String note = '',
    String actor = 'admin',
  }) async {
    final id = current['referenceId'] ?? current['reference_id'] ?? bookingId;
    try {
      await _firestore.collection('quote_status_history').add({
        'quoteId': bookingId,
        'referenceId': id.toString(),
        'customerName': current['userName']?.toString() ?? '',
        'fromStatus': current['status']?.toString() ?? '',
        'toStatus': toStatus,
        'note': note,
        'actor': actor,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      // History is best-effort; the quote update must still succeed.
    }
  }

  /// Always GBP — strip legacy Rs./PKR/₹ prefixes from stored values.
  String _money(dynamic amount) {
    if (amount == null) return '£0';
    final raw = amount.toString().trim();
    final cleaned = raw
        .replaceAll(
          RegExp(r'^(Rs\.?|PKR|INR|₹|GBP|USD|\$|€)\s*', caseSensitive: false),
          '',
        )
        .replaceAll(',', '')
        .trim();
    final parsed = num.tryParse(cleaned);
    if (parsed != null) {
      return '£${parsed.toStringAsFixed(parsed % 1 == 0 ? 0 : 2)}';
    }
    return '£$cleaned';
  }

  @override
  void initState() {
    super.initState();
    _initializeStream();
    _searchController.addListener(() {
      if (mounted) {
        setState(() => _currentPage = 1);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _initializeStream() {
    setState(() {
      _bookingsStream = _firestore
          .collection('eventBookings')
          .orderBy('createdAt', descending: true)
          .snapshots();
    });
  }

  Future<void> _updateBookingStatus(
    String docId,
    String status, {
    num? quotePrice,
    String? notes,
    String? paymentType,
  }) async {
    try {
      final ref = _firestore.collection('eventBookings').doc(docId);
      final snapshot = await ref.get();
      if (!snapshot.exists) {
        _showSnackBar('Booking not found', isError: true);
        return;
      }
      final current = snapshot.data() ?? <String, dynamic>{};
      final updateData = <String, dynamic>{
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      String? token;
      if (quotePrice != null) {
        token = current['responseToken']?.toString().trim() ?? '';
        if (token.isEmpty) {
          token = _generateResponseToken();
        }
        updateData.addAll({
          'adminQuote': quotePrice,
          'depositOrFull': paymentType,
          'adminNotes': notes ?? '',
          'quoteResponse': 'none', // reset so customer can respond
          'revisionNote': null,
          'responseToken': token,
          'quotedAt': FieldValue.serverTimestamp(),
          'quoteSentAt': FieldValue.serverTimestamp(),
        });
      } else if (notes != null && notes.isNotEmpty) {
        updateData['adminNotes'] = notes;
      }

      await ref.update(updateData);
      await _addHistory(
        bookingId: docId,
        current: current,
        toStatus: status,
        note: quotePrice != null
            ? (notes?.isNotEmpty == true ? notes! : 'Quote sent to customer')
            : notes ?? '',
      );
      await _sendNotificationToCustomer(
        docId,
        status,
        quotePrice,
        current: current,
        token: token,
      );
      _showSnackBar(
        'Booking ${_getStatusMessage(status)}',
        isError: status == 'rejected',
      );
    } catch (e) {
      _showSnackBar('Error updating booking: $e', isError: true);
    }
  }

  Future<void> _sendNotificationToCustomer(
    String bookingId,
    String status,
    num? quotePrice, {
    Map<String, dynamic>? current,
    String? token,
  }) async {
    try {
      String title = '';
      String body = '';

      switch (status) {
        case 'quoted':
        case 'approved':
          title = 'Your quote is ready';
          body =
              '${current?['userName'] ?? 'Hi'}, your quote is ready to review.';
          break;
        case 'rejected':
          title = 'Booking update';
          body =
              'Your event booking request could not be processed at this time.';
          break;
        default:
          return;
      }

      // Resolve the customer so we can push to their device as well.
      String? customerToken;
      String? userId = current?['userId']?.toString();
      try {
        final bookingData =
            current ??
            (await _firestore.collection('eventBookings').doc(bookingId).get())
                .data();
        userId = bookingData?['userId']?.toString();
        if (userId != null && userId.isNotEmpty) {
          final customer = await _firestore
              .collection('customers')
              .doc(userId)
              .get();
          customerToken = customer.data()?['fcmToken']?.toString();
        }
      } catch (e) {
        debugPrint('Booking customer token lookup error: $e');
      }

      final reference =
          (current?['referenceId'] ?? current?['reference_id'] ?? bookingId)
              .toString();
      final data = <String, String>{
        'type': quotePrice != null ? 'quote_sent' : 'booking_update',
        'bookingId': bookingId,
        'referenceId': reference,
        'status': status,
        'targetType': 'booking',
        if (token != null && token.isNotEmpty) ...{
          'acceptLink': _responseLink(bookingId, 'accept', token),
          'rejectLink': _responseLink(bookingId, 'reject', token),
        },
      };

      var tokenSent = false;
      if (customerToken != null && customerToken.isNotEmpty) {
        tokenSent = await FcmSender.sendToToken(
          fcmToken: customerToken,
          title: title,
          body: body,
          data: data,
          channelId: FcmSender.customerChannel,
        );
      }
      // Topic only as a fallback — sending both channels duplicated the push.
      if (!tokenSent && userId != null && userId.isNotEmpty) {
        await FcmSender.sendToTopic(
          topic: 'customer_$userId',
          title: title,
          body: body,
          data: data,
          channelId: FcmSender.customerChannel,
        );
      }

      await _firestore.collection('notifications').add({
        'userId': userId,
        'customerId': userId,
        'bookingId': bookingId,
        'quoteId': bookingId,
        'referenceId': reference,
        'title': title,
        'body': body,
        'message': body,
        'type': quotePrice != null ? 'quote_sent' : 'booking_update',
        'audience': 'customer',
        'forAdmin': false,
        'forCustomer': true,
        'read': false,
        if (token != null && token.isNotEmpty) ...{
          'acceptLink': _responseLink(bookingId, 'accept', token),
          'rejectLink': _responseLink(bookingId, 'reject', token),
        },
        'createdAt': FieldValue.serverTimestamp(),
        'sentAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error sending notification: $e');
    }
  }

  Future<void> _deleteBooking(String docId) async {
    try {
      await _firestore.collection('eventBookings').doc(docId).delete();
      _showSnackBar('Booking deleted successfully');
    } catch (e) {
      _showSnackBar('Error deleting booking: $e', isError: true);
    }
  }

  String _getStatusMessage(String status) {
    switch (status) {
      case 'quoted':
        return 'quoted successfully';
      case 'approved':
        return 'approved successfully';
      case 'rejected':
        return 'rejected';
      default:
        return 'updated';
    }
  }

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

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'quoted':
        return AppColors.blue;
      case 'approved':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      case 'completed':
        return Colors.teal;
      case 'cancelled':
        return Colors.red;
      default:
        return AppColors.textMuted;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'pending':
        return Icons.access_time_rounded;
      case 'quoted':
        return Icons.currency_pound;
      case 'approved':
        return Icons.check_circle_rounded;
      case 'rejected':
        return Icons.cancel_rounded;
      case 'completed':
        return Icons.task_alt_rounded;
      case 'cancelled':
        return Icons.block_rounded;
      default:
        return Icons.help_rounded;
    }
  }

  // Quote response badge color
  Color _quoteResponseColor(String response) {
    switch (response) {
      case 'accepted':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      case 'revision':
        return Colors.purple;
      default:
        return Colors.orange;
    }
  }

  IconData _quoteResponseIcon(String response) {
    switch (response) {
      case 'accepted':
        return Icons.check_circle_rounded;
      case 'rejected':
        return Icons.cancel_rounded;
      case 'revision':
        return Icons.rate_review_rounded;
      default:
        return Icons.hourglass_empty_rounded;
    }
  }

  String _quoteResponseLabel(String response) {
    switch (response) {
      case 'accepted':
        return 'Customer Accepted ✅';
      case 'rejected':
        return 'Customer Rejected ❌';
      case 'revision':
        return 'Revision Requested 📝';
      default:
        return 'Awaiting Customer Response';
    }
  }

  String _formatDate(Timestamp? timestamp) {
    if (timestamp == null) return 'N/A';
    return DateFormat('dd MMM yyyy, hh:mm a').format(timestamp.toDate());
  }

  @override
  Widget build(BuildContext context) {
    return AdminShell(
      currentIndex: 3,
      title: 'Event Bookings',
      body: StreamBuilder<QuerySnapshot>(
        stream: _bookingsStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 60,
                    color: Colors.red.withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Error loading bookings',
                    style: GoogleFonts.poppins(fontSize: 18, color: Colors.red),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _initializeStream,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
              child: CircularProgressIndicator(color: AppColors.accent),
            );
          }

          var bookings = snapshot.data!.docs.map((doc) {
            var data = doc.data() as Map<String, dynamic>;
            data['id'] = doc.id;
            return data;
          }).toList();

          // Stats
          int pendingCount = bookings
              .where((b) => b['status'] == 'pending')
              .length;
          int quotedCount = bookings
              .where(
                (b) => b['status'] == 'quoted' || b['status'] == 'approved',
              )
              .length;
          int completedCount = bookings
              .where((b) => b['status'] == 'completed')
              .length;
          int cancelledCount = bookings
              .where((b) => b['status'] == 'cancelled')
              .length;

          // Customer response counts
          int awaitingResponse = bookings
              .where(
                (b) =>
                    b['adminQuote'] != null &&
                    (b['quoteResponse'] == null ||
                        b['quoteResponse'] == 'none'),
              )
              .length;
          int customerAccepted = bookings
              .where((b) => b['quoteResponse'] == 'accepted')
              .length;
          int customerRevision = bookings
              .where((b) => b['quoteResponse'] == 'revision')
              .length;

          // Apply filters
          var filteredBookings = bookings.where((booking) {
            if (_selectedFilter == 'awaiting_response') {
              return booking['adminQuote'] != null &&
                  (booking['quoteResponse'] == null ||
                      booking['quoteResponse'] == 'none');
            }
            if (_selectedFilter == 'accepted') {
              return booking['quoteResponse'] == 'accepted';
            }
            if (_selectedFilter == 'revision') {
              return booking['quoteResponse'] == 'revision';
            }
            if (_selectedFilter == 'quoted') {
              return booking['status'] == 'quoted' ||
                  booking['status'] == 'approved';
            }
            if (_selectedFilter != 'all' &&
                booking['status'] != _selectedFilter) {
              return false;
            }
            if (_searchController.text.isNotEmpty) {
              String query = _searchController.text.toLowerCase();
              return (booking['userName']?.toLowerCase() ?? '').contains(
                    query,
                  ) ||
                  (booking['eventType']?.toLowerCase() ?? '').contains(query) ||
                  (booking['id']?.toLowerCase() ?? '').contains(query) ||
                  (booking['location']?['address']?.toLowerCase() ?? '')
                      .contains(query);
            }
            return true;
          }).toList();

          // Also apply search when filter is 'all'
          if (_selectedFilter == 'all' && _searchController.text.isNotEmpty) {
            String query = _searchController.text.toLowerCase();
            filteredBookings = bookings
                .where(
                  (b) =>
                      (b['userName']?.toLowerCase() ?? '').contains(query) ||
                      (b['eventType']?.toLowerCase() ?? '').contains(query) ||
                      (b['id']?.toLowerCase() ?? '').contains(query) ||
                      (b['location']?['address']?.toLowerCase() ?? '').contains(
                        query,
                      ),
                )
                .toList();
          }

          final totalPages = max(
            1,
            (filteredBookings.length / _pageSize).ceil(),
          );
          final safePage = _currentPage.clamp(1, totalPages).toInt();
          final pagedBookings = filteredBookings
              .skip((safePage - 1) * _pageSize)
              .take(_pageSize)
              .toList();

          return LayoutBuilder(
            builder: (context, outerConstraints) {
              final isNarrow =
                  outerConstraints.maxWidth < 700 ||
                  MediaQuery.sizeOf(context).width < 700;
              final pad = isNarrow ? 12.0 : 24.0;

              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(pad, pad, pad, pad + 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header — always stacks on phone so badge/export never clip
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Event Requests',
                          style: GoogleFonts.poppins(
                            fontSize: isNarrow ? 20 : 24,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${bookings.length} total  •  $pendingCount pending  •  $completedCount completed  •  $cancelledCount cancelled',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                        if (awaitingResponse > 0 || customerRevision > 0) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              if (awaitingResponse > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.withValues(
                                      alpha: 0.15,
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: Colors.orange.withValues(
                                        alpha: 0.4,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.hourglass_empty_rounded,
                                        color: Colors.orange,
                                        size: 14,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        isNarrow
                                            ? '$awaitingResponse awaiting'
                                            : '$awaitingResponse Awaiting Customer Response',
                                        style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          color: Colors.orange,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              if (customerRevision > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.purple.withValues(
                                      alpha: 0.15,
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: Colors.purple.withValues(
                                        alpha: 0.4,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.rate_review_rounded,
                                        color: Colors.purple,
                                        size: 14,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        isNarrow
                                            ? '$customerRevision revision'
                                            : '$customerRevision Revision${customerRevision > 1 ? 's' : ''} Requested',
                                        style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          color: Colors.purple,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 10),
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => _exportReport(bookings),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              height: 40,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    AppColors.accent.withValues(alpha: 0.2),
                                    AppColors.blue.withValues(alpha: 0.1),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.download_rounded,
                                    color: AppColors.accent,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    isNarrow ? 'Export' : 'Export Report',
                                    style: GoogleFonts.poppins(
                                      color: AppColors.accent,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // Search + Filter
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final stack = constraints.maxWidth < 560;
                        final searchField = Container(
                          height: 50,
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
                              hintText: stack
                                  ? 'Search requests...'
                                  : 'Search by customer, event type, location...',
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
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 14,
                              ),
                            ),
                          ),
                        );
                        final filterDropdown = Container(
                          width: stack ? double.infinity : 220,
                          height: 50,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: AppColors.card,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: DropdownButton<String>(
                            value: _selectedFilter,
                            dropdownColor: AppColors.card,
                            isExpanded: true,
                            underline: const SizedBox(),
                            icon: const Icon(
                              Icons.arrow_drop_down_rounded,
                              color: AppColors.textMuted,
                            ),
                            style: GoogleFonts.poppins(
                              color: AppColors.textPrimary,
                              fontSize: 13,
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'all',
                                child: Text('All Requests'),
                              ),
                              DropdownMenuItem(
                                value: 'pending',
                                child: Text('Pending'),
                              ),
                              DropdownMenuItem(
                                value: 'quoted',
                                child: Text('Quote Sent / Awaiting'),
                              ),
                              DropdownMenuItem(
                                value: 'awaiting_response',
                                child: Text('Awaiting Customer Response'),
                              ),
                              DropdownMenuItem(
                                value: 'accepted',
                                child: Text('Customer Accepted ✅'),
                              ),
                              DropdownMenuItem(
                                value: 'revision',
                                child: Text('Revision Requested 📝'),
                              ),
                              DropdownMenuItem(
                                value: 'completed',
                                child: Text('Completed'),
                              ),
                              DropdownMenuItem(
                                value: 'rejected',
                                child: Text('Rejected'),
                              ),
                              DropdownMenuItem(
                                value: 'cancelled',
                                child: Text('Cancelled'),
                              ),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                setState(() {
                                  _selectedFilter = value;
                                  _currentPage = 1;
                                });
                              }
                            },
                          ),
                        );

                        if (stack) {
                          return Column(
                            children: [
                              searchField,
                              const SizedBox(height: 12),
                              filterDropdown,
                            ],
                          );
                        }

                        return Row(
                          children: [
                            Expanded(flex: 2, child: searchField),
                            const SizedBox(width: 12),
                            filterDropdown,
                          ],
                        );
                      },
                    ),

                    const SizedBox(height: 24),

                    Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Text(
                        filteredBookings.isEmpty
                            ? '0 requests found'
                            : 'Showing ${(safePage - 1) * _pageSize + 1}-${min(safePage * _pageSize, filteredBookings.length)} of ${filteredBookings.length} requests',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    ...pagedBookings.map(
                      (booking) => _buildEventRequestCard(booking),
                    ),

                    if (filteredBookings.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.all(50),
                          child: Column(
                            children: [
                              Icon(
                                Icons.event_busy_rounded,
                                size: 80,
                                color: AppColors.textMuted.withValues(
                                  alpha: 0.3,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No event requests found',
                                style: GoogleFonts.poppins(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                'Try adjusting your filters',
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    if (filteredBookings.isNotEmpty && totalPages > 1)
                      _buildPagination(totalPages, safePage),

                    const SizedBox(height: 20),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildPagination(int totalPages, int currentPage) {
    final items = <int?>[];
    if (totalPages <= 7) {
      items.addAll(List<int>.generate(totalPages, (i) => i + 1));
    } else {
      items.add(1);
      if (currentPage > 3) items.add(null);
      for (
        var page = max(2, currentPage - 1);
        page <= min(totalPages - 1, currentPage + 1);
        page++
      ) {
        items.add(page);
      }
      if (currentPage < totalPages - 2) items.add(null);
      items.add(totalPages);
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        runSpacing: 8,
        children: [
          _paginationButton(
            icon: Icons.chevron_left_rounded,
            onTap: currentPage > 1
                ? () => setState(() => _currentPage = currentPage - 1)
                : null,
          ),
          for (final item in items)
            if (item == null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  '…',
                  style: GoogleFonts.poppins(color: AppColors.textMuted),
                ),
              )
            else
              _paginationButton(
                label: '$item',
                selected: item == currentPage,
                onTap: () => setState(() => _currentPage = item),
              ),
          _paginationButton(
            icon: Icons.chevron_right_rounded,
            onTap: currentPage < totalPages
                ? () => setState(() => _currentPage = currentPage + 1)
                : null,
          ),
        ],
      ),
    );
  }

  Widget _paginationButton({
    IconData? icon,
    String? label,
    bool selected = false,
    VoidCallback? onTap,
  }) {
    final disabled = onTap == null;
    final contentColor = disabled
        ? AppColors.textMuted.withValues(alpha: 0.4)
        : selected
        ? Colors.black
        : AppColors.textPrimary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.accent : AppColors.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.accent : AppColors.border,
          ),
        ),
        child: icon != null
            ? Icon(icon, size: 20, color: contentColor)
            : Text(
                label ?? '',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: contentColor,
                ),
              ),
      ),
    );
  }

  Widget _buildEventRequestCard(Map<String, dynamic> booking) {
    final statusColor = _getStatusColor(booking['status'] ?? 'pending');
    final statusIcon = _getStatusIcon(booking['status'] ?? 'pending');

    String locationAddress = 'No address provided';
    dynamic locationData = booking['location'];
    if (locationData != null) {
      if (locationData is Map) {
        locationAddress = locationData['address'] ?? 'No address provided';
      } else if (locationData is String) {
        locationAddress = locationData;
      }
    }

    String specialRequests = booking['specialRequests']?.toString() ?? '';
    String adminNotes = booking['adminNotes']?.toString() ?? '';

    int estimatedPrice = 0;
    if (booking['estimatedPrice'] != null) {
      if (booking['estimatedPrice'] is int) {
        estimatedPrice = booking['estimatedPrice'];
      } else if (booking['estimatedPrice'] is String) {
        estimatedPrice = int.tryParse(booking['estimatedPrice']) ?? 0;
      }
    }

    // Quote response data
    String quoteResponse = (booking['quoteResponse'] ?? 'none')
        .toString()
        .trim()
        .toLowerCase();
    bool hasQuote = booking['adminQuote'] != null;
    bool awaitingResponse = hasQuote && quoteResponse == 'none';
    bool customerAccepted = quoteResponse == 'accepted';
    bool customerRejected = quoteResponse == 'rejected';
    bool customerRevision = quoteResponse == 'revision';
    String? revisionNote = booking['revisionNote']?.toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: customerRevision
              ? Colors.purple.withValues(alpha: 0.6)
              : awaitingResponse
              ? Colors.orange.withValues(alpha: 0.4)
              : customerAccepted
              ? Colors.green.withValues(alpha: 0.4)
              : statusColor.withValues(alpha: 0.3),
          width: customerRevision ? 2.0 : 1.0,
        ),
        boxShadow: [
          if (customerRevision)
            BoxShadow(
              color: Colors.purple.withValues(alpha: 0.15),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
        ],
      ),
      child: Column(
        children: [
          // Header row — wraps on narrow screens
          LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 420;
              final idChip = Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, color: statusColor, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      booking['id']?.substring(0, 8) ?? 'N/A',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: statusColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              );
              final statusChip = Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  (booking['status'] ?? 'UNKNOWN').toString().toUpperCase(),
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              );
              final submitted = Text(
                'Submitted: ${_formatDate(booking['createdAt'])}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              );

              if (isNarrow) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [idChip, statusChip],
                    ),
                    const SizedBox(height: 8),
                    submitted,
                  ],
                );
              }

              return Row(
                children: [
                  idChip,
                  const SizedBox(width: 8),
                  statusChip,
                  const SizedBox(width: 8),
                  Expanded(child: submitted),
                ],
              );
            },
          ),

          const SizedBox(height: 16),

          // Customer info
          Row(
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.accent, AppColors.blue],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Text(
                    (booking['userName'] ?? '?')
                        .split(' ')
                        .map((n) => n.isNotEmpty ? n[0] : '')
                        .take(2)
                        .join(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      booking['userName'] ?? 'Unknown',
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      booking['userEmail'] ?? 'No email',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                    Text(
                      booking['userPhone'] ?? 'No phone',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Event details
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildDetailItem(
                        icon: Icons.event_rounded,
                        label: 'Event Type',
                        value: booking['eventType'] ?? 'N/A',
                      ),
                    ),
                    Expanded(
                      child: _buildDetailItem(
                        icon: Icons.people_rounded,
                        label: 'Guests',
                        value: '${booking['numberOfPeople'] ?? 0} people',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildDetailItem(
                        icon: Icons.calendar_today_rounded,
                        label: 'Date/Time',
                        value: booking['eventDate'] != null
                            ? _formatDate(booking['eventDate'])
                            : 'Not set',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildDetailItem(
                  icon: Icons.location_on_rounded,
                  label: 'Location',
                  value: locationAddress,
                ),
                const SizedBox(height: 12),
                _buildDetailItem(
                  icon: Icons.currency_pound,
                  label: 'Est. Price',
                  value: _money(estimatedPrice),
                ),
              ],
            ),
          ),

          // Special requests
          if (specialRequests.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    color: Colors.blue,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      specialRequests,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Quote sent info
          if (hasQuote) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.currency_pound,
                        color: Colors.green,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Quote sent: ${_money(booking['adminQuote'])}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.green,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.access_time_rounded,
                        size: 12,
                        color: Colors.green.withValues(alpha: 0.7),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          booking['quotedAt'] != null
                              ? _formatDate(booking['quotedAt'])
                              : 'Just now',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: Colors.green.withValues(alpha: 0.7),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],

          // ── CUSTOMER RESPONSE BANNER ──
          if (hasQuote) ...[
            const SizedBox(height: 12),
            _buildCustomerResponseBanner(
              quoteResponse: quoteResponse,
              awaitingResponse: awaitingResponse,
              customerAccepted: customerAccepted,
              customerRejected: customerRejected,
              customerRevision: customerRevision,
              revisionNote: revisionNote,
              respondedAt: booking['customerRespondedAt'],
            ),
          ],

          // Admin notes
          if (adminNotes.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.note_rounded,
                    color: AppColors.accent,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      adminNotes,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 16),

          // Action buttons
          if (booking['status'] == 'pending')
            Row(
              children: [
                Expanded(
                  child: _buildActionButton(
                    label: 'View & Quote',
                    icon: Icons.currency_pound,
                    color: AppColors.accent,
                    onTap: () => _showQuoteDialog(booking),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildActionButton(
                    label: 'Reject',
                    icon: Icons.close_rounded,
                    color: Colors.red,
                    onTap: () => _showRejectDialog(booking),
                  ),
                ),
              ],
            ),

          if (booking['status'] == 'quoted' ||
              booking['status'] == 'approved') ...[
            if (customerRevision)
              Row(
                children: [
                  Expanded(
                    child: _buildActionButton(
                      label: 'Send New Quote',
                      icon: Icons.currency_pound,
                      color: AppColors.accent,
                      onTap: () => _showQuoteDialog(booking),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildActionButton(
                      label: 'Response Links',
                      icon: Icons.link_rounded,
                      color: AppColors.blue,
                      onTap: () => _showResponseLinksDialog(booking),
                    ),
                  ),
                ],
              )
            else
              Row(
                children: [
                  Expanded(
                    child: _buildActionButton(
                      label: 'Revise Quote',
                      icon: Icons.edit_rounded,
                      color: AppColors.accent,
                      onTap: () => _showQuoteDialog(booking),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildActionButton(
                      label: 'Response Links',
                      icon: Icons.link_rounded,
                      color: AppColors.blue,
                      onTap: () => _showResponseLinksDialog(booking),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _buildActionButton(
                    label: 'View Details',
                    icon: Icons.visibility_rounded,
                    color: Colors.teal,
                    onTap: () => _showEventDetails(booking),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildActionButton(
                    label: 'Contact',
                    icon: Icons.message_rounded,
                    color: Colors.green,
                    onTap: () => _showContactDialog(booking),
                  ),
                ),
              ],
            ),
          ] else if (booking['status'] == 'rejected' ||
              booking['status'] == 'completed' ||
              booking['status'] == 'cancelled')
            Row(
              children: [
                Expanded(
                  child: _buildActionButton(
                    label: 'View Details',
                    icon: Icons.visibility_rounded,
                    color: AppColors.blue,
                    onTap: () => _showEventDetails(booking),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildActionButton(
                    label: 'Contact',
                    icon: Icons.message_rounded,
                    color: AppColors.accent,
                    onTap: () => _showContactDialog(booking),
                  ),
                ),
              ],
            ),

          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => _showDeleteConfirmation(booking),
              icon: Icon(
                Icons.delete_outline_rounded,
                size: 16,
                color: Colors.red.withValues(alpha: 0.7),
              ),
              label: Text(
                'Delete',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: Colors.red.withValues(alpha: 0.7),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── CUSTOMER RESPONSE BANNER ──
  Widget _buildCustomerResponseBanner({
    required String quoteResponse,
    required bool awaitingResponse,
    required bool customerAccepted,
    required bool customerRejected,
    required bool customerRevision,
    String? revisionNote,
    dynamic respondedAt,
  }) {
    if (awaitingResponse) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.orange.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.hourglass_empty_rounded,
              color: Colors.orange,
              size: 16,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Waiting for customer to respond to quote...',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: Colors.orange,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (customerAccepted) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.green.withValues(alpha: 0.12),
              Colors.teal.withValues(alpha: 0.06),
            ],
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.green.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                color: Colors.green,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Customer Accepted the Quote ✅',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: Colors.green,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'Booking is confirmed and completed.',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: Colors.green.withValues(alpha: 0.7),
                    ),
                  ),
                  if (respondedAt != null)
                    Text(
                      'Responded: ${_formatDate(respondedAt)}',
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: Colors.green.withValues(alpha: 0.6),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (customerRejected) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.red.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.cancel_rounded,
                color: Colors.red,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Customer Rejected the Quote ❌',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: Colors.red,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'Booking has been cancelled.',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: Colors.red.withValues(alpha: 0.7),
                    ),
                  ),
                  if (respondedAt != null)
                    Text(
                      'Responded: ${_formatDate(respondedAt)}',
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: Colors.red.withValues(alpha: 0.6),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (customerRevision) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.purple.withValues(alpha: 0.12),
              Colors.deepPurple.withValues(alpha: 0.06),
            ],
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.purple.withValues(alpha: 0.5),
            width: 1.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.purple.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.rate_review_rounded,
                    color: Colors.purple,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Customer Requested a Revision 📝',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: Colors.purple,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Please review their note and send a new quote.',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: Colors.purple.withValues(alpha: 0.7),
                        ),
                      ),
                      if (respondedAt != null)
                        Text(
                          'Requested: ${_formatDate(respondedAt)}',
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            color: Colors.purple.withValues(alpha: 0.6),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            if (revisionNote != null && revisionNote.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.format_quote_rounded,
                      color: Colors.purple,
                      size: 14,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '"$revisionNote"',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.purple,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildDetailItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, size: 14, color: AppColors.textMuted),
        const SizedBox(width: 6),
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
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                softWrap: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Container(
      height: 40,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withValues(alpha: 0.2), color.withValues(alpha: 0.1)],
        ),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 6),
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 12,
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

  // ==================== QUOTE DIALOG ====================
  void _showQuoteDialog(Map<String, dynamic> booking) {
    final priceController = TextEditingController(
      text: booking['adminQuote']?.toString() ?? '',
    );
    final notesController = TextEditingController(
      text: booking['adminNotes']?.toString() ?? '',
    );
    final paymentType = ValueNotifier<String>(
      (booking['depositOrFull'] ?? 'full').toString(),
    );

    // Pre-fill if re-quoting after revision
    String dialogTitle = 'Send Quote';
    String? revisionNote = booking['revisionNote']?.toString();
    bool isRevision = booking['quoteResponse'] == 'revision';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.accent, AppColors.blue],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isRevision ? Icons.rate_review_rounded : Icons.currency_pound,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              isRevision ? 'Send Revised Quote' : dialogTitle,
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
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
              // Revision note from customer (if any)
              if (isRevision &&
                  revisionNote != null &&
                  revisionNote.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.purple.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.purple.withValues(alpha: 0.3),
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
                            size: 14,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            "Customer's Revision Note:",
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              color: Colors.purple,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '"$revisionNote"',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.purple.withValues(alpha: 0.8),
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // Event summary
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.event_rounded,
                          size: 14,
                          color: AppColors.accent,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${booking['eventType']} • ${booking['numberOfPeople']} guests',
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today_rounded,
                          size: 14,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          booking['eventDate'] != null
                              ? _formatDate(booking['eventDate'])
                              : 'Date not set',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              Text(
                'Quote Price (£)',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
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
                  controller: priceController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: GoogleFonts.poppins(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                  ),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(
                      Icons.currency_pound,
                      color: AppColors.accent,
                    ),
                    hintText: 'Enter amount',
                    hintStyle: GoogleFonts.poppins(
                      color: AppColors.textMuted,
                      fontSize: 13,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              Text(
                'Payment Type',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 6),
              ValueListenableBuilder<String>(
                valueListenable: paymentType,
                builder: (context, value, _) => Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: DropdownButton<String>(
                    value: value == 'deposit' ? 'deposit' : 'full',
                    isExpanded: true,
                    underline: const SizedBox(),
                    dropdownColor: AppColors.card,
                    icon: const Icon(
                      Icons.arrow_drop_down_rounded,
                      color: AppColors.textMuted,
                    ),
                    style: GoogleFonts.poppins(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'full',
                        child: Text('Full Payment'),
                      ),
                      DropdownMenuItem(
                        value: 'deposit',
                        child: Text('Deposit'),
                      ),
                    ],
                    onChanged: (next) {
                      if (next != null) paymentType.value = next;
                    },
                  ),
                ),
              ),

              const SizedBox(height: 16),

              Text(
                'Additional Notes (Optional)',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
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
                  controller: notesController,
                  maxLines: 3,
                  style: GoogleFonts.poppins(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Add any notes or special instructions...',
                    hintStyle: GoogleFonts.poppins(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.all(12),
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
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.accent, AppColors.blue],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: TextButton(
              onPressed: () {
                final quotePrice = num.tryParse(priceController.text.trim());
                if (quotePrice == null || quotePrice <= 0) {
                  _showSnackBar('Enter a valid quote amount', isError: true);
                  return;
                }
                _updateBookingStatus(
                  booking['id'],
                  'quoted',
                  quotePrice: quotePrice,
                  notes: notesController.text.trim(),
                  paymentType: paymentType.value,
                );
                Navigator.pop(context);
              },
              child: Text(
                isRevision ? 'Send Revised Quote' : 'Send Quote',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    ).whenComplete(() {
      priceController.dispose();
      notesController.dispose();
      paymentType.dispose();
    });
  }

  Future<void> _showResponseLinksDialog(Map<String, dynamic> booking) async {
    final token = await _ensureResponseToken(booking);
    if (!mounted) return;
    if (token == null || token.isEmpty) return;

    final id = booking['id']?.toString() ?? '';
    final accept = _responseLink(id, 'accept', token);
    final reject = _responseLink(id, 'reject', token);
    final mailto = _quoteMailto(booking, token);

    Widget linkRow(String label, String url) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.only(left: 12),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: SelectableText(
                    url,
                    maxLines: 2,
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Copy',
                  onPressed: () => _copyText(url, label),
                  icon: const Icon(
                    Icons.copy_rounded,
                    color: AppColors.accent,
                    size: 18,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.accent, AppColors.blue],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.link_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Customer Response Links',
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
          width: 520,
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Automatic email delivery is not available on the free '
                  'Firebase plan. Share these secure links with the customer, '
                  'or open your email app with the quote ready to send.',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: AppColors.textMuted,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 18),
                linkRow('Accept link', accept),
                const SizedBox(height: 14),
                linkRow('Reject link', reject),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () async {
                      if (mailto.isEmpty) {
                        _showSnackBar(
                          'No customer email address',
                          isError: true,
                        );
                        return;
                      }
                      final opened = await _openUrl(mailto);
                      if (!opened) {
                        await _copyText(mailto, 'Email content');
                        if (mounted) {
                          _showSnackBar(
                            'Email app unavailable. Mail content copied.',
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.email_rounded, size: 18),
                    label: Text(
                      'Open email app with quote',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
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
              'Close',
              style: GoogleFonts.poppins(color: AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== REJECT DIALOG ====================
  void _showRejectDialog(Map<String, dynamic> booking) {
    final reasonController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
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
              'Reject Request',
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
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
              Text(
                'Are you sure you want to reject this event request?',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Reason (Optional)',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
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
                  controller: reasonController,
                  maxLines: 3,
                  style: GoogleFonts.poppins(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Enter rejection reason...',
                    hintStyle: GoogleFonts.poppins(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.all(12),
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
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Colors.red, Color(0xFFFF6B6B)],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: TextButton(
              onPressed: () {
                _updateBookingStatus(
                  booking['id'],
                  'rejected',
                  notes: reasonController.text,
                );
                Navigator.pop(context);
              },
              child: Text(
                'Reject',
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

  // ==================== DELETE CONFIRMATION ====================
  void _showDeleteConfirmation(Map<String, dynamic> booking) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.delete_rounded,
                color: Colors.red,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Delete Booking',
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to delete this booking? This action cannot be undone.',
          style: GoogleFonts.poppins(fontSize: 14, color: AppColors.textMuted),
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
            decoration: BoxDecoration(
              color: Colors.red,
              borderRadius: BorderRadius.circular(12),
            ),
            child: TextButton(
              onPressed: () {
                _deleteBooking(booking['id']);
                Navigator.pop(context);
              },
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

  // ==================== EVENT DETAILS DIALOG ====================
  void _showEventDetails(Map<String, dynamic> booking) {
    String locationAddress = 'No address provided';
    dynamic locationData = booking['location'];
    double? lat;
    double? lng;

    if (locationData != null) {
      if (locationData is Map) {
        locationAddress = locationData['address'] ?? 'No address provided';
        lat = locationData['lat'] is double ? locationData['lat'] : null;
        lng = locationData['lng'] is double ? locationData['lng'] : null;
      } else if (locationData is String) {
        locationAddress = locationData;
      }
    }

    String specialRequests = booking['specialRequests']?.toString() ?? '';
    String adminNotes = booking['adminNotes']?.toString() ?? '';

    int estimatedPrice = 0;
    if (booking['estimatedPrice'] != null) {
      if (booking['estimatedPrice'] is int) {
        estimatedPrice = booking['estimatedPrice'];
      } else if (booking['estimatedPrice'] is String) {
        estimatedPrice = int.tryParse(booking['estimatedPrice']) ?? 0;
      }
    }

    String quoteResponse = (booking['quoteResponse'] ?? 'none')
        .toString()
        .trim()
        .toLowerCase();

    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Container(
          width: 600,
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.accent, AppColors.blue],
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Center(
                        child: Text(
                          booking['id']?.substring(0, 4) ?? '?',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            booking['eventType'] ?? 'Unknown Event',
                            style: GoogleFonts.poppins(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            'Request ID: ${booking['id']?.substring(0, 8) ?? 'N/A'}',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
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
                        color: _getStatusColor(
                          booking['status'],
                        ).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        (booking['status'] ?? 'UNKNOWN')
                            .toString()
                            .toUpperCase(),
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: _getStatusColor(booking['status']),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                _buildDetailSection(
                  title: 'Customer Information',
                  icon: Icons.person_rounded,
                  children: [
                    _buildDetailRow('Name', booking['userName'] ?? 'N/A'),
                    _buildDetailRow('Email', booking['userEmail'] ?? 'N/A'),
                    _buildDetailRow('Phone', booking['userPhone'] ?? 'N/A'),
                  ],
                ),

                const SizedBox(height: 16),

                _buildDetailSection(
                  title: 'Event Details',
                  icon: Icons.event_rounded,
                  children: [
                    _buildDetailRow('Type', booking['eventType'] ?? 'N/A'),
                    _buildDetailRow(
                      'Date/Time',
                      booking['eventDate'] != null
                          ? _formatDate(booking['eventDate'])
                          : 'Not set',
                    ),
                    _buildDetailRow(
                      'Guests',
                      '${booking['numberOfPeople'] ?? 0} people',
                    ),
                    _buildDetailRow('Location', locationAddress),
                    if (lat != null && lng != null)
                      _buildDetailRow(
                        'Coordinates',
                        '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}',
                      ),
                    _buildDetailRow('Est. Price', _money(estimatedPrice)),
                  ],
                ),

                if (specialRequests.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _buildDetailSection(
                    title: 'Special Requests',
                    icon: Icons.info_outline_rounded,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          specialRequests,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],

                if (booking['adminQuote'] != null) ...[
                  const SizedBox(height: 16),
                  _buildDetailSection(
                    title: 'Quote Information',
                    icon: Icons.currency_pound,
                    children: [
                      _buildDetailRow(
                        'Quoted Price',
                        _money(booking['adminQuote']),
                      ),
                      if (booking['depositOrFull'] != null)
                        _buildDetailRow(
                          'Payment Type',
                          booking['depositOrFull'] == 'deposit'
                              ? 'Deposit'
                              : 'Full Payment',
                        ),
                      _buildDetailRow(
                        'Quote Sent At',
                        booking['quoteSentAt'] != null
                            ? _formatDate(booking['quoteSentAt'])
                            : booking['quotedAt'] != null
                            ? _formatDate(booking['quotedAt'])
                            : 'N/A',
                      ),
                      if (adminNotes.isNotEmpty)
                        _buildDetailRow('Notes', adminNotes),
                      _buildDetailRow(
                        'Customer Response',
                        _quoteResponseLabel(quoteResponse),
                      ),
                      if (quoteResponse == 'revision' &&
                          booking['revisionNote'] != null &&
                          booking['revisionNote'].toString().isNotEmpty)
                        _buildDetailRow(
                          'Revision Note',
                          '"${booking['revisionNote']}"',
                        ),
                      if (booking['customerRespondedAt'] != null)
                        _buildDetailRow(
                          'Customer Responded At',
                          _formatDate(booking['customerRespondedAt']),
                        ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.accent,
                            side: BorderSide(
                              color: AppColors.accent.withValues(alpha: 0.5),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: () => _showResponseLinksDialog(booking),
                          icon: const Icon(Icons.link_rounded, size: 16),
                          label: Text(
                            'Open customer response links',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 16),
                _buildDetailSection(
                  title: 'Status History',
                  icon: Icons.history_rounded,
                  children: [
                    StreamBuilder<QuerySnapshot>(
                      stream: _firestore
                          .collection('quote_status_history')
                          .where('quoteId', isEqualTo: booking['id'])
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return Text(
                            'Could not load status history',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          );
                        }
                        if (!snapshot.hasData) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: LinearProgressIndicator(
                              color: AppColors.accent,
                              minHeight: 2,
                            ),
                          );
                        }
                        final docs = snapshot.data!.docs.toList()
                          ..sort((a, b) {
                            final ad = (a.data() as Map)['createdAt'];
                            final bd = (b.data() as Map)['createdAt'];
                            final at = ad is Timestamp
                                ? ad.millisecondsSinceEpoch
                                : 0;
                            final bt = bd is Timestamp
                                ? bd.millisecondsSinceEpoch
                                : 0;
                            return bt.compareTo(at);
                          });
                        if (docs.isEmpty) {
                          return Text(
                            'No status history yet.',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          );
                        }
                        return Column(
                          children: docs.take(8).map((doc) {
                            final data = doc.data() as Map<String, dynamic>;
                            final to = (data['toStatus'] ?? '')
                                .toString()
                                .toLowerCase();
                            final note = data['note']?.toString() ?? '';
                            final actor = data['actor']?.toString() ?? 'system';
                            final color = to == 'completed' || to == 'accepted'
                                ? Colors.green
                                : to == 'cancelled' || to == 'rejected'
                                ? Colors.red
                                : to == 'quoted' || to == 'quote_sent'
                                ? AppColors.blue
                                : Colors.orange;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Container(
                                      width: 9,
                                      height: 9,
                                      decoration: BoxDecoration(
                                        color: color,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          to == 'pending'
                                              ? 'Request submitted'
                                              : to == 'quoted' ||
                                                    to == 'quote_sent'
                                              ? 'Quote sent to customer'
                                              : to == 'completed' ||
                                                    to == 'accepted'
                                              ? 'Quote accepted'
                                              : to == 'cancelled' ||
                                                    to == 'rejected'
                                              ? 'Quote rejected'
                                              : to.replaceAll('_', ' '),
                                          style: GoogleFonts.poppins(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        if (note.isNotEmpty)
                                          Text(
                                            note,
                                            style: GoogleFonts.poppins(
                                              fontSize: 11,
                                              color: AppColors.textMuted,
                                            ),
                                          ),
                                        Text(
                                          'by $actor',
                                          style: GoogleFonts.poppins(
                                            fontSize: 10,
                                            color: AppColors.textMuted
                                                .withValues(alpha: 0.7),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    data['createdAt'] is Timestamp
                                        ? _formatDate(data['createdAt'])
                                        : '',
                                    style: GoogleFonts.poppins(
                                      fontSize: 9,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 24),
                Center(
                  child: Container(
                    width: 200,
                    height: 45,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.accent, AppColors.blue],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => Navigator.pop(context),
                        borderRadius: BorderRadius.circular(12),
                        child: Center(
                          child: Text(
                            'Close',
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
          ),
        ),
      ),
    );
  }

  Widget _buildDetailSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: AppColors.accent, size: 16),
            const SizedBox(width: 8),
            Text(
              title,
              style: GoogleFonts.poppins(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...children,
      ],
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: AppColors.textMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== CONTACT DIALOG ====================
  void _showContactDialog(Map<String, dynamic> booking) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.accent, AppColors.blue],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.message_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Contact Customer',
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        content: Container(
          width: 400,
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.email_rounded, color: AppColors.accent),
                title: Text(
                  booking['userEmail'] ?? 'No email',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: AppColors.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'Email',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              ListTile(
                leading: Icon(Icons.phone_rounded, color: AppColors.blue),
                title: Text(
                  booking['userPhone'] ?? 'No phone',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: AppColors.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'Phone',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: AppColors.textMuted,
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
              'Close',
              style: GoogleFonts.poppins(color: AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }

  void _exportReport(List<Map<String, dynamic>> bookings) {
    _showSnackBar('Export feature coming soon');
  }
}
