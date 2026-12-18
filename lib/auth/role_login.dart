import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:whippy_bois/auth/forgot_pass.dart';
import 'package:whippy_bois/auth/register.dart';
import 'package:whippy_bois/customer_app/cus_main_screen.dart';
import 'package:whippy_bois/customer_app/home.dart';
import 'package:whippy_bois/driver_app/main_screen.dart';
import 'package:whippy_bois/utlis/app_theme.dart';
import 'package:whippy_bois/utlis/fcm_bootstrap.dart';
import 'package:whippy_bois/utlis/location_consent_service.dart';
import 'package:whippy_bois/web_admin/admin_dashboard.dart';

enum LoginRole { customer, driver, admin }

class RoleLoginScreen extends StatefulWidget {
  final LoginRole? initialRole;

  const RoleLoginScreen({super.key, this.initialRole});

  @override
  State<RoleLoginScreen> createState() => _RoleLoginScreenState();
}

class _RoleLoginScreenState extends State<RoleLoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  late LoginRole _role;
  bool _rememberMe = false;
  bool _isLoading = false;
  bool _checkingSession = true;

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
    return _adminEmails.map((e) => e.trim().toLowerCase()).contains(normalized);
  }

  /// Admin if allowlisted email OR Firestore admins doc (by uid OR by email)
  Future<bool> _isAuthorizedAdmin(User user, {String? typedEmail}) async {
    final authEmail = (user.email ?? '').trim().toLowerCase();
    final formEmail = (typedEmail ?? '').trim().toLowerCase();

    if (_isAllowlistedAdminEmail(authEmail) ||
        _isAllowlistedAdminEmail(formEmail)) {
      return true;
    }

    try {
      final byUid = await _firestore.collection('admins').doc(user.uid).get();
      if (byUid.exists) return true;
    } catch (e) {
      debugPrint('Admin uid check failed: $e');
    }

    // Fallback: match by email field (works even if document ID != Auth UID)
    final emailsToCheck = <String>{
      if (authEmail.isNotEmpty) authEmail,
      if (formEmail.isNotEmpty) formEmail,
    };
    for (final email in emailsToCheck) {
      try {
        final byEmail = await _firestore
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
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      if (userDoc.exists) {
        final role = (userDoc.data()?['role'] ?? '').toString().toLowerCase();
        if (role == 'admin' ||
            role == 'administrator' ||
            role == 'superadmin') {
          return true;
        }
      }
    } catch (_) {}

    return false;
  }

  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _role =
        widget.initialRole ?? (kIsWeb ? LoginRole.admin : LoginRole.customer);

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
    _restoreSession();
  }

  @override
  void dispose() {
    _animController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _restoreSession() async {
    final user = _auth.currentUser;
    if (user == null) {
      if (mounted) setState(() => _checkingSession = false);
      return;
    }

    try {
      final email = user.email?.toLowerCase() ?? '';
      if (await _isAuthorizedAdmin(user)) {
        _goTo(const AdminDashboardScreen());
        return;
      }

      final driverDoc = await _firestore
          .collection('drivers')
          .doc(user.uid)
          .get();
      if (driverDoc.exists) {
        await _requestLocationConsent(isDriver: true);
        _goTo(const DriverMainScreen());
        return;
      }

      final customerDoc = await _firestore
          .collection('customers')
          .doc(user.uid)
          .get();
      if (customerDoc.exists) {
        await _requestLocationConsent(isDriver: false);
        _goTo(const CustomerMainScreen());
        return;
      }
    } catch (e) {
      debugPrint('Session restore failed: $e');
    }

    if (mounted) setState(() => _checkingSession = false);
  }

  /// Show the prominent location disclosure AFTER login (per role) and, if
  /// accepted, trigger the Android permission dialog. Returning false (decline)
  /// only disables location features — the user is still taken to their home.
  Future<void> _requestLocationConsent({required bool isDriver}) async {
    if (!mounted) return;
    await LocationConsentService().requestPermissionsWithDisclosure(
      context: context,
      roleNote: isDriver
          ? 'As a driver, your live location is shared with online customers '
                'for proximity alerts and is only used while you are online. '
                'Background location keeps routes accurate when the app is '
                'minimized; we also ask for notification permission for alerts.'
          : 'As a customer, your location detects your current street, helps '
                'drivers find you and powers nearby-van alerts, including in '
                'the background. We also ask for notification permission so '
                'these alerts can reach you.',
    );
    // Always request push permission after login (independent of location).
    // Without this, iOS never shows proximity / FCM banners.
    await LocationConsentService().requestNotificationPermission();
    await FcmBootstrap.syncToken();
    // iOS often needs a second sync after APNs finishes registering.
    Future<void>.delayed(const Duration(seconds: 3), FcmBootstrap.syncToken);
    Future<void>.delayed(const Duration(seconds: 8), FcmBootstrap.syncToken);
  }

  void _goTo(Widget screen) {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => screen),
      );
    });
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      final user = credential.user;
      if (user == null) {
        _showError('Login failed');
        return;
      }

      switch (_role) {
        case LoginRole.customer:
          await _loginAsCustomer(user);
          break;
        case LoginRole.driver:
          await _loginAsDriver(user);
          break;
        case LoginRole.admin:
          await _loginAsAdmin(user);
          break;
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _isLoading = false);
      _showError(_authErrorMessage(e));
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      _showError('An error occurred: $e');
    }
  }

  Future<void> _loginAsCustomer(User user) async {
    final customerDoc = await _firestore
        .collection('customers')
        .doc(user.uid)
        .get();

    if (!customerDoc.exists) {
      await _firestore.collection('customers').doc(user.uid).set({
        'email': user.email,
        'fullName': user.displayName ?? 'Customer',
        'createdAt': FieldValue.serverTimestamp(),
        'isActive': true,
      });
    }

    if (!mounted) return;
    setState(() => _isLoading = false);
    _showSuccess('Login successful!');
    await _requestLocationConsent(isDriver: false);
    if (!mounted) return;
    _goTo(const CustomerMainScreen());
  }

  Future<void> _loginAsDriver(User user) async {
    final driverDoc = await _firestore
        .collection('drivers')
        .doc(user.uid)
        .get();

    if (!driverDoc.exists) {
      await _auth.signOut();
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showError('You are not registered as a driver');
      return;
    }

    await _firestore.collection('drivers').doc(user.uid).update({
      'lastLogin': FieldValue.serverTimestamp(),
      'isOnline': true,
    });

    if (!mounted) return;
    setState(() => _isLoading = false);
    final name = driverDoc['name'] ?? 'Driver';
    _showSuccess('Login Successful! Welcome back, $name');
    await _requestLocationConsent(isDriver: true);
    if (!mounted) return;
    _goTo(const DriverMainScreen());
  }

  Future<void> _loginAsAdmin(User user) async {
    final typedEmail = _emailController.text.trim();
    final email = (user.email ?? typedEmail).trim().toLowerCase();
    final authorized = await _isAuthorizedAdmin(user, typedEmail: typedEmail);

    debugPrint(
      'Admin check → authEmail=${user.email}, typed=$typedEmail, '
      'uid=${user.uid}, authorized=$authorized',
    );

    if (!authorized) {
      await _auth.signOut();
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showError(
        'Not authorized as admin.\n'
        'Email: $email\n'
        'UID: ${user.uid}\n'
        'Make sure Firestore admins document ID equals this UID, '
        'then fully restart the app.',
      );
      return;
    }

    try {
      await _firestore.collection('admins').doc(user.uid).set({
        'email': email,
        'name': user.displayName ?? email.split('@').first,
        'role': 'Administrator',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}

    if (!mounted) return;
    setState(() => _isLoading = false);
    _showSuccess('Login Successful!');
    _goTo(const AdminDashboardScreen());
  }

  String _authErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return _role == LoginRole.driver
            ? 'No driver found with this email'
            : 'No user found with this email';
      case 'wrong-password':
        return 'Wrong password';
      case 'invalid-email':
        return 'Invalid email format';
      case 'user-disabled':
        return 'This account has been disabled';
      case 'invalid-credential':
        return 'Invalid email or password';
      default:
        return e.message ?? 'Login failed';
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.poppins(fontSize: 13)),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _showSuccess(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.poppins(fontSize: 13)),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  _RoleCopy get _copy {
    switch (_role) {
      case LoginRole.customer:
        return const _RoleCopy(
          title: 'Welcome Back 👋',
          subtitle: 'Login to track your local van',
          button: 'Login as Customer',
          icon: Icons.icecream_rounded,
        );
      case LoginRole.driver:
        return const _RoleCopy(
          title: 'Driver Login 🚚',
          subtitle: 'Login to manage your deliveries',
          button: 'Login as Driver',
          icon: Icons.local_shipping_rounded,
        );
      case LoginRole.admin:
        return const _RoleCopy(
          title: 'Admin Portal',
          subtitle: 'Whippy Bois Management',
          button: 'Login as Admin',
          icon: Icons.admin_panel_settings_rounded,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final copy = _copy;

    return Scaffold(
      backgroundColor: const Color(0xFF0D1824),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0A0F1E), Color(0xFF0D1824)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Stack(
          children: [
            _buildGlow(
              top: -120,
              left: -120,
              color: AppColors.accent.withValues(alpha: 0.12),
              size: size.width * 0.85,
            ),
            _buildGlow(
              bottom: -100,
              right: -100,
              color: AppColors.blue.withValues(alpha: 0.08),
              size: size.width * 0.75,
            ),
            SafeArea(
              child: _checkingSession
                  ? const Center(
                      child: CircularProgressIndicator(color: AppColors.accent),
                    )
                  : FadeTransition(
                      opacity: _fadeAnim,
                      child: SlideTransition(
                        position: _slideAnim,
                        child: Center(
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            padding: EdgeInsets.symmetric(
                              horizontal: size.width < 360 ? 16 : 24,
                              vertical: 24,
                            ),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 460),
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  children: [
                                    _buildHeader(copy),
                                    const SizedBox(height: 24),
                                    _buildCard(size, copy),
                                    if (_role == LoginRole.customer) ...[
                                      const SizedBox(height: 24),
                                      _buildRegisterLink(),
                                    ],
                                  ],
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
    );
  }

  Widget _buildHeader(_RoleCopy copy) {
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.accent, AppColors.blue],
            ),
            shape: BoxShape.circle,
          ),
          child: Icon(copy.icon, color: Colors.white, size: 34),
        ),
        const SizedBox(height: 12),
        Text(
          'Whippy Bois',
          style: GoogleFonts.poppins(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        Text(
          'Choose how you want to sign in',
          style: GoogleFonts.poppins(fontSize: 13, color: AppColors.textMuted),
        ),
      ],
    );
  }

  Widget _buildCard(Size size, _RoleCopy copy) {
    final hPad = size.width < 360 ? 20.0 : 28.0;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(hPad),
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
          _buildRoleTabs(),
          const SizedBox(height: 24),
          Text(
            copy.title,
            style: GoogleFonts.poppins(
              fontSize: size.width < 360 ? 19 : 22,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            copy.subtitle,
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 24),
          VanGoTextField(
            label: 'Email',
            hint: 'email@example.com',
            prefixIcon: Icons.email_rounded,
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            validator: (val) {
              if (val == null || val.isEmpty) return 'Please enter email';
              if (!val.contains('@')) return 'Invalid email';
              return null;
            },
          ),
          const SizedBox(height: 16),
          VanGoTextField(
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
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ForgotPasswordScreen(),
                  ),
                ),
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
          const SizedBox(height: 24),
          GradientButton(
            label: copy.button,
            icon: Icons.arrow_forward_rounded,
            isLoading: _isLoading,
            onPressed: _handleLogin,
          ),
          if (_role == LoginRole.driver) ...[
            const SizedBox(height: 16),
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
        ],
      ),
    );
  }

  Widget _buildRoleTabs() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          _roleTab(
            role: LoginRole.customer,
            label: 'Customer',
            icon: Icons.person_rounded,
          ),
          _roleTab(
            role: LoginRole.driver,
            label: 'Driver',
            icon: Icons.local_shipping_rounded,
          ),
          _roleTab(
            role: LoginRole.admin,
            label: 'Admin',
            icon: Icons.admin_panel_settings_rounded,
          ),
        ],
      ),
    );
  }

  Widget _roleTab({
    required LoginRole role,
    required String label,
    required IconData icon,
  }) {
    final selected = _role == role;
    return Expanded(
      child: GestureDetector(
        onTap: _isLoading ? null : () => setState(() => _role = role),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            gradient: selected
                ? const LinearGradient(
                    colors: [AppColors.accent, AppColors.blue],
                  )
                : null,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? Colors.white : AppColors.textMuted,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? Colors.white : AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRegisterLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          "Don't have an account? ",
          style: GoogleFonts.poppins(color: AppColors.textMuted, fontSize: 13),
        ),
        GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const RegisterScreen()),
          ),
          child: Text(
            'Register Now',
            style: GoogleFonts.poppins(
              color: AppColors.accent,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGlow({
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

class _RoleCopy {
  final String title;
  final String subtitle;
  final String button;
  final IconData icon;

  const _RoleCopy({
    required this.title,
    required this.subtitle,
    required this.button,
    required this.icon,
  });
}
