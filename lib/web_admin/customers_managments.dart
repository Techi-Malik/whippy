import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:whippy_bois/utlis/app_theme.dart';
import 'package:whippy_bois/web_admin/widgets/admin_shell.dart';

// 🔥 Firebase imports
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminCustomersScreen extends StatefulWidget {
  const AdminCustomersScreen({super.key});

  @override
  State<AdminCustomersScreen> createState() => _AdminCustomersScreenState();
}

class _AdminCustomersScreenState extends State<AdminCustomersScreen> {
  // 🔥 Firebase instances
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // Search controller
  final TextEditingController _searchController = TextEditingController();
  
  // Filter options
  String _selectedFilter = 'all'; // all, active, inactive
  String _selectedArea = 'all'; // all, main st, oak ave etc.
  
  // Loading state
  bool _isLoading = true;
  
  // Customers list from Firebase
  List<Map<String, dynamic>> _customers = [];
  
  // Areas list for filter
  List<String> _areas = [];

  @override
  void initState() {
    super.initState();
    _loadCustomers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // 🔥 Load customers from Firestore with real-time updates
  void _loadCustomers() {
    setState(() => _isLoading = true);
    
    try {
      // Real-time listener for customers collection
      _firestore.collection('customers').snapshots().listen((snapshot) {
        if (!mounted) return;
        
        List<Map<String, dynamic>> customersList = [];
        Set<String> areasSet = {};
        
        for (var doc in snapshot.docs) {
          var data = doc.data();
          
          // Parse customer data
          Map<String, dynamic> customer = {
            'id': doc.id,
            'name': data['fullName'] ?? 'Unknown',
            'email': data['email'] ?? '',
            'phone': data['phone'] ?? '',
            'address': data['address'] ?? '',
            'street': data['street'] ?? '',
            'area': data['city'] ?? 'Unknown', // Using city as area
            'status': data['isActive'] == true ? 'active' : 'inactive',
            'totalOrders': data['totalOrders'] ?? 0,
            'totalEvents': data['totalEvents'] ?? 0,
            'joinDate': data['createdAt'] != null 
                ? _formatDate((data['createdAt'] as Timestamp).toDate())
                : '2026',
            'lastOrder': data['lastOrder'] != null
                ? _formatDate((data['lastOrder'] as Timestamp).toDate())
                : 'Never',
            'preferredTime': data['preferredTime'] ?? 'Morning',
            'notes': data['notes'] ?? '',
            'profileImage': data['profileImage'],
          };
          
          customersList.add(customer);
          
          // Add area to set for filter
          if (data['city'] != null && data['city'].toString().isNotEmpty) {
            areasSet.add(data['city']);
          }
        }
        
        setState(() {
          _customers = customersList;
          _areas = areasSet.toList()..sort();
          _isLoading = false;
        });
      });
    } catch (e) {
      print('Error loading customers: $e');
      setState(() => _isLoading = false);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error loading customers: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // 🔥 Format date helper
  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  // Filtered customers list
  List<Map<String, dynamic>> get _filteredCustomers {
    var filtered = _customers;
    
    // Apply status filter
    if (_selectedFilter != 'all') {
      filtered = filtered.where((c) => c['status'] == _selectedFilter).toList();
    }
    
    // Apply area filter
    if (_selectedArea != 'all') {
      filtered = filtered.where((c) => c['area'] == _selectedArea).toList();
    }
    
    // Apply search
    if (_searchController.text.isNotEmpty) {
      filtered = filtered.where((customer) {
        return customer['name'].toLowerCase().contains(_searchController.text.toLowerCase()) ||
               customer['email'].toLowerCase().contains(_searchController.text.toLowerCase()) ||
               customer['phone'].contains(_searchController.text) ||
               customer['address'].toLowerCase().contains(_searchController.text.toLowerCase()) ||
               customer['street'].toLowerCase().contains(_searchController.text.toLowerCase());
      }).toList();
    }
    
    return filtered;
  }

  // Get counts
  int get _activeCount => _customers.where((c) => c['status'] == 'active').length;
  int get _inactiveCount => _customers.where((c) => c['status'] == 'inactive').length;

  // 🔥 Export customers data
  Future<void> _exportCustomers() async {
    // TODO: Implement export to CSV/Excel
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Export feature coming soon!'),
        backgroundColor: AppColors.accent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // 🔥 Update customer notes
  Future<void> _updateCustomerNotes(String customerId, String notes) async {
    try {
      await _firestore.collection('customers').doc(customerId).update({
        'notes': notes,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Notes updated successfully!'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating notes: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // 🔥 Toggle customer status
  Future<void> _toggleCustomerStatus(String customerId, bool currentStatus) async {
    try {
      await _firestore.collection('customers').doc(customerId).update({
        'isActive': !currentStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Customer status updated!'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating status: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminShell(
      currentIndex: 2,
      title: 'Customers',
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 700;
          final pad = isNarrow ? 12.0 : 24.0;

          Widget buildSearchField() {
            return Container(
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
                  hintText: isNarrow
                      ? 'Search customers...'
                      : 'Search customers by name, email, phone, address...',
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
            );
          }

          Widget buildStatusFilter({double? width}) {
            return Container(
              width: width,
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
                icon: const Icon(Icons.arrow_drop_down_rounded,
                    color: AppColors.textMuted),
                                  style: GoogleFonts.poppins(
                                    color: AppColors.textPrimary,
                                    fontSize: 13,
                                  ),
                                  items: const [
                  DropdownMenuItem(
                      value: 'all', child: Text('All Customers')),
                  DropdownMenuItem(
                      value: 'active', child: Text('Active Only')),
                  DropdownMenuItem(
                      value: 'inactive', child: Text('Inactive Only')),
                                  ],
                                  onChanged: (value) {
                                    if (value != null) {
                    setState(() => _selectedFilter = value);
                                    }
                                  },
                                ),
            );
          }

          Widget buildAreaFilter({double? width}) {
            return Container(
              width: width,
                                height: 50,
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  color: AppColors.card,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: DropdownButton<String>(
                                  value: _selectedArea,
                                  dropdownColor: AppColors.card,
                                  isExpanded: true,
                                  underline: const SizedBox(),
                icon: const Icon(Icons.arrow_drop_down_rounded,
                    color: AppColors.textMuted),
                                  style: GoogleFonts.poppins(
                                    color: AppColors.textPrimary,
                                    fontSize: 13,
                                  ),
                                  items: [
                  const DropdownMenuItem(
                      value: 'all', child: Text('All Areas')),
                                    ..._areas.map((area) => DropdownMenuItem(
                                      value: area,
                                      child: Text(area),
                                    )),
                                  ],
                                  onChanged: (value) {
                                    if (value != null) {
                    setState(() => _selectedArea = value);
                  }
                },
              ),
            );
          }

          final exportBtn = Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _exportCustomers,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.accent.withValues(alpha: 0.2),
                      AppColors.blue.withValues(alpha: 0.1)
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
                      isNarrow ? 'Export' : 'Export List',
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
          );

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(pad, pad, pad, pad + 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isNarrow) ...[
                  Text(
                    'Manage Customers',
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_customers.length} total • $_activeCount active • $_inactiveCount inactive',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  exportBtn,
                ] else
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Manage Customers',
                              style: GoogleFonts.poppins(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              '${_customers.length} total • $_activeCount active • $_inactiveCount inactive',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      exportBtn,
                    ],
                  ),
                const SizedBox(height: 20),
                if (isNarrow) ...[
                  buildSearchField(),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: buildStatusFilter()),
                      const SizedBox(width: 8),
                      Expanded(child: buildAreaFilter()),
                    ],
                  ),
                ] else
                  Row(
                    children: [
                      Expanded(flex: 2, child: buildSearchField()),
                      const SizedBox(width: 12),
                      buildStatusFilter(width: 140),
                      const SizedBox(width: 12),
                      buildAreaFilter(width: 160),
                            ],
                          ),
                          
                          const SizedBox(height: 24),
                          
                          // Results count
                          Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: Text(
                              '${_filteredCustomers.length} customers found',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                          
                          const SizedBox(height: 16),
                          
                          // Loading indicator
                          if (_isLoading)
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.all(50),
                                child: CircularProgressIndicator(
                                  color: AppColors.accent,
                                ),
                              ),
                            )
                          
                          // Customers List
                          else ...[
                            ..._filteredCustomers.map((customer) => _buildCustomerCard(customer)),
                          
                            if (_filteredCustomers.isEmpty)
                              Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(50),
                                  child: Column(
                                    children: [
                                      Icon(
                                        Icons.people_outline_rounded,
                                        size: 80,
                                        color: AppColors.textMuted.withValues(alpha: 0.3),
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        'No customers found',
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
                          ],
                          
                          const SizedBox(height: 20),
                        ],
                      ),
          );
        },
                    ),
    );
  }

  // ==================== CUSTOMER CARD ====================
  Widget _buildCustomerCard(Map<String, dynamic> customer) {
    final isActive = customer['status'] == 'active';
    final isNarrow = MediaQuery.sizeOf(context).width < 700;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: EdgeInsets.all(isNarrow ? 14 : 20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isActive ? Colors.green.withValues(alpha: 0.3) : AppColors.border,
        ),
      ),
      child: Column(
        children: [
          // Customer header
          Row(
            children: [
              // Avatar with initials or profile image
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
                  image: customer['profileImage'] != null
                      ? DecorationImage(
                          image: NetworkImage(customer['profileImage']),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: customer['profileImage'] == null
                    ? Center(
                        child: Text(
                          _getInitials(customer['name']),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 16),
              
              // Customer basic info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            customer['name'],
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
                      customer['email'],
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      customer['phone'],
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              
              // View details button
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.accent, AppColors.blue],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => _showCustomerDetails(customer),
                    borderRadius: BorderRadius.circular(10),
                    child: const Icon(
                      Icons.visibility_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          // Address and street info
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
                      Icons.location_on_rounded,
                      color: AppColors.accent,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        customer['address'] ?? 'No address provided',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.streetview_rounded,
                      color: AppColors.blue,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                      'Street: ${customer['street'] ?? 'N/A'}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                          '${customer['area'] ?? 'Unknown'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                          fontSize: 11,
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
          
          const SizedBox(height: 12),
          
          // Stats row
          Row(
            children: [
              _buildCustomerStat(
                icon: Icons.shopping_bag_rounded,
                label: 'Orders',
                value: '${customer['totalOrders']}',
              ),
              _buildCustomerStat(
                icon: Icons.event_rounded,
                label: 'Events',
                value: '${customer['totalEvents']}',
              ),
              _buildCustomerStat(
                icon: Icons.calendar_today_rounded,
                label: 'Last Order',
                value: customer['lastOrder'],
              ),
              _buildCustomerStat(
                icon: Icons.access_time_rounded,
                label: 'Prefers',
                value: customer['preferredTime'],
                isLast: true,
              ),
            ],
          ),
          
          // Notes if any
          if (customer['notes'] != null && customer['notes'].toString().isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.note_rounded,
                    color: Colors.blue,
                    size: 14,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      customer['notes'],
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
        ],
      ),
    );
  }

  String _getInitials(String name) {
    if (name.isEmpty) return '?';
    List<String> names = name.split(' ');
    if (names.length > 1) {
      return '${names[0][0]}${names[1][0]}'.toUpperCase();
    }
    return names[0][0].toUpperCase();
  }

  Widget _buildCustomerStat({
    required IconData icon,
    required String label,
    required String value,
    bool isLast = false,
  }) {
    return Expanded(
      child: Row(
        children: [
          Icon(
            icon,
            size: 14,
            color: AppColors.textMuted,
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
          if (!isLast) const SizedBox(width: 8),
        ],
      ),
    );
  }

  // ==================== CUSTOMER DETAILS DIALOG ====================
  void _showCustomerDetails(Map<String, dynamic> customer) {
    final TextEditingController notesController = TextEditingController(
      text: customer['notes'] ?? '',
    );
    final isActive = customer['status'] == 'active';
    
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        final media = MediaQuery.of(dialogContext);
        final maxH = media.size.height * 0.88;
        final bottomPad = media.viewPadding.bottom;

          return Dialog(
            backgroundColor: AppColors.card,
          insetPadding: EdgeInsets.fromLTRB(
            16,
            media.viewPadding.top + 16,
            16,
            bottomPad + 16,
          ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 500,
              maxHeight: maxH,
            ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
              children: [
                // Sticky header
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 8, 12),
                  child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.accent, AppColors.blue],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          image: customer['profileImage'] != null
                              ? DecorationImage(
                                  image: NetworkImage(
                                      customer['profileImage']),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: customer['profileImage'] == null
                            ? Center(
                                child: Text(
                                  _getInitials(customer['name']),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              )
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Text(
                              (customer['name'] == null ||
                                      customer['name']
                                          .toString()
                                          .trim()
                                          .isEmpty)
                                  ? (customer['email'] ?? 'Customer')
                                  : customer['name'],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              customer['email'] ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                                color: isActive
                                ? Colors.green.withValues(alpha: 0.2)
                                : Colors.grey.withValues(alpha: 0.2),
                                borderRadius:
                                    BorderRadius.circular(20),
                              ),
                              child: Text(
                                isActive ? '✓ Active' : 'Inactive',
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  color: isActive
                                      ? Colors.green
                                      : Colors.grey,
                                  fontWeight: FontWeight.w600,
                                ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      IconButton(
                        onPressed: () =>
                            Navigator.pop(dialogContext),
                        icon: const Icon(Icons.close_rounded,
                            color: AppColors.textMuted),
                        tooltip: 'Close',
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.border),
                // Scrollable body
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                  _buildDetailSection(
                    title: 'Contact Information',
                    icon: Icons.contact_phone_rounded,
                    children: [
                            _buildDetailRow(Icons.phone_rounded,
                                'Phone', customer['phone'] ?? 'N/A'),
                            _buildDetailRow(Icons.email_rounded,
                                'Email', customer['email'] ?? 'N/A'),
                          ],
                        ),
                        const SizedBox(height: 16),
                  _buildDetailSection(
                    title: 'Address Details',
                    icon: Icons.location_on_rounded,
                    children: [
                            _buildDetailRow(
                                Icons.home_rounded,
                                'Full Address',
                                customer['address'] ?? 'N/A'),
                            _buildDetailRow(
                                Icons.streetview_rounded,
                                'Street',
                                customer['street'] ?? 'N/A'),
                            _buildDetailRow(
                                Icons.location_city_rounded,
                                'City',
                                customer['area'] ?? 'N/A'),
                          ],
                        ),
                        const SizedBox(height: 16),
                  _buildDetailSection(
                    title: 'Statistics',
                    icon: Icons.analytics_rounded,
                    children: [
                            _buildDetailRow(
                                Icons.shopping_bag_rounded,
                                'Total Orders',
                                '${customer['totalOrders']}'),
                            _buildDetailRow(
                                Icons.event_rounded,
                                'Total Events',
                                '${customer['totalEvents']}'),
                            _buildDetailRow(
                                Icons.calendar_today_rounded,
                                'Joined',
                                customer['joinDate']),
                            _buildDetailRow(
                                Icons.access_time_rounded,
                                'Last Order',
                                customer['lastOrder']),
                          ],
                        ),
                        const SizedBox(height: 16),
                  _buildDetailSection(
                    title: 'Preferences',
                    icon: Icons.settings_rounded,
                    children: [
                            _buildDetailRow(
                                Icons.access_time_rounded,
                                'Preferred Time',
                                customer['preferredTime']),
                    ],
                  ),
                        const SizedBox(height: 16),
                  _buildDetailSection(
                    title: 'Notes',
                    icon: Icons.note_rounded,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.2),
                                borderRadius:
                                    BorderRadius.circular(12),
                                border: Border.all(
                                    color: AppColors.border),
                        ),
                        child: TextFormField(
                                controller: notesController,
                          maxLines: 3,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: AppColors.textPrimary,
                          ),
                          decoration: InputDecoration(
                                  hintText:
                                      'Add notes about this customer...',
                            hintStyle: GoogleFonts.poppins(
                              color: AppColors.textMuted,
                              fontSize: 13,
                            ),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.zero,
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
                // Sticky footer — always visible above system nav
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    border: Border(
                      top: BorderSide(color: AppColors.border),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () =>
                              Navigator.pop(dialogContext),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textMuted,
                            side: BorderSide(color: AppColors.border),
                            minimumSize: const Size(0, 44),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            'Close',
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                              colors: [
                                AppColors.accent,
                                AppColors.blue
                              ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                              onTap: () async {
                                Navigator.pop(dialogContext);
                                await _updateCustomerNotes(
                                  customer['id'],
                                  notesController.text,
                                );
                              },
                              borderRadius:
                                  BorderRadius.circular(12),
                              child: SizedBox(
                                height: 44,
                          child: Center(
                            child: Text(
                                    'Save Notes',
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                    ),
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
                ],
              ),
            ),
          );
        },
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
            Icon(icon, color: AppColors.accent, size: 18),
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
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 24,
            child: Icon(icon, size: 16, color: AppColors.textMuted),
          ),
          SizedBox(
            width: 100,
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
}