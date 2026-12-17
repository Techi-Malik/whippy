import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:whippy_bois/customer_app/cus_main_screen.dart';
import 'package:whippy_bois/loyalty/loyalty_models.dart';
import 'package:whippy_bois/loyalty/loyalty_service.dart';
import 'package:whippy_bois/loyalty/loyalty_widgets.dart';
import 'package:whippy_bois/utlis/app_theme.dart';

class CustomerRewardsScreen extends StatefulWidget {
  const CustomerRewardsScreen({super.key});

  @override
  State<CustomerRewardsScreen> createState() => _CustomerRewardsScreenState();
}

class _CustomerRewardsScreenState extends State<CustomerRewardsScreen> {
  int _voucherFilter = 0;

  @override
  void initState() {
    super.initState();
    _ensureReferralCode();
  }

  Future<void> _ensureReferralCode() async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (uid.isEmpty) return;
    try {
      await LoyaltyService.ensureReferralCode(uid);
    } catch (_) {
      // Referral code is a nice-to-have; never block the rewards screen.
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (uid.isEmpty) {
      return Scaffold(body: loyaltyLoading());
    }

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: StreamBuilder<LoyaltyConfig>(
          stream: LoyaltyService.configStream(),
          builder: (context, configSnap) {
            final config = configSnap.data ?? const LoyaltyConfig();
            return StreamBuilder<CustomerLoyalty>(
              stream: LoyaltyService.customerLoyaltyStream(uid),
              builder: (context, loyaltySnap) {
                final loyalty =
                    loyaltySnap.data ?? CustomerLoyalty(customerId: uid);
                return StreamBuilder<List<LoyaltyReward>>(
                  stream: LoyaltyService.readyRewardsStream(uid),
                  builder: (context, rewardSnap) {
                    final hasReadyReward =
                        (rewardSnap.data ?? const <LoyaltyReward>[]).isNotEmpty;
                    return CustomScrollView(
                      slivers: [
                        SliverToBoxAdapter(child: _buildHeader(loyalty)),
                        SliverToBoxAdapter(
                          child: _buildLoyaltyCard(
                            loyalty,
                            config,
                            hasReadyReward,
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: _buildReferralSection(loyalty),
                        ),
                        SliverToBoxAdapter(child: _buildVoucherSection(uid)),
                        SliverToBoxAdapter(child: _buildScheduleSection(uid)),
                        const SliverPadding(
                          padding: EdgeInsets.only(bottom: 28),
                        ),
                      ],
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(CustomerLoyalty loyalty) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Rewards',
                  style: GoogleFonts.poppins(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Every visit brings something good',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          loyaltyChip('${loyalty.totalVisits} VISITS'),
        ],
      ),
    );
  }

  Widget _buildLoyaltyCard(
    CustomerLoyalty loyalty,
    LoyaltyConfig config,
    bool hasReadyReward,
  ) {
    final rawRemaining = config.requiredVisits - loyalty.cycleVisits;
    // Admin can lower the threshold below the customer's current cycle count.
    final remaining = rawRemaining > 0 ? rawRemaining : 0;
    // A reward already earned stays claimable even if the program is paused.
    final rewardReady = hasReadyReward;
    final progress = config.requiredVisits == 0
        ? 0.0
        : (loyalty.cycleVisits / config.requiredVisits).clamp(0.0, 1.0);
    final firstName = loyalty.name.split(' ').first;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LoyaltyTheme.cardGradient,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: LoyaltyTheme.gold.withValues(alpha: 0.28)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    gradient: LoyaltyTheme.goldGradient,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.workspace_premium_rounded,
                    color: Colors.black,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'WHIPPY CLUB',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.6,
                          color: LoyaltyTheme.gold,
                        ),
                      ),
                      Text(
                        firstName,
                        style: GoogleFonts.poppins(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                loyaltyChip(
                  rewardReady ? 'READY' : 'MEMBER',
                  color: rewardReady ? LoyaltyTheme.mint : LoyaltyTheme.gold,
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: QrImageView(
                    data: LoyaltyService.customerQrPayload(loyalty.customerId),
                    size: 104,
                    backgroundColor: Colors.white,
                    eyeStyle: const QrEyeStyle(
                      eyeShape: QrEyeShape.square,
                      color: Colors.black,
                    ),
                    dataModuleStyle: const QrDataModuleStyle(
                      dataModuleShape: QrDataModuleShape.square,
                      color: Colors.black,
                    ),
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 74,
                        height: 74,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            CircularProgressIndicator(
                              value: progress,
                              strokeWidth: 7,
                              backgroundColor: AppColors.card2,
                              color: LoyaltyTheme.gold,
                            ),
                            Center(
                              child: Text(
                                '${loyalty.cycleVisits}/${config.requiredVisits}',
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        rewardReady
                            ? '${config.freeProduct} is ready!'
                            : '$remaining more visit${remaining == 1 ? '' : 's'} to ${config.freeProduct}',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Show this code when the driver arrives',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (rewardReady)
              Container(
                margin: const EdgeInsets.only(top: 18),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: LoyaltyTheme.mint.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: LoyaltyTheme.mint.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.card_giftcard_rounded,
                      color: LoyaltyTheme.mint,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Your free ${config.freeProduct} is waiting. Show your card to claim it.',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: LoyaltyTheme.mint,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildReferralSection(CustomerLoyalty loyalty) {
    final code = loyalty.referralCode;
    final hasCode = code.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: loyaltyPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: LoyaltyTheme.mint.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.group_add_rounded,
                    color: LoyaltyTheme.mint,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Refer a friend',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                if (loyalty.referralsCount > 0)
                  loyaltyChip(
                    '${loyalty.referralsCount} REFERRED',
                    color: LoyaltyTheme.mint,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Share your code. When a friend enters it and is served for the '
              'first time, they start with 2 visits and you earn 1 bonus visit.',
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: AppColors.textMuted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.card2,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: LoyaltyTheme.mint.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      hasCode ? code : 'Generating your code…',
                      style: GoogleFonts.poppins(
                        fontSize: hasCode ? 18 : 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: hasCode ? 3 : 0,
                        color: hasCode
                            ? LoyaltyTheme.mint
                            : AppColors.textMuted,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Copy code',
                    onPressed: hasCode
                        ? () async {
                            await Clipboard.setData(ClipboardData(text: code));
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Referral code copied',
                                  style: GoogleFonts.poppins(fontSize: 12),
                                ),
                                backgroundColor: AppColors.card,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        : null,
                    icon: const Icon(
                      Icons.copy_rounded,
                      size: 18,
                      color: LoyaltyTheme.mint,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVoucherSection(String uid) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          loyaltySectionTitle('My vouchers'),
          Row(
            children: [
              for (var i = 0; i < 3; i++)
                Padding(
                  padding: EdgeInsets.only(right: i == 2 ? 0 : 8),
                  child: _filterChip(i, ['All', 'Active', 'Used'][i]),
                ),
            ],
          ),
          const SizedBox(height: 14),
          StreamBuilder<List<IssuedVoucher>>(
            stream: LoyaltyService.issuedVouchersStream(uid),
            builder: (context, snap) {
              final all = snap.data ?? const <IssuedVoucher>[];
              final list = all.where((v) {
                if (_voucherFilter == 1) return v.isActive;
                if (_voucherFilter == 2) return v.isUsed || v.isExpired;
                return true;
              }).toList();
              if (list.isEmpty) {
                return loyaltyEmpty(
                  icon: Icons.confirmation_number_outlined,
                  title: 'No vouchers yet',
                  message: 'Vouchers added by admin will appear here.',
                );
              }
              return Column(
                children: [
                  for (final voucher in list)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _voucherTile(voucher),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _filterChip(int index, String label) {
    final selected = _voucherFilter == index;
    return GestureDetector(
      onTap: () => setState(() => _voucherFilter = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? LoyaltyTheme.gold : AppColors.card,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? LoyaltyTheme.gold : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.black : AppColors.textMuted,
          ),
        ),
      ),
    );
  }

  Widget _voucherTile(IssuedVoucher voucher) {
    final color = voucher.isActive
        ? LoyaltyTheme.gold
        : voucher.isUsed
        ? LoyaltyTheme.mint
        : AppColors.textMuted;
    return InkWell(
      onTap: () => _showVoucherQr(voucher),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(Icons.local_offer_rounded, color: color, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    voucher.title,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${voucher.valueLabel} · ${voucher.code}',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    voucher.expiresAt == null
                        ? 'No expiry'
                        : 'Expires ${shortDateOf(voucher.expiresAt!)}',
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            loyaltyChip(voucher.statusLabel, color: color),
          ],
        ),
      ),
    );
  }

  Widget _buildScheduleSection(String uid) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          loyaltySectionTitle('Driver schedule'),
          StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance
                .collection('customers')
                .doc(uid)
                .snapshots(),
            builder: (context, customerSnap) {
              final data = customerSnap.data?.data() as Map<String, dynamic>?;
              final primaryStreetId = stringOf(data?['streetId']);
              final legacyStreetIds = data?['streetIds'];
              final singleLegacyStreetId =
                  legacyStreetIds is Iterable && legacyStreetIds.length == 1
                  ? stringOf(legacyStreetIds.first)
                  : '';
              final savedStreetIds = <String>{
                if (primaryStreetId.isNotEmpty)
                  primaryStreetId
                else if (singleLegacyStreetId.isNotEmpty)
                  singleLegacyStreetId,
              };
              final street = stringOf(
                data?['street'] ?? data?['streetName'],
              ).toLowerCase().trim();
              final area = stringOf(
                data?['area'] ?? data?['city'],
              ).toLowerCase().trim();

              return StreamBuilder<List<RouteTimeSlot>>(
                stream: LoyaltyService.routeSlotsStream(
                  dateKey: dayKeyOf(DateTime.now()),
                ),
                builder: (context, snap) {
                  final slots = (snap.data ?? const <RouteTimeSlot>[]).where((
                    slot,
                  ) {
                    final slotStreet = slot.streetName.toLowerCase().trim();
                    final slotArea = slot.area.toLowerCase().trim();
                    final today = slot.dateKey == dayKeyOf(DateTime.now());
                    // Only show slots for the customer's own street. Area is
                    // used only when the profile has no street on record.
                    final matches =
                        savedStreetIds.contains(slot.streetId) ||
                        (street.isNotEmpty && slotStreet == street) ||
                        (street.isEmpty && area.isNotEmpty && slotArea == area);
                    return today && matches;
                  }).toList();

                  if (slots.isEmpty) {
                    return loyaltyEmpty(
                      icon: Icons.schedule_rounded,
                      title: 'No visits scheduled',
                      message:
                          'You will be notified when a driver sets a time for your street.',
                    );
                  }

                  return Column(
                    children: [for (final slot in slots) _slotTile(slot)],
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _slotTile(RouteTimeSlot slot) {
    final slotDate = DateTime.tryParse(slot.dateKey) ?? DateTime.now();
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: slot.isArriving
              ? LoyaltyTheme.mint.withValues(alpha: 0.4)
              : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                slot.isArriving
                    ? Icons.delivery_dining_rounded
                    : Icons.route_rounded,
                color: slot.isArriving ? LoyaltyTheme.mint : LoyaltyTheme.gold,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  slot.streetName,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              loyaltyChip(
                slot.arrivalLabel,
                color: slot.isArriving ? LoyaltyTheme.mint : LoyaltyTheme.gold,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.access_time_rounded,
                size: 15,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 6),
              Text(
                slot.windowLabel,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${slot.driverName} · ${shortDateOf(slotDate)}',
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: AppColors.textMuted,
            ),
          ),
          if (slot.isArriving) ...[
            const SizedBox(height: 12),
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('active_routes')
                  .where('driverId', isEqualTo: slot.driverId)
                  .where('status', isEqualTo: 'active')
                  .limit(1)
                  .snapshots(),
              builder: (context, routeSnap) {
                final doc = routeSnap.hasData && routeSnap.data!.docs.isNotEmpty
                    ? routeSnap.data!.docs.first
                    : null;
                final routeData = doc?.data() as Map<String, dynamic>?;
                final updatedAt = dateOf(routeData?['updatedAt']);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      updatedAt == null
                          ? 'Waiting for live location…'
                          : 'Location updated ${clockOf(updatedAt)}',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: LoyaltyTheme.mint,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => CustomerMainScreen.goToTab(context, 0),
                        icon: const Icon(Icons.map_rounded, size: 16),
                        label: const Text('Track driver on home'),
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
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  void _showVoucherQr(IssuedVoucher voucher) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                voucher.title,
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${voucher.valueLabel} · show to the driver',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: LoyaltyTheme.gold,
                ),
              ),
              const SizedBox(height: 20),
              if (voucher.isActive)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: QrImageView(
                    data: LoyaltyService.voucherQrPayload(voucher.code),
                    size: 200,
                    backgroundColor: Colors.white,
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.card2,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(
                    Icons.block_rounded,
                    size: 60,
                    color: AppColors.textMuted,
                  ),
                ),
              const SizedBox(height: 16),
              Text(
                voucher.code,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                voucher.statusLabel,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: voucher.isActive
                      ? LoyaltyTheme.mint
                      : AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
