// import 'package:flutter/material.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:whippy_bois/utlis/app_theme.dart';
// import 'package:flutter_map/flutter_map.dart';
// import 'package:latlong2/latlong.dart';
// import 'package:http/http.dart' as http;
// import 'dart:convert';

// class EventBookingScreen extends StatefulWidget {
//   const EventBookingScreen({super.key});

//   @override
//   State<EventBookingScreen> createState() => _EventBookingScreenState();
// }

// class _EventBookingScreenState extends State<EventBookingScreen>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _animController;
//   late Animation<double> _fadeAnim;
//   late Animation<Offset> _slideAnim;

//   // ==================== FIREBASE INIT ====================
//   final FirebaseFirestore _firestore = FirebaseFirestore.instance;
//   final FirebaseAuth _auth = FirebaseAuth.instance;

//   final _formKey = GlobalKey<FormState>();

//   // Form fields controllers
//   final _locationController = TextEditingController();
//   final _fullNameController = TextEditingController();
//   final _phoneController = TextEditingController();
//   final _emailController = TextEditingController();
//   final _specialRequestsController = TextEditingController();

//   // Selected values
//   String? _selectedEventType;
//   DateTime? _selectedDate;
//   TimeOfDay? _selectedTime;
//   int _numberOfPeople = 1;
//   bool _isLoading = false;
//   bool _termsAccepted = false;

//   // Location data
//   LatLng? _selectedLocation;
//   String _selectedAddress = '';

//   // Current user
//   User? _currentUser;

//   // Event types for dropdown
//   final List<Map<String, dynamic>> _eventTypes = [
//     {'name': 'Wedding', 'icon': Icons.favorite_rounded, 'color': Colors.pink, 'basePrice': 50000},
//     {'name': 'Corporate', 'icon': Icons.business_center_rounded, 'color': Colors.blue, 'basePrice': 30000},
//     {'name': 'Birthday', 'icon': Icons.cake_rounded, 'color': Colors.purple, 'basePrice': 15000},
//     {'name': 'Festival', 'icon': Icons.music_note_rounded, 'color': Colors.orange, 'basePrice': 20000},
//     {'name': 'Conference', 'icon': Icons.meeting_room_rounded, 'color': Colors.teal, 'basePrice': 40000},
//     {'name': 'Other', 'icon': Icons.more_horiz_rounded, 'color': Colors.grey, 'basePrice': 10000},
//   ];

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

//     // Get current user
//     _currentUser = _auth.currentUser;

//     // Pre-fill user data if logged in
//     if (_currentUser != null) {
//       _emailController.text = _currentUser!.email ?? '';
//       _loadUserProfile();
//     }
//   }

//   @override
//   void dispose() {
//     _animController.dispose();
//     _locationController.dispose();
//     _fullNameController.dispose();
//     _phoneController.dispose();
//     _emailController.dispose();
//     _specialRequestsController.dispose();
//     super.dispose();
//   }

//   // ==================== LOAD USER PROFILE ====================
//   Future<void> _loadUserProfile() async {
//     try {
//       DocumentSnapshot userDoc = await _firestore
//           .collection('users')
//           .doc(_currentUser!.uid)
//           .get();

//       if (userDoc.exists) {
//         var data = userDoc.data() as Map<String, dynamic>;
//         setState(() {
//           _fullNameController.text = data['fullName'] ?? '';
//           _phoneController.text = data['phone'] ?? '';
//         });
//       }
//     } catch (e) {
//       print('Error loading user profile: $e');
//     }
//   }

//   // ==================== OPEN FREE MAP PICKER ====================
//   Future<void> _openMapPicker() async {
//     final result = await Navigator.push(
//       context,
//       MaterialPageRoute(
//         builder: (context) => FreeLocationPickerScreen(
//           initialLocation: _selectedLocation ?? const LatLng(24.8607, 67.0011), // Karachi default
//         ),
//       ),
//     );

//     if (result != null && result is Map<String, dynamic>) {
//       setState(() {
//         _selectedLocation = result['latLng'];
//         _selectedAddress = result['address'] ?? 'Selected location';
//         _locationController.text = _selectedAddress;
//       });
//     }
//   }

//   // ==================== SUBMIT EVENT BOOKING ====================
//   Future<void> _handleSubmit() async {
//     if (!_formKey.currentState!.validate()) return;

//     if (_selectedEventType == null) {
//       _showSnackBar('Please select event type', isError: true);
//       return;
//     }

//     if (_selectedDate == null) {
//       _showSnackBar('Please select date', isError: true);
//       return;
//     }

//     if (_selectedTime == null) {
//       _showSnackBar('Please select time', isError: true);
//       return;
//     }

//     if (_selectedLocation == null) {
//       _showSnackBar('Please select location on map', isError: true);
//       return;
//     }

//     if (!_termsAccepted) {
//       _showSnackBar('Please accept terms & conditions', isError: true);
//       return;
//     }

//     setState(() => _isLoading = true);

//     try {
//       // Get selected event type details
//       var selectedEvent = _eventTypes.firstWhere((e) => e['name'] == _selectedEventType);

//       // Calculate estimated price (base price + per person)
//       int estimatedPrice = selectedEvent['basePrice'] + (_numberOfPeople * 500);

//       // Create booking data
//       Map<String, dynamic> bookingData = {
//         'userId': _currentUser?.uid ?? 'guest_${DateTime.now().millisecondsSinceEpoch}',
//         'userEmail': _emailController.text.trim(),
//         'userName': _fullNameController.text.trim(),
//         'userPhone': _phoneController.text.trim(),

//         'eventType': _selectedEventType,
//         'eventDate': Timestamp.fromDate(DateTime(
//           _selectedDate!.year,
//           _selectedDate!.month,
//           _selectedDate!.day,
//           _selectedTime!.hour,
//           _selectedTime!.minute,
//         )),
//         'location': {
//           'address': _selectedAddress,
//           'lat': _selectedLocation!.latitude,
//           'lng': _selectedLocation!.longitude,
//         },
//         'numberOfPeople': _numberOfPeople,
//         'specialRequests': _specialRequestsController.text.trim(),

//         'estimatedPrice': estimatedPrice,
//         'status': 'pending', // pending, quoted, accepted, rejected, confirmed
//         'adminQuote': null,
//         'adminNotes': null,

//         'createdAt': FieldValue.serverTimestamp(),
//         'updatedAt': FieldValue.serverTimestamp(),
//       };

//       // Save to Firestore
//       DocumentReference docRef = await _firestore
//           .collection('eventBookings')
//           .add(bookingData);

//       // Also save to user's bookings if logged in
//       if (_currentUser != null) {
//         await _firestore
//             .collection('users')
//             .doc(_currentUser!.uid)
//             .collection('bookings')
//             .doc(docRef.id)
//             .set({'bookingId': docRef.id, 'status': 'pending'});
//       }

//       // Send notification to admin
//       await _sendAdminNotification(docRef.id, bookingData);

//       if (!mounted) return;

//       _showSuccessDialog(docRef.id);

//     } catch (e) {
//       _showSnackBar('Error submitting booking: $e', isError: true);
//     } finally {
//       setState(() => _isLoading = false);
//     }
//   }

//   // ==================== SEND ADMIN NOTIFICATION ====================
//   Future<void> _sendAdminNotification(String bookingId, Map<String, dynamic> bookingData) async {
//     try {
//       await _firestore.collection('notifications').add({
//         'type': 'new_booking',
//         'bookingId': bookingId,
//         'title': 'New Event Booking Request',
//         'body': '${bookingData['eventType']} event requested by ${bookingData['userName']}',
//         'read': false,
//         'createdAt': FieldValue.serverTimestamp(),
//         'forAdmin': true,
//       });
//     } catch (e) {
//       print('Error sending admin notification: $e');
//     }
//   }

//   // ==================== SUCCESS DIALOG ====================
//   void _showSuccessDialog(String bookingId) {
//     showDialog(
//       context: context,
//       barrierDismissible: false,
//       builder: (context) => AlertDialog(
//         backgroundColor: AppColors.card,
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
//         title: Column(
//           children: [
//             Container(
//               padding: const EdgeInsets.all(16),
//               decoration: BoxDecoration(
//                 color: Colors.green.withOpacity(0.2),
//                 shape: BoxShape.circle,
//               ),
//               child: const Icon(
//                 Icons.check_rounded,
//                 color: Colors.green,
//                 size: 40,
//               ),
//             ),
//             const SizedBox(height: 16),
//             Text(
//               'Booking Submitted!',
//               style: GoogleFonts.poppins(
//                 fontSize: 20,
//                 fontWeight: FontWeight.w700,
//                 color: AppColors.textPrimary,
//               ),
//             ),
//           ],
//         ),
//         content: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Text(
//               'Your event booking request has been sent to admin.',
//               textAlign: TextAlign.center,
//               style: GoogleFonts.poppins(
//                 fontSize: 14,
//                 color: AppColors.textMuted,
//               ),
//             ),
//             const SizedBox(height: 8),
//             Container(
//               padding: const EdgeInsets.all(12),
//               decoration: BoxDecoration(
//                 color: AppColors.accent.withOpacity(0.1),
//                 borderRadius: BorderRadius.circular(12),
//               ),
//               child: Row(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   const Icon(
//                     Icons.receipt_rounded,
//                     color: AppColors.accent,
//                     size: 16,
//                   ),
//                   const SizedBox(width: 8),
//                   Text(
//                     'Booking ID: ${bookingId.substring(0, 8)}...',
//                     style: GoogleFonts.poppins(
//                       fontSize: 12,
//                       color: AppColors.accent,
//                       fontWeight: FontWeight.w600,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//             const SizedBox(height: 16),
//             Text(
//               'You will receive a quote from admin soon.',
//               style: GoogleFonts.poppins(
//                 fontSize: 12,
//                 color: AppColors.textMuted,
//                 fontStyle: FontStyle.italic,
//               ),
//             ),
//           ],
//         ),
//         actions: [
//           Container(
//             width: double.infinity,
//             decoration: BoxDecoration(
//               gradient: const LinearGradient(
//                 colors: [AppColors.accent, AppColors.blue],
//               ),
//               borderRadius: BorderRadius.circular(12),
//             ),
//             child: TextButton(
//               onPressed: () {
//                 Navigator.pop(context); // Close dialog
//                 Navigator.pop(context); // Go back
//               },
//               child: Text(
//                 'Done',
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
//             // Background glows
//             _buildBackgroundGlow(
//               top: -120,
//               left: -120,
//               color: AppColors.accent.withOpacity(0.12),
//               size: 350,
//             ),
//             _buildBackgroundGlow(
//               bottom: -100,
//               right: -100,
//               color: AppColors.blue.withOpacity(0.08),
//               size: 300,
//             ),

//             SafeArea(
//               child: FadeTransition(
//                 opacity: _fadeAnim,
//                 child: SlideTransition(
//                   position: _slideAnim,
//                   child: Column(
//                     children: [
//                       // Header
//                       _buildHeader(),

//                       const SizedBox(height: 20),

//                       // Form
//                       Expanded(
//                         child: _buildForm(),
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
//       padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
//       child: Row(
//         children: [
//           // Back button
//           Container(
//             decoration: BoxDecoration(
//               color: AppColors.card,
//               borderRadius: BorderRadius.circular(14),
//               border: Border.all(color: AppColors.border),
//             ),
//             child: IconButton(
//               onPressed: () => Navigator.pop(context),
//               icon: const Icon(
//                 Icons.arrow_back_rounded,
//                 color: AppColors.textPrimary,
//                 size: 24,
//               ),
//             ),
//           ),
//           const SizedBox(width: 16),

//           // Title
//           Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text(
//                 'Book Event',
//                 style: GoogleFonts.poppins(
//                   fontSize: 24,
//                   fontWeight: FontWeight.w700,
//                   color: AppColors.textPrimary,
//                 ),
//               ),
//               Text(
//                 'Get a quote from admin',
//                 style: GoogleFonts.poppins(
//                   fontSize: 13,
//                   color: AppColors.textMuted,
//                 ),
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }

//   // ==================== FORM ====================
//   Widget _buildForm() {
//     return SingleChildScrollView(
//       physics: const BouncingScrollPhysics(),
//       padding: const EdgeInsets.all(20),
//       child: Form(
//         key: _formKey,
//         child: Column(
//           children: [
//             // Personal Information
//             _buildSectionTitle('Personal Information', Icons.person_rounded),
//             const SizedBox(height: 12),
//             _buildPersonalInfoFields(),

//             const SizedBox(height: 24),

//             // Event Type Selection
//             _buildSectionTitle('Event Type', Icons.category_rounded),
//             const SizedBox(height: 12),
//             _buildEventTypeGrid(),

//             const SizedBox(height: 24),

//             // Date & Time
//             _buildSectionTitle('Date & Time', Icons.calendar_month_rounded),
//             const SizedBox(height: 12),
//             _buildDateTimeRow(),

//             const SizedBox(height: 24),

//             // Location with Map Picker
//             _buildSectionTitle('Location', Icons.location_on_rounded),
//             const SizedBox(height: 12),
//             _buildLocationField(),

//             // Show selected location preview
//             if (_selectedLocation != null)
//               _buildLocationPreview(),

//             const SizedBox(height: 24),

//             // Number of People
//             _buildSectionTitle('Number of People', Icons.people_rounded),
//             const SizedBox(height: 12),
//             _buildPeopleCounter(),

//             const SizedBox(height: 24),

//             // Special Requests
//             _buildSectionTitle('Special Requests (Optional)', Icons.note_rounded),
//             const SizedBox(height: 12),
//             _buildSpecialRequestsField(),

//             const SizedBox(height: 24),

//             // Terms & Conditions
//             _buildTermsCheckbox(),

//             const SizedBox(height: 16),

//             // Summary Card
//             _buildSummaryCard(),

//             const SizedBox(height: 24),

//             // Submit Button
//             _buildSubmitButton(),

//             const SizedBox(height: 20),

//             // Note about quote
//             Container(
//               padding: const EdgeInsets.all(12),
//               decoration: BoxDecoration(
//                 color: AppColors.accent.withOpacity(0.1),
//                 borderRadius: BorderRadius.circular(12),
//                 border: Border.all(color: AppColors.accent.withOpacity(0.3)),
//               ),
//               child: Row(
//                 children: [
//                   const Icon(
//                     Icons.info_rounded,
//                     color: AppColors.accent,
//                     size: 16,
//                   ),
//                   const SizedBox(width: 8),
//                   Expanded(
//                     child: Text(
//                       'Admin will review your request and send you a quote within 24 hours.',
//                       style: GoogleFonts.poppins(
//                         fontSize: 11,
//                         color: AppColors.textMuted,
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//             ),

//             const SizedBox(height: 20),
//           ],
//         ),
//       ),
//     );
//   }

//   // ==================== LOCATION PREVIEW ====================
//   Widget _buildLocationPreview() {
//     return Container(
//       margin: const EdgeInsets.only(top: 8),
//       padding: const EdgeInsets.all(12),
//       decoration: BoxDecoration(
//         color: AppColors.accent.withOpacity(0.1),
//         borderRadius: BorderRadius.circular(12),
//         border: Border.all(color: AppColors.accent.withOpacity(0.3)),
//       ),
//       child: Row(
//         children: [
//           Container(
//             padding: const EdgeInsets.all(8),
//             decoration: BoxDecoration(
//               color: AppColors.accent.withOpacity(0.2),
//               borderRadius: BorderRadius.circular(8),
//             ),
//             child: const Icon(
//               Icons.location_on_rounded,
//               color: AppColors.accent,
//               size: 16,
//             ),
//           ),
//           const SizedBox(width: 12),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   'Selected Location',
//                   style: GoogleFonts.poppins(
//                     fontSize: 12,
//                     fontWeight: FontWeight.w600,
//                     color: AppColors.textPrimary,
//                   ),
//                 ),
//                 Text(
//                   'Lat: ${_selectedLocation!.latitude.toStringAsFixed(6)}, Lng: ${_selectedLocation!.longitude.toStringAsFixed(6)}',
//                   style: GoogleFonts.poppins(
//                     fontSize: 10,
//                     color: AppColors.textMuted,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           IconButton(
//             onPressed: _openMapPicker,
//             icon: const Icon(
//               Icons.edit_rounded,
//               color: AppColors.accent,
//               size: 18,
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   // ==================== PERSONAL INFO FIELDS ====================
//   Widget _buildPersonalInfoFields() {
//     return Column(
//       children: [
//         // Full Name
//         Container(
//           decoration: BoxDecoration(
//             color: AppColors.card,
//             borderRadius: BorderRadius.circular(16),
//             border: Border.all(color: AppColors.border),
//           ),
//           child: TextFormField(
//             controller: _fullNameController,
//             style: GoogleFonts.poppins(
//               color: AppColors.textPrimary,
//               fontSize: 14,
//             ),
//             decoration: InputDecoration(
//               prefixIcon: const Icon(
//                 Icons.person_rounded,
//                 color: AppColors.accent,
//                 size: 20,
//               ),
//               hintText: 'Full Name',
//               hintStyle: GoogleFonts.poppins(
//                 color: AppColors.textMuted,
//                 fontSize: 14,
//               ),
//               border: InputBorder.none,
//               contentPadding: const EdgeInsets.symmetric(vertical: 16),
//             ),
//             validator: (value) {
//               if (value == null || value.isEmpty) {
//                 return 'Please enter your name';
//               }
//               return null;
//             },
//           ),
//         ),

//         const SizedBox(height: 12),

//         // Phone
//         Container(
//           decoration: BoxDecoration(
//             color: AppColors.card,
//             borderRadius: BorderRadius.circular(16),
//             border: Border.all(color: AppColors.border),
//           ),
//           child: TextFormField(
//             controller: _phoneController,
//             style: GoogleFonts.poppins(
//               color: AppColors.textPrimary,
//               fontSize: 14,
//             ),
//             keyboardType: TextInputType.phone,
//             decoration: InputDecoration(
//               prefixIcon: const Icon(
//                 Icons.phone_rounded,
//                 color: AppColors.accent,
//                 size: 20,
//               ),
//               hintText: 'Phone Number',
//               hintStyle: GoogleFonts.poppins(
//                 color: AppColors.textMuted,
//                 fontSize: 14,
//               ),
//               border: InputBorder.none,
//               contentPadding: const EdgeInsets.symmetric(vertical: 16),
//             ),
//             validator: (value) {
//               if (value == null || value.isEmpty) {
//                 return 'Please enter phone number';
//               }
//               return null;
//             },
//           ),
//         ),

//         const SizedBox(height: 12),

//         // Email
//         Container(
//           decoration: BoxDecoration(
//             color: AppColors.card,
//             borderRadius: BorderRadius.circular(16),
//             border: Border.all(color: AppColors.border),
//           ),
//           child: TextFormField(
//             controller: _emailController,
//             style: GoogleFonts.poppins(
//               color: AppColors.textPrimary,
//               fontSize: 14,
//             ),
//             keyboardType: TextInputType.emailAddress,
//             decoration: InputDecoration(
//               prefixIcon: const Icon(
//                 Icons.email_rounded,
//                 color: AppColors.accent,
//                 size: 20,
//               ),
//               hintText: 'Email Address',
//               hintStyle: GoogleFonts.poppins(
//                 color: AppColors.textMuted,
//                 fontSize: 14,
//               ),
//               border: InputBorder.none,
//               contentPadding: const EdgeInsets.symmetric(vertical: 16),
//             ),
//             validator: (value) {
//               if (value == null || value.isEmpty) {
//                 return 'Please enter email';
//               }
//               if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
//                 return 'Enter valid email';
//               }
//               return null;
//             },
//           ),
//         ),
//       ],
//     );
//   }

//   // ==================== SECTION TITLE ====================
//   Widget _buildSectionTitle(String title, IconData icon) {
//     return Row(
//       children: [
//         Icon(
//           icon,
//           size: 18,
//           color: AppColors.accent,
//         ),
//         const SizedBox(width: 8),
//         Text(
//           title,
//           style: GoogleFonts.poppins(
//             fontSize: 16,
//             fontWeight: FontWeight.w600,
//             color: AppColors.textPrimary,
//           ),
//         ),
//       ],
//     );
//   }

//   // ==================== EVENT TYPE GRID ====================
//   Widget _buildEventTypeGrid() {
//     return GridView.builder(
//       shrinkWrap: true,
//       physics: const NeverScrollableScrollPhysics(),
//       gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
//         crossAxisCount: 3,
//         crossAxisSpacing: 10,
//         mainAxisSpacing: 10,
//         childAspectRatio: 1.1,
//       ),
//       itemCount: _eventTypes.length,
//       itemBuilder: (context, index) {
//         final eventType = _eventTypes[index];
//         final isSelected = _selectedEventType == eventType['name'];

//         return GestureDetector(
//           onTap: () {
//             setState(() {
//               _selectedEventType = eventType['name'];
//             });
//           },
//           child: Container(
//             decoration: BoxDecoration(
//               gradient: isSelected
//                   ? LinearGradient(
//                       colors: [eventType['color'], eventType['color'].withOpacity(0.7)],
//                     )
//                   : null,
//               color: isSelected ? null : AppColors.card,
//               borderRadius: BorderRadius.circular(16),
//               border: Border.all(
//                 color: isSelected
//                     ? eventType['color']
//                     : AppColors.border,
//                 width: isSelected ? 1.5 : 1,
//               ),
//             ),
//             child: Column(
//               mainAxisAlignment: MainAxisAlignment.center,
//               children: [
//                 Icon(
//                   eventType['icon'],
//                   color: isSelected ? Colors.white : eventType['color'],
//                   size: 28,
//                 ),
//                 const SizedBox(height: 6),
//                 Text(
//                   eventType['name'],
//                   style: GoogleFonts.poppins(
//                     fontSize: 12,
//                     fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
//                     color: isSelected ? Colors.white : AppColors.textMuted,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         );
//       },
//     );
//   }

//   // ==================== DATE TIME ROW ====================
//   Widget _buildDateTimeRow() {
//     return Row(
//       children: [
//         // Date picker
//         Expanded(
//           child: GestureDetector(
//             onTap: _selectDate,
//             child: Container(
//               padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
//               decoration: BoxDecoration(
//                 color: AppColors.card,
//                 borderRadius: BorderRadius.circular(16),
//                 border: Border.all(color: AppColors.border),
//               ),
//               child: Row(
//                 children: [
//                   const Icon(
//                     Icons.calendar_today_rounded,
//                     color: AppColors.accent,
//                     size: 18,
//                   ),
//                   const SizedBox(width: 10),
//                   Expanded(
//                     child: Text(
//                       _selectedDate == null
//                           ? 'Select Date'
//                           : '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}',
//                       style: GoogleFonts.poppins(
//                         fontSize: 14,
//                         color: _selectedDate == null
//                             ? AppColors.textMuted
//                             : AppColors.textPrimary,
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         ),
//         const SizedBox(width: 10),

//         // Time picker
//         Expanded(
//           child: GestureDetector(
//             onTap: _selectTime,
//             child: Container(
//               padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
//               decoration: BoxDecoration(
//                 color: AppColors.card,
//                 borderRadius: BorderRadius.circular(16),
//                 border: Border.all(color: AppColors.border),
//               ),
//               child: Row(
//                 children: [
//                   const Icon(
//                     Icons.access_time_rounded,
//                     color: AppColors.accent,
//                     size: 18,
//                   ),
//                   const SizedBox(width: 10),
//                   Expanded(
//                     child: Text(
//                       _selectedTime == null
//                           ? 'Select Time'
//                           : _selectedTime!.format(context),
//                       style: GoogleFonts.poppins(
//                         fontSize: 14,
//                         color: _selectedTime == null
//                             ? AppColors.textMuted
//                             : AppColors.textPrimary,
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         ),
//       ],
//     );
//   }

//   // ==================== LOCATION FIELD ====================
//   Widget _buildLocationField() {
//     return GestureDetector(
//       onTap: _openMapPicker,
//       child: Container(
//         padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
//         decoration: BoxDecoration(
//           color: AppColors.card,
//           borderRadius: BorderRadius.circular(16),
//           border: Border.all(color: AppColors.border),
//         ),
//         child: Row(
//           children: [
//             const Icon(
//               Icons.location_on_rounded,
//               color: AppColors.accent,
//               size: 20,
//             ),
//             const SizedBox(width: 10),
//             Expanded(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(
//                     _selectedAddress.isEmpty ? 'Tap to select location' : _selectedAddress,
//                     style: GoogleFonts.poppins(
//                       fontSize: 14,
//                       color: _selectedAddress.isEmpty ? AppColors.textMuted : AppColors.textPrimary,
//                     ),
//                     maxLines: 2,
//                     overflow: TextOverflow.ellipsis,
//                   ),
//                   if (_selectedLocation != null)
//                     Text(
//                       'Lat: ${_selectedLocation!.latitude.toStringAsFixed(4)}, Lng: ${_selectedLocation!.longitude.toStringAsFixed(4)}',
//                       style: GoogleFonts.poppins(
//                         fontSize: 10,
//                         color: AppColors.accent,
//                       ),
//                     ),
//                 ],
//               ),
//             ),
//             Container(
//               padding: const EdgeInsets.all(8),
//               decoration: BoxDecoration(
//                 color: AppColors.accent.withOpacity(0.1),
//                 borderRadius: BorderRadius.circular(10),
//               ),
//               child: const Icon(
//                 Icons.map_rounded,
//                 color: AppColors.accent,
//                 size: 20,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   // ==================== PEOPLE COUNTER ====================
//   Widget _buildPeopleCounter() {
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//       decoration: BoxDecoration(
//         color: AppColors.card,
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(color: AppColors.border),
//       ),
//       child: Row(
//         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//         children: [
//           Row(
//             children: [
//               const Icon(
//                 Icons.people_rounded,
//                 color: AppColors.accent,
//                 size: 20,
//               ),
//               const SizedBox(width: 12),
//               Text(
//                 'Number of guests',
//                 style: GoogleFonts.poppins(
//                   fontSize: 14,
//                   color: AppColors.textPrimary,
//                 ),
//               ),
//             ],
//           ),

//           Row(
//             children: [
//               // Minus button
//               GestureDetector(
//                 onTap: () {
//                   if (_numberOfPeople > 1) {
//                     setState(() {
//                       _numberOfPeople--;
//                     });
//                   }
//                 },
//                 child: Container(
//                   width: 36,
//                   height: 36,
//                   decoration: BoxDecoration(
//                     color: Colors.black.withOpacity(0.3),
//                     borderRadius: BorderRadius.circular(10),
//                     border: Border.all(color: AppColors.border),
//                   ),
//                   child: const Icon(
//                     Icons.remove_rounded,
//                     color: AppColors.textMuted,
//                     size: 18,
//                   ),
//                 ),
//               ),

//               const SizedBox(width: 12),

//               // Number
//               Text(
//                 '$_numberOfPeople',
//                 style: GoogleFonts.poppins(
//                   fontSize: 18,
//                   fontWeight: FontWeight.w600,
//                   color: AppColors.textPrimary,
//                 ),
//               ),

//               const SizedBox(width: 12),

//               // Plus button
//               GestureDetector(
//                 onTap: () {
//                   setState(() {
//                     _numberOfPeople++;
//                   });
//                 },
//                 child: Container(
//                   width: 36,
//                   height: 36,
//                   decoration: BoxDecoration(
//                     gradient: const LinearGradient(
//                       colors: [AppColors.accent, AppColors.blue],
//                     ),
//                     borderRadius: BorderRadius.circular(10),
//                   ),
//                   child: const Icon(
//                     Icons.add_rounded,
//                     color: Colors.white,
//                     size: 18,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }

//   // ==================== SPECIAL REQUESTS FIELD ====================
//   Widget _buildSpecialRequestsField() {
//     return Container(
//       decoration: BoxDecoration(
//         color: AppColors.card,
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(color: AppColors.border),
//       ),
//       child: TextFormField(
//         controller: _specialRequestsController,
//         style: GoogleFonts.poppins(
//           color: AppColors.textPrimary,
//           fontSize: 14,
//         ),
//         maxLines: 3,
//         decoration: InputDecoration(
//           prefixIcon: const Padding(
//             padding: EdgeInsets.only(top: 12),
//             child: Icon(
//               Icons.note_rounded,
//               color: AppColors.accent,
//               size: 20,
//             ),
//           ),
//           hintText: 'Any special requirements? (catering, decoration, etc.)',
//           hintStyle: GoogleFonts.poppins(
//             color: AppColors.textMuted,
//             fontSize: 14,
//           ),
//           border: InputBorder.none,
//           contentPadding: const EdgeInsets.all(16),
//         ),
//       ),
//     );
//   }

//   // ==================== TERMS CHECKBOX ====================
//   Widget _buildTermsCheckbox() {
//     return Row(
//       children: [
//         SizedBox(
//           width: 24,
//           height: 24,
//           child: Checkbox(
//             value: _termsAccepted,
//             onChanged: (value) {
//               setState(() {
//                 _termsAccepted = value ?? false;
//               });
//             },
//             activeColor: AppColors.accent,
//             checkColor: Colors.white,
//             shape: RoundedRectangleBorder(
//               borderRadius: BorderRadius.circular(6),
//             ),
//           ),
//         ),
//         const SizedBox(width: 8),
//         Expanded(
//           child: Text(
//             'I agree that admin will review my request and provide a quote',
//             style: GoogleFonts.poppins(
//               fontSize: 12,
//               color: AppColors.textMuted,
//             ),
//           ),
//         ),
//       ],
//     );
//   }

//   // ==================== SUMMARY CARD ====================
//   Widget _buildSummaryCard() {
//     if (_selectedEventType == null &&
//         _selectedDate == null &&
//         _selectedLocation == null &&
//         _fullNameController.text.isEmpty) {
//       return const SizedBox.shrink();
//     }

//     // Calculate estimated price
//     int estimatedPrice = 0;
//     if (_selectedEventType != null) {
//       var selectedEvent = _eventTypes.firstWhere((e) => e['name'] == _selectedEventType);
//       estimatedPrice = selectedEvent['basePrice'] + (_numberOfPeople * 500);
//     }

//     return Container(
//       width: double.infinity,
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         gradient: LinearGradient(
//           colors: [
//             AppColors.accent.withOpacity(0.1),
//             AppColors.blue.withOpacity(0.1),
//           ],
//         ),
//         borderRadius: BorderRadius.circular(20),
//         border: Border.all(
//           color: AppColors.accent.withOpacity(0.3),
//         ),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               const Icon(
//                 Icons.receipt_rounded,
//                 color: AppColors.accent,
//                 size: 18,
//               ),
//               const SizedBox(width: 8),
//               Text(
//                 'Booking Summary',
//                 style: GoogleFonts.poppins(
//                   fontSize: 14,
//                   fontWeight: FontWeight.w600,
//                   color: AppColors.textPrimary,
//                 ),
//               ),
//             ],
//           ),

//           const SizedBox(height: 12),

//           if (_fullNameController.text.isNotEmpty)
//             _buildSummaryRow('Name', _fullNameController.text),

//           if (_selectedEventType != null)
//             _buildSummaryRow('Event Type', _selectedEventType!),

//           if (_selectedDate != null && _selectedTime != null)
//             _buildSummaryRow('Date/Time',
//               '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year} at ${_selectedTime!.format(context)}'),

//           if (_selectedLocation != null)
//             _buildSummaryRow('Location', 'Selected on map', icon: Icons.location_on_rounded),

//           _buildSummaryRow('Guests', '$_numberOfPeople people'),

//           const Divider(color: AppColors.border, height: 24),

//           Row(
//             mainAxisAlignment: MainAxisAlignment.spaceBetween,
//             children: [
//               Text(
//                 'Estimated Price',
//                 style: GoogleFonts.poppins(
//                   fontSize: 14,
//                   fontWeight: FontWeight.w600,
//                   color: AppColors.textPrimary,
//                 ),
//               ),
//               Text(
//                 'Rs. ${estimatedPrice.toString()}',
//                 style: GoogleFonts.poppins(
//                   fontSize: 16,
//                   fontWeight: FontWeight.w700,
//                   color: AppColors.accent,
//                 ),
//               ),
//             ],
//           ),

//           Text(
//             '*Final price will be confirmed by admin',
//             style: GoogleFonts.poppins(
//               fontSize: 10,
//               color: AppColors.textMuted,
//               fontStyle: FontStyle.italic,
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildSummaryRow(String label, String value, {IconData? icon}) {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 8),
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           if (icon != null) ...[
//             Icon(icon, size: 14, color: AppColors.accent),
//             const SizedBox(width: 4),
//           ],
//           SizedBox(
//             width: icon != null ? 60 : 70,
//             child: Text(
//               label,
//               style: GoogleFonts.poppins(
//                 fontSize: 12,
//                 color: AppColors.textMuted,
//               ),
//             ),
//           ),
//           const Text(
//             ': ',
//             style: TextStyle(color: AppColors.textMuted),
//           ),
//           Expanded(
//             child: Text(
//               value,
//               style: GoogleFonts.poppins(
//                 fontSize: 12,
//                 fontWeight: FontWeight.w500,
//                 color: AppColors.textPrimary,
//               ),
//               maxLines: 1,
//               overflow: TextOverflow.ellipsis,
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   // ==================== SUBMIT BUTTON ====================
//   Widget _buildSubmitButton() {
//     return Container(
//       width: double.infinity,
//       height: 56,
//       decoration: BoxDecoration(
//         gradient: const LinearGradient(
//           colors: [AppColors.accent, AppColors.blue],
//         ),
//         borderRadius: BorderRadius.circular(16),
//         boxShadow: [
//           BoxShadow(
//             color: AppColors.accent.withOpacity(0.3),
//             blurRadius: 20,
//             offset: const Offset(0, 8),
//           ),
//         ],
//       ),
//       child: ElevatedButton(
//         onPressed: _isLoading ? null : _handleSubmit,
//         style: ElevatedButton.styleFrom(
//           backgroundColor: Colors.transparent,
//           shadowColor: Colors.transparent,
//           shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(16),
//           ),
//         ),
//         child: _isLoading
//             ? const SizedBox(
//                 height: 24,
//                 width: 24,
//                 child: CircularProgressIndicator(
//                   color: Colors.white,
//                   strokeWidth: 2.5,
//                 ),
//               )
//             : Row(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   Text(
//                     'Request Quote',
//                     style: GoogleFonts.poppins(
//                       fontSize: 16,
//                       fontWeight: FontWeight.w600,
//                       color: Colors.white,
//                     ),
//                   ),
//                   const SizedBox(width: 8),
//                   const Icon(
//                     Icons.send_rounded,
//                     color: Colors.white,
//                     size: 20,
//                   ),
//                 ],
//               ),
//       ),
//     );
//   }

//   // ==================== DATE PICKER ====================
//   Future<void> _selectDate() async {
//     final DateTime? picked = await showDatePicker(
//       context: context,
//       initialDate: DateTime.now(),
//       firstDate: DateTime.now(),
//       lastDate: DateTime.now().add(const Duration(days: 365)),
//       builder: (context, child) {
//         return Theme(
//           data: ThemeData.dark().copyWith(
//             colorScheme: const ColorScheme.dark(
//               primary: AppColors.accent,
//               onPrimary: Colors.white,
//               surface: AppColors.card,
//               onSurface: AppColors.textPrimary,
//             ),
//             dialogBackgroundColor: AppColors.card,
//           ),
//           child: child!,
//         );
//       },
//     );

//     if (picked != null) {
//       setState(() {
//         _selectedDate = picked;
//       });
//     }
//   }

//   // ==================== TIME PICKER ====================
//   Future<void> _selectTime() async {
//     final TimeOfDay? picked = await showTimePicker(
//       context: context,
//       initialTime: TimeOfDay.now(),
//       builder: (context, child) {
//         return Theme(
//           data: ThemeData.dark().copyWith(
//             colorScheme: const ColorScheme.dark(
//               primary: AppColors.accent,
//               onPrimary: Colors.white,
//               surface: AppColors.card,
//               onSurface: AppColors.textPrimary,
//             ),
//             dialogBackgroundColor: AppColors.card,
//           ),
//           child: child!,
//         );
//       },
//     );

//     if (picked != null) {
//       setState(() {
//         _selectedTime = picked;
//       });
//     }
//   }

//   // ==================== BACKGROUND GLOW ====================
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

// // ==================== FREE LOCATION PICKER SCREEN (OpenStreetMap) ====================
// class FreeLocationPickerScreen extends StatefulWidget {
//   final LatLng initialLocation;

//   const FreeLocationPickerScreen({super.key, required this.initialLocation});

//   @override
//   State<FreeLocationPickerScreen> createState() => _FreeLocationPickerScreenState();
// }

// class _FreeLocationPickerScreenState extends State<FreeLocationPickerScreen> {
//   late LatLng _selectedLocation;
//   String _address = '';
//   bool _isLoading = false;
//   final MapController _mapController = MapController();

//   @override
//   void initState() {
//     super.initState();
//     _selectedLocation = widget.initialLocation;
//     _getAddressFromLatLng(_selectedLocation);
//   }

//   // FREE Geocoding using Nominatim (OpenStreetMap)
//   Future<void> _getAddressFromLatLng(LatLng position) async {
//     setState(() => _isLoading = true);
//     try {
//       final url = Uri.parse(
//         'https://nominatim.openstreetmap.org/reverse?format=json&lat=${position.latitude}&lon=${position.longitude}&zoom=18&addressdetails=1'
//       );

//       final response = await http.get(
//         url,
//         headers: {'User-Agent': 'WhippyBois/1.0'}, // Required for Nominatim
//       );

//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         setState(() {
//           _address = data['display_name'] ?? 'Address not found';
//         });
//       } else {
//         setState(() {
//           _address = 'Could not get address';
//         });
//       }
//     } catch (e) {
//       setState(() {
//         _address = 'Error getting address';
//       });
//     } finally {
//       setState(() => _isLoading = false);
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: Stack(
//         children: [
//           // FREE Map - OpenStreetMap (Corrected syntax)
//           FlutterMap(
//             mapController: _mapController,
//             options: MapOptions(
//               initialCenter: _selectedLocation,
//               initialZoom: 15,
//               onTap: (tapPosition, point) {
//                 setState(() {
//                   _selectedLocation = point;
//                 });
//                 _getAddressFromLatLng(_selectedLocation);
//               },
//             ),
//             children: [
//               TileLayer(
//                 urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
//                 userAgentPackageName: 'com.whippy.bois',
//               ),
//               MarkerLayer(
//                 markers: [
//                   Marker(
//                     point: _selectedLocation,
//                     width: 80,
//                     height: 80,
//                     child: const Icon(
//                       Icons.location_on_rounded,
//                       color: Colors.red,
//                       size: 40,
//                     ),
//                   ),
//                 ],
//               ),
//             ],
//           ),

//           // Top bar
//           Positioned(
//             top: 50,
//             left: 20,
//             right: 20,
//             child: Container(
//               padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//               decoration: BoxDecoration(
//                 color: AppColors.card,
//                 borderRadius: BorderRadius.circular(30),
//                 boxShadow: [
//                   BoxShadow(
//                     color: Colors.black.withOpacity(0.3),
//                     blurRadius: 10,
//                   ),
//                 ],
//               ),
//               child: Row(
//                 children: [
//                   IconButton(
//                     onPressed: () => Navigator.pop(context),
//                     icon: const Icon(Icons.arrow_back_rounded),
//                     color: AppColors.textPrimary,
//                   ),
//                   const SizedBox(width: 8),
//                   Expanded(
//                     child: Text(
//                       _isLoading ? 'Getting address...' :
//                       (_address.isEmpty ? 'Tap on map to select location' : _address),
//                       style: GoogleFonts.poppins(
//                         color: AppColors.textPrimary,
//                         fontSize: 14,
//                       ),
//                       maxLines: 2,
//                       overflow: TextOverflow.ellipsis,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),

//           // Bottom button
//           Positioned(
//             bottom: 30,
//             left: 20,
//             right: 20,
//             child: Container(
//               height: 56,
//               decoration: BoxDecoration(
//                 gradient: const LinearGradient(
//                   colors: [AppColors.accent, AppColors.blue],
//                 ),
//                 borderRadius: BorderRadius.circular(16),
//                 boxShadow: [
//                   BoxShadow(
//                     color: AppColors.accent.withOpacity(0.3),
//                     blurRadius: 20,
//                   ),
//                 ],
//               ),
//               child: ElevatedButton(
//                 onPressed: () {
//                   Navigator.pop(context, {
//                     'latLng': _selectedLocation,
//                     'address': _address,
//                   });
//                 },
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
//                     const Icon(Icons.check_rounded, color: Colors.white),
//                     const SizedBox(width: 8),
//                     Text(
//                       'Confirm Location',
//                       style: GoogleFonts.poppins(
//                         fontSize: 16,
//                         fontWeight: FontWeight.w600,
//                         color: Colors.white,
//                       ),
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
// }
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:whippy_bois/utlis/app_theme.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'dart:convert';

class EventBookingScreen extends StatefulWidget {
  const EventBookingScreen({super.key});

  @override
  State<EventBookingScreen> createState() => _EventBookingScreenState();
}

class _EventBookingScreenState extends State<EventBookingScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  // ==================== FIREBASE INIT ====================
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();
  /// Bumped after each successful booking so Form fields remount empty.
  int _formVersion = 0;

  // Form fields controllers
  final _locationController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _specialRequestsController = TextEditingController();

  // Selected values
  String? _selectedEventType;
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  int _numberOfPeople = 1;
  bool _isLoading = false;
  bool _termsAccepted = false;

  // Location data
  LatLng? _selectedLocation;
  String _selectedAddress = '';

  // Current user
  User? _currentUser;

  // ==================== FIX 1: CURRENCY DETECTION ====================
  String _getCurrencySymbol(String address) {
    final lower = address.toLowerCase();
    if (lower.contains('united kingdom') ||
        lower.contains('england') ||
        lower.contains('scotland') ||
        lower.contains('wales') ||
        lower.contains(', uk') ||
        lower.contains('northern ireland')) {
      return '£';
    } else if (lower.contains('united states') ||
        lower.contains('usa') ||
        lower.contains(', us,')) {
      return '\$';
    } else if (lower.contains('germany') ||
        lower.contains('france') ||
        lower.contains('spain') ||
        lower.contains('italy') ||
        lower.contains('netherlands') ||
        lower.contains('belgium') ||
        lower.contains('austria') ||
        lower.contains('portugal') ||
        lower.contains('europe')) {
      return '€';
    } else if (lower.contains('canada')) {
      return 'CA\$';
    } else if (lower.contains('australia')) {
      return 'A\$';
    } else if (lower.contains('india')) {
      return '₹';
    }
    return 'Rs.';
  }

  // Event types for dropdown
  final List<Map<String, dynamic>> _eventTypes = [
    {
      'name': 'Wedding',
      'icon': Icons.favorite_rounded,
      'color': Colors.pink,
      'basePrice': 50000,
    },
    {
      'name': 'Corporate',
      'icon': Icons.business_center_rounded,
      'color': Colors.blue,
      'basePrice': 30000,
    },
    {
      'name': 'Birthday',
      'icon': Icons.cake_rounded,
      'color': Colors.purple,
      'basePrice': 15000,
    },
    {
      'name': 'Festival',
      'icon': Icons.music_note_rounded,
      'color': Colors.orange,
      'basePrice': 20000,
    },
    {
      'name': 'Conference',
      'icon': Icons.meeting_room_rounded,
      'color': Colors.teal,
      'basePrice': 40000,
    },
    {
      'name': 'Other',
      'icon': Icons.more_horiz_rounded,
      'color': Colors.grey,
      'basePrice': 10000,
    },
  ];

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

    _currentUser = _auth.currentUser;
    if (_currentUser != null) {
      _emailController.text = _currentUser!.email ?? '';
      _loadUserProfile();
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    _scrollController.dispose();
    _locationController.dispose();
    _fullNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _specialRequestsController.dispose();
    super.dispose();
  }

  void _safeSetState(VoidCallback fn) {
    if (mounted) setState(fn);
  }

  // ==================== LOAD USER PROFILE ====================
  Future<void> _loadUserProfile() async {
    try {
      DocumentSnapshot userDoc = await _firestore
          .collection('users')
          .doc(_currentUser!.uid)
          .get();

      if (!mounted) return;

      if (userDoc.exists) {
        var data = userDoc.data() as Map<String, dynamic>;
        _safeSetState(() {
          _fullNameController.text = data['fullName'] ?? '';
          _phoneController.text = data['phone'] ?? '';
        });
      }
    } on FirebaseException catch (e) {
      debugPrint('Firestore error: ${e.code} - ${e.message}');
    } catch (e) {
      debugPrint('Error loading user profile: $e');
    }
  }

  // ==================== GPS HELPER ====================
  Future<LatLng?> _getDeviceLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        Position pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        ).timeout(const Duration(seconds: 8));
        return LatLng(pos.latitude, pos.longitude);
      }
    } catch (e) {
      debugPrint('GPS error: $e');
    }
    return null;
  }

  // ==================== OPEN MAP PICKER — GPS FIRST, THEN OPEN ====================
  Future<void> _openMapPicker() async {
    if (!mounted) return;

    // ✅ Show loading indicator while getting GPS
    LatLng startLocation =
        _selectedLocation ?? const LatLng(24.8607, 67.0011); // Karachi fallback

    // Try to get GPS location with a short timeout
    // If user already picked a location before, skip GPS and use that
    if (_selectedLocation == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Getting your location...',
                  style: GoogleFonts.poppins(fontSize: 13),
                ),
              ],
            ),
            duration: const Duration(seconds: 6),
            backgroundColor: AppColors.card,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }

      // ✅ Wait for GPS (max 8 seconds), then open map
      final LatLng? gpsLocation = await _getDeviceLocation();
      if (!mounted) return;

      // Dismiss the snackbar
      ScaffoldMessenger.of(context).hideCurrentSnackBar();

      if (gpsLocation != null) {
        startLocation = gpsLocation; // ✅ Use actual GPS location
      }
      // else: fallback to Karachi (already set above)
    }

    // ✅ Open map with GPS location (or previously selected location) as center
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            FreeLocationPickerScreen(initialLocation: startLocation),
      ),
    );

    if (result != null && result is Map<String, dynamic>) {
      setState(() {
        _selectedLocation = result['latLng'];
        _selectedAddress = result['address'] ?? 'Selected location';
        _locationController.text = _selectedAddress;
      });
    }
  }

  // ==================== SUBMIT EVENT BOOKING ====================
  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedEventType == null) {
      _showSnackBar('Please select event type', isError: true);
      return;
    }
    if (_selectedDate == null) {
      _showSnackBar('Please select date', isError: true);
      return;
    }
    if (_selectedTime == null) {
      _showSnackBar('Please select time', isError: true);
      return;
    }
    if (_selectedLocation == null) {
      _showSnackBar('Please select location on map', isError: true);
      return;
    }
    if (!_termsAccepted) {
      _showSnackBar('Please accept terms & conditions', isError: true);
      return;
    }

    _safeSetState(() => _isLoading = true);

    try {
      var selectedEvent = _eventTypes.firstWhere(
        (e) => e['name'] == _selectedEventType,
      );
      int estimatedPrice = selectedEvent['basePrice'] + (_numberOfPeople * 500);

      String currencySymbol = _getCurrencySymbol(_selectedAddress);

      Map<String, dynamic> bookingData = {
        'userId':
            _currentUser?.uid ??
            'guest_${DateTime.now().millisecondsSinceEpoch}',
        'userEmail': _emailController.text.trim(),
        'userName': _fullNameController.text.trim(),
        'userPhone': _phoneController.text.trim(),
        'eventType': _selectedEventType,
        'eventDate': Timestamp.fromDate(
          DateTime(
            _selectedDate!.year,
            _selectedDate!.month,
            _selectedDate!.day,
            _selectedTime!.hour,
            _selectedTime!.minute,
          ),
        ),
        'location': {
          'address': _selectedAddress,
          'lat': _selectedLocation!.latitude,
          'lng': _selectedLocation!.longitude,
        },
        'numberOfPeople': _numberOfPeople,
        'specialRequests': _specialRequestsController.text.trim(),
        'estimatedPrice': estimatedPrice,
        'currency': currencySymbol,
        'status': 'pending',
        'adminQuote': null,
        'adminNotes': null,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      DocumentReference docRef = await _firestore
          .collection('eventBookings')
          .add(bookingData)
          .timeout(
            const Duration(seconds: 15),
            onTimeout: () =>
                throw Exception('Request timed out. Check internet.'),
          );

      if (_currentUser != null) {
        await _firestore
            .collection('users')
            .doc(_currentUser!.uid)
            .collection('bookings')
            .doc(docRef.id)
            .set({'bookingId': docRef.id, 'status': 'pending'})
            .timeout(const Duration(seconds: 10));
      }

      await _sendAdminNotification(docRef.id, bookingData);

      if (!mounted) return;
      _resetForm();
      _showSuccessDialog(docRef.id);
    } on FirebaseException catch (e) {
      if (!mounted) return;
      _showSnackBar('Firestore error: ${e.message}', isError: true);
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Error: $e', isError: true);
    } finally {
      _safeSetState(() => _isLoading = false);
    }
  }

  // ==================== RESET FORM AFTER SUCCESS ====================
  void _resetForm() {
    // Clear all text fields first
    _locationController.clear();
    _specialRequestsController.clear();
    _fullNameController.clear();
    _phoneController.clear();
    _emailController.clear();

    _safeSetState(() {
      _selectedEventType = null;
      _selectedDate = null;
      _selectedTime = null;
      _numberOfPeople = 1;
      _termsAccepted = false;
      _selectedLocation = null;
      _selectedAddress = '';
      _formVersion++; // force Form / TextFormFields to remount empty
    });

    // Drop any leftover FormField validation/error state
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _formKey.currentState?.reset();
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });

    // Re-fill only saved profile contact details for the next booking
    if (_currentUser != null) {
      _emailController.text = _currentUser!.email ?? '';
      _loadUserProfile();
    }
  }

  // ==================== SEND ADMIN NOTIFICATION ====================
  Future<void> _sendAdminNotification(
    String bookingId,
    Map<String, dynamic> bookingData,
  ) async {
    try {
      await _firestore
          .collection('notifications')
          .add({
            'type': 'new_booking',
            'bookingId': bookingId,
            'title': 'New Event Booking Request',
            'body':
                '${bookingData['eventType']} event requested by ${bookingData['userName']}',
            'read': false,
            'createdAt': FieldValue.serverTimestamp(),
            'forAdmin': true,
          })
          .timeout(const Duration(seconds: 10));
    } on FirebaseException catch (e) {
      debugPrint('Notification error: ${e.code}');
    } catch (e) {
      debugPrint('Error sending admin notification: $e');
    }
  }

  // ==================== SUCCESS DIALOG ====================
  void _showSuccessDialog(String bookingId) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_rounded,
                color: Colors.green,
                size: 40,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Booking Submitted!',
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Your event booking request has been sent to admin.',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.accent.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.receipt_rounded,
                    color: AppColors.accent,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Booking ID: ${bookingId.substring(0, 8)}...',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: AppColors.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'You will receive a quote from admin soon.',
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: AppColors.textMuted,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
        actions: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.accent, AppColors.blue],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: TextButton(
              onPressed: () {
                Navigator.pop(context);
                if (mounted) _resetForm();
              },
              child: Text(
                'Done',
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
            _buildBackgroundGlow(
              top: -120,
              left: -120,
              color: AppColors.accent.withOpacity(0.12),
              size: 350,
            ),
            _buildBackgroundGlow(
              bottom: -100,
              right: -100,
              color: AppColors.blue.withOpacity(0.08),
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
                      const SizedBox(height: 20),
                      Expanded(child: _buildForm()),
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Row(
        children: [
          if (Navigator.canPop(context)) ...[
            Container(
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: AppColors.textPrimary,
                  size: 24,
                ),
              ),
            ),
            const SizedBox(width: 16),
          ],
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Book Event',
                style: GoogleFonts.poppins(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                'Get a quote from admin',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==================== FORM ====================
  Widget _buildForm() {
    return SingleChildScrollView(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: KeyedSubtree(
          key: ValueKey('event-form-$_formVersion'),
          child: Column(
            children: [
              _buildSectionTitle('Personal Information', Icons.person_rounded),
              const SizedBox(height: 12),
              _buildPersonalInfoFields(),
              const SizedBox(height: 24),
              _buildSectionTitle('Event Type', Icons.category_rounded),
              const SizedBox(height: 12),
              _buildEventTypeGrid(),
              const SizedBox(height: 24),
              _buildSectionTitle('Date & Time', Icons.calendar_month_rounded),
              const SizedBox(height: 12),
              _buildDateTimeRow(),
              const SizedBox(height: 24),
              _buildSectionTitle('Location', Icons.location_on_rounded),
              const SizedBox(height: 12),
              _buildLocationField(),
              if (_selectedLocation != null) _buildLocationPreview(),
              const SizedBox(height: 24),
              _buildSectionTitle('Number of People', Icons.people_rounded),
              const SizedBox(height: 12),
              _buildPeopleCounter(),
              const SizedBox(height: 24),
              _buildSectionTitle(
              'Special Requests (Optional)',
              Icons.note_rounded,
            ),
            const SizedBox(height: 12),
            _buildSpecialRequestsField(),
            const SizedBox(height: 24),
            _buildTermsCheckbox(),
            const SizedBox(height: 16),
            _buildSummaryCard(),
            const SizedBox(height: 24),
            _buildSubmitButton(),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.accent.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.accent.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_rounded,
                    color: AppColors.accent,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Admin will review your request and send you a quote within 24 hours.',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
        ),
      ),
    );
  }

  // ==================== LOCATION PREVIEW ====================
  Widget _buildLocationPreview() {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.accent.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.accent.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.accent.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.location_on_rounded,
              color: AppColors.accent,
              size: 16,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Selected Location',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'Lat: ${_selectedLocation!.latitude.toStringAsFixed(6)}, Lng: ${_selectedLocation!.longitude.toStringAsFixed(6)}',
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _openMapPicker,
            icon: const Icon(
              Icons.edit_rounded,
              color: AppColors.accent,
              size: 18,
            ),
          ),
        ],
      ),
    );
  }

  // ==================== PERSONAL INFO FIELDS ====================
  Widget _buildPersonalInfoFields() {
    return Column(
      children: [
        _buildInputField(
          controller: _fullNameController,
          icon: Icons.person_rounded,
          hint: 'Full Name',
          validator: (v) =>
              (v == null || v.isEmpty) ? 'Please enter your name' : null,
        ),
        const SizedBox(height: 12),
        _buildInputField(
          controller: _phoneController,
          icon: Icons.phone_rounded,
          hint: 'Phone Number',
          keyboardType: TextInputType.phone,
          validator: (v) =>
              (v == null || v.isEmpty) ? 'Please enter phone number' : null,
        ),
        const SizedBox(height: 12),
        _buildInputField(
          controller: _emailController,
          icon: Icons.email_rounded,
          hint: 'Email Address',
          keyboardType: TextInputType.emailAddress,
          validator: (v) {
            if (v == null || v.isEmpty) return 'Please enter email';
            if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(v)) {
              return 'Enter valid email';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required IconData icon,
    required String hint,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: TextFormField(
        controller: controller,
        style: GoogleFonts.poppins(color: AppColors.textPrimary, fontSize: 14),
        keyboardType: keyboardType,
        decoration: InputDecoration(
          prefixIcon: Icon(icon, color: AppColors.accent, size: 20),
          hintText: hint,
          hintStyle: GoogleFonts.poppins(
            color: AppColors.textMuted,
            fontSize: 14,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
        ),
        validator: validator,
      ),
    );
  }

  // ==================== SECTION TITLE ====================
  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.accent),
        const SizedBox(width: 8),
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  // ==================== EVENT TYPE GRID ====================
  Widget _buildEventTypeGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.1,
      ),
      itemCount: _eventTypes.length,
      itemBuilder: (context, index) {
        final eventType = _eventTypes[index];
        final isSelected = _selectedEventType == eventType['name'];
        return GestureDetector(
          onTap: () => setState(() => _selectedEventType = eventType['name']),
          child: Container(
            decoration: BoxDecoration(
              gradient: isSelected
                  ? LinearGradient(
                      colors: [
                        eventType['color'],
                        eventType['color'].withOpacity(0.7),
                      ],
                    )
                  : null,
              color: isSelected ? null : AppColors.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isSelected ? eventType['color'] : AppColors.border,
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  eventType['icon'],
                  color: isSelected ? Colors.white : eventType['color'],
                  size: 28,
                ),
                const SizedBox(height: 6),
                Text(
                  eventType['name'],
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    color: isSelected ? Colors.white : AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ==================== DATE TIME ROW ====================
  Widget _buildDateTimeRow() {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: _selectDate,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_today_rounded,
                    color: AppColors.accent,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _selectedDate == null
                          ? 'Select Date'
                          : '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        color: _selectedDate == null
                            ? AppColors.textMuted
                            : AppColors.textPrimary,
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
            onTap: _selectTime,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.access_time_rounded,
                    color: AppColors.accent,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _selectedTime == null
                          ? 'Select Time'
                          : _selectedTime!.format(context),
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        color: _selectedTime == null
                            ? AppColors.textMuted
                            : AppColors.textPrimary,
                      ),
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

  // ==================== LOCATION FIELD ====================
  Widget _buildLocationField() {
    return GestureDetector(
      onTap: _openMapPicker,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.location_on_rounded,
              color: AppColors.accent,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _selectedAddress.isEmpty
                        ? 'Tap to select location'
                        : _selectedAddress,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: _selectedAddress.isEmpty
                          ? AppColors.textMuted
                          : AppColors.textPrimary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (_selectedLocation != null)
                    Text(
                      'Lat: ${_selectedLocation!.latitude.toStringAsFixed(4)}, Lng: ${_selectedLocation!.longitude.toStringAsFixed(4)}',
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: AppColors.accent,
                      ),
                    ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.accent.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.map_rounded,
                color: AppColors.accent,
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== PEOPLE COUNTER ====================
  Widget _buildPeopleCounter() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const Icon(
                Icons.people_rounded,
                color: AppColors.accent,
                size: 20,
              ),
              const SizedBox(width: 12),
              Text(
                'Number of guests',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          Row(
            children: [
              GestureDetector(
                onTap: () {
                  if (_numberOfPeople > 1) {
                    setState(() => _numberOfPeople--);
                  }
                },
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Icon(
                    Icons.remove_rounded,
                    color: AppColors.textMuted,
                    size: 18,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '$_numberOfPeople',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: () => setState(() => _numberOfPeople++),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.accent, AppColors.blue],
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==================== SPECIAL REQUESTS FIELD ====================
  Widget _buildSpecialRequestsField() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: TextFormField(
        controller: _specialRequestsController,
        style: GoogleFonts.poppins(color: AppColors.textPrimary, fontSize: 14),
        maxLines: 3,
        decoration: InputDecoration(
          prefixIcon: const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Icon(Icons.note_rounded, color: AppColors.accent, size: 20),
          ),
          hintText: 'Any special requirements? (catering, decoration, etc.)',
          hintStyle: GoogleFonts.poppins(
            color: AppColors.textMuted,
            fontSize: 14,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(16),
        ),
      ),
    );
  }

  // ==================== TERMS CHECKBOX ====================
  Widget _buildTermsCheckbox() {
    return Row(
      children: [
        SizedBox(
          width: 24,
          height: 24,
          child: Checkbox(
            value: _termsAccepted,
            onChanged: (value) =>
                setState(() => _termsAccepted = value ?? false),
            activeColor: AppColors.accent,
            checkColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'I agree that admin will review my request and provide a quote',
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: AppColors.textMuted,
            ),
          ),
        ),
      ],
    );
  }

  // ==================== SUMMARY CARD ====================
  Widget _buildSummaryCard() {
    if (_selectedEventType == null &&
        _selectedDate == null &&
        _selectedLocation == null &&
        _fullNameController.text.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.accent.withOpacity(0.1),
            AppColors.blue.withOpacity(0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.accent.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.receipt_rounded,
                color: AppColors.accent,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                'Booking Summary',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_fullNameController.text.isNotEmpty)
            _buildSummaryRow('Name', _fullNameController.text),
          if (_selectedEventType != null)
            _buildSummaryRow('Event Type', _selectedEventType!),
          if (_selectedDate != null && _selectedTime != null)
            _buildSummaryRow(
              'Date/Time',
              '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year} at ${_selectedTime!.format(context)}',
            ),
          if (_selectedLocation != null)
            _buildSummaryRow(
              'Location',
              'Selected on map',
              icon: Icons.location_on_rounded,
            ),
          _buildSummaryRow('Guests', '$_numberOfPeople people'),

          const Divider(color: AppColors.border, height: 24),

          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.accent.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.accent.withOpacity(0.2)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  color: AppColors.accent,
                  size: 14,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Admin will confirm the final price after reviewing your request.',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: AppColors.textMuted,
                      fontStyle: FontStyle.italic,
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

  Widget _buildSummaryRow(String label, String value, {IconData? icon}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: AppColors.accent),
            const SizedBox(width: 4),
          ],
          SizedBox(
            width: icon != null ? 60 : 70,
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: AppColors.textMuted,
              ),
            ),
          ),
          const Text(': ', style: TextStyle(color: AppColors.textMuted)),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  // ==================== SUBMIT BUTTON ====================
  Widget _buildSubmitButton() {
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.accent, AppColors.blue],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.accent.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: _isLoading ? null : _handleSubmit,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: _isLoading
            ? const SizedBox(
                height: 24,
                width: 24,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.5,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Request Quote',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                ],
              ),
      ),
    );
  }

  // ==================== DATE PICKER ====================
  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.accent,
              onPrimary: Colors.white,
              surface: AppColors.card,
              onSurface: AppColors.textPrimary,
            ),
            dialogBackgroundColor: AppColors.card,
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  // ==================== TIME PICKER ====================
  Future<void> _selectTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.accent,
              onPrimary: Colors.white,
              surface: AppColors.card,
              onSurface: AppColors.textPrimary,
            ),
            dialogBackgroundColor: AppColors.card,
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => _selectedTime = picked);
  }

  // ==================== BACKGROUND GLOW ====================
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

// ==================== FREE LOCATION PICKER SCREEN (OpenStreetMap) ====================
class FreeLocationPickerScreen extends StatefulWidget {
  final LatLng
  initialLocation; // ✅ This is now always the GPS location (or fallback)

  const FreeLocationPickerScreen({super.key, required this.initialLocation});

  @override
  State<FreeLocationPickerScreen> createState() =>
      _FreeLocationPickerScreenState();
}

class _FreeLocationPickerScreenState extends State<FreeLocationPickerScreen> {
  late LatLng _selectedLocation;
  String _address = '';
  bool _isLoading = false;
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // ✅ Map opens directly on GPS location — no waiting, no background resolution
    _selectedLocation = widget.initialLocation;
    _getAddressFromLatLng(_selectedLocation);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _getAddressFromLatLng(LatLng position) async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=json&lat=${position.latitude}&lon=${position.longitude}&zoom=18&addressdetails=1',
      );
      final response = await http
          .get(url, headers: {'User-Agent': 'WhippyBois/1.0'})
          .timeout(const Duration(seconds: 10));

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() => _address = data['display_name'] ?? 'Address not found');
      } else {
        setState(() => _address = 'Could not get address');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _address = 'Error getting address');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Search address by text and move map to it
  Future<void> _searchAddress(String query) async {
    if (query.trim().isEmpty) return;
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/search?format=json&q=${Uri.encodeComponent(query)}&limit=1',
      );
      final response = await http
          .get(url, headers: {'User-Agent': 'WhippyBois/1.0'})
          .timeout(const Duration(seconds: 10));

      if (!mounted) return;

      if (response.statusCode == 200) {
        final List data = json.decode(response.body);
        if (data.isNotEmpty) {
          final lat = double.parse(data[0]['lat']);
          final lon = double.parse(data[0]['lon']);
          final newLatLng = LatLng(lat, lon);
          setState(() {
            _selectedLocation = newLatLng;
            _address = data[0]['display_name'] ?? query;
          });
          _mapController.move(newLatLng, 15);
        } else {
          setState(
            () => _address = 'Address not found. Try a different search.',
          );
        }
      }
    } catch (e) {
      if (mounted) setState(() => _address = 'Search error. Check connection.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _selectedLocation,
              initialZoom: 15,
              onTap: (tapPosition, point) {
                setState(() => _selectedLocation = point);
                _getAddressFromLatLng(_selectedLocation);
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.whippy.bois',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _selectedLocation,
                    width: 80,
                    height: 80,
                    child: const Icon(
                      Icons.location_on_rounded,
                      color: Colors.red,
                      size: 40,
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Top bar with search input + address display
          Positioned(
            top: 50,
            left: 20,
            right: 20,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Back button + Search field
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back_rounded),
                        color: AppColors.textPrimary,
                      ),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          style: GoogleFonts.poppins(
                            color: AppColors.textPrimary,
                            fontSize: 14,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Type address to search...',
                            hintStyle: GoogleFonts.poppins(
                              color: AppColors.textMuted,
                              fontSize: 14,
                            ),
                            border: InputBorder.none,
                            suffixIcon: IconButton(
                              icon: const Icon(
                                Icons.search_rounded,
                                color: AppColors.accent,
                              ),
                              onPressed: () =>
                                  _searchAddress(_searchController.text),
                            ),
                          ),
                          onSubmitted: _searchAddress,
                          textInputAction: TextInputAction.search,
                        ),
                      ),
                    ],
                  ),

                  // Address preview below search bar
                  if (_address.isNotEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Text(
                        _isLoading ? 'Getting address...' : _address,
                        style: GoogleFonts.poppins(
                          color: AppColors.textMuted,
                          fontSize: 12,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Confirm button at bottom
          Positioned(
            bottom: 30,
            left: 20,
            right: 20,
            child: Container(
              height: 56,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.accent, AppColors.blue],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.accent.withOpacity(0.3),
                    blurRadius: 20,
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context, {
                    'latLng': _selectedLocation,
                    'address': _address,
                  });
                },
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
                    const Icon(Icons.check_rounded, color: Colors.white),
                    const SizedBox(width: 8),
                    Text(
                      'Confirm Location',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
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
}
