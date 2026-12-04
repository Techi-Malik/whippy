import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:whippy_bois/utlis/app_theme.dart';

class LoyaltyTheme {
  static const Color gold = Color(0xFFE9B872);
  static const Color goldDeep = Color(0xFFB87A32);
  static const Color mint = Color(0xFF5FD3A6);
  static const Color rose = Color(0xFFF0828C);

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFF1B2233), Color(0xFF101726)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient goldGradient = LinearGradient(
    colors: [gold, goldDeep],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

Widget loyaltyPanel({
  required Widget child,
  EdgeInsetsGeometry padding = const EdgeInsets.all(18),
  Color? color,
  Border? border,
}) {
  return Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: color ?? AppColors.card,
      border: border ?? Border.all(color: AppColors.border),
      borderRadius: BorderRadius.circular(20),
    ),
    child: child,
  );
}

Widget loyaltySectionTitle(
  String title, {
  String? trailing,
  VoidCallback? onTap,
}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: const BoxDecoration(
            gradient: LoyaltyTheme.goldGradient,
            borderRadius: BorderRadius.all(Radius.circular(4)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        if (trailing != null && onTap != null)
          GestureDetector(
            onTap: onTap,
            child: Text(
              trailing,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: LoyaltyTheme.gold,
              ),
            ),
          ),
      ],
    ),
  );
}

Widget loyaltyChip(
  String label, {
  Color color = LoyaltyTheme.gold,
  bool filled = false,
}) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: filled ? color : color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: color.withValues(alpha: 0.35)),
    ),
    child: Text(
      label,
      style: GoogleFonts.poppins(
        fontSize: 10,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.4,
        color: filled ? Colors.black : color,
      ),
    ),
  );
}

Widget loyaltyEmpty({
  required IconData icon,
  required String title,
  required String message,
}) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 20),
    decoration: BoxDecoration(
      color: AppColors.card.withValues(alpha: 0.6),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.card2,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppColors.textMuted, size: 24),
        ),
        const SizedBox(height: 12),
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          message,
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(fontSize: 12, color: AppColors.textMuted),
        ),
      ],
    ),
  );
}

Widget loyaltyLoading() =>
    const Center(child: CircularProgressIndicator(color: LoyaltyTheme.gold));
