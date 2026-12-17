import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:whippy_bois/auth/role_login.dart';
import 'package:whippy_bois/utlis/app_theme.dart';
import 'package:whippy_bois/utlis/customer_location_processor.dart';
import 'package:whippy_bois/utlis/customer_push_service.dart';
import 'package:whippy_bois/utlis/customer_street_tracker.dart';
import 'package:whippy_bois/utlis/fcm_bootstrap.dart';

/// Permanent account deletion for App Store Guideline 5.1.1(v).
class AccountDeletionService {
  AccountDeletionService._();

  static final _auth = FirebaseAuth.instance;
  static final _db = FirebaseFirestore.instance;
  static final _storage = FirebaseStorage.instance;

  /// Customer: confirm → password reauth → delete data + Auth user.
  static Future<bool> showDeleteAccountFlow(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.card,
        title: Text(
          'Delete Account',
          style: GoogleFonts.poppins(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          'This permanently deletes your account and associated data. '
          'This cannot be undone.',
          style: GoogleFonts.poppins(color: AppColors.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.poppins(color: AppColors.textMuted),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Continue',
              style: GoogleFonts.poppins(
                color: Colors.redAccent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return false;

    final password = await _promptPassword(context);
    if (password == null || password.isEmpty || !context.mounted) return false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(color: AppColors.accent),
      ),
    );

    try {
      await deleteCustomerAccount(password: password);
      if (!context.mounted) return true;
      Navigator.of(context, rootNavigator: true).pop(); // loading
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) =>
              const RoleLoginScreen(initialRole: LoginRole.customer),
        ),
        (_) => false,
      );
      return true;
    } on FirebaseAuthException catch (e) {
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        _showError(
          context,
          e.code == 'wrong-password' || e.code == 'invalid-credential'
              ? 'Incorrect password. Please try again.'
              : e.message ?? 'Could not delete account.',
        );
      }
      return false;
    } catch (e) {
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        _showError(context, 'Could not delete account: $e');
      }
      return false;
    }
  }

  /// Reauthenticates, removes Firestore/Storage/FCM data, then deletes Auth user.
  static Future<void> deleteCustomerAccount({required String password}) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) {
      throw StateError('No signed-in customer account found.');
    }

    final uid = user.uid;
    final credential = EmailAuthProvider.credential(
      email: user.email!,
      password: password,
    );
    await user.reauthenticateWithCredential(credential);

    try {
      await CustomerStreetTracker().stopTracking();
      await CustomerLocationProcessor.clearSnapshot();
    } catch (e) {
      debugPrint('Customer tracking stop during deletion error: $e');
    }

    try {
      final customerSnap = await _db.collection('customers').doc(uid).get();
      final customerData = customerSnap.data() ?? {};

      await _unsubscribeFromTopics(customerData);
      await _deleteQueryDocs(
        _db.collection('eventBookings').where('userId', isEqualTo: uid),
      );
      await _deleteQueryDocs(
        _db.collection('route_responses').where('customerId', isEqualTo: uid),
      );
      await _deleteQueryDocs(
        _db.collection('notifications').where('userId', isEqualTo: uid),
      );
      await _deleteQueryDocs(
        _db.collection('notifications').where('customerId', isEqualTo: uid),
      );
      await _deleteQueryDocs(
        _db.collection('customer_requests').where('customerId', isEqualTo: uid),
      );
      await _deleteQueryDocs(
        _db.collection('customer_requests').where('userId', isEqualTo: uid),
      );

      final bookings = await _db
          .collection('users')
          .doc(uid)
          .collection('bookings')
          .get();
      await _commitDeletes(bookings.docs.map((d) => d.reference));

      try {
        await _storage.ref('profile_images/$uid/avatar.jpg').delete();
      } catch (_) {}

      try {
        await _db.collection('customers').doc(uid).delete();
      } catch (_) {}
      try {
        await _db.collection('users').doc(uid).delete();
      } catch (_) {}

      try {
        await FirebaseMessaging.instance.deleteToken();
      } catch (_) {}
    } catch (_) {
      // Best-effort data cleanup; Auth deletion below is required for App Review.
    }

    await user.delete();
  }

  /// Driver account deletion (Auth + drivers doc + shared data).
  static Future<void> deleteCurrentAccount({
    required String role,
    String? passwordForReauth,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('No signed-in user');
    }
    final uid = user.uid;

    if (passwordForReauth != null &&
        passwordForReauth.isNotEmpty &&
        user.email != null) {
      final cred = EmailAuthProvider.credential(
        email: user.email!,
        password: passwordForReauth,
      );
      await user.reauthenticateWithCredential(cred);
    }

    if (role == 'customer') {
      if (passwordForReauth == null || passwordForReauth.isEmpty) {
        throw FirebaseAuthException(code: 'requires-recent-login');
      }
      await deleteCustomerAccount(password: passwordForReauth);
      return;
    }

    // Driver path
    try {
      final doc = await _db.collection('drivers').doc(uid).get();
      if (doc.exists) {
        final data = doc.data() ?? {};
        final imageUrl = (data['profileImageUrl'] ?? data['imageUrl'] ?? '')
            .toString();
        if (imageUrl.isNotEmpty) {
          try {
            await _storage.refFromURL(imageUrl).delete();
          } catch (e) {
            debugPrint('Storage delete skipped: $e');
          }
        }
        await doc.reference.delete();
      }
    } catch (e) {
      debugPrint('Driver doc delete error: $e');
    }

    await _deleteQueryDocs(
      _db.collection('notifications').where('driverId', isEqualTo: uid),
    );
    await _deleteQueryDocs(
      _db.collection('notifications').where('userId', isEqualTo: uid),
    );

    try {
      await FirebaseMessaging.instance.deleteToken();
    } catch (_) {}

    await user.delete();
  }

  static Future<void> _unsubscribeFromTopics(Map<String, dynamic> data) async {
    final messaging = FirebaseMessaging.instance;
    final area = (data['area'] ?? data['city'] ?? '').toString();
    if (area.trim().isNotEmpty) {
      try {
        await messaging.unsubscribeFromTopic(FcmBootstrap.areaTopic(area));
      } catch (_) {}
    }

    final streetIds = <String>[];
    final rawStreetIds = data['streetIds'];
    if (rawStreetIds is List) {
      for (final id in rawStreetIds) {
        final s = id.toString().trim();
        if (s.isNotEmpty) streetIds.add(s);
      }
    }

    if (streetIds.isNotEmpty) {
      try {
        final token = await messaging.getToken();
        if (token != null) {
          await FirebaseFunctions.instance
              .httpsCallable('unsubscribeFromStreets')
              .call({'token': token, 'streetIds': streetIds});
        }
      } catch (_) {}

      for (final id in streetIds) {
        try {
          await messaging.unsubscribeFromTopic('street_$id');
          await messaging.unsubscribeFromTopic('street_${id}_proximity');
        } catch (_) {}
      }
    }
    await CustomerPushService.clearCustomerTopics();
  }

  static Future<void> _deleteQueryDocs(Query query) async {
    final snap = await query.get();
    await _commitDeletes(snap.docs.map((d) => d.reference));
  }

  static Future<void> _commitDeletes(Iterable<DocumentReference> refs) async {
    final list = refs.toList();
    const chunk = 400;
    for (var i = 0; i < list.length; i += chunk) {
      final batch = _db.batch();
      final end = (i + chunk < list.length) ? i + chunk : list.length;
      for (var j = i; j < end; j++) {
        batch.delete(list[j]);
      }
      await batch.commit();
    }
  }

  static Future<String?> _promptPassword(BuildContext context) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.card,
        title: Text(
          'Confirm with password',
          style: GoogleFonts.poppins(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Enter your password to permanently delete your account.',
              style: GoogleFonts.poppins(
                color: AppColors.textMuted,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              obscureText: true,
              autofocus: true,
              style: GoogleFonts.poppins(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Password',
                hintStyle: GoogleFonts.poppins(color: AppColors.textMuted),
                filled: true,
                fillColor: Colors.black.withValues(alpha: 0.25),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.accent),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: GoogleFonts.poppins(color: AppColors.textMuted),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: Text(
              'Delete Account',
              style: GoogleFonts.poppins(
                color: Colors.redAccent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  static void _showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
