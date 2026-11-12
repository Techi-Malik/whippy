// import 'package:flutter/material.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:whippy_bois/driver_app/drive_reg.dart';

// import 'package:whippy_bois/utlis/app_theme.dart';

// class DriverLoginScreen extends StatefulWidget {
//   const DriverLoginScreen({super.key});

//   @override
//   State<DriverLoginScreen> createState() => _DriverLoginScreenState();
// }

// class _DriverLoginScreenState extends State<DriverLoginScreen>
//     with SingleTickerProviderStateMixin {
//   final _formKey = GlobalKey<FormState>();
//   final _emailController = TextEditingController();
//   final _passwordController = TextEditingController();
//   bool _rememberMe = false;
//   bool _isLoading = false;

//   late AnimationController _animController;
//   late Animation<double> _fadeAnim;
//   late Animation<Offset> _slideAnim;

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
//   }

//   @override
//   void dispose() {
//     _animController.dispose();
//     _emailController.dispose();
//     _passwordController.dispose();
//     super.dispose();
//   }

//   Future<void> _handleLogin() async {
//     if (!_formKey.currentState!.validate()) return;
//     setState(() => _isLoading = true);

//     // Simulate login
//     await Future.delayed(const Duration(seconds: 2));

//     if (!mounted) return;
//     setState(() => _isLoading = false);

//     // Navigate to driver home
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Text('Login Successful!'),
//         backgroundColor: Colors.green,
//         behavior: SnackBarBehavior.floating,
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
//                   child: SingleChildScrollView(
//                     padding: const EdgeInsets.symmetric(horizontal: 24),
//                     child: Form(
//                       key: _formKey,
//                       child: Column(
//                         children: [
//                           const SizedBox(height: 40),

//                           // Driver Logo/Badge
//                           _buildDriverBadge(),
//                           const SizedBox(height: 40),

//                           // Login Card
//                           _buildLoginCard(),

//                           const SizedBox(height: 24),

//                           // Register link
//                           Row(
//                             mainAxisAlignment: MainAxisAlignment.center,
//                             children: [
//                               Text(
//                                 "Not a driver yet? ",
//                                 style: GoogleFonts.poppins(
//                                   color: AppColors.textMuted,
//                                   fontSize: 13,
//                                 ),
//                               ),
//                               GestureDetector(
//                                 onTap: () {
//                                   Navigator.push(
//                                     context,
//                                     MaterialPageRoute(
//                                       builder: (_) =>
//                                           const DriverRegisterScreen(),
//                                     ),
//                                   );
//                                 },
//                                 child: Text(
//                                   'Register Now',
//                                   style: GoogleFonts.poppins(
//                                     color: AppColors.accent,
//                                     fontSize: 13,
//                                     fontWeight: FontWeight.w600,
//                                   ),
//                                 ),
//                               ),
//                             ],
//                           ),
//                           const SizedBox(height: 30),
//                         ],
//                       ),
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildDriverBadge() {
//     return Column(
//       children: [
//         Container(
//           width: 80,
//           height: 80,
//           decoration: BoxDecoration(
//             gradient: const LinearGradient(
//               colors: [AppColors.accent, AppColors.blue],
//             ),
//             shape: BoxShape.circle,
//           ),
//           child: const Icon(
//             Icons.local_shipping_rounded,
//             color: Colors.white,
//             size: 40,
//           ),
//         ),
//         const SizedBox(height: 12),
//         Text(
//           'Driver Portal',
//           style: GoogleFonts.poppins(
//             fontSize: 20,
//             fontWeight: FontWeight.w700,
//             color: AppColors.textPrimary,
//           ),
//         ),
//         Text(
//           'Fresh Delivery, Right to Your Door',
//           style: GoogleFonts.poppins(fontSize: 12, color: AppColors.textMuted),
//         ),
//       ],
//     );
//   }

//   Widget _buildLoginCard() {
//     return Container(
//       padding: const EdgeInsets.all(28),
//       decoration: BoxDecoration(
//         color: AppColors.card,
//         borderRadius: BorderRadius.circular(24),
//         border: Border.all(color: AppColors.border),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.4),
//             blurRadius: 40,
//             offset: const Offset(0, 20),
//           ),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text(
//             'Driver Login 🚚',
//             style: GoogleFonts.poppins(
//               fontSize: 22,
//               fontWeight: FontWeight.w700,
//               color: AppColors.textPrimary,
//             ),
//           ),
//           const SizedBox(height: 4),
//           Text(
//             'Login to manage your deliveries',
//             style: GoogleFonts.poppins(
//               fontSize: 13,
//               color: AppColors.textMuted,
//             ),
//           ),
//           const SizedBox(height: 28),

//           // Email / Phone
//           DriverTextField(
//             label: 'Email / Phone Number',
//             hint: 'driver@email.com or 07xxx xxxxxx',
//             prefixIcon: Icons.alternate_email_rounded,
//             controller: _emailController,
//             keyboardType: TextInputType.emailAddress,
//             validator: (val) {
//               if (val == null || val.isEmpty)
//                 return 'Please enter email or phone';
//               return null;
//             },
//           ),
//           const SizedBox(height: 16),

//           // Password
//           DriverTextField(
//             label: 'Password',
//             hint: 'Enter your password',
//             prefixIcon: Icons.lock_rounded,
//             isPassword: true,
//             controller: _passwordController,
//             validator: (val) {
//               if (val == null || val.isEmpty) return 'Please enter password';
//               if (val.length < 6)
//                 return 'Password must be at least 6 characters';
//               return null;
//             },
//           ),
//           const SizedBox(height: 16),

//           // Remember me + Forgot password
//           Row(
//             mainAxisAlignment: MainAxisAlignment.spaceBetween,
//             children: [
//               Row(
//                 children: [
//                   SizedBox(
//                     width: 20,
//                     height: 20,
//                     child: Checkbox(
//                       value: _rememberMe,
//                       onChanged: (val) =>
//                           setState(() => _rememberMe = val ?? false),
//                       activeColor: AppColors.accent,
//                       side: const BorderSide(color: AppColors.textMuted),
//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(4),
//                       ),
//                     ),
//                   ),
//                   const SizedBox(width: 8),
//                   Text(
//                     'Remember Me',
//                     style: GoogleFonts.poppins(
//                       fontSize: 13,
//                       color: AppColors.textMuted,
//                     ),
//                   ),
//                 ],
//               ),
//               GestureDetector(
//                 // onTap: () {
//                 //   Navigator.push(
//                 //     context,
//                 //     MaterialPageRoute(
//                 //       builder: (_) => const DriverForgotPasswordScreen(),
//                 //     ),
//                 //   );
//                 // },
//                 child: Text(
//                   'Forgot Password?',
//                   style: GoogleFonts.poppins(
//                     fontSize: 13,
//                     color: AppColors.accent,
//                     fontWeight: FontWeight.w500,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 28),

//           // Login Button
//           DriverGradientButton(
//             label: 'Login',
//             icon: Icons.arrow_forward_rounded,
//             isLoading: _isLoading,
//             onPressed: _handleLogin,
//           ),

//           const SizedBox(height: 20),

//           // Admin note
//           Container(
//             padding: const EdgeInsets.all(12),
//             decoration: BoxDecoration(
//               color: Colors.blue.withOpacity(0.1),
//               borderRadius: BorderRadius.circular(12),
//               border: Border.all(color: Colors.blue.withOpacity(0.2)),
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
//                     'Driver accounts are created by admin. Contact support for access.',
//                     style: GoogleFonts.poppins(
//                       fontSize: 11,
//                       color: AppColors.textMuted,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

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

// // Custom TextField for Driver
// class DriverTextField extends StatelessWidget {
//   final String label;
//   final String hint;
//   final IconData prefixIcon;
//   final TextEditingController controller;
//   final TextInputType? keyboardType;
//   final bool isPassword;
//   final String? Function(String?)? validator;

//   const DriverTextField({
//     super.key,
//     required this.label,
//     required this.hint,
//     required this.prefixIcon,
//     required this.controller,
//     this.keyboardType,
//     this.isPassword = false,
//     this.validator,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(
//           label,
//           style: GoogleFonts.poppins(
//             fontSize: 13,
//             fontWeight: FontWeight.w500,
//             color: AppColors.textMuted,
//           ),
//         ),
//         const SizedBox(height: 6),
//         Container(
//           decoration: BoxDecoration(
//             color: Colors.black.withOpacity(0.2),
//             borderRadius: BorderRadius.circular(14),
//             border: Border.all(color: AppColors.border),
//           ),
//           child: TextFormField(
//             controller: controller,
//             obscureText: isPassword,
//             keyboardType: keyboardType,
//             style: GoogleFonts.poppins(
//               color: AppColors.textPrimary,
//               fontSize: 14,
//             ),
//             decoration: InputDecoration(
//               prefixIcon: Icon(prefixIcon, color: AppColors.accent, size: 20),
//               hintText: hint,
//               hintStyle: GoogleFonts.poppins(
//                 color: AppColors.textMuted,
//                 fontSize: 13,
//               ),
//               border: InputBorder.none,
//               contentPadding: const EdgeInsets.symmetric(vertical: 14),
//             ),
//             validator: validator,
//           ),
//         ),
//       ],
//     );
//   }
// }

// // Gradient Button
// class DriverGradientButton extends StatelessWidget {
//   final String label;
//   final IconData icon;
//   final VoidCallback onPressed;
//   final bool isLoading;

//   const DriverGradientButton({
//     super.key,
//     required this.label,
//     required this.icon,
//     required this.onPressed,
//     this.isLoading = false,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       width: double.infinity,
//       height: 54,
//       decoration: BoxDecoration(
//         gradient: const LinearGradient(
//           colors: [AppColors.accent, AppColors.blue],
//         ),
//         borderRadius: BorderRadius.circular(16),
//       ),
//       child: ElevatedButton(
//         onPressed: isLoading ? null : onPressed,
//         style: ElevatedButton.styleFrom(
//           backgroundColor: Colors.transparent,
//           shadowColor: Colors.transparent,
//           shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(16),
//           ),
//         ),
//         child: isLoading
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
//                     label,
//                     style: GoogleFonts.poppins(
//                       fontSize: 16,
//                       fontWeight: FontWeight.w600,
//                       color: Colors.white,
//                     ),
//                   ),
//                   const SizedBox(width: 8),
//                   Icon(icon, color: Colors.white, size: 18),
//                 ],
//               ),
//       ),
//     );
//   }
// }
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:whippy_bois/driver_app/drive_reg.dart';
import 'package:whippy_bois/driver_app/drive_home.dart'; // Driver home screen
import 'package:whippy_bois/driver_app/main_screen.dart';
import 'package:whippy_bois/utlis/app_theme.dart';
import 'package:whippy_bois/utlis/location_consent_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DriverLoginScreen extends StatefulWidget {
  const DriverLoginScreen({super.key});

  @override
  State<DriverLoginScreen> createState() => _DriverLoginScreenState();
}

class _DriverLoginScreenState extends State<DriverLoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _rememberMe = false;
  bool _isLoading = false;

  // 🔥 Firebase instances
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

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

    // 🔥 Check if driver already logged in
    _checkCurrentDriver();
  }

  @override
  void dispose() {
    _animController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // 🔥 Check if driver already logged in
  void _checkCurrentDriver() {
    User? currentUser = _auth.currentUser;
    if (currentUser != null) {
      _verifyAndNavigate(currentUser);
    }
  }

  // 🔥 Verify if user is a driver and navigate
  Future<void> _verifyAndNavigate(User user) async {
    try {
      DocumentSnapshot driverDoc = await _firestore
          .collection('drivers')
          .doc(user.uid)
          .get();

      if (driverDoc.exists) {
        // Driver verified - show location disclosure, then navigate to home
        if (mounted) {
          await _proceedAfterDriverLogin();
        }
      } else {
        // Not a driver - sign out
        await _auth.signOut();
      }
    } catch (e) {
      print('Error verifying driver: $e');
    }
  }

  // 🔥 Firebase Login
  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _isLoading = true);

    try {
      // 🔥 Sign in with Firebase Auth
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      User? user = userCredential.user;

      if (user != null) {
        // 🔥 Check if user exists in drivers collection
        DocumentSnapshot driverDoc = await _firestore
            .collection('drivers')
            .doc(user.uid)
            .get();

        if (driverDoc.exists) {
          // ✅ Driver login successful
          
          // Update last login time
          await _firestore.collection('drivers').doc(user.uid).update({
            'lastLogin': FieldValue.serverTimestamp(),
            'isOnline': true,
          });

          if (!mounted) return;
          
          setState(() => _isLoading = false);
          
          // Show success message
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Login Successful! Welcome back, ${driverDoc['name'] ?? 'Driver'}'),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          );

          // 🔥 Show location disclosure, then navigate to DriverHomeScreen
          if (!mounted) return;
          await _proceedAfterDriverLogin();
        } else {
          // ❌ Not a driver - sign out
          await _auth.signOut();
          
          if (!mounted) return;
          
          setState(() => _isLoading = false);
          
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('You are not registered as a driver'),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          );
        }
      }
    } on FirebaseAuthException catch (e) {
      setState(() => _isLoading = false);
      
      String errorMessage = 'Login failed';
      if (e.code == 'user-not-found') {
        errorMessage = 'No driver found with this email';
      } else if (e.code == 'wrong-password') {
        errorMessage = 'Wrong password';
      } else if (e.code == 'invalid-email') {
        errorMessage = 'Invalid email format';
      } else if (e.code == 'user-disabled') {
        errorMessage = 'This account has been disabled';
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    } catch (e) {
      setState(() => _isLoading = false);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('An error occurred: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // Show the location disclosure after driver login, then navigate home.
  Future<void> _proceedAfterDriverLogin() async {
    final consentService = LocationConsentService();
    await consentService.requestPermissionsWithDisclosure(context: context);
    if (!mounted) return;
    // After consent, request notification permission (driver needs alerts).
    if (consentService.isGrantEnabled) {
      await LocationConsentService().requestNotificationPermission();
    }
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const DriverMainScreen()),
    );
  }

  // 🔥 Forgot Password
  Future<void> _handleForgotPassword() async {
    String email = _emailController.text.trim();
    
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please enter your email first'),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    try {
      await _auth.sendPasswordResetEmail(email: email);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Password reset email sent! Check your inbox'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: Could not send reset email'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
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
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          const SizedBox(height: 40),

                          // Driver Logo/Badge
                          _buildDriverBadge(),
                          const SizedBox(height: 40),

                          // Login Card
                          _buildLoginCard(),

                          const SizedBox(height: 24),

                      
                          const SizedBox(height: 30),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDriverBadge() {
    return Column(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.accent, AppColors.blue],
            ),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.local_shipping_rounded,
            color: Colors.white,
            size: 40,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Driver Portal',
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        Text(
          'Fresh Delivery, Right to Your Door',
          style: GoogleFonts.poppins(
            fontSize: 12,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }

  Widget _buildLoginCard() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 40,
            offset: const Offset(0, 20),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Driver Login 🚚',
            style: GoogleFonts.poppins(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Login to manage your deliveries',
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 28),

          // Email / Phone
          DriverTextField(
            label: 'Email',
            hint: 'driver@email.com',
            prefixIcon: Icons.email_rounded,
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            validator: (val) {
              if (val == null || val.isEmpty) {
                return 'Please enter email';
              }
              if (!val.contains('@')) return 'Invalid email';
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Password
          DriverTextField(
            label: 'Password',
            hint: 'Enter your password',
            prefixIcon: Icons.lock_rounded,
            isPassword: true,
            controller: _passwordController,
            validator: (val) {
              if (val == null || val.isEmpty) return 'Please enter password';
              if (val.length < 6) {
                return 'Password must be at least 6 characters';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Remember me + Forgot password
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: Checkbox(
                      value: _rememberMe,
                      onChanged: (val) =>
                          setState(() => _rememberMe = val ?? false),
                      activeColor: AppColors.accent,
                      side: const BorderSide(color: AppColors.textMuted),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Remember Me',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: AppColors.textMuted,
                    ),
                  ),  
                ],
              ),
              GestureDetector(
                onTap: _handleForgotPassword,
                child: Text(
                  'Forgot Password?',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: AppColors.accent,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),

          // Login Button
          DriverGradientButton(
            label: 'Login',
            icon: Icons.arrow_forward_rounded,
            isLoading: _isLoading,
            onPressed: _handleLogin,
          ),

          const SizedBox(height: 20),
          
          // Admin note
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blue.withValues(alpha: 0.2)),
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
                    'Driver accounts are created by admin. Contact support for access.',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: AppColors.textMuted,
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

// Custom TextField for Driver
class DriverTextField extends StatelessWidget {
  final String label;
  final String hint;
  final IconData prefixIcon;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final bool isPassword;
  final String? Function(String?)? validator;

  const DriverTextField({
    super.key,
    required this.label,
    required this.hint,
    required this.prefixIcon,
    required this.controller,
    this.keyboardType,
    this.isPassword = false,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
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
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: TextFormField(
            controller: controller,
            obscureText: isPassword,
            keyboardType: keyboardType,
            style: GoogleFonts.poppins(
              color: AppColors.textPrimary,
              fontSize: 14,
            ),
            decoration: InputDecoration(
              prefixIcon: Icon(prefixIcon, color: AppColors.accent, size: 20),
              hintText: hint,
              hintStyle: GoogleFonts.poppins(
                color: AppColors.textMuted,
                fontSize: 13,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
            ),
            validator: validator,
          ),
        ),
      ],
    );
  }
}

// Gradient Button
class DriverGradientButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool isLoading;

  const DriverGradientButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 54,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.accent, AppColors.blue],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: isLoading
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
                    label,
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(icon, color: Colors.white, size: 18),
                ],
              ),
      ),
    );
  }
}