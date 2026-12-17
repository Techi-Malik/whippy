import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:whippy_bois/auth/role_login.dart';
import 'package:whippy_bois/auth/notifications.dart';
import 'package:whippy_bois/customer_app/account_pages.dart';
import 'package:whippy_bois/utlis/account_deletion.dart';
import 'package:whippy_bois/utlis/app_theme.dart';
import 'package:whippy_bois/utlis/customer_location_processor.dart';
import 'package:whippy_bois/utlis/customer_push_service.dart';
import 'package:whippy_bois/utlis/customer_street_tracker.dart';
import 'package:whippy_bois/utlis/fcm_bootstrap.dart';
import 'package:whippy_bois/utlis/fcm_sender.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

class CustomerProfileScreen extends StatefulWidget {
  const CustomerProfileScreen({super.key});

  @override
  State<CustomerProfileScreen> createState() => _CustomerProfileScreenState();
}

class _CustomerProfileScreenState extends State<CustomerProfileScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  // 🔥 Firebase instances
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Controllers for text fields
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _streetController = TextEditingController();
  final _cityController = TextEditingController();
  final _postalCodeController = TextEditingController();

  // Profile image
  File? _profileImage;
  String? _profileImageUrl;
  final ImagePicker _imagePicker = ImagePicker();

  // Edit mode
  bool _isEditing = false;
  bool _isLoading = true;
  bool _isSaving = false;

  // Customer stats
  Map<String, dynamic> _stats = {
    'orders': 0,
    'events': 0,
    'memberSince': '2026',
  };

  // Current user
  User? _currentUser;
  String? _customerId;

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

    // 🔥 Load customer data
    _loadCustomerData();
  }

  @override
  void dispose() {
    _animController.dispose();
    _nameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _streetController.dispose();
    _cityController.dispose();
    _postalCodeController.dispose();
    super.dispose();
  }

  // 🔥 Load customer data from Firestore
  Future<void> _loadCustomerData() async {
    setState(() => _isLoading = true);

    try {
      _currentUser = _auth.currentUser;

      if (_currentUser == null) {
        // No user logged in, redirect to login
        _redirectToLogin();
        return;
      }

      _customerId = _currentUser!.uid;

      // Get customer document from Firestore
      DocumentSnapshot customerDoc = await _firestore
          .collection('customers')
          .doc(_customerId)
          .get();

      if (customerDoc.exists) {
        // Populate data
        var data = customerDoc.data() as Map<String, dynamic>;

        _nameController.text = data['fullName'] ?? '';
        _emailController.text = data['email'] ?? _currentUser!.email ?? '';
        _phoneController.text = data['phone'] ?? '';
        _addressController.text = data['address'] ?? '';
        _streetController.text = data['street'] ?? '';
        _cityController.text = data['city'] ?? '';
        _postalCodeController.text = data['postalCode'] ?? '';
        _profileImageUrl = data['profileImage'];

        // Load stats
        // ✅ Real count Firestore se
        final ordersSnap = await _firestore
            .collection('eventBookings')
            .where('userId', isEqualTo: _customerId)
            .get();

        final routeResponsesSnap = await _firestore
            .collection('route_responses')
            .where('customerId', isEqualTo: _customerId)
            .get();

        _stats = {
          'orders': routeResponsesSnap.docs.length,
          'events': ordersSnap.docs.length,
          'memberSince': data['createdAt'] != null
              ? _formatDate((data['createdAt'] as Timestamp).toDate())
              : '2026',
        };
      } else {
        // Create new customer document if not exists
        await _createCustomerDocument();
      }
    } catch (e) {
      print('Error loading customer data: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error loading profile: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // 🔥 Create customer document if not exists
  Future<void> _createCustomerDocument() async {
    if (_currentUser == null) return;

    try {
      await _firestore.collection('customers').doc(_customerId).set({
        'email': _currentUser!.email,
        'fullName': _currentUser!.displayName ?? 'Customer',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'isActive': true,
        'totalOrders': 0,
        'totalEvents': 0,
      });

      _nameController.text = _currentUser!.displayName ?? 'Customer';
      _emailController.text = _currentUser!.email ?? '';
    } catch (e) {
      print('Error creating customer document: $e');
    }
  }

  // 🔥 Format date helper
  String _formatDate(DateTime date) {
    return '${date.year}';
  }

  // 🔥 Redirect to login
  void _redirectToLogin() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) =>
              const RoleLoginScreen(initialRole: LoginRole.customer),
        ),
        (route) => false,
      );
    });
  }

  // 🔥 Pick image from gallery — temporarily disabled
  Future<void> _pickImage() async {
    // Profile photo upload is commented out for now.
    return;
    /*
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 75,
      );

      if (image != null) {
        setState(() {
          _profileImage = File(image.path);
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error picking image: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    */
  }

  // 🔥 Upload profile image to Firebase Storage — temporarily disabled
  Future<String?> _uploadProfileImage() async {
    // Profile photo upload is commented out for now.
    return _profileImageUrl;
    /*
    if (_profileImage == null) return _profileImageUrl;

    final uid = _customerId ?? _auth.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please log in again to upload a photo'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return _profileImageUrl;
    }

    try {
      if (!await _profileImage!.exists()) {
        throw Exception('Selected image file was not found on device');
      }

      final bytes = await _profileImage!.readAsBytes();
      if (bytes.isEmpty) {
        throw Exception('Selected image is empty');
      }

      final storageRef = _storage
          .ref()
          .child('profile_images')
          .child(uid)
          .child('avatar.jpg');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Uploading image...'),
            backgroundColor: AppColors.accent,
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 2),
          ),
        );
      }

      final snapshot = await storageRef.putData(
        bytes,
        SettableMetadata(
          contentType: 'image/jpeg',
          cacheControl: 'public,max-age=3600',
          customMetadata: {
            'uploadedBy': uid,
            'uploadedAt': DateTime.now().toIso8601String(),
          },
        ),
      );

      if (snapshot.state != TaskState.success) {
        throw Exception('Upload failed (${snapshot.state})');
      }

      final downloadUrl = await storageRef.getDownloadURL();
      return downloadUrl;
    } on FirebaseException catch (e) {
      debugPrint('Error uploading image: ${e.code} ${e.message}');
      if (!mounted) return _profileImageUrl;

      String message;
      switch (e.code) {
        case 'object-not-found':
        case 'bucket-not-found':
          message =
              'Firebase Storage is not set up. In Firebase Console → Storage → Get started, then allow uploads in Rules.';
          break;
        case 'unauthorized':
        case 'permission-denied':
          message =
              'Storage permission denied. Update Storage Rules to allow signed-in users to write profile_images/.';
          break;
        default:
          message = 'Error uploading image: ${e.message ?? e.code}';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
        ),
      );
      return _profileImageUrl;
    } catch (e) {
      debugPrint('Error uploading image: $e');
      if (!mounted) return _profileImageUrl;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error uploading image: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return _profileImageUrl;
    }
    */
  }

  // 🔥 Save profile data
  Future<void> _handleSave() async {
    if (_customerId == null) return;

    setState(() => _isSaving = true);

    try {
      // Profile photo upload temporarily disabled
      // String? imageUrl = await _uploadProfileImage();

      // Prepare update data
      Map<String, dynamic> updateData = {
        'fullName': _nameController.text,
        'phone': _phoneController.text,
        'address': _addressController.text,
        'street': _streetController.text,
        'city': _cityController.text,
        // Keep area in sync for FCM topic subscription
        'area': _cityController.text.trim().isNotEmpty
            ? _cityController.text.trim()
            : _streetController.text.trim(),
        'postalCode': _postalCodeController.text,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // if (imageUrl != null) {
      //   updateData['profileImage'] = imageUrl;
      // }

      // Update Firestore
      await _firestore
          .collection('customers')
          .doc(_customerId)
          .update(updateData);

      // Resolve and persist the street document id for targeted alerts.
      await CustomerPushService.syncCustomerStreetId(
        customerId: _customerId!,
        streetName: _streetController.text.trim(),
      );

      // Update local image URL — upload disabled
      // if (imageUrl != null) {
      //   setState(() {
      //     _profileImageUrl = imageUrl;
      //     _profileImage = null;
      //   });
      // }

      if (!mounted) return;

      setState(() {
        _isSaving = false;
        _isEditing = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Profile updated successfully!'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    } catch (e) {
      setState(() => _isSaving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating profile: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  /// Isolates FCM/APNs from proximity logic: if this fails, Firebase APNs
  /// key / token setup is wrong. If this works, proximity conditions are wrong.
  Future<void> _sendTestPush() async {
    try {
      await FcmBootstrap.syncToken();
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.getNotificationSettings();
      final token = await messaging.getToken();

      if (token == null || token.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'No FCM token yet (permission: ${settings.authorizationStatus}). '
              'Allow notifications, use a physical iPhone, then try again.',
            ),
            backgroundColor: Colors.orange,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      final ok = await FcmSender.sendToToken(
        fcmToken: token,
        title: 'Whippy Bois test',
        body: 'If you see this, iOS push is working.',
        data: const {'type': 'test_push'},
        channelId: FcmSender.customerChannel,
      );

      // Also try per-user topic
      final uid = _auth.currentUser?.uid;
      var topicOk = false;
      if (uid != null) {
        topicOk = await FcmSender.sendToTopic(
          topic: 'customer_$uid',
          title: 'Whippy Bois test',
          body: 'Topic push OK — iOS notifications are configured.',
          data: const {'type': 'test_push'},
          channelId: FcmSender.customerChannel,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok || topicOk
                ? 'Test sent. Put the app in background — you should get a banner. '
                      'If not, upload APNs Auth Key (.p8) in Firebase → Cloud Messaging.'
                : 'Test failed. Check Firebase Console → Cloud Messaging → '
                      'APNs Authentication Key for com.whippybois.app',
          ),
          backgroundColor: ok || topicOk ? Colors.green : Colors.red,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 6),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Test push error: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // 🔥 Handle logout
  Future<void> _handleLogout() async {
    // Show confirmation dialog
    final bool? confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.card,
        title: Text(
          'Logout',
          style: GoogleFonts.poppins(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          'Are you sure you want to logout?',
          style: GoogleFonts.poppins(color: AppColors.textMuted),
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
              gradient: const LinearGradient(
                colors: [AppColors.accent, AppColors.blue],
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                'Logout',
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

    if (confirm == true) {
      setState(() => _isLoading = true);

      try {
        // Stop location tracking before signing out so no background update
        // can write after the session is cleared.
        await CustomerStreetTracker().stopTracking();
        await CustomerLocationProcessor.clearSnapshot();

        // 🔥 Clear this device's token + topics so notifications for this
        // account stop here before signing out.
        await FcmBootstrap.clearToken();

        // 🔥 Sign out from Firebase
        await _auth.signOut();

        if (!mounted) return;

        // Navigate to login screen
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (context) =>
                const RoleLoginScreen(initialRole: LoginRole.customer),
          ),
          (route) => false,
        );
      } catch (e) {
        setState(() => _isLoading = false);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error logging out: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  // Get initials for avatar
  String _getInitials() {
    if (_nameController.text.isNotEmpty) {
      List<String> names = _nameController.text.split(' ');
      if (names.length > 1) {
        return '${names[0][0]}${names[1][0]}'.toUpperCase();
      }
      return names[0][0].toUpperCase();
    }
    return 'U';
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
            // Background glows
            _buildBackgroundGlow(
              top: -120,
              left: -120,
              color: AppColors.accent.withValues(alpha: 0.12),
              size: 350,
            ),
            _buildBackgroundGlow(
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
                      // Header
                      _buildHeader(),

                      // Profile Content
                      Expanded(
                        child: _isLoading
                            ? const Center(
                                child: CircularProgressIndicator(
                                  color: AppColors.accent,
                                ),
                              )
                            : SingleChildScrollView(
                                physics: const BouncingScrollPhysics(),
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  children: [
                                    // Profile Image & Welcome
                                    _buildProfileHeader(),

                                    const SizedBox(height: 24),

                                    // Stats Cards
                                    _buildStatsCards(),

                                    const SizedBox(height: 24),

                                    // Personal Information Card
                                    _buildPersonalInfoCard(),

                                    const SizedBox(height: 24),

                                    // Account Settings
                                    _buildAccountSettings(),

                                    const SizedBox(height: 24),

                                    // Delete Account
                                    _buildDeleteAccountButton(),

                                    const SizedBox(height: 12),

                                    // Logout Button
                                    _buildLogoutButton(),

                                    const SizedBox(height: 20),

                                    // App Version
                                    Text(
                                      'Version 1.0.0',
                                      style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        color: AppColors.textMuted.withValues(
                                          alpha: 0.5,
                                        ),
                                      ),
                                    ),
                                  ],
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

          // Title
          Text(
            'My Profile',
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),

          const Spacer(),

          // Edit / Save button
          if (!_isLoading)
            Container(
              decoration: BoxDecoration(
                gradient: _isEditing
                    ? const LinearGradient(
                        colors: [Colors.green, Color(0xFF4CD964)],
                      )
                    : const LinearGradient(
                        colors: [AppColors.accent, AppColors.blue],
                      ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _isEditing
                      ? (_isSaving ? null : _handleSave)
                      : () {
                          setState(() => _isEditing = true);
                        },
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _isEditing ? Icons.save_rounded : Icons.edit_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _isEditing
                              ? (_isSaving ? 'Saving...' : 'Save')
                              : 'Edit',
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
    );
  }

  // ==================== PROFILE HEADER ====================
  Widget _buildProfileHeader() {
    return Row(
      children: [
        // Profile Image
        Stack(
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.accent, AppColors.blue],
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.accent.withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
                image: _profileImage != null
                    ? DecorationImage(
                        image: FileImage(_profileImage!),
                        fit: BoxFit.cover,
                      )
                    : (_profileImageUrl != null && _profileImageUrl!.isNotEmpty)
                    ? DecorationImage(
                        image: NetworkImage(_profileImageUrl!),
                        fit: BoxFit.cover,
                      )
                    : null,
              ),
              child: (_profileImageUrl == null && _profileImage == null)
                  ? Center(
                      child: Text(
                        _getInitials(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    )
                  : null,
            ),
            // Profile photo upload temporarily disabled
            // if (_isEditing)
            //   Positioned(
            //     bottom: 0,
            //     right: 0,
            //     child: GestureDetector(
            //       onTap: _pickImage,
            //       child: Container(
            //         width: 28,
            //         height: 28,
            //         decoration: BoxDecoration(
            //           gradient: const LinearGradient(
            //             colors: [AppColors.accent, AppColors.blue],
            //           ),
            //           shape: BoxShape.circle,
            //           border: Border.all(color: AppColors.card, width: 2),
            //         ),
            //         child: const Icon(
            //           Icons.camera_alt_rounded,
            //           color: Colors.white,
            //           size: 14,
            //         ),
            //       ),
            //     ),
            //   ),
          ],
        ),

        const SizedBox(width: 20),

        // Welcome text
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome back,',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _nameController.text.isNotEmpty
                    ? _nameController.text
                    : 'Customer',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Member since ${_stats['memberSince']}',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ==================== STATS CARDS ====================
  Widget _buildStatsCards() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(
            value: '${_stats['orders']}',
            label: 'Orders',
            icon: Icons.shopping_bag_rounded,
            color: AppColors.accent,
          ),
          _buildVerticalDivider(),
          _buildStatItem(
            value: '${_stats['events']}',
            label: 'Events',
            icon: Icons.event_rounded,
            color: AppColors.blue,
          ),
          _buildVerticalDivider(),
          _buildStatItem(
            value: '4.8',
            label: 'Rating',
            icon: Icons.star_rounded,
            color: Colors.amber,
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required String value,
    required String label,
    required IconData icon,
    required Color color,
  }) {
    return Expanded(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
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

  Widget _buildVerticalDivider() {
    return Container(width: 1, height: 40, color: AppColors.border);
  }

  // ==================== PERSONAL INFO CARD ====================
  Widget _buildPersonalInfoCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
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
                  color: AppColors.accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.person_rounded,
                  color: AppColors.accent,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Personal Information',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Full Name
          _buildInfoField(
            icon: Icons.person_outline_rounded,
            label: 'Full Name',
            controller: _nameController,
            enabled: _isEditing,
          ),

          const SizedBox(height: 16),

          // Email (read-only)
          _buildInfoField(
            icon: Icons.email_rounded,
            label: 'Email Address',
            controller: _emailController,
            enabled: false,
          ),

          const SizedBox(height: 16),

          // Phone Number
          _buildInfoField(
            icon: Icons.phone_rounded,
            label: 'Phone Number',
            controller: _phoneController,
            enabled: _isEditing,
            keyboardType: TextInputType.phone,
          ),

          const SizedBox(height: 16),

          // Street
          _buildInfoField(
            icon: Icons.signpost_rounded,
            label: 'Street',
            controller: _streetController,
            enabled: _isEditing,
          ),

          const SizedBox(height: 16),

          // Full Address
          _buildInfoField(
            icon: Icons.location_on_rounded,
            label: 'Full Address',
            controller: _addressController,
            enabled: _isEditing,
            maxLines: 2,
          ),

          const SizedBox(height: 16),

          // City and Postal Code row
          Row(
            children: [
              Expanded(
                child: _buildInfoField(
                  icon: Icons.location_city_rounded,
                  label: 'City',
                  controller: _cityController,
                  enabled: _isEditing,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildInfoField(
                  icon: Icons.markunread_mailbox_rounded,
                  label: 'Postal Code',
                  controller: _postalCodeController,
                  enabled: _isEditing,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==================== INFO FIELD ====================
  Widget _buildInfoField({
    required IconData icon,
    required String label,
    required TextEditingController controller,
    required bool enabled,
    TextInputType? keyboardType,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(fontSize: 12, color: AppColors.textMuted),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: enabled
                ? Colors.black.withValues(alpha: 0.2)
                : Colors.black.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: enabled
                  ? AppColors.border
                  : AppColors.border.withValues(alpha: 0.5),
            ),
          ),
          child: TextFormField(
            controller: controller,
            enabled: enabled,
            keyboardType: keyboardType,
            maxLines: maxLines,
            style: GoogleFonts.poppins(
              color: enabled ? AppColors.textPrimary : AppColors.textMuted,
              fontSize: 14,
            ),
            decoration: InputDecoration(
              prefixIcon: Icon(
                icon,
                color: enabled ? AppColors.accent : AppColors.textMuted,
                size: 18,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
      ],
    );
  }

  // ==================== ACCOUNT SETTINGS ====================
  Widget _buildAccountSettings() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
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
                  color: AppColors.blue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.settings_rounded,
                  color: AppColors.blue,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Account Settings',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          _buildSettingTile(
            icon: Icons.notifications_rounded,
            title: 'Notifications',
            subtitle: 'Manage your alert preferences',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
            ),
          ),

          _buildSettingTile(
            icon: Icons.notification_important_rounded,
            title: 'Test Push Notification',
            subtitle: 'Send a test alert to this iPhone',
            onTap: _sendTestPush,
          ),

          _buildSettingTile(
            icon: Icons.lock_rounded,
            title: 'Privacy',
            subtitle: 'Control your data and privacy',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PrivacySettingsScreen()),
            ),
          ),

          _buildSettingTile(
            icon: Icons.help_outline_rounded,
            title: 'Help & Support',
            subtitle: 'Get assistance with your bookings',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const HelpSupportScreen()),
            ),
          ),

          _buildSettingTile(
            icon: Icons.delete_forever_rounded,
            title: 'Delete Account',
            subtitle: 'Permanently delete your account and data',
            onTap: () => AccountDeletionService.showDeleteAccountFlow(context),
            showDivider: false,
          ),
        ],
      ),
    );
  }

  Widget _buildSettingTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool showDivider = true,
  }) {
    return Column(
      children: [
        ListTile(
          onTap: onTap,
          contentPadding: EdgeInsets.zero,
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.accent, size: 20),
          ),
          title: Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: AppColors.textMuted,
            ),
          ),
          trailing: const Icon(
            Icons.arrow_forward_ios_rounded,
            color: AppColors.textMuted,
            size: 14,
          ),
        ),
        if (showDivider) const Divider(color: AppColors.border, height: 1),
      ],
    );
  }

  // ==================== DELETE ACCOUNT BUTTON ====================
  Widget _buildDeleteAccountButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: OutlinedButton(
        onPressed: _isLoading || _isSaving
            ? null
            : () => AccountDeletionService.showDeleteAccountFlow(context),
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Colors.redAccent, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.delete_forever_rounded,
              color: Colors.redAccent,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              'Delete Account',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.redAccent,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== LOGOUT BUTTON ====================
  Widget _buildLogoutButton() {
    return Container(
      width: double.infinity,
      height: 54,
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Colors.red, Color(0xFFFF6B6B)]),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.red.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: _isLoading || _isSaving ? null : _handleLogout,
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
                  const Icon(
                    Icons.logout_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Logout',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
      ),
    );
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
