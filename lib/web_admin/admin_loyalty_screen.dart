import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:whippy_bois/loyalty/loyalty_models.dart';
import 'package:whippy_bois/loyalty/loyalty_service.dart';
import 'package:whippy_bois/loyalty/loyalty_widgets.dart';
import 'package:whippy_bois/utlis/app_theme.dart';
import 'package:whippy_bois/web_admin/widgets/admin_shell.dart';

class AdminLoyaltyScreen extends StatefulWidget {
  const AdminLoyaltyScreen({super.key});

  @override
  State<AdminLoyaltyScreen> createState() => _AdminLoyaltyScreenState();
}

class _AdminLoyaltyScreenState extends State<AdminLoyaltyScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  final TextEditingController _requiredController = TextEditingController();
  final TextEditingController _productController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _customerSearchController =
      TextEditingController();
  bool _programActive = true;
  bool _saving = false;
  bool _configLoaded = false;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _loadConfig();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _requiredController.dispose();
    _productController.dispose();
    _descriptionController.dispose();
    _customerSearchController.dispose();
    super.dispose();
  }

  Future<void> _loadConfig() async {
    final config = await LoyaltyService.getConfig();
    if (!mounted || _configLoaded) return;
    _configLoaded = true;
    _requiredController.text = '${config.requiredVisits}';
    _productController.text = config.freeProduct;
    _descriptionController.text = config.freeProductDescription;
    setState(() => _programActive = config.isActive);
  }

  @override
  Widget build(BuildContext context) {
    return AdminShell(
      currentIndex: 7,
      title: 'Loyalty & Rewards',
      body: Column(
        children: [
          Container(
            color: AppColors.card,
            child: TabBar(
              controller: _tabs,
              indicatorColor: LoyaltyTheme.gold,
              labelColor: LoyaltyTheme.gold,
              unselectedLabelColor: AppColors.textMuted,
              labelStyle: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
              unselectedLabelStyle: GoogleFonts.poppins(fontSize: 13),
              tabs: const [
                Tab(text: 'Settings'),
                Tab(text: 'Vouchers'),
                Tab(text: 'Activity'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [_settingsTab(), _vouchersTab(), _activityTab()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _settingsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _statsRow(),
          const SizedBox(height: 22),
          loyaltyPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Loyalty program',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Decide when a customer earns a free product',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _requiredController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Visits required for a free product',
                    prefixIcon: Icon(Icons.repeat_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _productController,
                  decoration: const InputDecoration(
                    labelText: 'Free product',
                    prefixIcon: Icon(Icons.card_giftcard_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _descriptionController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Short description (optional)',
                    prefixIcon: Icon(Icons.description_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _programActive,
                  activeThumbColor: LoyaltyTheme.gold,
                  onChanged: (value) => setState(() => _programActive = value),
                  title: Text(
                    'Program active',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    'Turn off to pause visit counting',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Align(
                  alignment: Alignment.centerLeft,
                  child: _goldButton(
                    label: _saving ? 'Saving…' : 'Save settings',
                    icon: Icons.save_rounded,
                    onPressed: _saving ? null : _saveConfig,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          loyaltyPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'How it works',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                _infoLine('1', 'Customer shows the QR card in the app'),
                _infoLine('2', 'Driver scans it once per calendar day'),
                _infoLine(
                  '3',
                  'The free product unlocks at the set visit count',
                ),
                _infoLine(
                  '4',
                  'Vouchers are separate and redeem by their own QR',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoLine(String number, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: LoyaltyTheme.gold.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                number,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: LoyaltyTheme.gold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: AppColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statsRow() {
    return StreamBuilder<List<LoyaltyActivity>>(
      stream: LoyaltyService.activityStream(limit: 200),
      builder: (context, activitySnap) {
        final activity = activitySnap.data ?? const <LoyaltyActivity>[];
        final today = dayKeyOf(DateTime.now());
        final visitsToday = activity.where((item) {
          final created = item.createdAt;
          return item.type == 'visit' &&
              created != null &&
              dayKeyOf(created) == today;
        }).length;
        final rewards = activity
            .where((item) => item.type == 'reward_unlocked')
            .length;
        final redeemed = activity
            .where((item) => item.type == 'voucher_used')
            .length;

        return StreamBuilder<List<VoucherDefinition>>(
          stream: LoyaltyService.voucherDefinitionsStream(),
          builder: (context, voucherSnap) {
            final vouchers = voucherSnap.data ?? const <VoucherDefinition>[];
            final activeVouchers = vouchers.where((v) => v.isActive).length;
            return LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final crossCount = width >= 900
                    ? 4
                    : width >= 520
                    ? 2
                    : 2;
                return GridView.count(
                  crossAxisCount: crossCount,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: width >= 900 ? 3.1 : 2.5,
                  children: [
                    _statCard(
                      'Visits today',
                      '$visitsToday',
                      Icons.directions_walk_rounded,
                      LoyaltyTheme.gold,
                    ),
                    _statCard(
                      'Rewards unlocked',
                      '$rewards',
                      Icons.card_giftcard_rounded,
                      LoyaltyTheme.mint,
                    ),
                    _statCard(
                      'Vouchers redeemed',
                      '$redeemed',
                      Icons.local_offer_rounded,
                      AppColors.blue,
                    ),
                    _statCard(
                      'Active offers',
                      '$activeVouchers',
                      Icons.bolt_rounded,
                      LoyaltyTheme.rose,
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _vouchersTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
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
                      'Discount vouchers',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Create once, issue to customers, track redemptions',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              _goldButton(
                label: 'New voucher',
                icon: Icons.add_rounded,
                onPressed: () => _showVoucherDialog(null),
              ),
            ],
          ),
          const SizedBox(height: 18),
          StreamBuilder<List<VoucherDefinition>>(
            stream: LoyaltyService.voucherDefinitionsStream(),
            builder: (context, snap) {
              final vouchers = snap.data ?? const <VoucherDefinition>[];
              if (vouchers.isEmpty) {
                return loyaltyEmpty(
                  icon: Icons.local_offer_outlined,
                  title: 'No vouchers yet',
                  message:
                      'Create a money-off or buy-one-get-one offer to start.',
                );
              }
              return Column(
                children: [
                  for (final voucher in vouchers)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _voucherCard(voucher),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _voucherCard(VoucherDefinition voucher) {
    final color = voucher.isExpired || !voucher.isActive
        ? AppColors.textMuted
        : LoyaltyTheme.gold;
    return loyaltyPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  voucher.valueLabel,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
              const SizedBox(width: 12),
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
                    if (voucher.description.isNotEmpty)
                      Text(
                        voucher.description,
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
              loyaltyChip(
                voucher.isExpired
                    ? 'EXPIRED'
                    : voucher.isActive
                    ? 'LIVE'
                    : 'PAUSED',
                color: voucher.isExpired
                    ? AppColors.textMuted
                    : LoyaltyTheme.mint,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 16,
            runSpacing: 6,
            children: [
              _metaText('Min spend: £${voucher.minSpend.toStringAsFixed(0)}'),
              _metaText(
                voucher.expiresAt == null
                    ? 'No expiry'
                    : 'Expires ${shortDateOf(voucher.expiresAt!)}',
              ),
              _metaText('Issued: ${voucher.issuedCount}'),
              _metaText('Redeemed: ${voucher.usedCount}'),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _smallButton(
                label: 'Edit',
                icon: Icons.edit_rounded,
                color: AppColors.textMuted,
                onPressed: () => _showVoucherDialog(voucher),
              ),
              _smallButton(
                label: 'Issue to customer',
                icon: Icons.person_add_rounded,
                color: LoyaltyTheme.gold,
                onPressed: () => _showIssueDialog(voucher),
              ),
              _smallButton(
                label: 'Issue to all',
                icon: Icons.group_add_rounded,
                color: AppColors.blue,
                onPressed: () => _issueToAll(voucher),
              ),
              _smallButton(
                label: 'Delete',
                icon: Icons.delete_outline_rounded,
                color: LoyaltyTheme.rose,
                onPressed: () => _deleteVoucher(voucher),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metaText(String text) => Text(
    text,
    style: GoogleFonts.poppins(fontSize: 11, color: AppColors.textMuted),
  );

  Widget _activityTab() {
    return StreamBuilder<List<LoyaltyActivity>>(
      stream: LoyaltyService.activityStream(),
      builder: (context, snap) {
        final list = snap.data ?? const <LoyaltyActivity>[];
        if (list.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: loyaltyEmpty(
              icon: Icons.history_rounded,
              title: 'No activity yet',
              message: 'Scans and redemptions will appear here in real time.',
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          itemCount: list.length,
          itemBuilder: (context, index) {
            final item = list[index];
            final isReward = item.type == 'reward_unlocked';
            final isClaim = item.type == 'reward_claimed';
            final isVoucher = item.type == 'voucher_used';
            final color = isVoucher || isClaim
                ? LoyaltyTheme.gold
                : isReward
                ? LoyaltyTheme.mint
                : AppColors.blue;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: loyaltyPanel(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        isVoucher
                            ? Icons.local_offer_rounded
                            : isReward || isClaim
                            ? Icons.card_giftcard_rounded
                            : Icons.check_rounded,
                        color: color,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${item.title} · ${item.customerName}',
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
            );
          },
        );
      },
    );
  }

  Widget _goldButton({
    required String label,
    required IconData icon,
    required VoidCallback? onPressed,
  }) {
    return Container(
      decoration: BoxDecoration(
        gradient: LoyaltyTheme.goldGradient,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, color: Colors.black, size: 17),
        label: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Colors.black,
            ),
          ),
        ),
      ),
    );
  }

  Widget _smallButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 15),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color.withValues(alpha: 0.4)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: GoogleFonts.poppins(fontSize: 11),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      ),
    );
  }

  Future<void> _saveConfig() async {
    final visits = int.tryParse(_requiredController.text.trim()) ?? 0;
    if (visits < 1) {
      _snack('Visits required must be at least 1');
      return;
    }
    if (_productController.text.trim().isEmpty) {
      _snack('Add the free product name');
      return;
    }
    setState(() => _saving = true);
    try {
      await LoyaltyService.saveConfig(
        LoyaltyConfig(
          requiredVisits: visits,
          freeProduct: _productController.text.trim(),
          freeProductDescription: _descriptionController.text.trim(),
          isActive: _programActive,
        ),
      );
      if (mounted) _snack('Loyalty settings saved');
    } catch (e) {
      if (mounted) _snack('Could not save: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _showVoucherDialog(VoucherDefinition? voucher) async {
    final titleController = TextEditingController(text: voucher?.title ?? '');
    final descriptionController = TextEditingController(
      text: voucher?.description ?? '',
    );
    final valueController = TextEditingController(
      text: voucher?.value.toStringAsFixed(0) ?? '100',
    );
    final minSpendController = TextEditingController(
      text: voucher?.minSpend.toStringAsFixed(0) ?? '0',
    );
    String type = voucher?.type ?? 'amount';
    DateTime? expiry = voucher?.expiresAt;
    bool active = voucher?.isActive ?? true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          backgroundColor: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            voucher == null ? 'Create voucher' : 'Edit voucher',
            style: GoogleFonts.poppins(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          content: SingleChildScrollView(
            child: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(labelText: 'Title'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descriptionController,
                    decoration: const InputDecoration(labelText: 'Description'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: type,
                    dropdownColor: AppColors.card,
                    decoration: const InputDecoration(labelText: 'Offer type'),
                    items: const [
                      DropdownMenuItem(
                        value: 'amount',
                        child: Text('Amount off'),
                      ),
                      DropdownMenuItem(
                        value: 'percent',
                        child: Text('Percent off'),
                      ),
                      DropdownMenuItem(
                        value: 'bogo',
                        child: Text('Buy 1 get 1'),
                      ),
                    ],
                    onChanged: (value) =>
                        setDialogState(() => type = value ?? 'amount'),
                  ),
                  const SizedBox(height: 12),
                  if (type != 'bogo')
                    TextField(
                      controller: valueController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: type == 'percent'
                            ? 'Discount percent'
                            : 'Discount amount (£)',
                      ),
                    ),
                  if (type != 'bogo') const SizedBox(height: 12),
                  TextField(
                    controller: minSpendController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Minimum spend (£)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () async {
                      final now = DateTime.now();
                      final picked = await showDatePicker(
                        context: dialogContext,
                        initialDate: expiry ?? now,
                        firstDate: now,
                        lastDate: now.add(const Duration(days: 365)),
                      );
                      if (picked != null) {
                        setDialogState(() => expiry = picked);
                      }
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Expiry date',
                        prefixIcon: Icon(Icons.event_rounded),
                      ),
                      child: Text(
                        expiry == null ? 'No expiry' : shortDateOf(expiry!),
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: active,
                    activeThumbColor: LoyaltyTheme.gold,
                    title: Text(
                      'Active',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    onChanged: (value) => setDialogState(() => active = value),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(
                'Cancel',
                style: GoogleFonts.poppins(color: AppColors.textMuted),
              ),
            ),
            TextButton(
              onPressed: () async {
                if (titleController.text.trim().isEmpty) {
                  _snack('Add a voucher title');
                  return;
                }
                final voucherToSave = VoucherDefinition(
                  id: voucher?.id ?? '',
                  title: titleController.text.trim(),
                  description: descriptionController.text.trim(),
                  type: type,
                  value: double.tryParse(valueController.text) ?? 0,
                  minSpend: double.tryParse(minSpendController.text) ?? 0,
                  expiresAt: expiry,
                  isActive: active,
                  issuedCount: voucher?.issuedCount ?? 0,
                  usedCount: voucher?.usedCount ?? 0,
                );
                await LoyaltyService.saveVoucherDefinition(voucherToSave);
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: Text(
                'Save',
                style: GoogleFonts.poppins(
                  color: LoyaltyTheme.gold,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    titleController.dispose();
    descriptionController.dispose();
    valueController.dispose();
    minSpendController.dispose();
    if (saved == true && mounted) _snack('Voucher saved');
  }

  Future<void> _showIssueDialog(VoucherDefinition voucher) async {
    _customerSearchController.clear();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          backgroundColor: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'Issue "${voucher.title}"',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _customerSearchController,
                  onChanged: (_) => setDialogState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Search customer',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 300,
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('customers')
                        .snapshots(),
                    builder: (context, snap) {
                      if (!snap.hasData) {
                        return const Center(
                          child: CircularProgressIndicator(
                            color: LoyaltyTheme.gold,
                          ),
                        );
                      }
                      final query = _customerSearchController.text
                          .toLowerCase()
                          .trim();
                      final docs = snap.data!.docs.where((doc) {
                        final data = doc.data() as Map<String, dynamic>;
                        final name = stringOf(data['name']).toLowerCase();
                        final email = stringOf(data['email']).toLowerCase();
                        return name.contains(query) || email.contains(query);
                      }).toList();
                      if (docs.isEmpty) {
                        return Center(
                          child: Text(
                            'No customers found',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                        );
                      }
                      return ListView.builder(
                        itemCount: docs.length,
                        itemBuilder: (context, index) {
                          final doc = docs[index];
                          final data = doc.data() as Map<String, dynamic>;
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: LoyaltyTheme.gold.withValues(
                                alpha: 0.16,
                              ),
                              child: Text(
                                stringOf(data['name'], 'C')[0].toUpperCase(),
                                style: GoogleFonts.poppins(
                                  color: LoyaltyTheme.gold,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            title: Text(
                              stringOf(data['name'], 'Customer'),
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            subtitle: Text(
                              stringOf(data['email']),
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                color: AppColors.textMuted,
                              ),
                            ),
                            trailing: TextButton(
                              onPressed: () async {
                                try {
                                  final code =
                                      await LoyaltyService.issueVoucher(
                                        voucherId: voucher.id,
                                        userId: doc.id,
                                        userLabel: stringOf(
                                          data['name'],
                                          'Customer',
                                        ),
                                      );
                                  if (dialogContext.mounted) {
                                    Navigator.pop(dialogContext);
                                  }
                                  if (mounted) {
                                    _snack(
                                      'Issued to ${stringOf(data['name'], 'customer')} · $code',
                                    );
                                  }
                                } catch (e) {
                                  if (mounted) _snack('Could not issue: $e');
                                }
                              },
                              child: Text(
                                'Issue',
                                style: GoogleFonts.poppins(
                                  color: LoyaltyTheme.gold,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                'Close',
                style: GoogleFonts.poppins(color: AppColors.textMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _issueToAll(VoucherDefinition voucher) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Issue to all customers?',
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        content: Text(
          'Every active customer will receive "${voucher.title}" in their app.',
          style: GoogleFonts.poppins(fontSize: 12, color: AppColors.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.poppins(color: AppColors.textMuted),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              'Issue',
              style: GoogleFonts.poppins(color: LoyaltyTheme.gold),
            ),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    final count = await LoyaltyService.issueVoucherToAll(voucher.id);
    if (!mounted) return;
    _snack('Issued to $count customer${count == 1 ? '' : 's'}');
  }

  Future<void> _deleteVoucher(VoucherDefinition voucher) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.card,
        title: Text(
          'Delete ${voucher.title}?',
          style: GoogleFonts.poppins(
            fontSize: 16,
            color: AppColors.textPrimary,
          ),
        ),
        content: Text(
          'Already issued vouchers will stay in customer apps.',
          style: GoogleFonts.poppins(fontSize: 12, color: AppColors.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.poppins(color: AppColors.textMuted),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              'Delete',
              style: GoogleFonts.poppins(color: LoyaltyTheme.rose),
            ),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await LoyaltyService.deleteVoucherDefinition(voucher.id);
    if (mounted) _snack('Voucher deleted');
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
