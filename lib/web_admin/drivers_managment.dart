// import 'package:flutter/material.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:whippy_bois/utlis/app_theme.dart';
// import 'package:whippy_bois/web_admin/widgets/admin_sidebar.dart';
// import 'package:whippy_bois/web_admin/widgets/admin_header.dart';

// class AdminDriversScreen extends StatefulWidget {
//   const AdminDriversScreen({super.key});

//   @override
//   State<AdminDriversScreen> createState() => _AdminDriversScreenState();
// }

// class _AdminDriversScreenState extends State<AdminDriversScreen> {
//   final TextEditingController _searchController = TextEditingController();
  
  
//   List<Map<String, dynamic>> _drivers = [
//     {
//       'id': 'DRV001',
//       'name': 'Michael Driver',
//       'email': 'michael.d@example.com',
//       'phone': '+1 234 567 8901',
//       'status': 'active',
//       'vehicleType': 'Mercedes Sprinter',
//       'vehicleNumber': 'ABC-1234',
//       'licenseNumber': 'DL-987654321',
//       'joinDate': '2024-01-15',
//       'totalDeliveries': 1248,
//       'rating': 4.8,
//     },
//     {
//       'id': 'DRV002',
//       'name': 'Sarah Johnson',
//       'email': 'sarah.j@example.com',
//       'phone': '+1 234 567 8902',
//       'status': 'active',
//       'vehicleType': 'Ford Transit',
//       'vehicleNumber': 'XYZ-5678',
//       'licenseNumber': 'DL-123456789',
//       'joinDate': '2024-02-20',
//       'totalDeliveries': 856,
//       'rating': 4.9,
//     },
//     {
//       'id': 'DRV003',
//       'name': 'Robert Williams',
//       'email': 'robert.w@example.com',
//       'phone': '+1 234 567 8903',
//       'status': 'inactive',
//       'vehicleType': 'Ram Promaster',
//       'vehicleNumber': 'LMN-9012',
//       'licenseNumber': 'DL-456789123',
//       'joinDate': '2023-11-10',
//       'totalDeliveries': 2103,
//       'rating': 4.7,
//     },
//     {
//       'id': 'DRV004',
//       'name': 'Emily Brown',
//       'email': 'emily.b@example.com',
//       'phone': '+1 234 567 8904',
//       'status': 'active',
//       'vehicleType': 'Chevrolet Express',
//       'vehicleNumber': 'DEF-3456',
//       'licenseNumber': 'DL-789123456',
//       'joinDate': '2024-03-05',
//       'totalDeliveries': 432,
//       'rating': 4.6,
//     },
//   ];

//   // Filtered drivers list
//   List<Map<String, dynamic>> get _filteredDrivers {
//     if (_searchController.text.isEmpty) {
//       return _drivers;
//     }
//     return _drivers.where((driver) {
//       return driver['name'].toLowerCase().contains(_searchController.text.toLowerCase()) ||
//              driver['email'].toLowerCase().contains(_searchController.text.toLowerCase()) ||
//              driver['phone'].contains(_searchController.text) ||
//              driver['vehicleNumber'].toLowerCase().contains(_searchController.text.toLowerCase());
//     }).toList();
//   }

//   // Get counts
//   int get _activeCount => _drivers.where((d) => d['status'] == 'active').length;
//   int get _inactiveCount => _drivers.where((d) => d['status'] == 'inactive').length;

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
//             const AdminSidebar(currentIndex: 1), // 1 for Drivers tab
            
//             // Main content
//             Expanded(
//               child: Column(
//                 children: [
//                   const AdminHeader(title: 'Driver Management'),
                  
//                   Expanded(
//                     child: SingleChildScrollView(
//                       physics: const BouncingScrollPhysics(),
//                       padding: const EdgeInsets.all(24),
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           // Header with stats and add button
//                           Row(
//                             children: [
//                               Column(
//                                 crossAxisAlignment: CrossAxisAlignment.start,
//                                 children: [
//                                   Text(
//                                     'Manage Drivers',
//                                     style: GoogleFonts.poppins(
//                                       fontSize: 24,
//                                       fontWeight: FontWeight.w700,
//                                       color: AppColors.textPrimary,
//                                     ),
//                                   ),
//                                   Text(
//                                     '${_drivers.length} total drivers • $_activeCount active • $_inactiveCount inactive',
//                                     style: GoogleFonts.poppins(
//                                       fontSize: 14,
//                                       color: AppColors.textMuted,
//                                     ),
//                                   ),
//                                 ],
//                               ),
//                               const Spacer(),
                              
//                               // Add Driver Button
//                               Container(
//                                 height: 50,
//                                 decoration: BoxDecoration(
//                                   gradient: const LinearGradient(
//                                     colors: [AppColors.accent, AppColors.blue],
//                                   ),
//                                   borderRadius: BorderRadius.circular(14),
//                                 ),
//                                 child: Material(
//                                   color: Colors.transparent,
//                                   child: InkWell(
//                                     onTap: () => _showAddDriverDialog(),
//                                     borderRadius: BorderRadius.circular(14),
//                                     child: Container(
//                                       padding: const EdgeInsets.symmetric(horizontal: 20),
//                                       child: Row(
//                                         children: [
//                                           const Icon(
//                                             Icons.add_rounded,
//                                             color: Colors.white,
//                                             size: 20,
//                                           ),
//                                           const SizedBox(width: 8),
//                                           Text(
//                                             'Add New Driver',
//                                             style: GoogleFonts.poppins(
//                                               color: Colors.white,
//                                               fontSize: 14,
//                                               fontWeight: FontWeight.w600,
//                                             ),
//                                           ),
//                                         ],
//                                       ),
//                                     ),
//                                   ),
//                                 ),
//                               ),
//                             ],
//                           ),
                          
//                           const SizedBox(height: 24),
                          
//                           // Search bar
//                           Container(
//                             width: double.infinity,
//                             height: 50,
//                             decoration: BoxDecoration(
//                               color: AppColors.card,
//                               borderRadius: BorderRadius.circular(14),
//                               border: Border.all(color: AppColors.border),
//                             ),
//                             child: TextField(
//                               controller: _searchController,
//                               onChanged: (value) => setState(() {}),
//                               style: GoogleFonts.poppins(
//                                 color: AppColors.textPrimary,
//                                 fontSize: 14,
//                               ),
//                               decoration: InputDecoration(
//                                 hintText: 'Search drivers by name, email, phone or vehicle...',
//                                 hintStyle: GoogleFonts.poppins(
//                                   color: AppColors.textMuted,
//                                   fontSize: 14,
//                                 ),
//                                 prefixIcon: const Icon(
//                                   Icons.search_rounded,
//                                   color: AppColors.textMuted,
//                                   size: 20,
//                                 ),
//                                 border: InputBorder.none,
//                                 contentPadding: const EdgeInsets.symmetric(vertical: 14),
//                               ),
//                             ),
//                           ),
                          
//                           const SizedBox(height: 24),
                          
//                           // Drivers List
//                           ..._filteredDrivers.map((driver) => _buildDriverCard(driver)),
                          
//                           if (_filteredDrivers.isEmpty)
//                             Center(
//                               child: Padding(
//                                 padding: const EdgeInsets.all(50),
//                                 child: Column(
//                                   children: [
//                                     Icon(
//                                       Icons.person_off_rounded,
//                                       size: 80,
//                                       color: AppColors.textMuted.withOpacity(0.3),
//                                     ),
//                                     const SizedBox(height: 16),
//                                     Text(
//                                       'No drivers found',
//                                       style: GoogleFonts.poppins(
//                                         fontSize: 18,
//                                         fontWeight: FontWeight.w600,
//                                         color: AppColors.textPrimary,
//                                       ),
//                                     ),
//                                     Text(
//                                       'Try adjusting your search',
//                                       style: GoogleFonts.poppins(
//                                         fontSize: 14,
//                                         color: AppColors.textMuted,
//                                       ),
//                                     ),
//                                   ],
//                                 ),
//                               ),
//                             ),
                          
//                           const SizedBox(height: 20),
//                         ],
//                       ),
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

//   // ==================== DRIVER CARD ====================
//   Widget _buildDriverCard(Map<String, dynamic> driver) {
//     final isActive = driver['status'] == 'active';
    
//     return Container(
//       margin: const EdgeInsets.only(bottom: 16),
//       padding: const EdgeInsets.all(20),
//       decoration: BoxDecoration(
//         color: AppColors.card,
//         borderRadius: BorderRadius.circular(20),
//         border: Border.all(
//           color: isActive ? Colors.green.withOpacity(0.3) : AppColors.border,
//         ),
//       ),
//       child: Column(
//         children: [
//           // Driver header
//           Row(
//             children: [
//               // Avatar
//               Container(
//                 width: 50,
//                 height: 50,
//                 decoration: BoxDecoration(
//                   gradient: LinearGradient(
//                     colors: isActive 
//                         ? [Colors.green, const Color(0xFF4CD964)]
//                         : [Colors.grey, Colors.grey.shade700],
//                   ),
//                   borderRadius: BorderRadius.circular(16),
//                 ),
//                 child: Center(
//                   child: Text(
//                     driver['name'][0],
//                     style: const TextStyle(
//                       color: Colors.white,
//                       fontSize: 20,
//                       fontWeight: FontWeight.bold,
//                     ),
//                   ),
//                 ),
//               ),
//               const SizedBox(width: 16),
              
//               // Driver info
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Row(
//                       children: [
//                         Text(
//                           driver['name'],
//                           style: GoogleFonts.poppins(
//                             fontSize: 16,
//                             fontWeight: FontWeight.w600,
//                             color: AppColors.textPrimary,
//                           ),
//                         ),
//                         const SizedBox(width: 8),
//                         Container(
//                           padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
//                           decoration: BoxDecoration(
//                             color: isActive 
//                                 ? Colors.green.withOpacity(0.2)
//                                 : Colors.grey.withOpacity(0.2),
//                             borderRadius: BorderRadius.circular(12),
//                           ),
//                           child: Text(
//                             isActive ? 'Active' : 'Inactive',
//                             style: GoogleFonts.poppins(
//                               fontSize: 10,
//                               color: isActive ? Colors.green : Colors.grey,
//                               fontWeight: FontWeight.w600,
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                     const SizedBox(height: 4),
//                     Text(
//                       driver['email'],
//                       style: GoogleFonts.poppins(
//                         fontSize: 13,
//                         color: AppColors.textMuted,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
              
//               // Action buttons
//               Row(
//                 children: [
//                   _buildActionButton(
//                     icon: Icons.edit_rounded,
//                     color: AppColors.blue,
//                     onTap: () => _showEditDriverDialog(driver),
//                   ),
//                   const SizedBox(width: 8),
//                   _buildActionButton(
//                     icon: Icons.delete_rounded,
//                     color: Colors.red,
//                     onTap: () => _showDeleteConfirmation(driver),
//                   ),
//                 ],
//               ),
//             ],
//           ),
          
//           const SizedBox(height: 16),
          
//           // Vehicle details
//           Container(
//             padding: const EdgeInsets.all(16),
//             decoration: BoxDecoration(
//               color: Colors.black.withOpacity(0.2),
//               borderRadius: BorderRadius.circular(16),
//               border: Border.all(color: AppColors.border),
//             ),
//             child: Column(
//               children: [
//                 Row(
//                   children: [
//                     const Icon(
//                       Icons.directions_car_rounded,
//                       color: AppColors.accent,
//                       size: 16,
//                     ),
//                     const SizedBox(width: 8),
//                     Text(
//                       'Vehicle: ${driver['vehicleType']}',
//                       style: GoogleFonts.poppins(
//                         fontSize: 13,
//                         color: AppColors.textPrimary,
//                       ),
//                     ),
//                     const Spacer(),
//                     Container(
//                       padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
//                       decoration: BoxDecoration(
//                         color: AppColors.accent.withOpacity(0.2),
//                         borderRadius: BorderRadius.circular(12),
//                       ),
//                       child: Text(
//                         driver['vehicleNumber'],
//                         style: GoogleFonts.poppins(
//                           fontSize: 11,
//                           color: AppColors.accent,
//                           fontWeight: FontWeight.w600,
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//                 const SizedBox(height: 8),
//                 Row(
//                   children: [
//                     const Icon(
//                       Icons.badge_rounded,
//                       color: AppColors.blue,
//                       size: 16,
//                     ),
//                     const SizedBox(width: 8),
//                     Text(
//                       'License: ${driver['licenseNumber']}',
//                       style: GoogleFonts.poppins(
//                         fontSize: 13,
//                         color: AppColors.textPrimary,
//                       ),
//                     ),
//                     const Spacer(),
//                     Text(
//                       'ID: ${driver['id']}',
//                       style: GoogleFonts.poppins(
//                         fontSize: 11,
//                         color: AppColors.textMuted,
//                       ),
//                     ),
//                   ],
//                 ),
//               ],
//             ),
//           ),
          
//           const SizedBox(height: 12),
          
//           // Stats row
//           Row(
//             children: [
//               _buildDriverStat(
//                 icon: Icons.calendar_today_rounded,
//                 label: 'Joined',
//                 value: driver['joinDate'],
//               ),
//               _buildDriverStat(
//                 icon: Icons.shopping_bag_rounded,
//                 label: 'Deliveries',
//                 value: '${driver['totalDeliveries']}',
//               ),
//               _buildDriverStat(
//                 icon: Icons.star_rounded,
//                 label: 'Rating',
//                 value: '${driver['rating']}',
//                 color: Colors.amber,
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildActionButton({
//     required IconData icon,
//     required Color color,
//     required VoidCallback onTap,
//   }) {
//     return Container(
//       width: 36,
//       height: 36,
//       decoration: BoxDecoration(
//         color: color.withOpacity(0.1),
//         borderRadius: BorderRadius.circular(10),
//         border: Border.all(color: color.withOpacity(0.3)),
//       ),
//       child: Material(
//         color: Colors.transparent,
//         child: InkWell(
//           onTap: onTap,
//           borderRadius: BorderRadius.circular(10),
//           child: Icon(
//             icon,
//             color: color,
//             size: 18,
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildDriverStat({
//     required IconData icon,
//     required String label,
//     required String value,
//     Color? color,
//   }) {
//     return Expanded(
//       child: Row(
//         children: [
//           Icon(
//             icon,
//             size: 14,
//             color: color ?? AppColors.textMuted,
//           ),
//           const SizedBox(width: 4),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   value,
//                   style: GoogleFonts.poppins(
//                     fontSize: 12,
//                     fontWeight: FontWeight.w600,
//                     color: AppColors.textPrimary,
//                   ),
//                   maxLines: 1,
//                   overflow: TextOverflow.ellipsis,
//                 ),
//                 Text(
//                   label,
//                   style: GoogleFonts.poppins(
//                     fontSize: 9,
//                     color: AppColors.textMuted,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   // ==================== ADD DRIVER DIALOG ====================
//   void _showAddDriverDialog() {
//     final nameController = TextEditingController();
//     final emailController = TextEditingController();
//     final phoneController = TextEditingController();
//     final vehicleTypeController = TextEditingController();
//     final vehicleNumberController = TextEditingController();
//     final licenseController = TextEditingController();
//     String selectedStatus = 'active';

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
//                 Icons.person_add_rounded,
//                 color: Colors.white,
//                 size: 20,
//               ),
//             ),
//             const SizedBox(width: 12),
//             Text(
//               'Add New Driver',
//               style: GoogleFonts.poppins(
//                 fontSize: 20,
//                 fontWeight: FontWeight.w700,
//                 color: AppColors.textPrimary,
//               ),
//             ),
//           ],
//         ),
//         content: SingleChildScrollView(
//           child: Container(
//             width: 500,
//             padding: const EdgeInsets.symmetric(vertical: 10),
//             child: Column(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 _buildDialogField(
//                   controller: nameController,
//                   label: 'Full Name',
//                   icon: Icons.person_rounded,
//                 ),
//                 const SizedBox(height: 16),
//                 _buildDialogField(
//                   controller: emailController,
//                   label: 'Email Address',
//                   icon: Icons.email_rounded,
//                 ),
//                 const SizedBox(height: 16),
//                 _buildDialogField(
//                   controller: phoneController,
//                   label: 'Phone Number',
//                   icon: Icons.phone_rounded,
//                 ),
//                 const SizedBox(height: 16),
//                 _buildDialogField(
//                   controller: vehicleTypeController,
//                   label: 'Vehicle Type',
//                   icon: Icons.directions_car_rounded,
//                 ),
//                 const SizedBox(height: 16),
//                 _buildDialogField(
//                   controller: vehicleNumberController,
//                   label: 'Vehicle Number',
//                   icon: Icons.confirmation_number_rounded,
//                 ),
//                 const SizedBox(height: 16),
//                 _buildDialogField(
//                   controller: licenseController,
//                   label: 'License Number',
//                   icon: Icons.badge_rounded,
//                 ),
//                 const SizedBox(height: 16),
                
//                 // Status selection
//                 Container(
//                   padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
//                   decoration: BoxDecoration(
//                     color: Colors.black.withOpacity(0.2),
//                     borderRadius: BorderRadius.circular(14),
//                     border: Border.all(color: AppColors.border),
//                   ),
//                   child: DropdownButton<String>(
//                     value: selectedStatus,
//                     dropdownColor: AppColors.card,
//                     isExpanded: true,
//                     underline: const SizedBox(),
//                     icon: const Icon(Icons.arrow_drop_down_rounded, color: AppColors.textMuted),
//                     style: GoogleFonts.poppins(
//                       color: AppColors.textPrimary,
//                       fontSize: 14,
//                     ),
//                     items: const [
//                       DropdownMenuItem(value: 'active', child: Text('Active')),
//                       DropdownMenuItem(value: 'inactive', child: Text('Inactive')),
//                     ],
//                     onChanged: (value) {
//                       if (value != null) selectedStatus = value;
//                     },
//                   ),
//                 ),
//               ],
//             ),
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
//                 // Add driver logic
//                 setState(() {
//                   _drivers.add({
//                     'id': 'DRV${_drivers.length + 1}'.padLeft(7, '0'),
//                     'name': nameController.text,
//                     'email': emailController.text,
//                     'phone': phoneController.text,
//                     'status': selectedStatus,
//                     'vehicleType': vehicleTypeController.text,
//                     'vehicleNumber': vehicleNumberController.text,
//                     'licenseNumber': licenseController.text,
//                     'joinDate': DateTime.now().toString().split(' ')[0],
//                     'totalDeliveries': 0,
//                     'rating': 0.0,
//                   });
//                 });
//                 Navigator.pop(context);
                
//                 ScaffoldMessenger.of(context).showSnackBar(
//                   SnackBar(
//                     content: Text('Driver added successfully!'),
//                     backgroundColor: Colors.green,
//                     behavior: SnackBarBehavior.floating,
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(12),
//                     ),
//                   ),
//                 );
//               },
//               child: Text(
//                 'Add Driver',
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

//   // ==================== EDIT DRIVER DIALOG ====================
//   void _showEditDriverDialog(Map<String, dynamic> driver) {
//     final nameController = TextEditingController(text: driver['name']);
//     final emailController = TextEditingController(text: driver['email']);
//     final phoneController = TextEditingController(text: driver['phone']);
//     final vehicleTypeController = TextEditingController(text: driver['vehicleType']);
//     final vehicleNumberController = TextEditingController(text: driver['vehicleNumber']);
//     final licenseController = TextEditingController(text: driver['licenseNumber']);
//     String selectedStatus = driver['status'];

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
//                   colors: [AppColors.blue, AppColors.accent],
//                 ),
//                 borderRadius: BorderRadius.circular(12),
//               ),
//               child: const Icon(
//                 Icons.edit_rounded,
//                 color: Colors.white,
//                 size: 20,
//               ),
//             ),
//             const SizedBox(width: 12),
//             Text(
//               'Edit Driver',
//               style: GoogleFonts.poppins(
//                 fontSize: 20,
//                 fontWeight: FontWeight.w700,
//                 color: AppColors.textPrimary,
//               ),
//             ),
//           ],
//         ),
//         content: SingleChildScrollView(
//           child: Container(
//             width: 500,
//             padding: const EdgeInsets.symmetric(vertical: 10),
//             child: Column(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 _buildDialogField(
//                   controller: nameController,
//                   label: 'Full Name',
//                   icon: Icons.person_rounded,
//                 ),
//                 const SizedBox(height: 16),
//                 _buildDialogField(
//                   controller: emailController,
//                   label: 'Email Address',
//                   icon: Icons.email_rounded,
//                 ),
//                 const SizedBox(height: 16),
//                 _buildDialogField(
//                   controller: phoneController,
//                   label: 'Phone Number',
//                   icon: Icons.phone_rounded,
//                 ),
//                 const SizedBox(height: 16),
//                 _buildDialogField(
//                   controller: vehicleTypeController,
//                   label: 'Vehicle Type',
//                   icon: Icons.directions_car_rounded,
//                 ),
//                 const SizedBox(height: 16),
//                 _buildDialogField(
//                   controller: vehicleNumberController,
//                   label: 'Vehicle Number',
//                   icon: Icons.confirmation_number_rounded,
//                 ),
//                 const SizedBox(height: 16),
//                 _buildDialogField(
//                   controller: licenseController,
//                   label: 'License Number',
//                   icon: Icons.badge_rounded,
//                 ),
//                 const SizedBox(height: 16),
                
//                 // Status selection
//                 Container(
//                   padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
//                   decoration: BoxDecoration(
//                     color: Colors.black.withOpacity(0.2),
//                     borderRadius: BorderRadius.circular(14),
//                     border: Border.all(color: AppColors.border),
//                   ),
//                   child: DropdownButton<String>(
//                     value: selectedStatus,
//                     dropdownColor: AppColors.card,
//                     isExpanded: true,
//                     underline: const SizedBox(),
//                     icon: const Icon(Icons.arrow_drop_down_rounded, color: AppColors.textMuted),
//                     style: GoogleFonts.poppins(
//                       color: AppColors.textPrimary,
//                       fontSize: 14,
//                     ),
//                     items: const [
//                       DropdownMenuItem(value: 'active', child: Text('Active')),
//                       DropdownMenuItem(value: 'inactive', child: Text('Inactive')),
//                     ],
//                     onChanged: (value) {
//                       if (value != null) selectedStatus = value;
//                     },
//                   ),
//                 ),
//               ],
//             ),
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
//                 // Edit driver logic
//                 setState(() {
//                   driver['name'] = nameController.text;
//                   driver['email'] = emailController.text;
//                   driver['phone'] = phoneController.text;
//                   driver['status'] = selectedStatus;
//                   driver['vehicleType'] = vehicleTypeController.text;
//                   driver['vehicleNumber'] = vehicleNumberController.text;
//                   driver['licenseNumber'] = licenseController.text;
//                 });
//                 Navigator.pop(context);
                
//                 ScaffoldMessenger.of(context).showSnackBar(
//                   SnackBar(
//                     content: Text('Driver updated successfully!'),
//                     backgroundColor: Colors.blue,
//                     behavior: SnackBarBehavior.floating,
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(12),
//                     ),
//                   ),
//                 );
//               },
//               child: Text(
//                 'Update Driver',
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
//   void _showDeleteConfirmation(Map<String, dynamic> driver) {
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
//                 size: 24,
//               ),
//             ),
//             const SizedBox(width: 12),
//             Text(
//               'Delete Driver',
//               style: GoogleFonts.poppins(
//                 fontSize: 20,
//                 fontWeight: FontWeight.w700,
//                 color: AppColors.textPrimary,
//               ),
//             ),
//           ],
//         ),
//         content: Text(
//           'Are you sure you want to delete ${driver['name']}? This action cannot be undone.',
//           style: GoogleFonts.poppins(
//             color: AppColors.textMuted,
//             fontSize: 14,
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
//                 // Delete driver logic
//                 setState(() {
//                   _drivers.removeWhere((d) => d['id'] == driver['id']);
//                 });
//                 Navigator.pop(context);
                
//                 ScaffoldMessenger.of(context).showSnackBar(
//                   SnackBar(
//                     content: Text('Driver deleted successfully!'),
//                     backgroundColor: Colors.red,
//                     behavior: SnackBarBehavior.floating,
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(12),
//                     ),
//                   ),
//                 );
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

//   // ==================== DIALOG FIELD ====================
//   Widget _buildDialogField({
//     required TextEditingController controller,
//     required String label,
//     required IconData icon,
//   }) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(
//           label,
//           style: GoogleFonts.poppins(
//             fontSize: 12,
//             color: AppColors.textMuted,
//           ),
//         ),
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
//               color: AppColors.textPrimary,
//               fontSize: 14,
//             ),
//             decoration: InputDecoration(
//               prefixIcon: Icon(icon, color: AppColors.accent, size: 18),
//               border: InputBorder.none,
//               contentPadding: const EdgeInsets.symmetric(vertical: 12),
//             ),
//           ),
//         ),
//       ],
//     );
//   }
// }
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:whippy_bois/utlis/app_theme.dart';
import 'package:whippy_bois/web_admin/widgets/admin_shell.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminDriversScreen extends StatefulWidget {
  const AdminDriversScreen({super.key});

  @override
  State<AdminDriversScreen> createState() => _AdminDriversScreenState();
}

class _AdminDriversScreenState extends State<AdminDriversScreen> {
  final TextEditingController _searchController = TextEditingController();
  
  // 🔥 Firebase instances
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // 🔥 Loading state
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDrivers();
  }

  // 🔥 Load drivers from Firestore
  Future<void> _loadDrivers() async {
    setState(() => _isLoading = true);
    
    try {
      // Real-time listener for drivers collection
      _firestore.collection('drivers').snapshots().listen((snapshot) {
        if (mounted) {
          setState(() {
            _drivers = snapshot.docs.map((doc) {
              var data = doc.data();
              return {
                'id': doc.id,
                'name': data['name'] ?? '',
                'email': data['email'] ?? '',
                'phone': data['phone'] ?? '',
                'status': data['status'] ?? 'inactive',
                'vehicleType': data['vehicleType'] ?? '',
                'vehicleNumber': data['vehicleNumber'] ?? '',
                'licenseNumber': data['licenseNumber'] ?? '',
                'joinDate': data['joinDate'] ?? '',
                'totalDeliveries': data['totalDeliveries'] ?? 0,
                'rating': (data['rating'] ?? 0.0).toDouble(),
                'createdAt': data['createdAt'],
              };
            }).toList();
            _isLoading = false;
          });
        }
      });
    } catch (e) {
      print('Error loading drivers: $e');
      setState(() => _isLoading = false);
    }
  }

  // 🔥 Local drivers list (will be populated from Firestore)
  List<Map<String, dynamic>> _drivers = [];

  // Filtered drivers list
  List<Map<String, dynamic>> get _filteredDrivers {
    if (_searchController.text.isEmpty) {
      return _drivers;
    }
    return _drivers.where((driver) {
      return driver['name'].toLowerCase().contains(_searchController.text.toLowerCase()) ||
             driver['email'].toLowerCase().contains(_searchController.text.toLowerCase()) ||
             driver['phone'].contains(_searchController.text) ||
             driver['vehicleNumber'].toLowerCase().contains(_searchController.text.toLowerCase());
    }).toList();
  }

  // Get counts
  int get _activeCount =>
      _drivers.where((d) => _driverIsActive(d['status'])).length;
  int get _inactiveCount => _drivers.length - _activeCount;

  bool _driverIsActive(dynamic status) {
    final s = (status ?? '').toString().toLowerCase();
    return s == 'active' || s == 'online' || s == 'on_route';
  }

  String _adminStatusValue(dynamic status) {
    final s = (status ?? 'inactive').toString().toLowerCase();
    switch (s) {
      case 'active':
      case 'inactive':
      case 'online':
      case 'on_route':
        return s;
      default:
        return 'inactive';
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminShell(
      currentIndex: 1,
      title: 'Driver Management',
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final isNarrow = constraints.maxWidth < 520;
                final titleBlock = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Manage Drivers',
                      style: GoogleFonts.poppins(
                        fontSize: isNarrow ? 20 : 24,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '${_drivers.length} total drivers • $_activeCount active • $_inactiveCount inactive',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                );
                final addBtn = Container(
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.accent, AppColors.blue],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _showAddDriverDialog(),
                      borderRadius: BorderRadius.circular(14),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.add_rounded, color: Colors.white, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Add New Driver',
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
                );
                if (isNarrow) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [titleBlock, const SizedBox(height: 12), addBtn],
                  );
                }
                return Row(children: [Expanded(child: titleBlock), addBtn]);
              },
            ),
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              height: 50,
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (value) => setState(() {}),
                style: GoogleFonts.poppins(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                ),
                decoration: InputDecoration(
                  hintText: 'Search drivers by name, email, phone or vehicle...',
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
            const SizedBox(height: 24),
            if (_isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(50),
                  child: CircularProgressIndicator(color: AppColors.accent),
                ),
              )
            else ...[
              ..._filteredDrivers.map((driver) => _buildDriverCard(driver)),
              if (_filteredDrivers.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(50),
                    child: Column(
                      children: [
                        Icon(
                          Icons.person_off_rounded,
                          size: 80,
                          color: AppColors.textMuted.withValues(alpha: 0.3),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No drivers found',
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Try adjusting your search',
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // ==================== DRIVER CARD ====================
  Widget _buildDriverCard(Map<String, dynamic> driver) {
    final isActive = _driverIsActive(driver['status']);
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isActive ? Colors.green.withValues(alpha: 0.3) : AppColors.border,
        ),
      ),
      child: Column(
        children: [
          // Driver header
          Row(
            children: [
              // Avatar
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isActive 
                        ? [Colors.green, const Color(0xFF4CD964)]
                        : [Colors.grey, Colors.grey.shade700],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  child: Text(
                    driver['name'].isNotEmpty ? driver['name'][0] : '?',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              
              // Driver info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            driver['name'],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: isActive 
                                ? Colors.green.withValues(alpha: 0.2)
                                : Colors.grey.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            isActive ? 'Active' : 'Inactive',
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              color: isActive ? Colors.green : Colors.grey,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      driver['email'],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              
              // Action buttons
              Row(
                children: [
                  _buildActionButton(
                    icon: Icons.edit_rounded,
                    color: AppColors.blue,
                    onTap: () => _showEditDriverDialog(driver),
                  ),
                  const SizedBox(width: 8),
                  _buildActionButton(
                    icon: Icons.delete_rounded,
                    color: Colors.red,
                    onTap: () => _showDeleteConfirmation(driver),
                  ),
                ],
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          // Vehicle details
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
                    const Icon(
                      Icons.directions_car_rounded,
                      color: AppColors.accent,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Vehicle: ${driver['vehicleType']}',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        driver['vehicleNumber'],
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: AppColors.accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.badge_rounded,
                      color: AppColors.blue,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'License: ${driver['licenseNumber']}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'ID: ${driver['id']}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 12),
          
          // Stats row
          Row(
            children: [
              _buildDriverStat(
                icon: Icons.calendar_today_rounded,
                label: 'Joined',
                value: driver['joinDate'],
              ),
              _buildDriverStat(
                icon: Icons.shopping_bag_rounded,
                label: 'Deliveries',
                value: '${driver['totalDeliveries']}',
              ),
              _buildDriverStat(
                icon: Icons.star_rounded,
                label: 'Rating',
                value: driver['rating'].toStringAsFixed(1),
                color: Colors.amber,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Icon(
            icon,
            color: color,
            size: 18,
          ),
        ),
      ),
    );
  }

  Widget _buildDriverStat({
    required IconData icon,
    required String label,
    required String value,
    Color? color,
  }) {
    return Expanded(
      child: Row(
        children: [
          Icon(
            icon,
            size: 14,
            color: color ?? AppColors.textMuted,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
          ),
        ],
      ),
    );
  }

  // ==================== ADD DRIVER DIALOG ====================
  void _showAddDriverDialog() {
    final messenger = ScaffoldMessenger.of(context);
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final passwordController = TextEditingController(); // 🔥 New password field
    final phoneController = TextEditingController();
    final vehicleTypeController = TextEditingController();
    final vehicleNumberController = TextEditingController();
    final licenseController = TextEditingController();
    String selectedStatus = 'active';
    bool isCreating = false;
    String? dialogError;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: AppColors.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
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
                    Icons.person_add_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Add New Driver',
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Container(
                width: 500,
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (dialogError != null) ...[
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: Colors.red.withValues(alpha: 0.4)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.error_outline_rounded,
                                color: Colors.red, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                dialogError!,
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  color: Colors.red,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    _buildDialogField(
                      controller: nameController,
                      label: 'Full Name',
                      icon: Icons.person_rounded,
                    ),
                    const SizedBox(height: 16),
                    _buildDialogField(
                      controller: emailController,
                      label: 'Email Address',
                      icon: Icons.email_rounded,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 16),
                    // 🔥 Password Field
                    _buildDialogField(
                      controller: passwordController,
                      label: 'Password',
                      icon: Icons.lock_rounded,
                      isPassword: true,
                    ),
                    const SizedBox(height: 16),
                    _buildDialogField(
                      controller: phoneController,
                      label: 'Phone Number',
                      icon: Icons.phone_rounded,
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 16),
                    _buildDialogField(
                      controller: vehicleTypeController,
                      label: 'Vehicle Type',
                      icon: Icons.directions_car_rounded,
                    ),
                    const SizedBox(height: 16),
                    _buildDialogField(
                      controller: vehicleNumberController,
                      label: 'Vehicle Number',
                      icon: Icons.confirmation_number_rounded,
                    ),
                    const SizedBox(height: 16),
                    _buildDialogField(
                      controller: licenseController,
                      label: 'License Number',
                      icon: Icons.badge_rounded,
                    ),
                    const SizedBox(height: 16),
                    
                    // Status selection
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: DropdownButton<String>(
                        value: selectedStatus,
                        dropdownColor: AppColors.card,
                        isExpanded: true,
                        underline: const SizedBox(),
                        icon: const Icon(Icons.arrow_drop_down_rounded, color: AppColors.textMuted),
                        style: GoogleFonts.poppins(
                          color: AppColors.textPrimary,
                          fontSize: 14,
                        ),
                        items: const [
                          DropdownMenuItem(value: 'active', child: Text('Active')),
                          DropdownMenuItem(value: 'inactive', child: Text('Inactive')),
                          DropdownMenuItem(value: 'online', child: Text('Online')),
                          DropdownMenuItem(value: 'on_route', child: Text('On Route')),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setDialogState(() {
                              selectedStatus = value;
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: isCreating ? null : () => Navigator.pop(context),
                child: Text(
                  'Cancel',
                  style: GoogleFonts.poppins(
                    color: AppColors.textMuted,
                  ),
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
                  onPressed: isCreating ? null : () async {
                    // Validation
                    if (nameController.text.isEmpty ||
                        emailController.text.isEmpty ||
                        passwordController.text.isEmpty ||
                        phoneController.text.isEmpty ||
                        vehicleTypeController.text.isEmpty ||
                        vehicleNumberController.text.isEmpty ||
                        licenseController.text.isEmpty) {
                      setDialogState(() {
                        dialogError = 'Please fill all fields';
                      });
                      return;
                    }

                    setDialogState(() {
                      isCreating = true;
                      dialogError = null;
                    });

                    try {
                      // 🔥 Step 1: Create user in Firebase Auth
                      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
                        email: emailController.text.trim(),
                        password: passwordController.text,
                      );

                      // 🔥 Step 2: Save driver data in Firestore
                      await _firestore.collection('drivers').doc(userCredential.user!.uid).set({
                        'name': nameController.text,
                        'email': emailController.text.trim(),
                        'phone': phoneController.text,
                        'status': selectedStatus,
                        'vehicleType': vehicleTypeController.text,
                        'vehicleNumber': vehicleNumberController.text,
                        'licenseNumber': licenseController.text,
                        'joinDate': DateTime.now().toString().split(' ')[0],
                        'totalDeliveries': 0,
                        'rating': 0.0,
                        'createdAt': FieldValue.serverTimestamp(),
                        'createdBy': _auth.currentUser?.uid,
                      });

                      // 🔥 Step 3: Close dialog
                      Navigator.pop(context);

                      messenger.showSnackBar(
                        SnackBar(
                          content: Text('Driver added successfully! Password: ${passwordController.text}'),
                          backgroundColor: Colors.green,
                          behavior: SnackBarBehavior.floating,
                          duration: const Duration(seconds: 5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      );

                    } on FirebaseAuthException catch (e) {
                      String error = 'Error creating driver';
                      if (e.code == 'email-already-in-use') {
                        error = 'Email already in use';
                      } else if (e.code == 'weak-password') {
                        error = 'Password should be at least 6 characters';
                      } else if (e.code == 'invalid-email') {
                        error = 'Invalid email address';
                      }
                      
                      setDialogState(() {
                        dialogError = error;
                        isCreating = false;
                      });
                    } catch (e) {
                      setDialogState(() {
                        dialogError = 'Error: $e';
                        isCreating = false;
                      });
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: isCreating
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            'Add Driver',
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ==================== EDIT DRIVER DIALOG ====================
  void _showEditDriverDialog(Map<String, dynamic> driver) {
    final messenger = ScaffoldMessenger.of(context);
    final nameController = TextEditingController(text: driver['name']);
    final emailController = TextEditingController(text: driver['email']);
    final phoneController = TextEditingController(text: driver['phone']);
    final vehicleTypeController = TextEditingController(text: driver['vehicleType']);
    final vehicleNumberController = TextEditingController(text: driver['vehicleNumber']);
    final licenseController = TextEditingController(text: driver['licenseNumber']);
    String selectedStatus = _adminStatusValue(driver['status']);
    bool isUpdating = false;
    String? dialogError;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: AppColors.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.blue, AppColors.accent],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.edit_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Edit Driver',
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Container(
                width: 500,
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (dialogError != null) ...[
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: Colors.red.withValues(alpha: 0.4)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.error_outline_rounded,
                                color: Colors.red, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                dialogError!,
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  color: Colors.red,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    _buildDialogField(
                      controller: nameController,
                      label: 'Full Name',
                      icon: Icons.person_rounded,
                    ),
                    const SizedBox(height: 16),
                    _buildDialogField(
                      controller: emailController,
                      label: 'Email Address',
                      icon: Icons.email_rounded,
                      enabled: false, // Email cannot be changed
                    ),
                    const SizedBox(height: 16),
                    _buildDialogField(
                      controller: phoneController,
                      label: 'Phone Number',
                      icon: Icons.phone_rounded,
                    ),
                    const SizedBox(height: 16),
                    _buildDialogField(
                      controller: vehicleTypeController,
                      label: 'Vehicle Type',
                      icon: Icons.directions_car_rounded,
                    ),
                    const SizedBox(height: 16),
                    _buildDialogField(
                      controller: vehicleNumberController,
                      label: 'Vehicle Number',
                      icon: Icons.confirmation_number_rounded,
                    ),
                    const SizedBox(height: 16),
                    _buildDialogField(
                      controller: licenseController,
                      label: 'License Number',
                      icon: Icons.badge_rounded,
                    ),
                    const SizedBox(height: 16),
                    
                    // Status selection
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: DropdownButton<String>(
                        value: selectedStatus,
                        dropdownColor: AppColors.card,
                        isExpanded: true,
                        underline: const SizedBox(),
                        icon: const Icon(Icons.arrow_drop_down_rounded, color: AppColors.textMuted),
                        style: GoogleFonts.poppins(
                          color: AppColors.textPrimary,
                          fontSize: 14,
                        ),
                        items: const [
                          DropdownMenuItem(value: 'active', child: Text('Active')),
                          DropdownMenuItem(value: 'inactive', child: Text('Inactive')),
                          DropdownMenuItem(value: 'online', child: Text('Online')),
                          DropdownMenuItem(value: 'on_route', child: Text('On Route')),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setDialogState(() {
                              selectedStatus = value;
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: isUpdating ? null : () => Navigator.pop(context),
                child: Text(
                  'Cancel',
                  style: GoogleFonts.poppins(
                    color: AppColors.textMuted,
                  ),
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
                  onPressed: isUpdating ? null : () async {
                    setDialogState(() {
                      isUpdating = true;
                      dialogError = null;
                    });

                    try {
                      // 🔥 Update Firestore
                      await _firestore.collection('drivers').doc(driver['id']).update({
                        'name': nameController.text,
                        'phone': phoneController.text,
                        'status': selectedStatus,
                        'vehicleType': vehicleTypeController.text,
                        'vehicleNumber': vehicleNumberController.text,
                        'licenseNumber': licenseController.text,
                        'updatedAt': FieldValue.serverTimestamp(),
                      });

                      Navigator.pop(context);
                      
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text('Driver updated successfully!'),
                          backgroundColor: Colors.blue,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      );
                    } catch (e) {
                      setDialogState(() {
                        dialogError = 'Error updating driver: $e';
                        isUpdating = false;
                      });
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: isUpdating
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            'Update Driver',
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ==================== DELETE CONFIRMATION ====================
  void _showDeleteConfirmation(Map<String, dynamic> driver) {
    bool isDeleting = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: AppColors.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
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
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Delete Driver',
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            content: Text(
              'Are you sure you want to delete ${driver['name']}? This action cannot be undone.',
              style: GoogleFonts.poppins(
                color: AppColors.textMuted,
                fontSize: 14,
              ),
            ),
            actions: [
              TextButton(
                onPressed: isDeleting ? null : () => Navigator.pop(context),
                child: Text(
                  'Cancel',
                  style: GoogleFonts.poppins(
                    color: AppColors.textMuted,
                  ),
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
                  onPressed: isDeleting ? null : () async {
                    setDialogState(() {
                      isDeleting = true;
                    });

                    try {
                      // 🔥 Step 1: Delete from Firebase Auth
                      await _auth.currentUser?.delete(); // Note: This requires recent login
                      // Better approach: Use Firebase Admin SDK or Cloud Function
                      
                      // 🔥 Step 2: Delete from Firestore
                      await _firestore.collection('drivers').doc(driver['id']).delete();
                      
                      Navigator.pop(context);
                      
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Driver deleted successfully!'),
                          backgroundColor: Colors.red,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      );
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error deleting driver: $e'),
                          backgroundColor: Colors.red,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                      setDialogState(() {
                        isDeleting = false;
                      });
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: isDeleting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            'Delete',
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ==================== DIALOG FIELD ====================
  Widget _buildDialogField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isPassword = false,
    bool enabled = true,
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 12,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          decoration: BoxDecoration(
            color: enabled ? Colors.black.withValues(alpha: 0.2) : Colors.black.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: TextFormField(
            controller: controller,
            obscureText: isPassword,
            enabled: enabled,
            keyboardType: keyboardType,
            style: GoogleFonts.poppins(
              color: enabled ? AppColors.textPrimary : AppColors.textMuted,
              fontSize: 14,
            ),
            decoration: InputDecoration(
              prefixIcon: Icon(icon, color: AppColors.accent, size: 18),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
      ],
    );
  }
}