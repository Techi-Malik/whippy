import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:whippy_bois/auth/notifications.dart';
import 'package:whippy_bois/customer_app/customer_profile.dart';
import 'package:whippy_bois/customer_app/home_page.dart';
import 'package:whippy_bois/customer_app/home.dart';
import 'package:whippy_bois/customer_app/event_booking.dart';
import 'package:whippy_bois/customer_app/order_screen.dart';
import 'package:whippy_bois/utlis/app_theme.dart'; // You'll need to create this

class CustomerMainScreen extends StatefulWidget {
  const CustomerMainScreen({super.key});

  @override
  State<CustomerMainScreen> createState() => _CustomerMainScreenState();
}

class _CustomerMainScreenState extends State<CustomerMainScreen> {
  int _currentIndex = 0;
  
  // Screens for bottom navigation
  final List<Widget> _screens = [
    const HomeScreen(),
    const EventBookingScreen(),
    const OrdersScreen (), 
    const NotificationsScreen(),
    const CustomerProfileScreen(),
  ];

  // Titles for bottom nav items
  final List<String> _titles = [
    'Home',
    'Book Event',
    'Orders',
    'Alerts',
    'Profile',
  ];

  // Icons for bottom nav items
  final List<IconData> _icons = [
    Icons.home_rounded,
    Icons.event_available_rounded,
    Icons.shopping_bag_rounded,
    Icons.notifications_rounded,
    Icons.person_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  // ==================== BOTTOM NAVIGATION BAR ====================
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
            color: AppColors.border.withOpacity(0.5),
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
        selectedLabelStyle: GoogleFonts.poppins(
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: GoogleFonts.poppins(
          fontWeight: FontWeight.w400,
        ),
        items: [
          _buildNavItem(
            index: 0,
            icon: Icons.home_rounded,
            label: 'Home',
          ),
          _buildNavItem(
            index: 1,
            icon: Icons.event_available_rounded,
            label: 'Book Event',
          ),
          _buildNavItem(
            index: 2,
            icon: Icons.shopping_bag_rounded,
            label: 'Orders',
            badgeCount: 2, // Active orders count
          ),
          _buildNavItem(
            index: 3,
            icon: Icons.notifications_rounded,
            label: 'Alerts',
            badgeCount: 5, // Unread notifications count
          ),
          _buildNavItem(
            index: 4,
            icon: Icons.person_rounded,
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  // ==================== NAVIGATION ITEM WITH BADGE ====================
  BottomNavigationBarItem _buildNavItem({
    required int index,
    required IconData icon,
    required String label,
    int? badgeCount,
  }) {
    return BottomNavigationBarItem(
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(
            icon,
            size: 24,
          ),
          if (badgeCount != null && badgeCount > 0 && (index == 2 || index == 3))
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
                    badgeCount.toString(),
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
              AppColors.accent.withOpacity(0.2),
              AppColors.blue.withOpacity(0.1),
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