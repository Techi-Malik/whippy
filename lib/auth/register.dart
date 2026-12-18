// import 'package:flutter/material.dart';
// import 'package:google_fonts/google_fonts.dart';

import 'package:whippy_bois/utlis/location_consent_service.dart';
// import 'package:whippy_bois/auth/login.dart';
// import 'package:whippy_bois/customer_app/home.dart';
// import 'package:whippy_bois/utlis/app_theme.dart';

// class RegisterScreen extends StatefulWidget {
//   const RegisterScreen({super.key});

//   @override
//   State<RegisterScreen> createState() => _RegisterScreenState();
// }

// class _RegisterScreenState extends State<RegisterScreen>
//     with SingleTickerProviderStateMixin {
//   final _formKey = GlobalKey<FormState>();
//   bool _isLoading = false;
//   bool _agreedToTerms = false;

//   final _fullNameController = TextEditingController();
//   final _phoneController = TextEditingController();
//   final _emailController = TextEditingController();
//   final _passwordController = TextEditingController();
//   final _streetController = TextEditingController();
//   final _addressController = TextEditingController();
//   final _cityController = TextEditingController();
//   final _postalCodeController = TextEditingController();
//   final _locationController = TextEditingController();

//   late AnimationController _animController;
//   late Animation<double> _fadeAnim;

//   @override
//   void initState() {
//     super.initState();
//     _animController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 600),
//     );
//     _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
//       CurvedAnimation(parent: _animController, curve: Curves.easeOut),
//     );
//     _animController.forward();
//   }

//   @override
//   void dispose() {
//     _animController.dispose();
//     _fullNameController.dispose();
//     _phoneController.dispose();
//     _emailController.dispose();
//     _passwordController.dispose();
//     _streetController.dispose();
//     _addressController.dispose();
//     _cityController.dispose();
//     _postalCodeController.dispose();
//     _locationController.dispose();
//     super.dispose();
//   }

//   Future<void> _handleRegister() async {
//     if (!_formKey.currentState!.validate()) return;
//     if (!_agreedToTerms) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text(
//             'Please agree to terms & conditions',
//             style: GoogleFonts.poppins(),
//           ),
//           backgroundColor: AppColors.accentDark,
//           behavior: SnackBarBehavior.floating,
//           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
//         ),
//       );
//       return;
//     }

//     setState(() => _isLoading = true);

//     // TODO: Firebase Registration
//     // await FirebaseAuth.instance.createUserWithEmailAndPassword(...)
//     // await FirebaseFirestore.instance.collection('customers').doc(uid).set({...})

//     await Future.delayed(const Duration(seconds: 2));

//     // if (mounted) {
//     //   setState(() => _isLoading = false);
//     //   Navigator.pushReplacement(
//     //     context,
//     //     MaterialPageRoute(builder: (_) => const HomeScreen()),
//     //   );
//     // }
//   }

//   Future<void> _getCurrentLocation() async {
//     // TODO: Implement geolocator
//     // Position position = await Geolocator.getCurrentPosition();
//     setState(() {
//       _locationController.text = 'Getting location...';
//     });
//     await Future.delayed(const Duration(seconds: 1));
//     setState(() {
//       _locationController.text = 'Location captured ✓';
//     });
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
//             _buildBgGlow(top: -100, right: -100, color: AppColors.blue.withOpacity(0.08)),
//             _buildBgGlow(bottom: -100, left: -80, color: AppColors.accent.withOpacity(0.08)),
//             SafeArea(
//               child: FadeTransition(
//                 opacity: _fadeAnim,
//                 child: Column(
//                   children: [
//                     _buildAppBar(),
//                     Expanded(
//                       child: SingleChildScrollView(
//                         padding: const EdgeInsets.symmetric(horizontal: 24),
//                         child: Form(
//                           key: _formKey,
//                           child: Column(
//                             children: [
//                               const SizedBox(height: 8),
//                               _buildCard(),
//                               const SizedBox(height: 24),
//                               // Login link
//                               Row(
//                                 mainAxisAlignment: MainAxisAlignment.center,
//                                 children: [
//                                   Text(
//                                     'Already have an account? ',
//                                     style: GoogleFonts.poppins(
//                                       color: AppColors.textMuted,
//                                       fontSize: 13,
//                                     ),
//                                   ),
//                                   GestureDetector(
//                                     onTap: () => Navigator.pushReplacement(
//                                       context,
//                                       MaterialPageRoute(builder: (_) => const LoginScreen()),
//                                     ),
//                                     child: Text(
//                                       'Login',
//                                       style: GoogleFonts.poppins(
//                                         color: AppColors.accent,
//                                         fontSize: 13,
//                                         fontWeight: FontWeight.w600,
//                                       ),
//                                     ),
//                                   ),
//                                 ],
//                               ),
//                               const SizedBox(height: 30),
//                             ],
//                           ),
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildAppBar() {
//     return Padding(
//       padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
//       child: Row(
//         children: [
//           GestureDetector(
//             onTap: () => Navigator.pop(context),
//             child: Container(
//               width: 40,
//               height: 40,
//               decoration: BoxDecoration(
//                 color: AppColors.inputBg,
//                 borderRadius: BorderRadius.circular(12),
//                 border: Border.all(color: AppColors.border),
//               ),
//               child: const Icon(
//                 Icons.arrow_back_ios_rounded,
//                 color: AppColors.textMuted,
//                 size: 18,
//               ),
//             ),
//           ),
//           const SizedBox(width: 12),
//           Text(
//             'Create Account',
//             style: GoogleFonts.poppins(
//               fontSize: 18,
//               fontWeight: FontWeight.w600,
//               color: AppColors.textPrimary,
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildCard() {
//     return Container(
//       padding: const EdgeInsets.all(24),
//       decoration: BoxDecoration(
//         color: AppColors.card,
//         borderRadius: BorderRadius.circular(24),
//         border: Border.all(color: AppColors.border),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.35),
//             blurRadius: 40,
//             offset: const Offset(0, 20),
//           ),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           // Header
//           Text(
//             'Join Whioppy Bois',
//             style: GoogleFonts.poppins(
//               fontSize: 22,
//               fontWeight: FontWeight.w700,
//               color: AppColors.textPrimary,
//             ),
//           ),
//           const SizedBox(height: 4),
//           Text(
//             'Get notified when our van is nearby!',
//             style: GoogleFonts.poppins(fontSize: 13, color: AppColors.textMuted),
//           ),
//           const SizedBox(height: 24),

//           // ── Personal Info ──────────────────────────────────────
//           const SectionHeader(
//             title: 'Personal Info',
//             icon: Icons.person_rounded,
//           ),

//           VanGoTextField(
//             label: 'Full Name',
//             hint: 'Your full name',
//             prefixIcon: Icons.badge_rounded,
//             controller: _fullNameController,
//             validator: (val) {
//               if (val == null || val.isEmpty) return 'Please enter your name';
//               if (val.length < 3) return 'Name too short';
//               return null;
//             },
//           ),
//           const SizedBox(height: 14),

//           Row(
//             children: [
//               Expanded(
//                 child: VanGoTextField(
//                   label: 'Phone Number',
//                   hint: '07xxx xxxxxx',
//                   prefixIcon: Icons.phone_rounded,
//                   controller: _phoneController,
//                   keyboardType: TextInputType.phone,
//                   validator: (val) {
//                     if (val == null || val.isEmpty) return 'Required';
//                     return null;
//                   },
//                 ),
//               ),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: VanGoTextField(
//                   label: 'Email',
//                   hint: 'you@email.com',
//                   prefixIcon: Icons.email_rounded,
//                   controller: _emailController,
//                   keyboardType: TextInputType.emailAddress,
//                   validator: (val) {
//                     if (val == null || val.isEmpty) return 'Required';
//                     if (!val.contains('@')) return 'Invalid email';
//                     return null;
//                   },
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 14),

//           VanGoTextField(
//             label: 'Password',
//             hint: 'Create a strong password',
//             prefixIcon: Icons.lock_rounded,
//             isPassword: true,
//             controller: _passwordController,
//             validator: (val) {
//               if (val == null || val.isEmpty) return 'Please enter password';
//               if (val.length < 8) return 'Minimum 8 characters';
//               return null;
//             },
//           ),
//           const SizedBox(height: 8),

//           // Password strength hint
//           Row(
//             children: [
//               for (int i = 0; i < 4; i++)
//                 Expanded(
//                   child: Container(
//                     height: 3,
//                     margin: const EdgeInsets.only(right: 4),
//                     decoration: BoxDecoration(
//                       color: AppColors.inputBg,
//                       borderRadius: BorderRadius.circular(2),
//                     ),
//                   ),
//                 ),
//             ],
//           ),
//           const SizedBox(height: 4),
//           Text(
//             'Use letters, numbers & symbols for a stronger password',
//             style: GoogleFonts.poppins(fontSize: 11, color: AppColors.textMuted),
//           ),

//           // ── Address Info ───────────────────────────────────────
//           const SectionHeader(
//             title: 'Address Info',
//             icon: Icons.location_on_rounded,
//           ),

//           // Alert box
//           const InfoAlertBox(
//             icon: Icons.notifications_active_rounded,
//             message:
//                 'Your address is used to send you alerts when our van is on your street or within 100 meters!',
//           ),
//           const SizedBox(height: 14),

//           VanGoTextField(
//             label: 'Street Name',
//             hint: 'e.g. Oak Street, High Street',
//             prefixIcon: Icons.signpost_rounded,
//             controller: _streetController,
//             validator: (val) {
//               if (val == null || val.isEmpty) return 'Please enter street name';
//               return null;
//             },
//           ),
//           const SizedBox(height: 14),

//           VanGoTextField(
//             label: 'Full Address',
//             hint: 'House number & full address',
//             prefixIcon: Icons.home_rounded,
//             controller: _addressController,
//             validator: (val) {
//               if (val == null || val.isEmpty) return 'Please enter address';
//               return null;
//             },
//           ),
//           const SizedBox(height: 14),

//           Row(
//             children: [
//               Expanded(
//                 child: VanGoTextField(
//                   label: 'City',
//                   hint: 'City',
//                   prefixIcon: Icons.location_city_rounded,
//                   controller: _cityController,
//                   validator: (val) {
//                     if (val == null || val.isEmpty) return 'Required';
//                     return null;
//                   },
//                 ),
//               ),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: VanGoTextField(
//                   label: 'Postal Code',
//                   hint: 'SW1A 1AA',
//                   prefixIcon: Icons.markunread_mailbox_rounded,
//                   controller: _postalCodeController,
//                   keyboardType: TextInputType.text,
//                   validator: (val) {
//                     if (val == null || val.isEmpty) return 'Required';
//                     return null;
//                   },
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 14),

//           // Location picker
//           Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text(
//                 'Location (Optional)',
//                 style: GoogleFonts.poppins(
//                   fontSize: 12,
//                   fontWeight: FontWeight.w500,
//                   color: AppColors.textMuted,
//                 ),
//               ),
//               const SizedBox(height: 6),
//               GestureDetector(
//                 onTap: _getCurrentLocation,
//                 child: Container(
//                   height: 52,
//                   padding: const EdgeInsets.symmetric(horizontal: 16),
//                   decoration: BoxDecoration(
//                     color: AppColors.inputBg,
//                     borderRadius: BorderRadius.circular(14),
//                     border: Border.all(color: AppColors.border),
//                   ),
//                   child: Row(
//                     children: [
//                       const Icon(Icons.my_location_rounded,
//                           color: AppColors.accent, size: 20),
//                       const SizedBox(width: 12),
//                       Expanded(
//                         child: Text(
//                           _locationController.text.isEmpty
//                               ? 'Tap to use my current location'
//                               : _locationController.text,
//                           style: GoogleFonts.poppins(
//                             fontSize: 14,
//                             color: _locationController.text.isEmpty
//                                 ? const Color(0x8094A3B8)
//                                 : AppColors.success,
//                           ),
//                         ),
//                       ),
//                       const Icon(Icons.gps_fixed_rounded,
//                           color: AppColors.textMuted, size: 16),
//                     ],
//                   ),
//                 ),
//               ),
//             ],
//           ),

//           const SizedBox(height: 24),

//           // Terms & Conditions
//           GestureDetector(
//             onTap: () => setState(() => _agreedToTerms = !_agreedToTerms),
//             child: Row(
//               children: [
//                 SizedBox(
//                   width: 22,
//                   height: 22,
//                   child: Checkbox(
//                     value: _agreedToTerms,
//                     onChanged: (val) =>
//                         setState(() => _agreedToTerms = val ?? false),
//                     activeColor: AppColors.accent,
//                     side: const BorderSide(color: AppColors.textMuted),
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(5),
//                     ),
//                   ),
//                 ),
//                 const SizedBox(width: 10),
//                 Expanded(
//                   child: RichText(
//                     text: TextSpan(
//                       style: GoogleFonts.poppins(
//                           fontSize: 12, color: AppColors.textMuted),
//                       children: [
//                         const TextSpan(text: 'I agree to the '),
//                         TextSpan(
//                           text: 'Terms & Conditions',
//                           style: GoogleFonts.poppins(
//                             color: AppColors.accent,
//                             fontWeight: FontWeight.w600,
//                             fontSize: 12,
//                           ),
//                         ),
//                         const TextSpan(text: ' and '),
//                         TextSpan(
//                           text: 'Privacy Policy',
//                           style: GoogleFonts.poppins(
//                             color: AppColors.accent,
//                             fontWeight: FontWeight.w600,
//                             fontSize: 12,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),

//           const SizedBox(height: 24),

//           GradientButton(
//             label: 'Create My Account',
//             isLoading: _isLoading,
//             onPressed: _handleRegister,
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildBgGlow({
//     double? top,
//     double? bottom,
//     double? left,
//     double? right,
//     required Color color,
//   }) {
//     return Positioned(
//       top: top,
//       bottom: bottom,
//       left: left,
//       right: right,
//       child: Container(
//         width: 280,
//         height: 280,
//         decoration: BoxDecoration(
//           shape: BoxShape.circle,
//           gradient: RadialGradient(colors: [color, Colors.transparent]),
//         ),
//       ),
//     );
//   }
// }
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:whippy_bois/auth/role_login.dart';
import 'package:whippy_bois/customer_app/cus_main_screen.dart';
import 'package:whippy_bois/customer_app/home.dart';
import 'package:whippy_bois/loyalty/loyalty_service.dart';
import 'package:whippy_bois/utlis/app_theme.dart';
import 'package:whippy_bois/utlis/customer_push_service.dart';
import 'package:whippy_bois/utlis/fcm_bootstrap.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _agreedToTerms = false;

  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _streetController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _postalCodeController = TextEditingController();
  final _locationController = TextEditingController();
  final _referralController = TextEditingController();
  double? _capturedLat;
  double? _capturedLng;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
    // Auto-capture GPS once the screen is up so Firestore location is a real
    // GeoPoint (used by driver's 100m proximity check).
    WidgetsBinding.instance.addPostFrameCallback((_) => _getCurrentLocation());
  }

  @override
  void dispose() {
    _animController.dispose();
    _fullNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _streetController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _postalCodeController.dispose();
    _locationController.dispose();
    _referralController.dispose();
    super.dispose();
  }

  // 🔥 Firebase Registration
  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_agreedToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please agree to terms & conditions',
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: AppColors.accentDark,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 🔥 Step 1: Create user in Firebase Auth
      UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );

      User? user = userCredential.user;

      if (user != null) {
        // 🔥 Step 2: Save customer data in Firestore
        await _firestore.collection('customers').doc(user.uid).set({
          'fullName': _fullNameController.text,
          'email': _emailController.text.trim(),
          'phone': _phoneController.text,
          'street': _streetController.text,
          'address': _addressController.text,
          'city': _cityController.text,
          // Used for FCM area_* topic subscription (same as admin send)
          'area': _cityController.text.trim().isNotEmpty
              ? _cityController.text.trim()
              : _streetController.text.trim(),
          'postalCode': _postalCodeController.text,
          // Real GPS point — driver's 100m proximity check reads this
          'location': _capturedLat != null && _capturedLng != null
              ? GeoPoint(_capturedLat!, _capturedLng!)
              : null,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'isActive': true,
        });

        // Resolve and persist the street document id for targeted alerts.
        await CustomerPushService.syncCustomerStreetId(
          customerId: user.uid,
          streetName: _streetController.text.trim(),
        );

        // Referral: link this account to whoever invited them, and make sure
        // the new account has its own code to share with friends. Never let
        // referral plumbing block account creation.
        try {
          final enteredReferral = _referralController.text.trim().toUpperCase();
          if (enteredReferral.isNotEmpty) {
            final referrerId = await LoyaltyService.resolveReferralCode(
              enteredReferral,
            );
            if (referrerId != null && referrerId != user.uid) {
              await _firestore.collection('customers').doc(user.uid).update({
                'referredByCustomerId': referrerId,
                'referredByCode': enteredReferral,
                'referralRewardApplied': false,
              });
            }
          }
          await LoyaltyService.ensureReferralCode(user.uid);
        } catch (e) {
          debugPrint('Referral setup skipped: $e');
        }

        try {
          await LocationConsentService().requestNotificationPermission();
          await FcmBootstrap.syncToken();
        } catch (e) {
          debugPrint('Registration notification setup error: $e');
        }

        // 🔥 Step 3: Show success message
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Account created successfully!'),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          );

          // 🔥 Step 4: Navigate to CustomerMainScreen
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const CustomerMainScreen()),
          );
        }
      }
    } on FirebaseAuthException catch (e) {
      setState(() => _isLoading = false);

      String errorMessage = 'Registration failed';
      if (e.code == 'email-already-in-use') {
        errorMessage = 'Email already in use';
      } else if (e.code == 'weak-password') {
        errorMessage = 'Password should be at least 6 characters';
      } else if (e.code == 'invalid-email') {
        errorMessage = 'Invalid email address';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _getCurrentLocation() async {
    try {
      _locationController.text = 'Getting location...';

      final serviceOn = await Geolocator.isLocationServiceEnabled();
      if (!serviceOn) {
        _locationController.text = '';
        _snack('Please turn on GPS to capture your location');
        return;
      }

      // ✅ Consent gate: location access only after user accepts the prominent
      // disclosure. This satisfies Google Play policy for "Inadequate Prominent
      // Disclosure - Location Data".
      if (!mounted) return;
      if (!LocationConsentService().isGrantEnabled) {
        final ok = await LocationConsentService()
            .requestPermissionsWithDisclosure(context: context);
        if (!ok) {
          _locationController.text = '';
          debugPrint(
            'Location access denied by user — skipping registration location capture',
          );
          return;
        }
      }

      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        _locationController.text = '';
        _snack('Location permission denied — 100m alerts won\'t work');
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      ).timeout(const Duration(seconds: 20));

      if (!mounted) return;
      setState(() {
        _capturedLat = pos.latitude;
        _capturedLng = pos.longitude;
        _locationController.text =
            '${pos.latitude.toStringAsFixed(6)}, ${pos.longitude.toStringAsFixed(6)}';
      });
    } catch (_) {
      if (mounted) _locationController.text = '';
      _snack('Could not get your location — tap the field to retry');
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.poppins(fontSize: 13)),
        backgroundColor: Colors.red.shade700,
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
            _buildBgGlow(
              top: -100,
              right: -100,
              color: AppColors.blue.withValues(alpha: 0.08),
            ),
            _buildBgGlow(
              bottom: -100,
              left: -80,
              color: AppColors.accent.withValues(alpha: 0.08),
            ),
            SafeArea(
              child: FadeTransition(
                opacity: _fadeAnim,
                child: Column(
                  children: [
                    _buildAppBar(),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            children: [
                              const SizedBox(height: 8),
                              _buildCard(),
                              const SizedBox(height: 24),
                              // Login link
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Already have an account? ',
                                    style: GoogleFonts.poppins(
                                      color: AppColors.textMuted,
                                      fontSize: 13,
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () => Navigator.pushReplacement(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => const RoleLoginScreen(
                                          initialRole: LoginRole.customer,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      'Login',
                                      style: GoogleFonts.poppins(
                                        color: AppColors.accent,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 30),
                            ],
                          ),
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
    );
  }

  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.inputBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(
                Icons.arrow_back_ios_rounded,
                color: AppColors.textMuted,
                size: 18,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'Create Account',
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 40,
            offset: const Offset(0, 20),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Text(
            'Join Whippy Bois',
            style: GoogleFonts.poppins(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Get notified when our van is nearby!',
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 24),

          // ── Personal Info ──────────────────────────────────────
          const SectionHeader(
            title: 'Personal Info',
            icon: Icons.person_rounded,
          ),

          VanGoTextField(
            label: 'Full Name',
            hint: 'Your full name',
            prefixIcon: Icons.badge_rounded,
            controller: _fullNameController,
            validator: (val) {
              if (val == null || val.isEmpty) return 'Please enter your name';
              if (val.length < 3) return 'Name too short';
              return null;
            },
          ),
          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: VanGoTextField(
                  label: 'Phone Number',
                  hint: '07xxx xxxxxx',
                  prefixIcon: Icons.phone_rounded,
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  validator: (val) {
                    if (val == null || val.isEmpty) return 'Required';
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: VanGoTextField(
                  label: 'Email',
                  hint: 'you@email.com',
                  prefixIcon: Icons.email_rounded,
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  validator: (val) {
                    if (val == null || val.isEmpty) return 'Required';
                    if (!val.contains('@')) return 'Invalid email';
                    return null;
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          VanGoTextField(
            label: 'Password',
            hint: 'Create a strong password',
            prefixIcon: Icons.lock_rounded,
            isPassword: true,
            controller: _passwordController,
            validator: (val) {
              if (val == null || val.isEmpty) return 'Please enter password';
              if (val.length < 8) return 'Minimum 8 characters';
              return null;
            },
          ),
          const SizedBox(height: 8),

          // Password strength hint
          Row(
            children: [
              for (int i = 0; i < 4; i++)
                Expanded(
                  child: Container(
                    height: 3,
                    margin: const EdgeInsets.only(right: 4),
                    decoration: BoxDecoration(
                      color: AppColors.inputBg,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Use letters, numbers & symbols for a stronger password',
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: AppColors.textMuted,
            ),
          ),

          // ── Referral ───────────────────────────────────────────
          const SizedBox(height: 20),
          VanGoTextField(
            label: 'Referral Code (Optional)',
            hint: "Enter a friend's code",
            prefixIcon: Icons.card_giftcard_rounded,
            controller: _referralController,
          ),
          const SizedBox(height: 6),
          Text(
            'Got a code from a friend? Add it here: you start with 2 visits '
            'on your first scan, and your friend earns a bonus visit.',
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: AppColors.textMuted,
            ),
          ),

          // ── Address Info ───────────────────────────────────────
          const SectionHeader(
            title: 'Address Info',
            icon: Icons.location_on_rounded,
          ),

          // Alert box
          const InfoAlertBox(
            icon: Icons.notifications_active_rounded,
            message:
                'Your address is used to send you alerts when our van is on your street or within 100 meters!',
          ),
          const SizedBox(height: 14),

          VanGoTextField(
            label: 'Street Name',
            hint: 'e.g. Oak Street, High Street',
            prefixIcon: Icons.signpost_rounded,
            controller: _streetController,
            validator: (val) {
              if (val == null || val.isEmpty) return 'Please enter street name';
              return null;
            },
          ),
          const SizedBox(height: 14),

          VanGoTextField(
            label: 'Full Address',
            hint: 'House number & full address',
            prefixIcon: Icons.home_rounded,
            controller: _addressController,
            validator: (val) {
              if (val == null || val.isEmpty) return 'Please enter address';
              return null;
            },
          ),
          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: VanGoTextField(
                  label: 'City',
                  hint: 'City',
                  prefixIcon: Icons.location_city_rounded,
                  controller: _cityController,
                  validator: (val) {
                    if (val == null || val.isEmpty) return 'Required';
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: VanGoTextField(
                  label: 'Postal Code',
                  hint: 'SW1A 1AA',
                  prefixIcon: Icons.markunread_mailbox_rounded,
                  controller: _postalCodeController,
                  keyboardType: TextInputType.text,
                  validator: (val) {
                    if (val == null || val.isEmpty) return 'Required';
                    return null;
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Location picker
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Location (Optional)',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 6),
              GestureDetector(
                onTap: _getCurrentLocation,
                child: Container(
                  height: 52,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: AppColors.inputBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.my_location_rounded,
                        color: AppColors.accent,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _locationController.text.isEmpty
                              ? 'Tap to use my current location'
                              : _locationController.text,
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            color: _locationController.text.isEmpty
                                ? const Color(0x8094A3B8)
                                : AppColors.success,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.gps_fixed_rounded,
                        color: AppColors.textMuted,
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Terms & Conditions
          GestureDetector(
            onTap: () => setState(() => _agreedToTerms = !_agreedToTerms),
            child: Row(
              children: [
                SizedBox(
                  width: 22,
                  height: 22,
                  child: Checkbox(
                    value: _agreedToTerms,
                    onChanged: (val) =>
                        setState(() => _agreedToTerms = val ?? false),
                    activeColor: AppColors.accent,
                    side: const BorderSide(color: AppColors.textMuted),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                      children: [
                        const TextSpan(text: 'I agree to the '),
                        TextSpan(
                          text: 'Terms & Conditions',
                          style: GoogleFonts.poppins(
                            color: AppColors.accent,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                        const TextSpan(text: ' and '),
                        TextSpan(
                          text: 'Privacy Policy',
                          style: GoogleFonts.poppins(
                            color: AppColors.accent,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          GradientButton(
            label: 'Create My Account',
            isLoading: _isLoading,
            onPressed: _handleRegister,
          ),
        ],
      ),
    );
  }

  Widget _buildBgGlow({
    double? top,
    double? bottom,
    double? left,
    double? right,
    required Color color,
  }) {
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: Container(
        width: 280,
        height: 280,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, Colors.transparent]),
        ),
      ),
    );
  }
}
