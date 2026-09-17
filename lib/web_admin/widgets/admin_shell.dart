import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:whippy_bois/utlis/app_theme.dart';
import 'package:whippy_bois/web_admin/widgets/admin_header.dart';
import 'package:whippy_bois/web_admin/widgets/admin_sidebar.dart';

/// Breakpoint: permanent sidebar on wide screens, drawer on phone/tablet portrait.
const double kAdminWideBreakpoint = 900;

class AdminShell extends StatelessWidget {
  final int currentIndex;
  final String title;
  final Widget body;
  final List<Widget>? headerActions;

  const AdminShell({
    super.key,
    required this.currentIndex,
    required this.title,
    required this.body,
    this.headerActions,
  });

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Color(0xFF0A0F1E),
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarContrastEnforced: true,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= kAdminWideBreakpoint;
          final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

          return Scaffold(
            backgroundColor: const Color(0xFF0A0F1E),
            drawer: isWide
                ? null
                : Drawer(
                    backgroundColor: AppColors.card,
                    width: 280,
                    child: SafeArea(
                      child: AdminSidebar(currentIndex: currentIndex),
                    ),
                  ),
            body: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0A0F1E), Color(0xFF0D1824)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: Row(
                children: [
                  if (isWide)
                    SafeArea(
                      right: false,
                      child: AdminSidebar(currentIndex: currentIndex),
                    ),
                  Expanded(
                    child: Column(
                      children: [
                        AdminHeader(
                          title: title,
                          showMenuButton: !isWide,
                          actions: headerActions,
                        ),
                        // Keep content above Android back/home/recent bar
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(bottom: bottomInset),
                            child: body,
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
      ),
    );
  }
}
