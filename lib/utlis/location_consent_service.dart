import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:whippy_bois/utlis/prominent_disclosure.dart';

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

  // Bumping this key forces the prominent disclosure to be shown again on
  // devices that accepted an older version of the disclosure. This matters
  // because Google Play reviewers may already have OS location permission
  // granted from a previous build.
  static const String _key = 'location_consent_state_v2';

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
  /// The prominent disclosure is always shown BEFORE the Android location
  /// permission dialog. It is also shown when the OS permission is already
  /// granted but the user has not accepted this consent version, because Play
  /// requires an in-app disclosure before the app uses location data.
  ///
  /// Returns true only when the user accepted AND the Android location
  /// permission is granted.
  Future<bool> ensureLocationPermission({
    required BuildContext context,
    String? roleNote,
  }) async {
    // Check the REAL Android permission state, not just our stored flag.
    final osPermission = await Geolocator.checkPermission();
    final osGranted =
        osPermission == LocationPermission.whileInUse ||
        osPermission == LocationPermission.always;

    // If the prominent disclosure has not been shown for this consent
    // version, show it now — EVEN IF the OS permission is already granted.
    // A device can retain a granted OS permission across app updates, and
    // skipping the disclosure in that case was the cause of the
    // "Inadequate Prominent Disclosure" rejection.
    if (_state == ConsentResult.notAsked) {
      if (!context.mounted) return false;
      final shouldProceed = await _showLocationPermissionDialog(
        context,
        roleNote: roleNote,
      );
      await setConsent(
        shouldProceed ? ConsentResult.granted : ConsentResult.declined,
      );
      if (!shouldProceed) return false;
      if (osGranted) return true;
      return _requestAndroidPermission();
    }

    // OS already grants location and the disclosure was accepted.
    if (osGranted) return _state == ConsentResult.granted;

    // OS permission was permanently denied — the system dialog will not show.
    if (osPermission == LocationPermission.deniedForever) return false;

    // User already declined in-app and OS has no permission — don't nag.
    if (_state == ConsentResult.declined) return false;

    // Disclosure already accepted, but the OS still needs the permission.
    // Show the disclosure once more immediately before the system dialog so
    // the disclosure and the permission request are back-to-back.
    if (!context.mounted) return false;
    final shouldProceed = await _showLocationPermissionDialog(
      context,
      roleNote: roleNote,
    );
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

  /// Request the raw location permission. Call only after the user has
  /// accepted the prominent disclosure.
  ///
  /// On Android 10+ the foreground permission is granted first; a second
  /// request asks for background ("Allow all the time") access so tracking can
  /// continue while the app is minimized. If the user declines background
  /// access the app keeps working with foreground fallback.
  static Future<bool> _requestAndroidPermission() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.whileInUse &&
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android) {
      try {
        final upgraded = await Geolocator.requestPermission();
        if (upgraded == LocationPermission.always ||
            upgraded == LocationPermission.whileInUse) {
          permission = upgraded;
        }
      } catch (e) {
        debugPrint('Background location permission request error: $e');
      }
    }
    if (permission == LocationPermission.deniedForever) return false;
    return permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always;
  }

  /// After sign-in (or registration), request notification permission.
  /// On Android 13+ this shows the POST_NOTIFICATIONS system prompt so
  /// background FCM alerts and foreground-service notifications can appear
  /// in the notification tray. Returns true when notifications are allowed.
  Future<bool> requestNotificationPermission() async {
    try {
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
      return settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;
    } catch (e) {
      debugPrint('Notification permission request error: $e');
      return false;
    }
  }

  /// Show the full-screen prominent disclosure BEFORE the Android permission
  /// dialog. Returns true if the user tapped Accept.
  Future<bool> _showLocationPermissionDialog(
    BuildContext context, {
    String? roleNote,
  }) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (routeContext) => ProminentDisclosureScreen(
          roleNote: roleNote,
          onAccept: () => Navigator.of(routeContext).pop(true),
          onDecline: () => Navigator.of(routeContext).pop(false),
        ),
      ),
    );
    return result ?? false;
  }
}
