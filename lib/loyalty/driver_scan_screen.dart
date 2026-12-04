import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:whippy_bois/loyalty/loyalty_models.dart';
import 'package:whippy_bois/loyalty/loyalty_service.dart';
import 'package:whippy_bois/loyalty/loyalty_widgets.dart';
import 'package:whippy_bois/utlis/app_theme.dart';

class DriverScanScreen extends StatefulWidget {
  final bool active;

  const DriverScanScreen({super.key, this.active = true});

  @override
  State<DriverScanScreen> createState() => _DriverScanScreenState();
}

class _DriverScanScreenState extends State<DriverScanScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: const [BarcodeFormat.qrCode],
    facing: CameraFacing.back,
  );
  final TextEditingController _manualController = TextEditingController();

  int _mode = 0;
  bool _processing = false;
  bool _torchOn = false;
  DateTime _lastDetection = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void dispose() {
    _controller.dispose();
    _manualController.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (!widget.active || _processing) return;
    final now = DateTime.now();
    if (now.difference(_lastDetection).inSeconds < 3) return;
    final raw = capture.barcodes.firstOrNull?.rawValue;
    if (raw == null || raw.trim().isEmpty) return;
    _lastDetection = now;
    await _handleCode(raw.trim());
  }

  Future<void> _handleCode(String raw) async {
    if (_processing) return;
    setState(() => _processing = true);
    String? customerId;
    ScanOutcome outcome;
    var canClaimReward = false;

    if (_mode == 0) {
      customerId = LoyaltyService.payloadValue(raw, 'WHIPPY|C|');
      outcome = await LoyaltyService.scanCustomerQr(raw);
      if (outcome.isSuccess && customerId != null) {
        canClaimReward = await LoyaltyService.hasReadyReward(customerId);
      }
    } else {
      outcome = await LoyaltyService.scanVoucherQr(raw);
    }

    if (!mounted) return;
    _showOutcome(outcome, customerId: canClaimReward ? customerId : null);
  }

  Future<void> _submitManual() async {
    final input = _manualController.text.trim();
    if (input.isEmpty) return;
    final raw = input.startsWith('WHIPPY|')
        ? input
        : _mode == 0
        ? LoyaltyService.customerQrPayload(input)
        : LoyaltyService.voucherQrPayload(input);
    _manualController.clear();
    FocusScope.of(context).unfocus();
    await _handleCode(raw);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Scan & Serve',
                          style: GoogleFonts.poppins(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'One quick scan, everything updated',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  loyaltyChip('DRIVER MODE', color: LoyaltyTheme.mint),
                ],
              ),
              const SizedBox(height: 20),
              _modeSelector(),
              const SizedBox(height: 16),
              widget.active ? _cameraFrame() : _cameraPlaceholder(),
              const SizedBox(height: 14),
              _manualEntry(),
              const SizedBox(height: 24),
              loyaltySectionTitle('Recent activity'),
              _recentActivity(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _modeSelector() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          _modeButton(0, Icons.loyalty_rounded, 'Loyalty visit'),
          _modeButton(1, Icons.confirmation_number_rounded, 'Voucher'),
        ],
      ),
    );
  }

  Widget _modeButton(int index, IconData icon, String label) {
    final selected = _mode == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _mode = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            gradient: selected ? LoyaltyTheme.goldGradient : null,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? Colors.black : AppColors.textMuted,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.black : AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cameraPlaceholder() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Container(
        height: 290,
        color: AppColors.card,
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.qr_code_scanner_rounded,
              size: 40,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: 10),
            Text(
              'Camera paused',
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cameraFrame() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Container(
        height: 290,
        color: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            MobileScanner(
              controller: _controller,
              onDetect: _onDetect,
              errorBuilder: (context, error) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.camera_alt_outlined,
                        color: AppColors.textMuted,
                        size: 36,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Camera unavailable',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Use manual entry below instead.',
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
            Container(
              margin: const EdgeInsets.all(44),
              decoration: BoxDecoration(
                border: Border.all(
                  color: LoyaltyTheme.gold.withValues(alpha: 0.8),
                  width: 1.5,
                ),
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            Positioned(
              bottom: 16,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      _mode == 0
                          ? 'Scan customer loyalty card'
                          : 'Scan customer voucher QR',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 14,
              right: 14,
              child: _cameraButton(
                icon: _torchOn
                    ? Icons.flash_off_rounded
                    : Icons.flash_on_rounded,
                onTap: () async {
                  await _controller.toggleTorch();
                  if (mounted) setState(() => _torchOn = !_torchOn);
                },
              ),
            ),
            Positioned(
              top: 14,
              left: 14,
              child: _cameraButton(
                icon: Icons.cameraswitch_rounded,
                onTap: () => _controller.switchCamera(),
              ),
            ),
            if (_processing)
              Container(
                color: Colors.black.withValues(alpha: 0.55),
                child: const Center(
                  child: CircularProgressIndicator(color: LoyaltyTheme.gold),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _cameraButton({required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.55),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: 18),
      ),
    );
  }

  Widget _manualEntry() {
    return loyaltyPanel(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Enter code manually',
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _manualController,
                  onSubmitted: (_) => _submitManual(),
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    hintText: _mode == 0 ? 'Customer ID' : 'Voucher code',
                    prefixIcon: Icon(
                      Icons.keyboard_rounded,
                      size: 18,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                decoration: BoxDecoration(
                  gradient: LoyaltyTheme.goldGradient,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: IconButton(
                  onPressed: _submitManual,
                  icon: const Icon(
                    Icons.arrow_forward_rounded,
                    color: Colors.black,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _recentActivity() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return StreamBuilder<List<LoyaltyActivity>>(
      stream: LoyaltyService.activityStream(),
      builder: (context, snap) {
        final list = (snap.data ?? const <LoyaltyActivity>[])
            .where((item) => item.driverId == uid)
            .take(6)
            .toList();
        if (list.isEmpty) {
          return loyaltyEmpty(
            icon: Icons.history_rounded,
            title: 'Nothing scanned yet',
            message: 'Your latest scans will show up here.',
          );
        }
        return Column(
          children: [
            for (final item in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: loyaltyPanel(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: item.type == 'voucher_used'
                              ? LoyaltyTheme.gold.withValues(alpha: 0.14)
                              : LoyaltyTheme.mint.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          item.type == 'voucher_used'
                              ? Icons.local_offer_rounded
                              : Icons.check_rounded,
                          size: 16,
                          color: item.type == 'voucher_used'
                              ? LoyaltyTheme.gold
                              : LoyaltyTheme.mint,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              item.detail,
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (item.createdAt != null)
                        Text(
                          clockOf(item.createdAt!),
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            color: AppColors.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  void _showOutcome(ScanOutcome outcome, {String? customerId}) {
    final color = outcome.isSuccess
        ? LoyaltyTheme.mint
        : outcome.status == ScanStatus.duplicate
        ? LoyaltyTheme.gold
        : LoyaltyTheme.rose;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => PopScope<void>(
        canPop: true,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop && mounted) setState(() => _processing = false);
        },
        child: AlertDialog(
          backgroundColor: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  outcome.isSuccess ? Icons.check_rounded : Icons.info_rounded,
                  color: color,
                  size: 30,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                outcome.title,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                outcome.message,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
              ),
              if (outcome.unlockedReward) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: LoyaltyTheme.gold.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.card_giftcard_rounded,
                        color: LoyaltyTheme.gold,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Reward: ${outcome.rewardName}',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: LoyaltyTheme.gold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          actions: [
            if (customerId != null)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final claimed = await LoyaltyService.markRewardClaimed(
                      customerId,
                    );
                    if (dialogContext.mounted) Navigator.pop(dialogContext);
                    if (mounted) {
                      _snack(
                        claimed
                            ? 'Free product marked as given'
                            : 'No pending reward found',
                      );
                    }
                  },
                  icon: const Icon(Icons.card_giftcard_rounded, size: 16),
                  label: const Text('Mark free product given'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: LoyaltyTheme.gold,
                    side: BorderSide(
                      color: LoyaltyTheme.gold.withValues(alpha: 0.5),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            Center(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LoyaltyTheme.goldGradient,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      'Done',
                      style: GoogleFonts.poppins(
                        color: Colors.black,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.poppins(fontSize: 12)),
        backgroundColor: AppColors.card2,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
