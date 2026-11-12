
// import 'package:flutter/material.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:whippy_bois/utlis/app_theme.dart';

// class AdminLoginScreen extends StatefulWidget {
//   const AdminLoginScreen({super.key});

//   @override
//   State<AdminLoginScreen> createState() => _AdminLoginScreenState();
// }

// class _AdminLoginScreenState extends State<AdminLoginScreen>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _animController;
//   late Animation<double> _fadeAnim;
//   late Animation<Offset> _slideAnim;

//   final _emailController = TextEditingController();
//   final _passwordController = TextEditingController();
//   bool _isLoading = false;

//   @override
//   void initState() {
//     super.initState();
//     _animController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 800),
//     );
//     _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
//       CurvedAnimation(parent: _animController, curve: Curves.easeOut),
//     );
//     _slideAnim = Tween<Offset>(
//       begin: const Offset(0, 0.3),
//       end: Offset.zero,
//     ).animate(
//       CurvedAnimation(parent: _animController, curve: Curves.easeOut),
//     );
//     _animController.forward();
//   }

//   @override
//   void dispose() {
//     _animController.dispose();
//     _emailController.dispose();
//     _passwordController.dispose();
//     super.dispose();
//   }

//   void _handleLogin() {
//     setState(() => _isLoading = true);
    
//     // Simulate login
//     Future.delayed(const Duration(seconds: 2), () {
//       setState(() => _isLoading = false);
//       // Navigator.pushReplacement(
//       //   context,
//       //   MaterialPageRoute(builder: (_) => const AdminDashboardScreen()),
//       // );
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
//                   child: Center(
//                     child: SingleChildScrollView(
//                       padding: const EdgeInsets.all(24),
//                       child: Container(
//                         width: 400,
//                         padding: const EdgeInsets.all(32),
//                         decoration: BoxDecoration(
//                           color: AppColors.card,
//                           borderRadius: BorderRadius.circular(24),
//                           border: Border.all(color: AppColors.border),
//                         ),
//                         child: Column(
//                           mainAxisSize: MainAxisSize.min,
//                           children: [
//                             // Logo
//                             Container(
//                               width: 80,
//                               height: 80,
//                               decoration: BoxDecoration(
//                                 gradient: const LinearGradient(
//                                   colors: [AppColors.accent, AppColors.blue],
//                                 ),
//                                 shape: BoxShape.circle,
//                               ),
//                               child: const Icon(
//                                 Icons.admin_panel_settings_rounded,
//                                 color: Colors.white,
//                                 size: 40,
//                               ),
//                             ),
//                             const SizedBox(height: 20),
                            
//                             Text(
//                               'Admin Portal',
//                               style: GoogleFonts.poppins(
//                                 fontSize: 28,
//                                 fontWeight: FontWeight.w700,
//                                 color: AppColors.textPrimary,
//                               ),
//                             ),
//                             Text(
//                               'Whippy Bois Management',
//                               style: GoogleFonts.poppins(
//                                 fontSize: 14,
//                                 color: AppColors.textMuted,
//                               ),
//                             ),
//                             const SizedBox(height: 32),
                            
//                             // Email field
//                             _buildTextField(
//                               controller: _emailController,
//                               label: 'Email',
//                               icon: Icons.email_rounded,
//                             ),
//                             const SizedBox(height: 16),
                            
//                             // Password field
//                             _buildTextField(
//                               controller: _passwordController,
//                               label: 'Password',
//                               icon: Icons.lock_rounded,
//                               isPassword: true,
//                             ),
//                             const SizedBox(height: 24),
                            
//                             // Login button
//                             Container(
//                               width: double.infinity,
//                               height: 54,
//                               decoration: BoxDecoration(
//                                 gradient: const LinearGradient(
//                                   colors: [AppColors.accent, AppColors.blue],
//                                 ),
//                                 borderRadius: BorderRadius.circular(16),
//                               ),
//                               child: ElevatedButton(
//                                 onPressed: _isLoading ? null : _handleLogin,
//                                 style: ElevatedButton.styleFrom(
//                                   backgroundColor: Colors.transparent,
//                                   shadowColor: Colors.transparent,
//                                   shape: RoundedRectangleBorder(
//                                     borderRadius: BorderRadius.circular(16),
//                                   ),
//                                 ),
//                                 child: _isLoading
//                                     ? const CircularProgressIndicator(
//                                         color: Colors.white,
//                                         strokeWidth: 2.5,
//                                       )
//                                     : Text(
//                                         'Login to Admin',
//                                         style: GoogleFonts.poppins(
//                                           fontSize: 16,
//                                           fontWeight: FontWeight.w600,
//                                           color: Colors.white,
//                                         ),
//                                       ),
//                               ),
//                             ),
//                           ],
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
//     );
//   }

//   Widget _buildTextField({
//     required TextEditingController controller,
//     required String label,
//     required IconData icon,
//     bool isPassword = false,
//   }) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(
//           label,
//           style: GoogleFonts.poppins(
//             fontSize: 13,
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
//             style: GoogleFonts.poppins(
//               color: AppColors.textPrimary,
//               fontSize: 14,
//             ),
//             decoration: InputDecoration(
//               prefixIcon: Icon(icon, color: AppColors.accent, size: 20),
//               border: InputBorder.none,
//               contentPadding: const EdgeInsets.symmetric(vertical: 14),
//             ),
//           ),
//         ),
//       ],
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
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:whippy_bois/utlis/app_theme.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:whippy_bois/web_admin/admin_dashboard.dart'; 

class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  
  // 🔥 Admin emails list
  final List<String> _adminEmails = [
    'admin@whippybois.com',
    'superadmin@whippybois.com',
    'owner@whippybois.com',
    'whippy@gmail.com',
    'whippybois@gmail.com',
    'hunainhalder5555@gmail.com',
    'fahadsiddiqui590@gmail.com',
  ];

  bool _isAllowlistedAdminEmail(String? email) {
    final normalized = (email ?? '').trim().toLowerCase();
    if (normalized.isEmpty) return false;
    return _adminEmails
        .map((e) => e.trim().toLowerCase())
        .contains(normalized);
  }

  Future<bool> _isAuthorizedAdmin(User user, {String? typedEmail}) async {
    final authEmail = (user.email ?? '').trim().toLowerCase();
    final formEmail = (typedEmail ?? '').trim().toLowerCase();

    if (_isAllowlistedAdminEmail(authEmail) ||
        _isAllowlistedAdminEmail(formEmail)) {
      return true;
    }

    try {
      final adminDoc = await FirebaseFirestore.instance
          .collection('admins')
          .doc(user.uid)
          .get();
      if (adminDoc.exists) return true;
    } catch (e) {
      debugPrint('Admin uid check failed: $e');
    }

    final emailsToCheck = <String>{
      if (authEmail.isNotEmpty) authEmail,
      if (formEmail.isNotEmpty) formEmail,
    };
    for (final email in emailsToCheck) {
      try {
        final byEmail = await FirebaseFirestore.instance
            .collection('admins')
            .where('email', isEqualTo: email)
            .limit(1)
            .get();
        if (byEmail.docs.isNotEmpty) return true;
      } catch (e) {
        debugPrint('Admin email query failed for $email: $e');
      }
    }

    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (userDoc.exists) {
        final role =
            (userDoc.data()?['role'] ?? '').toString().toLowerCase();
        if (role == 'admin' ||
            role == 'administrator' ||
            role == 'superadmin') {
          return true;
        }
      }
    } catch (_) {}

    return false;
  }

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    // Validation
    if (_emailController.text.trim().isEmpty) {
      _showError('Please enter email');
      return;
    }
    if (_passwordController.text.isEmpty) {
      _showError('Please enter password');
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Sign in with Firebase Auth
      UserCredential userCredential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );

      User? user = userCredential.user;
      
      if (user != null) {
        final typedEmail = _emailController.text.trim();
        final userEmail = (user.email ?? typedEmail).trim().toLowerCase();
        final authorized =
            await _isAuthorizedAdmin(user, typedEmail: typedEmail);

        debugPrint(
          'Admin check → authEmail=${user.email}, typed=$typedEmail, '
          'uid=${user.uid}, authorized=$authorized',
        );

        if (authorized) {
          try {
            await FirebaseFirestore.instance.collection('admins').doc(user.uid).set({
              'email': userEmail,
              'name': user.displayName ?? userEmail.split('@').first,
              'role': 'Administrator',
              'updatedAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
          } catch (_) {}

          if (mounted) {
            setState(() => _isLoading = false);
            
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Login Successful!'),
                backgroundColor: Colors.green,
                duration: Duration(seconds: 2),
                behavior: SnackBarBehavior.floating,
              ),
            );
            
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const AdminDashboardScreen(),
              ),
            );
          }
        } else {
          await FirebaseAuth.instance.signOut();
          if (mounted) {
            setState(() => _isLoading = false);
            _showError(
              'Not authorized as admin.\n'
              'Email: $userEmail\n'
              'UID: ${user.uid}\n'
              'Firestore admins doc ID must be this UID. Fully restart app.',
            );
          }
        }
      }
    } on FirebaseAuthException catch (e) {
      setState(() => _isLoading = false);
      
      String message = 'Login failed';
      if (e.code == 'user-not-found') {
        message = 'No user found with this email';
      } else if (e.code == 'wrong-password') {
        message = 'Wrong password';
      } else if (e.code == 'invalid-email') {
        message = 'Invalid email format';
      } else if (e.code == 'user-disabled') {
        message = 'This account has been disabled';
      } else {
        message = e.message ?? 'Login failed';
      }
      
      _showError(message);
      
    } catch (e) {
      setState(() => _isLoading = false);
      _showError('An error occurred: $e');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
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
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Container(
                        width: 400,
                        padding: const EdgeInsets.all(32),
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Logo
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
                                Icons.admin_panel_settings_rounded,
                                color: Colors.white,
                                size: 40,
                              ),
                            ),
                            const SizedBox(height: 20),
                            
                            Text(
                              'Admin Portal',
                              style: GoogleFonts.poppins(
                                fontSize: 28,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              'Whippy Bois Management',
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 32),
                            
                            // Email field
                            _buildTextField(
                              controller: _emailController,
                              label: 'Email',
                              icon: Icons.email_rounded,
                              keyboardType: TextInputType.emailAddress,
                            ),
                            const SizedBox(height: 16),
                            
                            // Password field
                            _buildTextField(
                              controller: _passwordController,
                              label: 'Password',
                              icon: Icons.lock_rounded,
                              isPassword: true,
                              obscureText: _obscurePassword,
                              onToggleVisibility: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                            ),
                            const SizedBox(height: 24),
                            
                            // Login button
                            Container(
                              width: double.infinity,
                              height: 54,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [AppColors.accent, AppColors.blue],
                                ),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: ElevatedButton(
                                onPressed: _isLoading ? null : _handleLogin,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  shadowColor: Colors.transparent,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: _isLoading
                                    ? const CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2.5,
                                      )
                                    : Text(
                                        'Login to Admin',
                                        style: GoogleFonts.poppins(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                              ),
                            ),
                          ],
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
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isPassword = false,
    bool obscureText = true,
    VoidCallback? onToggleVisibility,
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 13,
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
            obscureText: isPassword ? obscureText : false,
            keyboardType: keyboardType,
            style: GoogleFonts.poppins(
              color: AppColors.textPrimary,
              fontSize: 14,
            ),
            decoration: InputDecoration(
              prefixIcon: Icon(icon, color: AppColors.accent, size: 20),
              suffixIcon: isPassword
                  ? IconButton(
                      icon: Icon(
                        obscureText ? Icons.visibility_off : Icons.visibility,
                        color: AppColors.textMuted,
                        size: 18,
                      ),
                      onPressed: onToggleVisibility,
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
      ],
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
          gradient: RadialGradient(
            colors: [color, Colors.transparent],
            stops: const [0.3, 1.0],
          ),
        ),
      ),
    );
  }
}