import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:whippy_bois/utlis/app_theme.dart';

/// A full-screen, user-facing Prominent Disclosure for location access.
///
/// This screen is shown BEFORE any Android location permission dialog is
/// presented. It explains in plain language:
///   - Why location is accessed
///   - How the data is used
///   - Whether it is shared (and with whom)
///
/// The user must explicitly Accept or Decline before the app proceeds.
class ProminentDisclosureScreen extends StatelessWidget {
  /// Called when the user taps Accept.
  final VoidCallback? onAccept;

  /// Called when the user taps Decline.
  final VoidCallback? onDecline;

  /// Optional role-specific note (customer vs driver).
  final String? roleNote;

  const ProminentDisclosureScreen({
    super.key,
    this.onAccept,
    this.onDecline,
    this.roleNote,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.card,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0A0F1E), Color(0xFF0D1824)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Header ───────────────────────────────────────────
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Icon(
                          Icons.location_on_rounded,
                          color: AppColors.accent,
                          size: 24,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Location Access',
                            style: GoogleFonts.poppins(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Privacy & Location Disclosure',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // ── What this screen is ──────────────────────────────
                Text(
                  'Whippy Bois uses your device\'s precise location (GPS) to detect your current street, show nearby vans and send route and proximity notifications, including while the app is in the background. We also ask for notification permission so these alerts can reach you. Please read this carefully.',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: AppColors.textMuted,
                    height: 1.5,
                  ),
                ),
                if (roleNote != null && roleNote!.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.accent.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: AppColors.accent,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            roleNote!,
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textPrimary,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 24),

                // ── Section 1: Why ───────────────────────────────────
                Text(
                  '1. Why we access your location',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                _DisclosureRow(
                  icon: Icons.my_location_rounded,
                  title: 'Driver proximity alerts',
                  body:
                      'Your customer app uses GPS so we can notify you the moment a driver is within 100 metres of you (e.g. "Driver is right outside!").',
                ),
                _DisclosureRow(
                  icon: Icons.location_history_rounded,
                  title: 'Your booked event location',
                  body:
                      'When you book an event, your chosen pickup/drop-off location is captured so the driver can find you.',
                ),
                _DisclosureRow(
                  icon: Icons.add_location_rounded,
                  title: 'Driver app live tracking',
                  body:
                      'For drivers, using location lets the customer know your live position and send proximity alerts. Your exact location is only shared with customers while you are online — including when the app is in the background.',
                ),
                _DisclosureRow(
                  icon: Icons.nightlight_round,
                  title: 'Background location',
                  body:
                      'When needed, location is used while the app is minimized or closed so your current street stays updated and nearby-van or route alerts still work. For drivers, background tracking runs only while online and stops when the driver goes offline.',
                ),
                _DisclosureRow(
                  icon: Icons.notifications_active_rounded,
                  title: 'Background alerts & notifications',
                  body:
                      'We request notification permission so nearby-van alerts, route updates, booking updates and driver messages can appear even when the app is in the background. You can turn notifications off at any time in your device Settings.',
                ),
                const SizedBox(height: 24),

                // ── Section 2: How ───────────────────────────────────
                Text(
                  '2. How your location data is used',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                _DisclosureRow(
                  icon: Icons.map_rounded,
                  title: 'Where it is stored',
                  body:
                      'Your location is temporarily sent to Firebase Firestore, where it is stored for the duration of the app session. It is never kept after you stop using the feature.',
                ),
                _DisclosureRow(
                  icon: Icons.timer_rounded,
                  title: 'How long it is retained',
                  body:
                      'Live location points are refreshed periodically (every 10 seconds on the customer home screen, every 1 minute in the driver tracking service). Only the most recent point is kept.',
                ),
                _DisclosureRow(
                  icon: Icons.lock_rounded,
                  title: 'App access',
                  body:
                      'Location is accessed only by the app itself, using the official geolocator package. No external analytics, advertising, or tracking SDKs are used.',
                ),
                const SizedBox(height: 24),

                // ── Section 3: Sharing ───────────────────────────────
                Text(
                  '3. Is your location shared?',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                _DisclosureRow(
                  icon: Icons.people_alt_rounded,
                  title: 'With whom',
                  body:
                      'Only with drivers who are currently online and within your service area, and only to deliver proximity alerts. Your location is never shared with any third parties.',
                ),
                _DisclosureRow(
                  icon: Icons.sell_rounded,
                  title: 'Sold or rented',
                  body:
                      'No. Your location data is never sold, rented, or transferred to any advertiser or data broker.',
                ),
                _DisclosureRow(
                  icon: Icons.security_rounded,
                  title: 'Security',
                  body:
                      'Location data is stored in Firebase Firestore with the security rules configured by the app. You can revoke access at any time in your device Settings > Privacy.',
                ),
                const SizedBox(height: 32),

                // ── Decision buttons ─────────────────────────────────
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: onAccept,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 54),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Text(
                      'Accept — Share my location',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: onDecline,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.accent,
                  ),
                  child: Text(
                    'Decline — Use the app without location',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Tapping "Decline" disables location features only. You can enable them later in Settings > Privacy.',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A single bullet-style disclosure row.
class _DisclosureRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _DisclosureRow({
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Icon(icon, color: AppColors.accent, size: 16),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          body,
          style: GoogleFonts.poppins(
            fontSize: 12,
            color: AppColors.textMuted,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}
