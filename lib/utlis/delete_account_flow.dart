import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:whippy_bois/auth/role_login.dart';
import 'package:whippy_bois/utlis/account_deletion.dart';
import 'package:whippy_bois/utlis/app_theme.dart';

/// Runs account deletion. Customers use the App Review–ready password flow;
/// drivers use confirm + optional reauth via [AccountDeletionService].
Future<void> showDeleteAccountFlow(
  BuildContext context, {
  required String role,
  required LoginRole loginRole,
}) async {
  if (role == 'customer') {
    await AccountDeletionService.showDeleteAccountFlow(context);
    return;
  }

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.card,
      title: Text(
        'Delete account?',
        style: GoogleFonts.poppins(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
      content: Text(
        'This permanently deletes your Whippy Bois driver account and data. '
        'This cannot be undone.',
        style: GoogleFonts.poppins(
          color: AppColors.textMuted,
          fontSize: 13,
          height: 1.4,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(
            'Cancel',
            style: GoogleFonts.poppins(color: AppColors.textMuted),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(
            'Delete',
            style: GoogleFonts.poppins(
              color: Colors.red,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );

  if (confirmed != true || !context.mounted) return;

  final typed = await showDialog<String>(
    context: context,
    builder: (ctx) {
      final controller = TextEditingController();
      return AlertDialog(
        backgroundColor: AppColors.card,
        title: Text(
          'Confirm deletion',
          style: GoogleFonts.poppins(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Type DELETE to permanently remove your account.',
              style: GoogleFonts.poppins(
                color: AppColors.textMuted,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              style: GoogleFonts.poppins(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'DELETE',
                hintStyle: GoogleFonts.poppins(color: AppColors.textMuted),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Colors.red),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: GoogleFonts.poppins(color: AppColors.textMuted),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: Text(
              'Continue',
              style: GoogleFonts.poppins(
                color: Colors.red,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      );
    },
  );

  if (typed == null || !context.mounted) return;
  if (typed.toUpperCase() != 'DELETE') {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Type DELETE exactly to confirm.',
          style: GoogleFonts.poppins(),
        ),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
      ),
    );
    return;
  }

  await _runDriverDeletion(context, loginRole: loginRole);
}

Future<void> _runDriverDeletion(
  BuildContext context, {
  required LoginRole loginRole,
  String? password,
}) async {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => const Center(
      child: CircularProgressIndicator(color: AppColors.accent),
    ),
  );

  try {
    await AccountDeletionService.deleteCurrentAccount(
      role: 'driver',
      passwordForReauth: password,
    );
    if (!context.mounted) return;
    Navigator.of(context, rootNavigator: true).pop();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => RoleLoginScreen(initialRole: loginRole),
      ),
      (_) => false,
    );
  } on FirebaseAuthException catch (e) {
    if (!context.mounted) return;
    Navigator.of(context, rootNavigator: true).pop();

    if (e.code == 'requires-recent-login') {
      final pwd = await _askPassword(context);
      if (pwd == null || !context.mounted) return;
      await _runDriverDeletion(context, loginRole: loginRole, password: pwd);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          e.message ?? 'Could not delete account. Please try again.',
          style: GoogleFonts.poppins(),
        ),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
      ),
    );
  } catch (_) {
    if (!context.mounted) return;
    Navigator.of(context, rootNavigator: true).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Could not delete account. Please try again.',
          style: GoogleFonts.poppins(),
        ),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

Future<String?> _askPassword(BuildContext context) async {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.card,
      title: Text(
        'Confirm your password',
        style: GoogleFonts.poppins(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'For security, enter your password to finish deleting your account.',
            style: GoogleFonts.poppins(
              color: AppColors.textMuted,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            obscureText: true,
            autofocus: true,
            style: GoogleFonts.poppins(color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: 'Password',
              hintStyle: GoogleFonts.poppins(color: AppColors.textMuted),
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
          onPressed: () => Navigator.pop(ctx),
          child: Text(
            'Cancel',
            style: GoogleFonts.poppins(color: AppColors.textMuted),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, controller.text),
          child: Text(
            'Delete account',
            style: GoogleFonts.poppins(
              color: Colors.red,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}
