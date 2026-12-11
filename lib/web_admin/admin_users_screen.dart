import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:whippy_bois/utlis/app_theme.dart';
import 'package:whippy_bois/web_admin/widgets/admin_shell.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  static const int _pageSize = 10;
  static const List<String> _adminRoles = [
    'admin',
    'administrator',
    'superadmin',
    'super_admin',
    'owner',
  ];
  static const List<String> _adminEmails = [
    'admin@whippybois.com',
    'superadmin@whippybois.com',
    'owner@whippybois.com',
    'whippy@gmail.com',
    'whippybois@gmail.com',
    'hunainhalder5555@gmail.com',
    'fahadsiddiqui590@gmail.com',
  ];

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TextEditingController _searchController = TextEditingController();

  List<_AdminUser> _users = [];
  bool _isLoading = true;
  String? _error;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() => setState(() => _page = 0));
    _loadUsers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  DateTime? _readDate(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    final text = value.toString();
    if (text.isEmpty) return null;
    return DateTime.tryParse(text);
  }

  String _readString(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString().trim();
      }
    }
    return '';
  }

  String _dashboardStatus(Map<String, dynamic> data) {
    final response = (data['quoteResponse'] ?? data['quote_response'] ?? 'none')
        .toString()
        .toLowerCase();
    switch (data['status']) {
      case 'pending':
        return 'pending';
      case 'quoted':
      case 'approved':
        return 'quote_sent';
      case 'completed':
        return 'accepted';
      case 'cancelled':
        return response == 'accepted' ? 'accepted' : 'rejected';
      case 'rejected':
        return 'rejected';
      default:
        return 'pending';
    }
  }

  Future<void> _loadUsers() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    var userDocs = <QueryDocumentSnapshot>[];
    var customerDocs = <QueryDocumentSnapshot>[];
    var bookingDocs = <QueryDocumentSnapshot>[];

    try {
      final snap = await _firestore.collection('users').get();
      userDocs = snap.docs;
    } catch (_) {
      // Keep going; customers may still be readable.
    }

    try {
      final snap = await _firestore.collection('customers').get();
      customerDocs = snap.docs;
    } catch (_) {
      // Keep going with accounts from the users collection.
    }

    try {
      final snap = await _firestore
          .collection('eventBookings')
          .orderBy('createdAt', descending: true)
          .limit(1000)
          .get();
      bookingDocs = snap.docs;
    } catch (_) {
      // Quote counts are best-effort.
    }

    if (!mounted) return;

    if (userDocs.isEmpty && customerDocs.isEmpty) {
      setState(() {
        _isLoading = false;
        _error = 'Could not load registered users. Please try again.';
      });
      return;
    }

    final byEmail = <String, _AdminUser>{};

    void addProfile(String id, Map<String, dynamic> data) {
      final email = _readString(data, const [
        'email',
        'userEmail',
        'user_email',
      ]).toLowerCase();
      if (email.isEmpty) return;

      final existing =
          byEmail[email] ??
          _AdminUser(
            id: id,
            email: email,
            fullName: '',
            role: '',
            createdAt: null,
            lastSignInAt: null,
          );

      final fullName = _readString(data, const [
        'fullName',
        'full_name',
        'name',
        'displayName',
        'display_name',
      ]);
      final role = _readString(data, const ['role', 'userRole', 'user_role']);
      final createdAt = _readDate(
        data['createdAt'] ??
            data['created_at'] ??
            data['joinedAt'] ??
            data['joined_at'],
      );
      final lastSignIn = _readDate(
        data['lastSignInAt'] ??
            data['last_sign_in_at'] ??
            data['lastLoginAt'] ??
            data['updatedAt'],
      );

      byEmail[email] = existing.copyWith(
        id: existing.id.isEmpty ? id : existing.id,
        fullName: fullName.isNotEmpty ? fullName : existing.fullName,
        role: role.isNotEmpty ? role : existing.role,
        createdAt: createdAt ?? existing.createdAt,
        lastSignInAt: lastSignIn ?? existing.lastSignInAt,
      );
    }

    for (final doc in customerDocs) {
      addProfile(doc.id, doc.data() as Map<String, dynamic>);
    }
    for (final doc in userDocs) {
      addProfile(doc.id, doc.data() as Map<String, dynamic>);
    }

    final stats = <String, List<int>>{};
    for (final doc in bookingDocs) {
      final data = doc.data() as Map<String, dynamic>;
      final email = _readString(data, const [
        'userEmail',
        'email',
        'user_email',
      ]).toLowerCase();
      if (email.isEmpty) continue;
      final entry = stats.putIfAbsent(email, () => [0, 0, 0, 0]);
      entry[0] += 1;
      switch (_dashboardStatus(data)) {
        case 'pending':
          entry[1] += 1;
          break;
        case 'accepted':
          entry[2] += 1;
          break;
        case 'rejected':
          entry[3] += 1;
          break;
      }
    }

    final users =
        byEmail.values.map((user) {
          final entry = stats[user.email] ?? const [0, 0, 0, 0];
          final role = user.role.toLowerCase().replaceAll(' ', '_');
          return user.copyWith(
            totalQuotes: entry[0],
            pendingQuotes: entry[1],
            acceptedQuotes: entry[2],
            rejectedQuotes: entry[3],
            isAdmin:
                _adminRoles.contains(role) || _adminEmails.contains(user.email),
          );
        }).toList()..sort((a, b) {
          final at = a.createdAt?.millisecondsSinceEpoch ?? 0;
          final bt = b.createdAt?.millisecondsSinceEpoch ?? 0;
          return bt.compareTo(at);
        });

    setState(() {
      _users = users;
      _isLoading = false;
    });
  }

  List<_AdminUser> get _filtered {
    final term = _searchController.text.trim().toLowerCase();
    if (term.isEmpty) return _users;
    return _users
        .where(
          (user) =>
              user.email.contains(term) ||
              user.fullName.toLowerCase().contains(term),
        )
        .toList();
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '—';
    return DateFormat('dd MMM yyyy').format(date);
  }

  String _formatDateTime(DateTime? date) {
    if (date == null) return '—';
    return DateFormat('dd MMM yyyy, HH:mm').format(date);
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    final pageCount = filtered.isEmpty
        ? 1
        : ((filtered.length + _pageSize - 1) ~/ _pageSize);
    final safePage = _page.clamp(0, pageCount - 1);
    final pageItems = filtered
        .skip(safePage * _pageSize)
        .take(_pageSize)
        .toList();

    return AdminShell(
      currentIndex: 8,
      title: 'Users',
      headerActions: [
        IconButton(
          tooltip: 'Refresh users',
          onPressed: _isLoading ? null : _loadUsers,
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final narrow = constraints.maxWidth < 560;
                final heading = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Registered Users',
                      style: GoogleFonts.poppins(
                        fontSize: narrow ? 20 : 24,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${filtered.length} user${filtered.length == 1 ? '' : 's'}'
                      ' • everyone with an account and their quote history',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                );
                final refresh = FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.card,
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _isLoading ? null : _loadUsers,
                  icon: Icon(
                    Icons.refresh_rounded,
                    size: 17,
                    color: _isLoading ? AppColors.textMuted : AppColors.accent,
                  ),
                  label: Text(
                    'Refresh',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
                if (narrow) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [heading, const SizedBox(height: 12), refresh],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: heading),
                    refresh,
                  ],
                );
              },
            ),
            const SizedBox(height: 18),
            Container(
              height: 50,
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: TextField(
                controller: _searchController,
                style: GoogleFonts.poppins(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                ),
                decoration: InputDecoration(
                  hintText: 'Search by name or email...',
                  hintStyle: GoogleFonts.poppins(
                    color: AppColors.textMuted,
                    fontSize: 13,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppColors.textMuted,
                    size: 20,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          onPressed: () => _searchController.clear(),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: AppColors.textMuted,
                            size: 18,
                          ),
                        )
                      : null,
                ),
              ),
            ),
            const SizedBox(height: 18),
            if (_error != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.withValues(alpha: 0.35)),
                ),
                child: Text(
                  _error!,
                  style: GoogleFonts.poppins(fontSize: 12, color: Colors.red),
                ),
              ),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.only(top: 80),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.accent),
                ),
              )
            else if (filtered.isEmpty)
              _buildEmptyState()
            else ...[
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth >= 900 ? 2 : 1;
                  final spacing = 14.0;
                  final width = columns == 1
                      ? constraints.maxWidth
                      : (constraints.maxWidth - spacing) / columns;
                  return Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: pageItems
                        .map(
                          (user) => SizedBox(
                            width: width,
                            child: _buildUserCard(user),
                          ),
                        )
                        .toList(),
                  );
                },
              ),
              if (pageCount > 1) ...[
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      onPressed: safePage > 0
                          ? () => setState(() => _page = safePage - 1)
                          : null,
                      icon: const Icon(Icons.chevron_left_rounded),
                      color: AppColors.textPrimary,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        'Page ${safePage + 1} of $pageCount',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: safePage < pageCount - 1
                          ? () => setState(() => _page = safePage + 1)
                          : null,
                      icon: const Icon(Icons.chevron_right_rounded),
                      color: AppColors.textPrimary,
                    ),
                  ],
                ),
              ],
            ],
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 20),
      child: Column(
        children: [
          Icon(
            Icons.people_outline_rounded,
            size: 64,
            color: AppColors.textMuted.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 14),
          Text(
            'No users found',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _searchController.text.trim().isEmpty
                ? 'New users will appear here as soon as they create an account.'
                : 'Try a different name or email.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserCard(_AdminUser user) {
    final initials = user.fullName
        .split(' ')
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0])
        .join()
        .toUpperCase();
    final displayName = user.fullName.isEmpty ? 'Unnamed user' : user.fullName;
    final roleLabel = user.isAdmin
        ? (user.role.isEmpty ? 'Admin' : user.role)
        : (user.role.isEmpty ? 'Customer' : user.role);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: user.isAdmin
              ? AppColors.accent.withValues(alpha: 0.35)
              : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.accent, AppColors.blue],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    initials.isEmpty ? '?' : initials,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      user.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: (user.isAdmin ? AppColors.accent : AppColors.blue)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      user.isAdmin
                          ? Icons.shield_rounded
                          : Icons.person_rounded,
                      size: 11,
                      color: user.isAdmin ? AppColors.accent : AppColors.blue,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      roleLabel[0].toUpperCase() + roleLabel.substring(1),
                      style: GoogleFonts.poppins(
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        color: user.isAdmin ? AppColors.accent : AppColors.blue,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _infoBlock(
                  'Joined',
                  _formatDate(user.createdAt),
                  Icons.calendar_today_rounded,
                ),
              ),
              Expanded(
                child: _infoBlock(
                  'Last sign-in',
                  _formatDateTime(user.lastSignInAt),
                  Icons.login_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(
                'Quote requests',
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${user.totalQuotes} total',
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _quotePill('${user.pendingQuotes} pending', Colors.orange),
              _quotePill('${user.acceptedQuotes} accepted', Colors.green),
              _quotePill('${user.rejectedQuotes} rejected', Colors.red),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoBlock(String label, String value, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 11, color: AppColors.textMuted),
            const SizedBox(width: 4),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 9,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _quotePill(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 9,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _AdminUser {
  final String id;
  final String email;
  final String fullName;
  final String role;
  final DateTime? createdAt;
  final DateTime? lastSignInAt;
  final bool isAdmin;
  final int totalQuotes;
  final int pendingQuotes;
  final int acceptedQuotes;
  final int rejectedQuotes;

  const _AdminUser({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    required this.createdAt,
    required this.lastSignInAt,
    this.isAdmin = false,
    this.totalQuotes = 0,
    this.pendingQuotes = 0,
    this.acceptedQuotes = 0,
    this.rejectedQuotes = 0,
  });

  _AdminUser copyWith({
    String? id,
    String? email,
    String? fullName,
    String? role,
    DateTime? createdAt,
    DateTime? lastSignInAt,
    bool? isAdmin,
    int? totalQuotes,
    int? pendingQuotes,
    int? acceptedQuotes,
    int? rejectedQuotes,
  }) {
    return _AdminUser(
      id: id ?? this.id,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
      lastSignInAt: lastSignInAt ?? this.lastSignInAt,
      isAdmin: isAdmin ?? this.isAdmin,
      totalQuotes: totalQuotes ?? this.totalQuotes,
      pendingQuotes: pendingQuotes ?? this.pendingQuotes,
      acceptedQuotes: acceptedQuotes ?? this.acceptedQuotes,
      rejectedQuotes: rejectedQuotes ?? this.rejectedQuotes,
    );
  }
}
