import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:whippy_bois/utlis/app_theme.dart';
import 'package:whippy_bois/web_admin/widgets/admin_shell.dart';
import 'package:whippy_bois/web_admin/drivers_managment.dart';
import 'package:whippy_bois/web_admin/event_requests.dart';
import 'package:whippy_bois/web_admin/Admin_notification_screen.dart';
import 'package:whippy_bois/web_admin/customer_req.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // â”€â”€ Real-time stream subscriptions â”€â”€
  StreamSubscription<QuerySnapshot>? _driversSub;
  StreamSubscription<QuerySnapshot>? _customersSub;
  StreamSubscription<QuerySnapshot>? _ordersSub;
  StreamSubscription<QuerySnapshot>? _eventsSub;
  StreamSubscription<QuerySnapshot>? _activitySub;
  StreamSubscription<QuerySnapshot>? _requestsSub;
  StreamSubscription<QuerySnapshot>? _notifsSub;
  StreamSubscription<QuerySnapshot>? _bookingsSub;
  StreamSubscription<QuerySnapshot>? _quoteHistorySub;
  StreamSubscription<QuerySnapshot>? _routesSub;

  // â”€â”€ Stats â”€â”€
  int _totalDrivers = 0;
  int _onlineDrivers = 0;
  int _totalCustomers = 0;
  int _newCustomersThisWeek = 0;
  int _activeOrders = 0;
  int _pendingOrders = 0;
  int _totalEvents = 0;
  int _newEventsThisWeek = 0;
  int _pendingRequests = 0;
  int _notificationsSentToday = 0;
  int _activeRoutes = 0;

  // â”€â”€ Recent activity â”€â”€
  List<_ActivityItem> _recentActivity = [];

  // â”€â”€ Quote dashboard parity â”€â”€
  int _totalQuotes = 0;
  int _pendingQuotes = 0;
  int _acceptedQuotes = 0;
  int _rejectedQuotes = 0;
  int _todayQuotes = 0;
  List<Map<String, dynamic>> _latestQuotes = [];
  List<Map<String, dynamic>> _quoteActivity = [];

  bool _isLoading = true;

  // â”€â”€ Admin name â”€â”€
  String _adminName = 'Admin';

  @override
  void initState() {
    super.initState();
    _loadAdminName();
    _startListeners();
  }

  @override
  void dispose() {
    _driversSub?.cancel();
    _customersSub?.cancel();
    _ordersSub?.cancel();
    _eventsSub?.cancel();
    _activitySub?.cancel();
    _requestsSub?.cancel();
    _notifsSub?.cancel();
    _bookingsSub?.cancel();
    _quoteHistorySub?.cancel();
    _routesSub?.cancel();
    super.dispose();
  }

  void _loadAdminName() {
    final user = _auth.currentUser;
    if (user != null) {
      setState(() {
        _adminName =
            user.displayName?.split(' ').first ??
            user.email?.split('@').first ??
            'Admin';
      });
    }
  }

  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  //  REAL-TIME LISTENERS
  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•

  void _startListeners() {
    _listenDrivers();
    _listenCustomers();
    _listenOrders();
    _listenEvents();
    _listenRequests();
    _listenNotifications();
    _listenActivity();
    _listenQuotes();
    _listenQuoteHistory();
    _listenActiveRoutes();
  }

  // 1. Drivers
  void _listenDrivers() {
    _driversSub = _firestore.collection('drivers').snapshots().listen((snap) {
      if (!mounted) return;
      final online = snap.docs
          .where(
            (d) =>
                (d.data() as Map)['status'] == 'on_route' ||
                (d.data() as Map)['status'] == 'online',
          )
          .length;
      setState(() {
        _totalDrivers = snap.docs.length;
        _onlineDrivers = online;
        _checkLoading();
      });
    });
  }

  // 2. Customers / users
  void _listenCustomers() {
    _customersSub = _firestore
        .collection('users')
        .snapshots()
        .listen(
          (snap) {
            if (!mounted) return;
            final oneWeekAgo = DateTime.now().subtract(const Duration(days: 7));
            final newThisWeek = snap.docs.where((d) {
              final data = d.data();
              final createdAt = data['createdAt'];
              if (createdAt is Timestamp) {
                return createdAt.toDate().isAfter(oneWeekAgo);
              }
              return false;
            }).length;

            setState(() {
              _totalCustomers = snap.docs.length;
              _newCustomersThisWeek = newThisWeek;
              _checkLoading();
            });
          },
          onError: (_) {
            // Fallback: try 'customers' collection
            _firestore.collection('customers').snapshots().listen((snap) {
              if (!mounted) return;
              final oneWeekAgo = DateTime.now().subtract(
                const Duration(days: 7),
              );
              final newThisWeek = snap.docs.where((d) {
                final data = d.data();
                final createdAt = data['createdAt'];
                if (createdAt is Timestamp) {
                  return createdAt.toDate().isAfter(oneWeekAgo);
                }
                return false;
              }).length;
              setState(() {
                _totalCustomers = snap.docs.length;
                _newCustomersThisWeek = newThisWeek;
                _checkLoading();
              });
            });
          },
        );
  }

  // 3. Orders
  void _listenOrders() {
    _ordersSub = _firestore
        .collection('orders')
        .snapshots()
        .listen(
          (snap) {
            if (!mounted) return;
            final active = snap.docs
                .where(
                  (d) =>
                      (d.data() as Map)['status'] == 'active' ||
                      (d.data() as Map)['status'] == 'in_progress',
                )
                .length;
            final pending = snap.docs
                .where((d) => (d.data() as Map)['status'] == 'pending')
                .length;
            setState(() {
              _activeOrders = active + pending;
              _pendingOrders = pending;
              _checkLoading();
            });
          },
          onError: (_) {
            // Try customer_requests as fallback for "orders"
            _requestsSub?.cancel();
            _listenRequests();
            setState(() => _checkLoading());
          },
        );
  }

  // 4. Events
  void _listenEvents() {
    _eventsSub = _firestore
        .collection('events')
        .snapshots()
        .listen(
          (snap) {
            if (!mounted) return;
            final oneWeekAgo = DateTime.now().subtract(const Duration(days: 7));
            final newThisWeek = snap.docs.where((d) {
              final data = d.data();
              final createdAt = data['createdAt'];
              if (createdAt is Timestamp) {
                return createdAt.toDate().isAfter(oneWeekAgo);
              }
              return false;
            }).length;
            setState(() {
              _totalEvents = snap.docs.length;
              _newEventsThisWeek = newThisWeek;
              _checkLoading();
            });
          },
          onError: (_) {
            setState(() => _checkLoading());
          },
        );
  }

  // 5. Customer requests (pending)
  void _listenRequests() {
    _requestsSub = _firestore
        .collection('customer_requests')
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .listen(
          (snap) {
            if (!mounted) return;
            setState(() {
              _pendingRequests = snap.docs.length;

              // Also use as "active orders" if orders collection doesn't exist
              if (_activeOrders == 0 && snap.docs.isNotEmpty) {
                _activeOrders = snap.docs.length;
                _pendingOrders = snap.docs.length;
              }
              _checkLoading();
            });
          },
          onError: (_) {
            // Fallback: route_responses
            _firestore
                .collection('route_responses')
                .where('status', isEqualTo: 'interested')
                .snapshots()
                .listen((snap) {
                  if (!mounted) return;
                  setState(() {
                    _pendingRequests = snap.docs.length;
                    _checkLoading();
                  });
                });
          },
        );
  }

  // 6. Notifications sent today
  void _listenNotifications() {
    final todayStart = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );
    _notifsSub = _firestore
        .collection('notifications')
        .where('sentAt', isGreaterThanOrEqualTo: Timestamp.fromDate(todayStart))
        .snapshots()
        .listen(
          (snap) {
            if (!mounted) return;
            setState(() {
              // Count only admin-sent notifications, not customer/driver alerts
              _notificationsSentToday = snap.docs.where((doc) {
                final d = doc.data();
                return d['source'] == 'admin_notification_control';
              }).length;
              _checkLoading();
            });
          },
          onError: (_) {
            setState(() => _checkLoading());
          },
        );
  }

  // 7. Recent activity â€” combine multiple sources
  void _listenActivity() {
    // Listen to notifications for activity feed
    _activitySub = _firestore
        .collection('notifications')
        .orderBy('sentAt', descending: true)
        .limit(10)
        .snapshots()
        .listen(
          (notifSnap) async {
            if (!mounted) return;

            // Only admin-relevant notifications in admin's activity feed
            final adminDocs = notifSnap.docs
                .where((doc) {
                  final d = doc.data();
                  final isSentByAdmin =
                      d['source'] == 'admin_notification_control';
                  final isForAdmin =
                      d['forAdmin'] == true || d['type'] == 'new_booking';
                  return isSentByAdmin || isForAdmin;
                })
                .take(3)
                .toList();

            List<_ActivityItem> activities = [];

            // From notifications
            for (final doc in adminDocs) {
              final d = doc.data();
              activities.add(
                _ActivityItem(
                  title: 'Notification sent',
                  subtitle:
                      '${d['targetName'] ?? d['streetName'] ?? 'Area'} â€” ${d['recipientCount'] ?? 0} customers',
                  time: d['sentAt'] is Timestamp
                      ? (d['sentAt'] as Timestamp).toDate()
                      : DateTime.now(),
                  icon: Icons.notifications_rounded,
                  color: AppColors.accent,
                ),
              );
            }

            // From drivers â€” recently online
            try {
              final driverSnap = await _firestore
                  .collection('drivers')
                  .orderBy('updatedAt', descending: true)
                  .limit(2)
                  .get();
              for (final doc in driverSnap.docs) {
                final d = doc.data();
                final status = d['status'] ?? 'offline';
                activities.add(
                  _ActivityItem(
                    title: status == 'on_route'
                        ? 'Driver started route'
                        : 'Driver status update',
                    subtitle: d['name'] ?? 'Driver',
                    time: d['updatedAt'] is Timestamp
                        ? (d['updatedAt'] as Timestamp).toDate()
                        : DateTime.now(),
                    icon: Icons.local_shipping_rounded,
                    color: status == 'on_route' ? Colors.green : Colors.blue,
                  ),
                );
              }
            } catch (_) {}

            // From customer_requests â€” recently added
            try {
              final reqSnap = await _firestore
                  .collection('customer_requests')
                  .orderBy('createdAt', descending: true)
                  .limit(2)
                  .get();
              for (final doc in reqSnap.docs) {
                final d = doc.data();
                activities.add(
                  _ActivityItem(
                    title: 'New customer request',
                    subtitle:
                        '${d['customerName'] ?? 'Customer'} â€” ${d['area'] ?? ''}',
                    time: d['createdAt'] is Timestamp
                        ? (d['createdAt'] as Timestamp).toDate()
                        : DateTime.now(),
                    icon: Icons.person_rounded,
                    color: Colors.orange,
                  ),
                );
              }
            } catch (_) {
              // try route_responses
              try {
                final rrSnap = await _firestore
                    .collection('route_responses')
                    .orderBy('respondedAt', descending: true)
                    .limit(2)
                    .get();
                for (final doc in rrSnap.docs) {
                  final d = doc.data();
                  activities.add(
                    _ActivityItem(
                      title: 'Customer responded',
                      subtitle:
                          '${d['customerName'] ?? 'Customer'} â€” ${d['area'] ?? ''}',
                      time: d['respondedAt'] is Timestamp
                          ? (d['respondedAt'] as Timestamp).toDate()
                          : DateTime.now(),
                      icon: Icons.person_rounded,
                      color: Colors.orange,
                    ),
                  );
                }
              } catch (_) {}
            }

            activities.sort((a, b) => b.time.compareTo(a.time));

            if (mounted) {
              setState(() {
                _recentActivity = activities.take(5).toList();
                _checkLoading();
              });
            }
          },
          onError: (_) {
            setState(() => _checkLoading());
          },
        );
  }

  String _quoteStatus(Map<String, dynamic> data) {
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

  // 8. Quote requests â€” web dashboard parity
  void _listenQuotes() {
    _bookingsSub = _firestore
        .collection('eventBookings')
        .orderBy('createdAt', descending: true)
        .limit(1000)
        .snapshots()
        .listen(
          (snap) {
            if (!mounted) return;
            final now = DateTime.now();
            var pending = 0;
            var accepted = 0;
            var rejected = 0;
            var today = 0;
            final latest = <Map<String, dynamic>>[];

            for (final doc in snap.docs) {
              final data = doc.data();
              data['id'] = doc.id;
              if (latest.length < 5) latest.add(data);

              switch (_quoteStatus(data)) {
                case 'pending':
                  pending++;
                  break;
                case 'accepted':
                  accepted++;
                  break;
                case 'rejected':
                  rejected++;
                  break;
              }

              final createdAt = data['createdAt'];
              if (createdAt is Timestamp) {
                final date = createdAt.toDate();
                if (date.year == now.year &&
                    date.month == now.month &&
                    date.day == now.day) {
                  today++;
                }
              }
            }

            setState(() {
              _totalQuotes = snap.docs.length;
              _pendingQuotes = pending;
              _acceptedQuotes = accepted;
              _rejectedQuotes = rejected;
              _todayQuotes = today;
              _latestQuotes = latest;
              _checkLoading();
            });
          },
          onError: (_) {
            setState(() => _checkLoading());
          },
        );
  }

  // 9. Quote status history
  void _listenQuoteHistory() {
    _quoteHistorySub = _firestore
        .collection('quote_status_history')
        .orderBy('createdAt', descending: true)
        .limit(8)
        .snapshots()
        .listen(
          (snap) {
            if (!mounted) return;
            setState(() {
              _quoteActivity = snap.docs
                  .map((doc) => <String, dynamic>{...doc.data(), 'id': doc.id})
                  .toList();
              _checkLoading();
            });
          },
          onError: (_) {
            setState(() => _checkLoading());
          },
        );
  }

  // 10. Active routes
  void _listenActiveRoutes() {
    _routesSub = _firestore
        .collection('active_routes')
        .where('status', isEqualTo: 'active')
        .snapshots()
        .listen(
          (snap) {
            if (!mounted) return;
            setState(() {
              _activeRoutes = snap.docs.length;
              _checkLoading();
            });
          },
          onError: (_) {
            setState(() => _checkLoading());
          },
        );
  }

  void _checkLoading() {
    if (_isLoading) setState(() => _isLoading = false);
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  String _formatCount(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return n.toString();
  }

  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  //  BUILD
  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•

  @override
  Widget build(BuildContext context) {
    return AdminShell(
      currentIndex: 0,
      title: 'Dashboard',
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildWelcomeRow(),
            const SizedBox(height: 24),
            _buildQuoteOverview(),
            const SizedBox(height: 20),
            _buildQuotePanels(),
            const SizedBox(height: 28),
            _buildStatCards(),
            const SizedBox(height: 28),
            _buildSecondaryStats(),
            const SizedBox(height: 28),
            _buildActivityAndQuickActions(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // â”€â”€ WELCOME ROW â”€â”€

  Widget _buildWelcomeRow() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 520;
        final title = Text(
          'Welcome back, $_adminName! ðŸ‘‹',
          style: GoogleFonts.poppins(
            fontSize: isNarrow ? 20 : 26,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        );
        final subtitle = Text(
          "Here's what's happening with your business today.",
          style: GoogleFonts.poppins(fontSize: 14, color: AppColors.textMuted),
        );
        final actions = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_onlineDrivers > 0)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: Colors.green.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Colors.green,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      '$_onlineDrivers driver${_onlineDrivers > 1 ? 's' : ''} live',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.green,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: () {
                setState(() => _isLoading = true);
                _driversSub?.cancel();
                _customersSub?.cancel();
                _ordersSub?.cancel();
                _eventsSub?.cancel();
                _activitySub?.cancel();
                _requestsSub?.cancel();
                _notifsSub?.cancel();
                _bookingsSub?.cancel();
                _quoteHistorySub?.cancel();
                _routesSub?.cancel();
                _startListeners();
              },
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Icon(
                  Icons.refresh_rounded,
                  color: AppColors.textMuted,
                  size: 18,
                ),
              ),
            ),
          ],
        );

        if (isNarrow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              title,
              const SizedBox(height: 4),
              subtitle,
              const SizedBox(height: 12),
              actions,
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [title, subtitle],
              ),
            ),
            actions,
          ],
        );
      },
    );
  }

  // â”€â”€ QUOTE OVERVIEW (WEB DASHBOARD PARITY) â”€â”€

  Widget _buildQuoteOverview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quote Overview',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'A snapshot of quote requests and customer responses.',
          style: GoogleFonts.poppins(fontSize: 12, color: AppColors.textMuted),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final maxW = constraints.maxWidth;
            final columns = maxW >= 1100
                ? 5
                : maxW >= 760
                ? 3
                : maxW < 380
                ? 1
                : 2;
            const spacing = 12.0;
            final width = (maxW - spacing * (columns - 1)) / columns;
            final cards = [
              _buildQuoteStatCard(
                title: 'Total Quotes',
                value: '$_totalQuotes',
                footnote: 'All-time requests',
                icon: Icons.description_rounded,
                color: AppColors.blue,
                width: width,
              ),
              _buildQuoteStatCard(
                title: 'Pending',
                value: '$_pendingQuotes',
                footnote: 'Awaiting review',
                icon: Icons.schedule_rounded,
                color: Colors.orange,
                width: width,
              ),
              _buildQuoteStatCard(
                title: 'Accepted',
                value: '$_acceptedQuotes',
                footnote: 'Confirmed bookings',
                icon: Icons.check_circle_rounded,
                color: Colors.green,
                width: width,
              ),
              _buildQuoteStatCard(
                title: 'Rejected',
                value: '$_rejectedQuotes',
                footnote: 'Declined requests',
                icon: Icons.cancel_rounded,
                color: Colors.red,
                width: width,
              ),
              _buildQuoteStatCard(
                title: "Today's Quotes",
                value: '$_todayQuotes',
                footnote: 'Received today',
                icon: Icons.calendar_month_rounded,
                color: Colors.purple,
                width: width,
              ),
            ];
            return Wrap(spacing: spacing, runSpacing: spacing, children: cards);
          },
        ),
      ],
    );
  }

  Widget _buildQuoteStatCard({
    required String title,
    required String value,
    required String footnote,
    required IconData icon,
    required Color color,
    required double width,
  }) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const Spacer(),
            ],
          ),
          const SizedBox(height: 12),
          _isLoading
              ? _shimmerBox(width: 50, height: 26)
              : Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
          const SizedBox(height: 2),
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            footnote,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: 9,
              color: color.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuotePanels() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final latest = _buildLatestRequestsCard();
        final activity = _buildQuoteActivityCard();
        if (constraints.maxWidth < 900) {
          return Column(
            children: [latest, const SizedBox(height: 16), activity],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 3, child: latest),
            const SizedBox(width: 16),
            Expanded(flex: 2, child: activity),
          ],
        );
      },
    );
  }

  Widget _buildPanelShell({
    required String title,
    required String subtitle,
    required IconData icon,
    required Widget child,
    Widget? trailing,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.accent, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null) trailing,
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _buildLatestRequestsCard() {
    return _buildPanelShell(
      title: 'Latest Requests',
      subtitle: 'Most recent quote requests',
      icon: Icons.receipt_long_rounded,
      trailing: TextButton(
        onPressed: () => Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const AdminEventRequestsScreen()),
        ),
        child: Text(
          'View all',
          style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.accent,
          ),
        ),
      ),
      child: _isLoading
          ? Column(
              children: List.generate(
                4,
                (_) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _shimmerBox(width: double.infinity, height: 44),
                ),
              ),
            )
          : _latestQuotes.isEmpty
          ? _buildQuoteEmpty(
              'No quote requests yet',
              'New requests will appear here as soon as they are submitted.',
            )
          : Column(
              children: _latestQuotes.asMap().entries.map((entry) {
                final quote = entry.value;
                return Column(
                  children: [
                    _buildLatestQuoteRow(quote),
                    if (entry.key != _latestQuotes.length - 1)
                      const Divider(color: AppColors.border, height: 14),
                  ],
                );
              }).toList(),
            ),
    );
  }

  Widget _buildLatestQuoteRow(Map<String, dynamic> quote) {
    final name = quote['userName']?.toString() ?? 'Customer';
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    final reference =
        (quote['referenceId'] ?? quote['reference_id'] ?? quote['id'] ?? '')
            .toString();
    final eventType = quote['eventType']?.toString() ?? 'Event';
    final status = _quoteStatus(quote);
    final statusColor = _quoteStatusColor(status);
    final createdAt = quote['createdAt'];

    return InkWell(
      onTap: () => Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const AdminEventRequestsScreen()),
      ),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.blue.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: Text(
                  initial,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.blue,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    '$reference â€¢ $eventType',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: AppColors.textMuted,
                    ),
                  ),
                  if (createdAt is Timestamp)
                    Text(
                      DateFormat(
                        'dd MMM yyyy, HH:mm',
                      ).format(createdAt.toDate()),
                      style: GoogleFonts.poppins(
                        fontSize: 9,
                        color: AppColors.textMuted,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _formatQuoteMoney(quote),
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _quoteStatusLabel(status),
                    style: GoogleFonts.poppins(
                      fontSize: 8,
                      fontWeight: FontWeight.w600,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuoteActivityCard() {
    return _buildPanelShell(
      title: 'Recent Activity',
      subtitle: 'Latest quote status changes',
      icon: Icons.history_rounded,
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.accent.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Container(
              width: 5,
              height: 5,
              decoration: const BoxDecoration(
                color: AppColors.accent,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              'Live',
              style: GoogleFonts.poppins(
                fontSize: 8,
                fontWeight: FontWeight.w700,
                color: AppColors.accent,
              ),
            ),
          ],
        ),
      ),
      child: _isLoading
          ? Column(
              children: List.generate(
                3,
                (_) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _shimmerBox(width: double.infinity, height: 34),
                ),
              ),
            )
          : _quoteActivity.isEmpty
          ? _buildQuoteEmpty(
              'No activity yet',
              'Quote status changes will appear here.',
            )
          : Column(
              children: _quoteActivity.asMap().entries.map((entry) {
                final item = entry.value;
                final status = (item['toStatus'] ?? 'pending')
                    .toString()
                    .toLowerCase();
                final color = _quoteStatusColor(
                  status == 'completed'
                      ? 'accepted'
                      : status == 'cancelled'
                      ? 'rejected'
                      : status == 'quoted' || status == 'quote_sent'
                      ? 'quote_sent'
                      : status,
                );
                final createdAt = item['createdAt'];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: (item['customerName'] ?? 'A customer')
                                        .toString(),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  TextSpan(
                                    text: ' ${_quoteActivityLabel(status)}',
                                    style: const TextStyle(
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                              style: GoogleFonts.poppins(fontSize: 11),
                            ),
                            if ((item['referenceId'] ?? '')
                                .toString()
                                .isNotEmpty)
                              Text(
                                item['referenceId'].toString(),
                                style: GoogleFonts.poppins(
                                  fontSize: 9,
                                  color: AppColors.blue,
                                ),
                              ),
                            if (createdAt is Timestamp)
                              Text(
                                _timeAgo(createdAt.toDate()),
                                style: GoogleFonts.poppins(
                                  fontSize: 9,
                                  color: AppColors.textMuted,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
    );
  }

  Widget _buildQuoteEmpty(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.inbox_rounded,
              size: 34,
              color: AppColors.textMuted.withValues(alpha: 0.35),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 10,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatQuoteMoney(Map<String, dynamic> quote) {
    final candidates = [
      quote['adminQuote'],
      quote['budget'],
      quote['budgetMax'],
      quote['budget_max'],
      quote['estimatedPrice'],
    ];
    for (final candidate in candidates) {
      if (candidate is num) {
        return 'Â£${candidate.toStringAsFixed(candidate % 1 == 0 ? 0 : 2)}';
      }
      if (candidate is String) {
        final cleaned = candidate.replaceAll(RegExp(r'[^0-9.]'), '').trim();
        final value = num.tryParse(cleaned);
        if (value != null) {
          return 'Â£${value.toStringAsFixed(value % 1 == 0 ? 0 : 2)}';
        }
      }
    }
    return 'Â£0';
  }

  Color _quoteStatusColor(String status) {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'quote_sent':
        return AppColors.blue;
      case 'accepted':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      default:
        return AppColors.textMuted;
    }
  }

  String _quoteStatusLabel(String status) {
    switch (status) {
      case 'pending':
        return 'PENDING';
      case 'quote_sent':
        return 'AWAITING';
      case 'accepted':
        return 'ACCEPTED';
      case 'rejected':
        return 'REJECTED';
      default:
        return status.toUpperCase();
    }
  }

  String _quoteActivityLabel(String status) {
    switch (status) {
      case 'pending':
        return 'submitted a new quote request';
      case 'quoted':
      case 'quote_sent':
        return 'received a quote';
      case 'completed':
      case 'accepted':
        return 'accepted their quote';
      case 'cancelled':
      case 'rejected':
        return 'rejected their quote';
      default:
        return 'updated a quote';
    }
  }

  // â”€â”€ MAIN STAT CARDS â”€â”€

  Widget _buildStatCards() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        int columns = 4;
        if (maxW < 360) {
          columns = 1;
        } else if (maxW < 700) {
          columns = 2;
        } else if (maxW < 1000) {
          columns = 2;
        }
        final spacing = 16.0;
        final cardWidth = (maxW - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            _buildStatCard(
              title: 'Total Drivers',
              value: _formatCount(_totalDrivers),
              icon: Icons.local_shipping_rounded,
              color: Colors.green,
              changeBadge: _onlineDrivers > 0
                  ? '$_onlineDrivers online now'
                  : 'All offline',
              badgeColor: _onlineDrivers > 0 ? Colors.green : Colors.grey,
              width: cardWidth,
              isLoading: _isLoading,
            ),
            _buildStatCard(
              title: 'Total Customers',
              value: _formatCount(_totalCustomers),
              icon: Icons.people_rounded,
              color: AppColors.blue,
              changeBadge: _newCustomersThisWeek > 0
                  ? '+$_newCustomersThisWeek this week'
                  : 'No new this week',
              badgeColor: _newCustomersThisWeek > 0
                  ? AppColors.blue
                  : Colors.grey,
              width: cardWidth,
              isLoading: _isLoading,
            ),
            _buildStatCard(
              title: 'Active Requests',
              value: _formatCount(_activeOrders),
              icon: Icons.shopping_bag_rounded,
              color: AppColors.accent,
              changeBadge: _pendingOrders > 0
                  ? '$_pendingOrders pending'
                  : 'All handled',
              badgeColor: _pendingOrders > 0 ? Colors.orange : Colors.green,
              width: cardWidth,
              isLoading: _isLoading,
            ),
            _buildStatCard(
              title: 'Events Booked',
              value: _formatCount(_totalEvents),
              icon: Icons.event_rounded,
              color: Colors.purple,
              changeBadge: _newEventsThisWeek > 0
                  ? '+$_newEventsThisWeek this week'
                  : 'No new this week',
              badgeColor: _newEventsThisWeek > 0 ? Colors.purple : Colors.grey,
              width: cardWidth,
              isLoading: _isLoading,
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required String changeBadge,
    required Color badgeColor,
    required double width,
    required bool isLoading,
  }) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, 6),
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
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const Spacer(),
              // Live dot for drivers
              if (title == 'Total Drivers' && _onlineDrivers > 0)
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          isLoading
              ? _shimmerBox(width: 60, height: 28)
              : Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
          const SizedBox(height: 2),
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 10),
          isLoading
              ? _shimmerBox(width: 90, height: 20)
              : Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    changeBadge,
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: badgeColor,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
        ],
      ),
    );
  }

  // â”€â”€ SECONDARY STATS ROW â”€â”€

  Widget _buildSecondaryStats() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth < 600 ? 2 : 4;
        final spacing = 12.0;
        final cardWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        final cards = [
          _buildSecondaryCard(
            icon: Icons.notifications_rounded,
            label: 'Notifications Today',
            value: _isLoading ? 'â€”' : '$_notificationsSentToday',
            color: AppColors.accent,
            width: cardWidth,
          ),
          _buildSecondaryCard(
            icon: Icons.hourglass_empty_rounded,
            label: 'Pending Requests',
            value: _isLoading ? 'â€”' : '$_pendingRequests',
            color: Colors.orange,
            width: cardWidth,
          ),
          _buildSecondaryCard(
            icon: Icons.route_rounded,
            label: 'Active Routes',
            value: _isLoading ? 'â€”' : '$_activeRoutes',
            color: Colors.green,
            width: cardWidth,
          ),
          _buildSecondaryCard(
            icon: Icons.streetview_rounded,
            label: 'Streets Managed',
            value: 'â€”',
            color: AppColors.blue,
            width: cardWidth,
            useStream: _firestore
                .collection('streets')
                .where('status', isEqualTo: 'active')
                .snapshots(),
          ),
        ];
        return Wrap(spacing: spacing, runSpacing: spacing, children: cards);
      },
    );
  }

  Widget _buildSecondaryCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    double? width,
    Stream<QuerySnapshot>? useStream,
  }) {
    return SizedBox(
      width: width,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  useStream != null
                      ? StreamBuilder<QuerySnapshot>(
                          stream: useStream,
                          builder: (ctx, snap) {
                            final count = snap.hasData
                                ? snap.data!.docs.length
                                : 0;
                            return Text(
                              '$count',
                              style: GoogleFonts.poppins(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: color,
                              ),
                            );
                          },
                        )
                      : Text(
                          value,
                          style: GoogleFonts.poppins(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: color,
                          ),
                        ),
                  Text(
                    label,
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: AppColors.textMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // â”€â”€ ACTIVITY + QUICK ACTIONS â”€â”€

  Widget _buildActivityAndQuickActions() {
    final activity = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Recent Activity',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppColors.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Live',
                    style: GoogleFonts.poppins(
                      fontSize: 9,
                      color: AppColors.accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: _isLoading
              ? Column(
                  children: List.generate(
                    3,
                    (i) => Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: _shimmerActivityRow(),
                    ),
                  ),
                )
              : _recentActivity.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: Text(
                      'No recent activity yet',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                )
              : Column(
                  children: _recentActivity.asMap().entries.map((entry) {
                    final i = entry.key;
                    final item = entry.value;
                    final isLast = i == _recentActivity.length - 1;
                    return Column(
                      children: [
                        _buildActivityRow(item),
                        if (!isLast)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Divider(color: AppColors.border, height: 1),
                          ),
                      ],
                    );
                  }).toList(),
                ),
        ),
      ],
    );

    final quickActions = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 14),
        _buildQuickAction(
          'Manage Drivers',
          Icons.local_shipping_rounded,
          Colors.green,
          () => Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const AdminDriversScreen()),
          ),
        ),
        const SizedBox(height: 8),
        _buildQuickAction(
          'View Events',
          Icons.event_rounded,
          AppColors.accent,
          () => Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const AdminEventRequestsScreen()),
          ),
        ),
        const SizedBox(height: 8),
        _buildQuickAction(
          'Send Notification',
          Icons.notifications_rounded,
          AppColors.blue,
          () => Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => const AdminNotificationControlScreen(),
            ),
          ),
        ),
        const SizedBox(height: 8),
        _buildQuickAction(
          'Customer Requests',
          Icons.inbox_rounded,
          Colors.orange,
          () => Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => const AdminCustomerRequestsScreen(),
            ),
          ),
        ),
        const SizedBox(height: 20),
        if (_pendingRequests > 0)
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => const AdminCustomerRequestsScreen(),
                ),
              ),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.orange.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.orange.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.warning_amber_rounded,
                        color: Colors.orange,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$_pendingRequests Pending Request${_pendingRequests > 1 ? 's' : ''}',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.orange,
                            ),
                          ),
                          Text(
                            'Customers waiting for assignment',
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
              ),
            ),
          ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 700) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [activity, const SizedBox(height: 24), quickActions],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 3, child: activity),
            const SizedBox(width: 20),
            Expanded(flex: 2, child: quickActions),
          ],
        );
      },
    );
  }

  Widget _buildActivityRow(_ActivityItem activity) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: activity.color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(activity.icon, color: activity.color, size: 18),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                activity.title,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                activity.subtitle,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            _timeAgo(activity.time),
            style: GoogleFonts.poppins(
              fontSize: 10,
              color: AppColors.textMuted,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickAction(
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                Icon(icon, color: color, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: color,
                    ),
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: color.withValues(alpha: 0.5),
                  size: 12,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // â”€â”€ SHIMMER / LOADING PLACEHOLDERS â”€â”€

  Widget _shimmerBox({required double width, required double height}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.border.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }

  Widget _shimmerActivityRow() {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.border.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _shimmerBox(width: 160, height: 12),
              const SizedBox(height: 6),
              _shimmerBox(width: 100, height: 10),
            ],
          ),
        ),
        _shimmerBox(width: 60, height: 24),
      ],
    );
  }
}

// â”€â”€ ACTIVITY ITEM MODEL â”€â”€

class _ActivityItem {
  final String title;
  final String subtitle;
  final DateTime time;
  final IconData icon;
  final Color color;

  _ActivityItem({
    required this.title,
    required this.subtitle,
    required this.time,
    required this.icon,
    required this.color,
  });
}
