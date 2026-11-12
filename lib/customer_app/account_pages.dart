import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:whippy_bois/utlis/account_deletion.dart';
import 'package:whippy_bois/utlis/app_theme.dart';

class PrivacySettingsScreen extends StatelessWidget {
  const PrivacySettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0F1E),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0A0F1E), Color(0xFF0D1824)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _header(context, 'Privacy'),
              const SizedBox(height: 20),
              _card(
                children: [
                  _infoTile(
                    Icons.visibility_rounded,
                    'Profile visibility',
                    'Your name and street are used so drivers can find your stop.',
                  ),
                  _infoTile(
                    Icons.location_on_rounded,
                    'Location',
                    'Street and area are stored so the van can visit your road.',
                  ),
                  _infoTile(
                    Icons.lock_rounded,
                    'Account data',
                    'Email and phone are only used for login, quotes, and support.',
                    showDivider: false,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _card(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.delete_forever_rounded,
                        color: Colors.red,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      'Delete Account',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.red,
                      ),
                    ),
                    subtitle: Text(
                      'Permanently delete your account and all associated data. This cannot be undone.',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: Colors.red,
                      size: 14,
                    ),
                    onTap: () =>
                        AccountDeletionService.showDeleteAccountFlow(context),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0F1E),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0A0F1E), Color(0xFF0D1824)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _header(context, 'Help & Support'),
              const SizedBox(height: 20),
              _card(
                children: [
                  _infoTile(
                    Icons.event_available_rounded,
                    'Booking an event',
                    'Use Book Event, submit details, then wait for an admin quote.',
                  ),
                  _infoTile(
                    Icons.notifications_rounded,
                    'Van alerts',
                    'Turn on notifications to know when a driver is coming to your street.',
                  ),
                  _infoTile(
                    Icons.email_rounded,
                    'Contact support',
                    'Email Whippybois@gmail.com if you need help with an order.',
                    showDivider: false,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _header(BuildContext context, String title) {
  return Row(
    children: [
      Container(
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded,
              color: AppColors.textPrimary),
        ),
      ),
      const SizedBox(width: 16),
      Text(
        title,
        style: GoogleFonts.poppins(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
    ],
  );
}

Widget _card({required List<Widget> children}) {
  return Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(children: children),
  );
}

Widget _infoTile(
  IconData icon,
  String title,
  String subtitle, {
  bool showDivider = true,
}) {
  return Column(
    children: [
      ListTile(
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
      ),
      if (showDivider) const Divider(color: AppColors.border, height: 1),
    ],
  );
}
