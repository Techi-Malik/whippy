import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:whippy_bois/auth/notifications.dart';
import 'package:whippy_bois/customer_app/customer_profile.dart';
import 'package:whippy_bois/customer_app/home_page.dart';
import 'package:whippy_bois/customer_app/event_booking.dart';
import 'package:whippy_bois/customer_app/order_screen.dart';
import 'package:whippy_bois/loyalty/customer_rewards_screen.dart';
import 'package:whippy_bois/utlis/app_navigation.dart';
import 'package:whippy_bois/utlis/app_theme.dart';

class CustomerMainScreen extends StatefulWidget {
  const CustomerMainScreen({super.key});

  static void goToTab(BuildContext context, int index) {
    context.findAncestorStateOfType<_CustomerMainScreenState>()?.setTab(index);
  }

  @override
  State<CustomerMainScreen> createState() => _CustomerMainScreenState();
}

class _CustomerMainScreenState extends State<CustomerMainScreen> {
  int _currentIndex = 0;
  int _orderBadge = 0;
  int _alertBadge = 0;
  StreamSubscription? _ordersSub;
  StreamSubscription? _alertsSub;

  // Keep screens alive so list data and badges stay in sync
  final List<Widget> _screens = const [
    HomeScreen(),
    EventBookingScreen(),
    CustomerRewardsScreen(),
    OrdersScreen(),
    NotificationsScreen(),
    CustomerProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _ordersSub = OrdersFirebaseService.ordersStream().listen(
      (orders) {
        if (!mounted) return;
        setState(() {
          // Only count actionable orders that appear on Orders screen
          _orderBadge = orders
              .where(
                (o) =>
                    o.needsQuoteDecision ||
                    o.status == 'pending' ||
                    o.status == 'approved',
              )
              .length;
        });
      },
      onError: (_) {
        if (!mounted) return;
        setState(() => _orderBadge = 0);
      },
    );
    _alertsSub = NotificationsService.stream().listen(
      (list) {
        if (!mounted) return;
        setState(() {
          _alertBadge = list.where((n) => !n.isRead).length;
        });
      },
      onError: (_) {
        if (!mounted) return;
        setState(() => _alertBadge = 0);
      },
    );
    requestedCustomerTab.addListener(_onRequestedTab);
    _onRequestedTab();
  }

  void _onRequestedTab() {
    final index = requestedCustomerTab.value;
    if (index == null) return;
    requestedCustomerTab.value = null;
    if (mounted) setTab(index);
  }

  void setTab(int index) {
    if (index < 0 || index >= _screens.length) return;
    setState(() => _currentIndex = index);
  }

  @override
  void dispose() {
    requestedCustomerTab.removeListener(_onRequestedTab);
    _ordersSub?.cancel();
    _alertsSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: _buildBottomNavigationBar(),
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
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.transparent,
        elevation: 0,
        selectedFontSize: 11,
        unselectedFontSize: 11,
        selectedItemColor: AppColors.accent,
        unselectedItemColor: AppColors.textMuted,
        selectedLabelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        unselectedLabelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w400),
        items: [
          _buildNavItem(index: 0, icon: Icons.home_rounded, label: 'Home'),
          _buildNavItem(
            index: 1,
            icon: Icons.event_available_rounded,
            label: 'Book Event',
          ),
          _buildNavItem(
            index: 2,
            icon: Icons.workspace_premium_rounded,
            label: 'Rewards',
          ),
          _buildNavItem(
            index: 3,
            icon: Icons.shopping_bag_rounded,
            label: 'Bookings',
            badgeCount: _orderBadge,
          ),
          _buildNavItem(
            index: 4,
            icon: Icons.notifications_rounded,
            label: 'Alerts',
            badgeCount: _alertBadge,
          ),
          _buildNavItem(index: 5, icon: Icons.person_rounded, label: 'Profile'),
        ],
      ),
    );
  }

  Widget _badgeIcon(IconData icon, int? badgeCount, {bool selected = false}) {
    final iconWidget = selected
        ? Container(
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
            child: Icon(icon, color: AppColors.accent, size: 24),
          )
        : Icon(icon, size: 24);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        iconWidget,
        if (badgeCount != null && badgeCount > 0)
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
                border: Border.all(color: AppColors.card, width: 1.5),
              ),
              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
              child: Center(
                child: Text(
                  badgeCount > 9 ? '9+' : badgeCount.toString(),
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
    );
  }

  BottomNavigationBarItem _buildNavItem({
    required int index,
    required IconData icon,
    required String label,
    int? badgeCount,
  }) {
    return BottomNavigationBarItem(
      icon: _badgeIcon(icon, badgeCount),
      activeIcon: _badgeIcon(icon, badgeCount, selected: true),
      label: label,
    );
  }
}
