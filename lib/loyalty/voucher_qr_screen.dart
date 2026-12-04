import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:whippy_bois/loyalty/loyalty_models.dart';
import 'package:whippy_bois/loyalty/loyalty_service.dart';
import 'package:whippy_bois/loyalty/loyalty_widgets.dart';
import 'package:whippy_bois/utlis/app_theme.dart';

/// Opens the QR for a single voucher. Used when a customer taps a promo/voucher
/// notification so they land straight on the code the driver needs to scan.
class VoucherQrScreen extends StatelessWidget {
  final String code;

  const VoucherQrScreen({super.key, required this.code});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final normalized = code.trim().toUpperCase();

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
        title: Text(
          'Your voucher',
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      body: SafeArea(
        child: uid.isEmpty
            ? loyaltyLoading()
            : StreamBuilder<List<IssuedVoucher>>(
                stream: LoyaltyService.issuedVouchersStream(uid),
                builder: (context, snap) {
                  if (!snap.hasData &&
                      snap.connectionState == ConnectionState.waiting) {
                    return loyaltyLoading();
                  }
                  final vouchers = snap.data ?? const <IssuedVoucher>[];
                  IssuedVoucher? voucher;
                  for (final item in vouchers) {
                    if (item.code == normalized) {
                      voucher = item;
                      break;
                    }
                  }
                  if (voucher == null) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: loyaltyEmpty(
                          icon: Icons.confirmation_number_outlined,
                          title: 'Voucher not found',
                          message:
                              'We could not find this offer on your account. Pull down on Rewards to refresh.',
                        ),
                      ),
                    );
                  }
                  return _buildVoucher(context, voucher);
                },
              ),
      ),
    );
  }

  Widget _buildVoucher(BuildContext context, IssuedVoucher voucher) {
    final active = voucher.isActive;
    final statusColor = voucher.isUsed
        ? LoyaltyTheme.mint
        : active
        ? LoyaltyTheme.gold
        : AppColors.textMuted;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      child: Column(
        children: [
          Text(
            voucher.title,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${voucher.valueLabel} · show this to the driver',
            style: GoogleFonts.poppins(fontSize: 12, color: LoyaltyTheme.gold),
          ),
          const SizedBox(height: 22),
          if (active)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: QrImageView(
                data: LoyaltyService.voucherQrPayload(voucher.code),
                size: 240,
                backgroundColor: Colors.white,
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(30),
              decoration: BoxDecoration(
                color: AppColors.card2,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                Icons.block_rounded,
                size: 64,
                color: AppColors.textMuted,
              ),
            ),
          const SizedBox(height: 18),
          Text(
            voucher.code,
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: 2,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          loyaltyChip(voucher.statusLabel, color: statusColor),
          const SizedBox(height: 14),
          Text(
            voucher.expiresAt == null
                ? 'No expiry'
                : 'Expires ${shortDateOf(voucher.expiresAt!)}',
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: AppColors.textMuted,
            ),
          ),
          if (voucher.description.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              voucher.description,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
