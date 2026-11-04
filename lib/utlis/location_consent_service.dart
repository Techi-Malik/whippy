import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

/// The possible outcomes of the location consent flow.
enum ConsentResult { granted, declined, notAsked }

/// Manages the user's consent to location access.
///
/// Location is used ONLY for:
///   - showing the user's current position on the route map, and
///   - sending proximity alerts (e.g. driver is nearby).
///
/// Location is stored temporarily in Firebase Firestore (the `drivers`
/// collection) so online drivers/customers can see each other's recent
/// position for proximity alerts. It is never sold, rented, or shared with
/// any third party, advertiser, or data broker. No analytics/advertising SDKs
/// access location — only the official `geolocator` package and Firebase.
class LocationConsentService {
  static final LocationConsentService _instance =
      LocationConsentService._internal();
  factory LocationConsentService() => _instance;
  LocationConsentService._internal();

  static const String _key = 'location_consent_state';

  /// True once the user has explicitly accepted location access.
  bool get isGrantEnabled => _state == ConsentResult.granted;

  /// True once the user has explicitly declined location access.
  bool get isDeclined => _state == ConsentResult.declined;

  /// Whether a consent decision has been recorded (granted or declined).
  bool get hasDecision =>
      _state == ConsentResult.granted || _state == ConsentResult.declined;

  ConsentResult _state = ConsentResult.notAsked;

  /// Load the persisted consent from disk.
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == 'granted') {
      _state = ConsentResult.granted;
    } else if (raw == 'declined') {
      _state = ConsentResult.declined;
    } else {
      _state = ConsentResult.notAsked;
    }
  }

  /// Persist a user's consent decision to disk.
  Future<void> setConsent(ConsentResult result) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      result == ConsentResult.granted ? 'granted' : 'declined',
    );
    _state = result;
  }

  /// Single entry point for location consent + Android permission.
  ///
  /// The prominent disclosure dialog is always shown BEFORE the Android
  /// location permission dialog, and only when the user has not already
  /// decided. Returns true only when the user accepted AND the Android
  /// location permission is granted.
  Future<bool> ensureLocationPermission({
    required BuildContext context,
    String? roleNote,
  }) async {
    // Already declined — never ask again.
    if (_state == ConsentResult.declined) return false;

    // Already granted — just check/request the Android permission.
    if (_state == ConsentResult.granted) {
      return await _requestAndroidPermission();
    }

    // No decision yet: show the disclosure first, then the Android dialog.
    final shouldProceed =
        await _showLocationPermissionDialog(context, roleNote: roleNote);
    if (!shouldProceed) {
      await setConsent(ConsentResult.declined);
      return false;
    }

    await setConsent(ConsentResult.granted);
    return await _requestAndroidPermission();
  }

  /// Backwards-compatible wrapper used after sign-in.
  /// Shows the disclosure (if undecided) then the Android permission dialog.
  Future<bool> requestPermissionsWithDisclosure({
    required BuildContext context,
    String? roleNote,
  }) async {
    return ensureLocationPermission(context: context, roleNote: roleNote);
  }

  /// Request the raw Android location permission. Call only after the user has
  /// accepted the prominent disclosure.
  static Future<bool> _requestAndroidPermission() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) return false;
    return permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always;
  }

  /// After sign-in, request notification permission.
  /// This is called after the user has granted location consent.
  Future<void> requestNotificationPermission() async {
    final messaging = FirebaseMessaging.instance;
    final settings = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
      announcement: false,
      carPlay: false,
      criticalAlert: false,
    );
    debugPrint('FCM permission: ${settings.authorizationStatus}');

    await messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    // Give iOS a moment to finish APNs registration after Allow.
    await Future<void>.delayed(const Duration(seconds: 1));
  }

  /// Show the premium-looking location permission disclosure dialog.
  /// Returns true if the user tapped Continue (wants to proceed).
  Future<bool> _showLocationPermissionDialog(
    BuildContext context, {
    String? roleNote,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          backgroundColor: const Color(0xFF0A0F1E),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          titleTextStyle: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
          contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          contentTextStyle: GoogleFonts.poppins(
            fontSize: 14,
            color: Colors.white70,
            height: 1.6,
          ),
          actionsPadding: const EdgeInsets.only(bottom: 20, right: 20, left: 20),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            // Decline / skip — disables location features only.
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              style: TextButton.styleFrom(
                foregroundColor: Colors.white54,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: Colors.white24),
                ),
                textStyle: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: const Text('Skip / Decline'),
            ),
            const SizedBox(width: 12),
            // Continue — accepts disclosure, then opens Android permission dialog.
            ElevatedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF97316),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 4,
                shadowColor: const Color(0xFFF97316).withOpacity(0.45),
                textStyle: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: const Text('Continue'),
            ),
          ],
          content: Container(
            constraints: const BoxConstraints(
              maxWidth: 400,
              minWidth: 300,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF97316).withOpacity(0.15),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: Icon(
                          Icons.my_location_rounded,
                          color: const Color(0xFFF97316),
                          size: 26,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Location Permission Required',
                            style: GoogleFonts.poppins(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Read before granting access',
                            style: GoogleFonts.poppins(
                              fontSize: 12.5,
                              color: Colors.white60,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  'Whippy Bois uses your device location to show your current position on the route map and to send proximity alerts.',
                  style: GoogleFonts.poppins(
                    fontSize: 14.5,
                    color: Colors.white70,
                    height: 1.7,
                  ),
                ),
                if (roleNote != null && roleNote.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF97316).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFF97316).withOpacity(0.35),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          color: Color(0xFFF97316),
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            roleNote,
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: Colors.white,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                _infoRow(
                  'Stored in:',
                  'Firebase Firestore, temporarily for the duration of the session. Never given to any third party.',
                ),
                _infoRow(
                  'Shared with:',
                  'Only with online drivers/customers for proximity alerts. Never sold or rented.',
                ),
                _infoRow(
                  'No third parties:',
                  'No analytics, advertising, or tracking SDK accesses your location.',
                ),
              ],
            ),
          ),
        );
      },
    ) ?? false;

    return result;
  }

  Widget _infoRow(String label, String body) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label ',
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: const Color(0xFFF97316),
            ),
          ),
          Expanded(
            child: Text(
              body,
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: Colors.white70,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
