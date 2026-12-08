import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:whippy_bois/driver_app/drive_home.dart';
import 'package:whippy_bois/driver_app/drive_route.dart';
import 'package:whippy_bois/driver_app/driver_profile.dart';
import 'package:whippy_bois/driver_app/notifications.dart';
import 'package:whippy_bois/loyalty/driver_route_slot_screen.dart';
import 'package:whippy_bois/loyalty/driver_scan_screen.dart';
import 'package:whippy_bois/utlis/app_theme.dart';
import 'package:whippy_bois/utlis/fcm_bootstrap.dart';

class DriverMainScreen extends StatefulWidget {
  const DriverMainScreen({super.key});

  /// Switch bottom-nav tab from a child screen (avoids blank Navigator.pop).
  static void goToTab(BuildContext context, int index) {
    context
        .findAncestorStateOfType<_DriverMainScreenState>()
        ?.setTab(index);
  }

  @override
  State<DriverMainScreen> createState() => _DriverMainScreenState();
}

class _DriverMainScreenState extends State<DriverMainScreen> {
  int _currentIndex = 0;
  int _unreadCount = 0;
  StreamSubscription<int>? _unreadSub;

  List<Widget> get _screens => [
        const DriverDashboardScreen(),
        const RoutePlanningScreen(),
        DriverScanScreen(active: _currentIndex == 2),
        const DriverRouteSlotScreen(),
        const DriverNotificationsScreen(),
        const DriverProfileScreen(),
      ];

  @override
  void initState() {
    super.initState();
    _initPush();
    _unreadSub = DashboardService.unreadStream().listen((count) {
      if (!mounted) return;
      setState(() => _unreadCount = count);
    });
  }

  Future<void> _initPush() async {
    await FcmBootstrap.ensureInitialized();
    await FcmBootstrap.syncToken();
    await FcmBootstrap.subscribeDriverTopics();
    _listenForeground();
  }

  StreamSubscription<RemoteMessage>? _fcmSub;
  StreamSubscription<RemoteMessage>? _fcmOpenSub;

  void _listenForeground() {
    _fcmSub ??= FirebaseMessaging.onMessage.listen((message) {
      if (!mounted) return;
      final data = message.data;
      final title =
          message.notification?.title ?? data['title'] ?? 'Notification';
      final body = message.notification?.body ?? data['body'] ?? '';
      if (title.isEmpty && body.isEmpty) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            body.isNotEmpty ? '$title\n$body' : title,
            style: GoogleFonts.poppins(fontSize: 13),
          ),
          backgroundColor: AppColors.card,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
        ),
      );
    });

    _fcmOpenSub ??= FirebaseMessaging.onMessageOpenedApp.listen((_) {});
  }

  @override
  void dispose() {
    _unreadSub?.cancel();
    _fcmSub?.cancel();
    _fcmOpenSub?.cancel();
    super.dispose();
  }

  void setTab(int index) {
    if (index < 0 || index >= _screens.length) return;
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        // System back: go to Dashboard instead of blank screen
        if (_currentIndex != 0) {
          setTab(0);
        }
      },
      child: Scaffold(
        body: IndexedStack(
          index: _currentIndex,
          children: _screens,
        ),
        bottomNavigationBar: _buildBottomNavigationBar(),
      ),
    );
  }

  Widget _buildBottomNavigationBar() {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0A0F1E), Color(0xFF0D1824)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        border: Border(
          top: BorderSide(
            color: AppColors.border.withValues(alpha: 0.5),
            width: 0.5,
          ),
        ),
      ),
      child: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: setTab,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.transparent,
        elevation: 0,
        selectedFontSize: 11,
        unselectedFontSize: 11,
        selectedItemColor: AppColors.accent,
        unselectedItemColor: AppColors.textMuted,
        selectedLabelStyle: GoogleFonts.poppins(
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: GoogleFonts.poppins(
          fontWeight: FontWeight.w400,
        ),
        items: [
          _buildNavItem(
            index: 0,
            icon: Icons.dashboard_rounded,
            label: 'Dashboard',
          ),
          _buildNavItem(
            index: 1,
            icon: Icons.route_rounded,
            label: 'Route',
          ),
          _buildNavItem(
            index: 2,
            icon: Icons.qr_code_scanner_rounded,
            label: 'Scan',
          ),
          _buildNavItem(
            index: 3,
            icon: Icons.schedule_rounded,
            label: 'Schedule',
          ),
          _buildNavItem(
            index: 4,
            icon: Icons.notifications_rounded,
            label: 'Alerts',
            badgeCount: _unreadCount,
          ),
          _buildNavItem(
            index: 5,
            icon: Icons.person_rounded,
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  BottomNavigationBarItem _buildNavItem({
    required int index,
    required IconData icon,
    required String label,
    int badgeCount = 0,
  }) {
    final showBadge = badgeCount > 0 && index == 4;
    final badgeLabel = badgeCount > 9 ? '9+' : '$badgeCount';

    return BottomNavigationBarItem(
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(icon, size: 24),
          if (showBadge)
            Positioned(
              top: -2,
              right: -8,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.accent, Colors.red],
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.card,
                    width: 1.5,
                  ),
                ),
                constraints: const BoxConstraints(
                  minWidth: 16,
                  minHeight: 16,
                ),
                child: Center(
                  child: Text(
                    badgeLabel,
                    style: GoogleFonts.poppins(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      activeIcon: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.accent.withValues(alpha: 0.2),
              AppColors.blue.withValues(alpha: 0.1),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Icon(
          icon,
          color: AppColors.accent,
          size: 24,
        ),
      ),
      label: label,
    );
  }
}
