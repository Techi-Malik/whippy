import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:whippy_bois/utlis/app_theme.dart';
import 'package:whippy_bois/web_admin/widgets/admin_shell.dart';

class AdminSettingsScreen extends StatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  static const Map<String, Map<String, dynamic>> _defaults = {
    'business': {
      'business_name': 'Whippybois Event Rentals',
      'business_email': 'hello@whippybois.com',
      'business_phone': '+44 1753 000000',
      'business_address': 'Slough, United Kingdom',
      'business_website': 'https://whippybois.co.uk',
      'business_hours': 'Mon - Sat, 9:00 AM - 7:00 PM',
    },
    'smtp': {
      'smtp_host': '',
      'smtp_port': '587',
      'smtp_user': '',
      'smtp_password': '',
      'smtp_from_email': 'no-reply@whippybois.co.uk',
      'smtp_from_name': 'Whippy Bois',
      'smtp_secure': true,
    },
    'company': {
      'company_name': 'Whippy Bois Ltd',
      'company_tax_id': '',
      'company_email': 'billing@whippybois.co.uk',
      'company_phone': '+44 1753 000000',
      'company_website': 'https://whippybois.co.uk',
      'company_address': 'Slough, United Kingdom',
      'company_description':
          'Ice cream van hire for events across Berkshire and London.',
    },
  };

  static const List<String> _businessFields = [
    'business_name',
    'business_email',
    'business_phone',
    'business_address',
    'business_website',
    'business_hours',
  ];
  static const List<String> _smtpFields = [
    'smtp_host',
    'smtp_port',
    'smtp_user',
    'smtp_password',
    'smtp_from_email',
    'smtp_from_name',
  ];
  static const List<String> _companyFields = [
    'company_name',
    'company_tax_id',
    'company_email',
    'company_phone',
    'company_website',
    'company_address',
    'company_description',
  ];

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Map<String, TextEditingController> _controllers = {};

  bool _isLoading = true;
  String? _loadError;
  String? _savingSection;
  bool _smtpSecure = true;
  bool _showSmtpPassword = false;

  @override
  void initState() {
    super.initState();
    for (final key in [..._businessFields, ..._smtpFields, ..._companyFields]) {
      _controllers[key] = TextEditingController();
    }
    _loadSettings();
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadSettings() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final snapshots = await Future.wait([
        _firestore.collection('settings').doc('business').get(),
        _firestore.collection('settings').doc('smtp').get(),
        _firestore.collection('settings').doc('company').get(),
      ]);

      final data = <String, Map<String, dynamic>>{};
      const sections = ['business', 'smtp', 'company'];
      for (var i = 0; i < sections.length; i++) {
        data[sections[i]] = {
          ..._defaults[sections[i]]!,
          ...?snapshots[i].data(),
        };
      }

      for (final entry in data.entries) {
        for (final field in entry.value.entries) {
          final controller = _controllers[field.key];
          if (controller == null) continue;
          if (field.key == 'smtp_password') continue;
          controller.text = field.value?.toString() ?? '';
        }
      }

      if (!mounted) return;
      setState(() {
        _smtpSecure = data['smtp']?['smtp_secure'] != false;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Could not load settings: $e';
        _isLoading = false;
      });
    }
  }

  bool _isEmail(String value) {
    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value);
  }

  Future<void> _saveSection(
    String section,
    List<String> fields, {
    List<String> requiredFields = const [],
  }) async {
    for (final key in requiredFields) {
      if ((_controllers[key]?.text.trim() ?? '').isEmpty) {
        _showSnack('${_labelFor(key)} is required', isError: true);
        return;
      }
    }

    for (final key in const ['business_email', 'company_email']) {
      if (section == 'business' && key == 'business_email' ||
          section == 'company' && key == 'company_email') {
        final value = _controllers[key]?.text.trim() ?? '';
        if (value.isNotEmpty && !_isEmail(value)) {
          _showSnack('Enter a valid email address', isError: true);
          return;
        }
      }
    }

    setState(() => _savingSection = section);
    try {
      final payload = <String, dynamic>{
        for (final key in fields) key: _controllers[key]?.text.trim() ?? '',
      };
      if (section == 'smtp') {
        payload['smtp_secure'] = _smtpSecure;
        if ((payload['smtp_password'] as String).isEmpty) {
          payload.remove('smtp_password');
        }
      }
      await _firestore
          .collection('settings')
          .doc(section)
          .set(payload, SetOptions(merge: true));
      if (!mounted) return;
      _showSnack('${_sectionTitle(section)} saved successfully');
    } catch (e) {
      if (!mounted) return;
      _showSnack('Could not save settings: $e', isError: true);
    } finally {
      if (mounted) setState(() => _savingSection = null);
    }
  }

  String _labelFor(String key) {
    return key
        .replaceAll('business_', '')
        .replaceAll('company_', '')
        .replaceAll('smtp_', '')
        .replaceAll('_', ' ')
        .split(' ')
        .map(
          (word) =>
              word.isEmpty ? word : word[0].toUpperCase() + word.substring(1),
        )
        .join(' ');
  }

  String _sectionTitle(String section) {
    switch (section) {
      case 'business':
        return 'Business information';
      case 'smtp':
        return 'SMTP settings';
      case 'company':
        return 'Company information';
      default:
        return 'Settings';
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AdminShell(
      currentIndex: 9,
      title: 'Settings',
      headerActions: [
        IconButton(
          tooltip: 'Reload settings',
          onPressed: _isLoading ? null : _loadSettings,
          icon: const Icon(
            Icons.refresh_rounded,
            color: AppColors.textPrimary,
            size: 20,
          ),
        ),
      ],
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Settings',
                  style: GoogleFonts.poppins(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Manage your business information, email delivery and '
                  'company profile.',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 20),
                if (_loadError != null)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.red.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      _loadError!,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.red,
                      ),
                    ),
                  ),
                if (_isLoading)
                  const Padding(
                    padding: EdgeInsets.only(top: 80),
                    child: Center(
                      child: CircularProgressIndicator(color: AppColors.accent),
                    ),
                  )
                else ...[
                  _buildSectionCard(
                    section: 'business',
                    title: 'Business Information',
                    subtitle: 'Shown on emails and quotes sent to customers.',
                    icon: Icons.storefront_rounded,
                    fields: _businessFields,
                    requiredFields: const [
                      'business_name',
                      'business_email',
                      'business_phone',
                      'business_address',
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildSectionCard(
                    section: 'smtp',
                    title: 'SMTP Settings',
                    subtitle:
                        'Outgoing mail server used to send quote notifications.',
                    icon: Icons.dns_rounded,
                    fields: _smtpFields,
                    extra: _buildSmtpExtra(),
                  ),
                  const SizedBox(height: 16),
                  _buildSectionCard(
                    section: 'company',
                    title: 'Company Information',
                    subtitle:
                        'Official details for contracts, invoices and legal records.',
                    icon: Icons.business_rounded,
                    fields: _companyFields,
                    requiredFields: const ['company_name'],
                  ),
                ],
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String section,
    required String title,
    required String subtitle,
    required IconData icon,
    required List<String> fields,
    List<String> requiredFields = const [],
    Widget? extra,
  }) {
    final saving = _savingSection == section;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.accent, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      subtitle,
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
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              final twoColumns = constraints.maxWidth >= 640;
              final width = twoColumns
                  ? (constraints.maxWidth - 12) / 2
                  : constraints.maxWidth;
              final visibleFields = fields
                  .where((field) => field != 'company_description')
                  .toList();
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  ...visibleFields.map(
                    (field) =>
                        SizedBox(width: width, child: _buildField(field)),
                  ),
                  if (fields.contains('company_description'))
                    SizedBox(
                      width: constraints.maxWidth,
                      child: _buildField('company_description', maxLines: 3),
                    ),
                ],
              );
            },
          ),
          if (extra != null) ...[const SizedBox(height: 12), extra],
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.accent.withValues(
                  alpha: 0.4,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 13,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: saving
                  ? null
                  : () => _saveSection(
                      section,
                      fields,
                      requiredFields: requiredFields,
                    ),
              icon: saving
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_rounded, size: 17),
              label: Text(
                saving ? 'Saving...' : 'Save Changes',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildField(String key, {int maxLines = 1}) {
    final isPassword = key == 'smtp_password';
    final label = _labelFor(key);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isPassword ? '$label (leave blank to keep current)' : label,
          style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _controllers[key],
          maxLines: maxLines,
          obscureText: isPassword && !_showSmtpPassword,
          keyboardType: key == 'smtp_port'
              ? TextInputType.number
              : maxLines > 1
              ? TextInputType.multiline
              : TextInputType.text,
          style: GoogleFonts.poppins(
            fontSize: 13,
            color: AppColors.textPrimary,
          ),
          decoration: InputDecoration(
            hintText: _hintFor(key),
            hintStyle: GoogleFonts.poppins(
              fontSize: 12,
              color: AppColors.textMuted,
            ),
            filled: true,
            fillColor: Colors.black.withValues(alpha: 0.18),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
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
              borderSide: const BorderSide(color: AppColors.accent, width: 1.2),
            ),
            suffixIcon: isPassword
                ? IconButton(
                    onPressed: () =>
                        setState(() => _showSmtpPassword = !_showSmtpPassword),
                    icon: Icon(
                      _showSmtpPassword
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded,
                      color: AppColors.textMuted,
                      size: 18,
                    ),
                  )
                : null,
          ),
        ),
      ],
    );
  }

  Widget _buildSmtpExtra() {
    return InkWell(
      onTap: () => setState(() => _smtpSecure = !_smtpSecure),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Switch(
              value: _smtpSecure,
              onChanged: (value) => setState(() => _smtpSecure = value),
              activeThumbColor: AppColors.accent,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Use secure connection (TLS/SSL)',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _hintFor(String key) {
    switch (key) {
      case 'business_name':
        return 'Whippybois Event Rentals';
      case 'business_email':
        return 'hello@whippybois.com';
      case 'business_phone':
        return '+44 1753 000000';
      case 'business_address':
        return 'Slough, United Kingdom';
      case 'business_website':
        return 'https://whippybois.co.uk';
      case 'business_hours':
        return 'Mon - Sat, 9:00 AM - 7:00 PM';
      case 'smtp_host':
        return 'smtp.example.com';
      case 'smtp_port':
        return '587';
      case 'smtp_user':
        return 'smtp user';
      case 'smtp_password':
        return 'Leave blank to keep current password';
      case 'smtp_from_email':
        return 'no-reply@whippybois.co.uk';
      case 'smtp_from_name':
        return 'Whippy Bois';
      case 'company_name':
        return 'Whippy Bois Ltd';
      case 'company_tax_id':
        return 'Tax ID / EIN';
      case 'company_email':
        return 'billing@whippybois.co.uk';
      case 'company_phone':
        return '+44 1753 000000';
      case 'company_website':
        return 'https://whippybois.co.uk';
      case 'company_address':
        return 'Slough, United Kingdom';
      case 'company_description':
        return 'Short description of your company...';
      default:
        return '';
    }
  }
}
