import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:whippy_bois/utlis/app_theme.dart';
import 'package:whippy_bois/web_admin/widgets/admin_shell.dart';

class _FcmService {
  static const _serviceAccount = {
    "project_id": "whippy-bois",
    "private_key":
        "-----BEGIN PRIVATE KEY-----\nMIIEvQIBADANBgkqhkiG9w0BAQEFAASCBKcwggSjAgEAAoIBAQDOyrrz0Mf8Ckdr\nxSNT10VKd8e9vv9RTyEvAt+ipYCGFW0t3j9p9FkZ2CAw/CI08hudGrJhp2UnyKTG\nXkwEjlD5QqPd9wJ4DVmTmnuXTzSu697FIBX/yo10wLFPOgFM0em1mBlcIZTZoLgb\nmuX8o884tg4YXXpxo4z9G/h5D77y9GB7tzXdFnBMhUhOnvSr1x6ZLZt1m8DU6kYJ\nL2xSLJO6gtoVtIYt9Tv16Ytl5906fSbs+Dy/sQcI2WiGA2WDqhsh/Dax5NaYW5Lv\nHLVRA5xciayFE6YBox/iGNrnG/bBNvUpjdeU48OGJkvJSssy9TQwTXlbX0Kh3gfi\nYWtvKBeVAgMBAAECggEABUvW7vCtdoyS2LVDWt3cFfSsZnUyV9RFfs09ig5gFM8O\nrUqQaDfMYmeRJ4AFpkJ/J45r/ClL43F1mukGXGWCuGeXB9PQOd/pp+igercaG9LJ\nsVXJinQXHGLlB6juKJgFutNq7tujUtGVdYuJkWdmosay5LfcL3XnYgIp4nvfQZyp\n46T4jhv0eqKWJR4oFiI1snu5xy3yRCYGNTiqhOW3V8wtt5yBOIGK4XhUAZo+ZHHt\n2rL9BqaUVmWDzkzInlnf3G2DkHAdOsjtjbFnMx1Jun5EnL7cLCZ5z9QoodXn7L1C\nGrLOuEEDsQgc7rCa4XKDpweQudIsxtHG22RxtIyiIQKBgQDsfsAIyj7OSsmdqLj4\nJSn1c4+X7T1SviY3igSOZrnRlErImD+5lFi58l+XOPre50BAiXEMENBNJXA87Lcm\nAIAJGEce/PGADh4lzP/MRv6EjK4tyd2FRvr+B8Rcg15/hla+GWfayKZUBZNL3kAs\njwIYTfD7ks/U4cRyi0VfVolgUQKBgQDf2Ncd9lHwKHZhj6lA4sBnWDA85MKQ2S5O\nhDhAb6UNahX6ffTJZUIBl61q66/CNGFh1PLVOlazLmVAEHnwfOmF+yk8UXtvHFPL\nclfzaFqGzTBaz7qtgDhXzCaECJr1CNKDLPzSAePqk5eoLLHEiG+zQDPOe3pd0C6u\nGTfKXL5WBQKBgF+BKEfkdMyWQylaE6iSSYmH63stIVCi3YgcQo7HSU8rla/AXCuz\njsk46gWFyzntJXNqja6Ts6sT7WmNJsE//nStyzrmZxiRmvck/EAgg3Q/4682EDFc\nYsvnkxLRMn5JYApQ9DHUSecwgTVoQX49Gll6UFEoDqonqk+fkppXtg6hAoGAM2Tu\n5xMx9ujjXT0FyD8Hm/K0iJahUW574k0bOTgo9i6AQ1X+COt1vzXa/CyG2xj5ruOc\nqXZOh69EUfQ2ew/C8h8bdZzjsTwYxSJIrTstZbvguUjufH1u8kGOKkxrf4z6AGIo\n3fLPKIGglV1Fp3EH7Gj2PBc/niB5R0HE/HJUxR0CgYEAoLR6cnMreMWDFzIO61yp\ngO2Dp3Oa0+T1InvKkrMispgOxs2gbZQa2nBB4UcGMAB/oVeO+SwPIenzVxAsm5xR\nWApShm1HQG9DGSz73j+cHhd5s/xWK1qcSYhvEYbi38FFdI5b/EGWQKi0VqYBvzfL\nGuAaqIpMbduMQeC5eQmBR74=\n-----END PRIVATE KEY-----\n",
    "client_email":
        "firebase-adminsdk-fbsvc@whippy-bois.iam.gserviceaccount.com",
    "token_uri": "https://oauth2.googleapis.com/token",
  };

  static String? _cachedToken;
  static DateTime? _tokenExpiry;

  static Future<String?> _getToken() async {
    if (_cachedToken != null &&
        _tokenExpiry != null &&
        DateTime.now().isBefore(_tokenExpiry!)) {
      return _cachedToken;
    }
    try {
      final now = DateTime.now();
      final exp = now.add(const Duration(hours: 1));
      final jwt = JWT({
        'iss': _serviceAccount['client_email'],
        'sub': _serviceAccount['client_email'],
        'aud': _serviceAccount['token_uri'],
        'iat': now.millisecondsSinceEpoch ~/ 1000,
        'exp': exp.millisecondsSinceEpoch ~/ 1000,
        'scope': 'https://www.googleapis.com/auth/firebase.messaging',
      });
      final signed = jwt.sign(
          RSAPrivateKey(_serviceAccount['private_key']!),
          algorithm: JWTAlgorithm.RS256);
      final res = await http.post(
        Uri.parse(_serviceAccount['token_uri']!),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'grant_type':
              'urn:ietf:params:oauth:grant-type:jwt-bearer',
          'assertion': signed,
        },
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        _cachedToken = data['access_token'] as String;
        _tokenExpiry = now.add(
            Duration(seconds: (data['expires_in'] as int) - 60));
        return _cachedToken;
      }
    } catch (e) {
      debugPrint('FCM token error: $e');
    }
    return null;
  }

  /// Send notification to a topic (area-based)
  static Future<bool> sendToTopic({
    required String topic,
    required String title,
    required String body,
    Map<String, String> data = const {},
    String channelId = 'customer_alerts',
  }) async {
    try {
      final token = await _getToken();
      if (token == null) return false;

      final url =
          'https://fcm.googleapis.com/v1/projects/${_serviceAccount["project_id"]!}/messages:send';

      final res = await http.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'message': {
            'topic': topic,
            'notification': {'title': title, 'body': body},
            'data': data,
            'android': {
              'priority': 'high',
              'notification': {
                'sound': 'default',
                'channel_id': channelId,
              },
            },
            'apns': {
              'payload': {
                'aps': {'sound': 'default', 'badge': 1},
              },
            },
          },
        }),
      );
      return res.statusCode == 200;
    } catch (e) {
      debugPrint('sendToTopic error: $e');
      return false;
    }
  }

  /// Send to specific device token
  static Future<bool> sendToToken({
    required String fcmToken,
    required String title,
    required String body,
    Map<String, String> data = const {},
  }) async {
    try {
      final token = await _getToken();
      if (token == null) return false;

      final url =
          'https://fcm.googleapis.com/v1/projects/${_serviceAccount["project_id"]!}/messages:send';

      final res = await http.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'message': {
            'token': fcmToken,
            'notification': {'title': title, 'body': body},
            'data': data,
            'android': {
              'priority': 'high',
              'notification': {'sound': 'default'},
            },
          },
        }),
      );
      return res.statusCode == 200;
    } catch (e) {
      debugPrint('sendToToken error: $e');
      return false;
    }
  }
}

// ══════════════════════════════════════════════════════
//  MODELS
// ══════════════════════════════════════════════════════

class NotificationRecord {
  final String id;
  final String title;
  final String body;
  final String targetType; // 'area', 'street', 'all', 'driver'
  final String targetId;
  final String targetName;
  final String status; // 'sent', 'failed', 'scheduled', 'pending'
  final int recipientCount;
  final DateTime sentAt;
  final String sentBy;
  final String? topic;

  NotificationRecord({
    required this.id,
    required this.title,
    required this.body,
    required this.targetType,
    required this.targetId,
    required this.targetName,
    required this.status,
    required this.recipientCount,
    required this.sentAt,
    required this.sentBy,
    this.topic,
  });

  factory NotificationRecord.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return NotificationRecord(
      id: doc.id,
      title: d['title'] ?? d['message']?.toString().split('\n').first ?? '',
      body: d['body'] ?? d['message'] ?? '',
      targetType: d['targetType'] ?? 'area',
      targetId: d['targetId'] ?? d['streetId'] ?? '',
      targetName: d['targetName'] ?? d['streetName'] ?? d['area'] ?? '',
      status: d['status'] ?? 'sent',
      recipientCount: d['recipientCount'] ?? 0,
      sentAt: d['sentAt'] is Timestamp
          ? (d['sentAt'] as Timestamp).toDate()
          : DateTime.now(),
      sentBy: d['sentBy'] ?? 'admin',
      topic: d['topic'],
    );
  }
}

class AreaModel {
  final String id;
  final String name;
  final String city;
  final int customerCount;
  final bool isActive;

  AreaModel({
    required this.id,
    required this.name,
    required this.city,
    required this.customerCount,
    required this.isActive,
  });
}

// ══════════════════════════════════════════════════════
//  SCREEN
// ══════════════════════════════════════════════════════

class AdminNotificationControlScreen extends StatefulWidget {
  const AdminNotificationControlScreen({super.key});

  @override
  State<AdminNotificationControlScreen> createState() =>
      _AdminNotificationControlScreenState();
}

class _AdminNotificationControlScreenState
    extends State<AdminNotificationControlScreen>
    with SingleTickerProviderStateMixin {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  late TabController _tabController;

  // Data
  List<AreaModel> _areas = [];
  List<Map<String, dynamic>> _streets = [];
  List<NotificationRecord> _notifHistory = [];
  bool _isLoading = true;
  bool _isSending = false;

  // Streams
  StreamSubscription<QuerySnapshot>? _historySub;

  // Compose form
  final TextEditingController _titleCtrl =
      TextEditingController(text: '🚚 Driver is coming!');
  final TextEditingController _bodyCtrl = TextEditingController(
      text: 'Driver will be in your area soon. Get ready!');
  final TextEditingController _customTopicCtrl =
      TextEditingController();

  String _targetType = 'area'; // 'area', 'street', 'all', 'custom'
  String _audience = 'customer'; // 'customer' | 'driver'
  String? _selectedAreaId;
  String? _selectedStreetId;
  Set<String> _selectedAreaIds = {};
  bool _sendToAll = false;

  // Quick message templates
  final List<Map<String, String>> _templates = [
    {
      'title': '🚚 Driver Coming!',
      'body': 'Your driver is heading to your area. Be ready!'
    },
    {
      'title': '📍 Driver Nearby',
      'body': 'Driver is just 100 yards away. Come outside now!'
    },
    {
      'title': '⏰ Reminder',
      'body': 'Driver will visit your area today. Don\'t miss it!'
    },
    {
      'title': '✅ Delivery Update',
      'body': 'Your area is next on the route. Approx 15 mins!'
    },
    {
      'title': '🔔 Service Alert',
      'body': 'Driver service available in your area today!'
    },
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
    _listenHistory();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _historySub?.cancel();
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    _customTopicCtrl.dispose();
    super.dispose();
  }

  // ── DATA LOADING ──

  Future<void> _loadData() async {
    try {
      // Load streets to derive areas
      final streetsSnap = await _firestore
          .collection('streets')
          .where('status', isEqualTo: 'active')
          .get();

      // Group by area
      final Map<String, AreaModel> areaMap = {};
      final streetList = <Map<String, dynamic>>[];

      for (final doc in streetsSnap.docs) {
        final d = doc.data() as Map<String, dynamic>;
        final area = d['area'] as String? ?? 'Unknown';
        final city = d['city'] as String? ?? '';
        final customers = d['customers'] as int? ??
            d['customerCount'] as int? ?? 0;

        streetList.add({...d, 'id': doc.id});

        if (!areaMap.containsKey(area)) {
          areaMap[area] = AreaModel(
            id: area.toLowerCase().replaceAll(' ', '_'),
            name: area,
            city: city,
            customerCount: customers,
            isActive: true,
          );
        } else {
          // Merge customer counts
          final existing = areaMap[area]!;
          areaMap[area] = AreaModel(
            id: existing.id,
            name: existing.name,
            city: existing.city,
            customerCount: existing.customerCount + customers,
            isActive: existing.isActive,
          );
        }
      }

      if (mounted) {
        setState(() {
          _areas = areaMap.values.toList()
            ..sort((a, b) => a.name.compareTo(b.name));
          _streets = streetList;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _listenHistory() {
    _historySub = _firestore
        .collection('notifications')
        .orderBy('sentAt', descending: true)
        .limit(50)
        .snapshots()
        .listen((snap) {
      if (!mounted) return;
      setState(() {
        _notifHistory =
            snap.docs.map(NotificationRecord.fromFirestore).toList();
      });
    });
  }

  // ── SEND NOTIFICATION ──

  Future<void> _sendNotification() async {
    final title = _titleCtrl.text.trim();
    final body = _bodyCtrl.text.trim();

    if (title.isEmpty || body.isEmpty) {
      _showSnack('Please enter title and message', isError: true);
      return;
    }

    if (_audience == 'customer') {
      if (!_sendToAll &&
          _targetType == 'area' &&
          _selectedAreaIds.isEmpty) {
        _showSnack('Please select at least one area', isError: true);
        return;
      }

      if (_targetType == 'street' && _selectedStreetId == null) {
        _showSnack('Please select a street', isError: true);
        return;
      }

      if (_targetType == 'custom' &&
          _customTopicCtrl.text.trim().isEmpty) {
        _showSnack('Please enter a custom topic', isError: true);
        return;
      }
    }

    setState(() => _isSending = true);

    try {
      if (_audience == 'driver') {
        await _sendToDrivers(title, body);
        return;
      }

      int totalSent = 0;
      int totalRecipients = 0;
      List<String> sentTopics = [];

      if (_sendToAll) {
        // Send to ALL areas
        for (final area in _areas) {
          final topic =
              'area_${area.id.toLowerCase().replaceAll(' ', '_')}';
          final success = await _FcmService.sendToTopic(
            topic: topic,
            title: title,
            body: body,
            data: {
              'type': 'admin_notification',
              'targetType': 'area',
              'targetId': area.id,
              'targetName': area.name,
              'audience': 'customer',
            },
            channelId: 'customer_alerts',
          );
          if (success) {
            totalSent++;
            totalRecipients += area.customerCount;
            sentTopics.add(topic);
          }
        }

        await _saveNotification(
          title: title,
          body: body,
          targetType: 'all',
          targetId: 'all',
          targetName: 'All Areas',
          recipients: totalRecipients,
          topic: 'all_areas',
          status: totalSent > 0 ? 'sent' : 'failed',
        );
      } else if (_targetType == 'area') {
        // Send to selected areas
        for (final areaId in _selectedAreaIds) {
          final area = _areas.firstWhere((a) => a.id == areaId,
              orElse: () => AreaModel(
                  id: areaId,
                  name: areaId,
                  city: '',
                  customerCount: 0,
                  isActive: true));
          final topic =
              'area_${areaId.toLowerCase().replaceAll(' ', '_')}';
          final success = await _FcmService.sendToTopic(
            topic: topic,
            title: title,
            body: body,
            data: {
              'type': 'admin_notification',
              'targetType': 'area',
              'targetId': areaId,
              'targetName': area.name,
              'audience': 'customer',
            },
            channelId: 'customer_alerts',
          );
          totalRecipients += area.customerCount;

          await _saveNotification(
            title: title,
            body: body,
            targetType: 'area',
            targetId: areaId,
            targetName: area.name,
            recipients: area.customerCount,
            topic: topic,
            status: success ? 'sent' : 'failed',
          );
          if (success) totalSent++;
        }
      } else if (_targetType == 'street') {
        final street = _streets
            .firstWhere((s) => s['id'] == _selectedStreetId);
        final streetId = street['id'] as String;
        final streetName = street['name'] as String;
        final topic = 'street_$streetId';

        final success = await _FcmService.sendToTopic(
          topic: topic,
          title: title,
          body: body,
          data: {
            'type': 'admin_notification',
            'targetType': 'street',
            'targetId': streetId,
            'targetName': streetName,
            'audience': 'customer',
          },
          channelId: 'customer_alerts',
        );

        await _saveNotification(
          title: title,
          body: body,
          targetType: 'street',
          targetId: streetId,
          targetName: streetName,
          recipients: street['customers'] ?? 0,
          topic: topic,
          status: success ? 'sent' : 'failed',
        );
        if (success) totalSent++;
      } else if (_targetType == 'custom') {
        final topic = _customTopicCtrl.text.trim();
        final success = await _FcmService.sendToTopic(
          topic: topic,
          title: title,
          body: body,
          data: {
            'type': 'admin_notification',
            'targetType': 'custom',
            'targetId': topic,
            'targetName': topic,
            'audience': 'customer',
          },
          channelId: 'customer_alerts',
        );

        await _saveNotification(
          title: title,
          body: body,
          targetType: 'custom',
          targetId: topic,
          targetName: topic,
          recipients: 0,
          topic: topic,
          status: success ? 'sent' : 'failed',
        );
        if (success) totalSent++;
      }

      if (totalSent > 0) {
        _showSnack(
            '✅ Notification sent to $totalSent area(s) — ~$totalRecipients customers');
      } else {
        _showSnack('❌ Failed to send notifications', isError: true);
      }
    } catch (e) {
      _showSnack('Error: $e', isError: true);
    } finally {
      setState(() => _isSending = false);
    }
  }

  Future<void> _sendToDrivers(String title, String body) async {
    final success = await _FcmService.sendToTopic(
      topic: 'all_drivers',
      title: title,
      body: body,
      data: {
        'type': 'admin_notification',
        'targetType': 'all_drivers',
        'audience': 'driver',
      },
      channelId: 'driver_alerts',
    );

    final drivers = await _firestore.collection('drivers').get();
    for (final doc in drivers.docs) {
      await _firestore.collection('notifications').add({
        'title': title,
        'body': body,
        'message': body,
        'driverId': doc.id,
        'audience': 'driver',
        'forDriver': true,
        'forCustomer': false,
        'targetType': 'all_drivers',
        'targetId': 'all_drivers',
        'targetName': 'All Drivers',
        'topic': 'all_drivers',
        'recipientCount': drivers.size,
        'status': success ? 'sent' : 'failed',
        'type': 'admin_notification',
        'read': false,
        'sentAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
        'sentBy': _auth.currentUser?.email ?? 'admin',
        'source': 'admin_notification_control',
      });
    }

    if (mounted) {
      _titleCtrl.clear();
      _bodyCtrl.clear();
      _showSnack(success
          ? 'Sent to ${drivers.size} driver${drivers.size == 1 ? '' : 's'}'
          : 'Saved for drivers, but push delivery failed');
    }
  }

  Future<void> _saveNotification({
    required String title,
    required String body,
    required String targetType,
    required String targetId,
    required String targetName,
    required int recipients,
    required String topic,
    required String status,
  }) async {
    await _firestore.collection('notifications').add({
      'title': title,
      'body': body,
      'message': body,
      'targetType': targetType,
      'targetId': targetId,
      'targetName': targetName,
      'topic': topic,
      'recipientCount': recipients,
      'status': status,
      'audience': 'customer',
      'forCustomer': true,
      'forDriver': false,
      'type': 'admin_notification',
      'read': false,
      'sentAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
      'sentBy': _auth.currentUser?.email ?? 'admin',
      'source': 'admin_notification_control',
    });
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.poppins(fontSize: 13)),
      backgroundColor:
          isError ? Colors.red.shade700 : Colors.green.shade700,
      behavior: SnackBarBehavior.floating,
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    ));
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  int get _totalAreaCustomers =>
      _areas.fold(0, (sum, a) => sum + a.customerCount);

  // ══════════════════════════════════════════════════════
  //  BUILD
  // ══════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    return AdminShell(
      currentIndex: 5,
      title: 'Notifications',
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: AnimatedBuilder(
              animation: _tabController,
              builder: (context, _) {
                return Row(
                  children: [
                    Expanded(
                      child: _mainTabChip(
                        index: 0,
                        label: 'Send',
                        icon: Icons.send_rounded,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _mainTabChip(
                        index: 1,
                        label: 'History',
                        icon: Icons.history_rounded,
                        badge: _notifHistory.isNotEmpty
                            ? '${_notifHistory.length}'
                            : null,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          Expanded(
            child: _isLoading
                ? Center(
                    child: CircularProgressIndicator(
                        color: AppColors.accent))
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _buildSendTab(),
                      _buildHistoryTab(),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _mainTabChip({
    required int index,
    required String label,
    required IconData icon,
    String? badge,
  }) {
    final selected = _tabController.index == index;
    return GestureDetector(
      onTap: () {
        if (_tabController.index != index) {
          _tabController.animateTo(index);
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  colors: [AppColors.accent, AppColors.blue])
              : null,
          color: selected ? null : Colors.black.withOpacity(0.2),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? Colors.transparent : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 16,
                color: selected ? Colors.white : AppColors.textMuted),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : AppColors.textMuted,
              ),
            ),
            if (badge != null) ...[
              const SizedBox(width: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.white.withOpacity(0.25)
                      : AppColors.accent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════
  //  TAB 1: SEND NOTIFICATION
  // ══════════════════════════════════════════════════════

  Widget _buildSendTab() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 720;
        final compose = SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.all(isNarrow ? 16 : 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildComposeHeader(isNarrow: isNarrow),
              const SizedBox(height: 20),
              _buildAudienceSelector(),
              const SizedBox(height: 20),
              _buildTemplates(),
              const SizedBox(height: 20),
              _buildMessageComposer(),
              const SizedBox(height: 20),
              if (_audience == 'customer') ...[
                _buildTargetSelector(),
                const SizedBox(height: 24),
              ],
              _buildSendButton(),
              const SizedBox(height: 24),
            ],
          ),
        );

        final preview = SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.all(isNarrow ? 16 : 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildPreviewCard(),
              const SizedBox(height: 20),
              _buildAreaStatsPanel(),
            ],
          ),
        );

        if (isNarrow) {
          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildComposeHeader(isNarrow: true),
                      const SizedBox(height: 20),
                      _buildAudienceSelector(),
                      const SizedBox(height: 20),
                      _buildTemplates(),
                      const SizedBox(height: 20),
                      _buildMessageComposer(),
                      const SizedBox(height: 20),
                      if (_audience == 'customer') ...[
                        _buildTargetSelector(),
                        const SizedBox(height: 24),
                      ],
                      _buildSendButton(),
                      const SizedBox(height: 24),
                      _buildPreviewCard(),
                      const SizedBox(height: 20),
                      _buildAreaStatsPanel(),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 3, child: compose),
            Container(
              width: 300,
              decoration: BoxDecoration(
                border: Border(left: BorderSide(color: AppColors.border)),
              ),
              child: preview,
            ),
          ],
        );
      },
    );
  }

  Widget _buildAudienceSelector() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Send to',
              style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _audienceChip(
                  value: 'customer',
                  label: 'Customers',
                  icon: Icons.people_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _audienceChip(
                  value: 'driver',
                  label: 'Drivers',
                  icon: Icons.local_shipping_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _audienceChip({
    required String value,
    required String label,
    required IconData icon,
  }) {
    final selected = _audience == value;
    return GestureDetector(
      onTap: () => setState(() => _audience = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  colors: [AppColors.accent, AppColors.blue])
              : null,
          color: selected ? null : Colors.black.withOpacity(0.2),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? Colors.transparent : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 16,
                color: selected ? Colors.white : AppColors.textMuted),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComposeHeader({bool isNarrow = false}) {
    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Compose Notification',
            style: GoogleFonts.poppins(
                fontSize: isNarrow ? 18 : 22,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary)),
        Text(
          '${_areas.length} areas • $_totalAreaCustomers total customers',
          style: GoogleFonts.poppins(
              fontSize: 13, color: AppColors.textMuted),
        ),
      ],
    );

    final badges = Wrap(
      spacing: 10,
      runSpacing: 8,
      children: [
        _statBadge(Icons.people_rounded, '$_totalAreaCustomers', 'Reachable',
            AppColors.accent),
        _statBadge(Icons.location_city_rounded, '${_areas.length}', 'Areas',
            AppColors.blue),
      ],
    );

    if (isNarrow) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          titleBlock,
          const SizedBox(height: 12),
          badges,
        ],
      );
    }

    return Row(
      children: [
        Expanded(child: titleBlock),
        const SizedBox(width: 12),
        badges,
      ],
    );
  }

  Widget _statBadge(
      IconData icon, String value, String label, Color color) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value,
                  style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: color)),
              Text(label,
                  style: GoogleFonts.poppins(
                      fontSize: 9, color: AppColors.textMuted)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTemplates() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.flash_on_rounded,
                color: AppColors.accent, size: 16),
            const SizedBox(width: 6),
            Text('Quick Templates',
                style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary)),
          ],
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final narrow = constraints.maxWidth < 420;
            if (narrow) {
              return Column(
                children: _templates
                    .map((t) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _templateChip(t, fullWidth: true),
                        ))
                    .toList(),
              );
            }
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _templates
                    .map((t) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: _templateChip(t),
                        ))
                    .toList(),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _templateChip(Map<String, String> t, {bool fullWidth = false}) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _titleCtrl.text = t['title']!;
          _bodyCtrl.text = t['body']!;
        });
      },
      child: Container(
        width: fullWidth ? double.infinity : 200,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t['title']!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary)),
            const SizedBox(height: 2),
            Text(t['body']!,
                style: GoogleFonts.poppins(
                    fontSize: 10, color: AppColors.textMuted),
                maxLines: fullWidth ? 2 : 1,
                overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageComposer() {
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
              const Icon(Icons.edit_rounded,
                  color: AppColors.accent, size: 16),
              const SizedBox(width: 8),
              Text('Message Content',
                  style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary)),
            ],
          ),
          const SizedBox(height: 14),

          // Title field
          Text('Notification Title',
              style: GoogleFonts.poppins(
                  fontSize: 12, color: AppColors.textMuted)),
          const SizedBox(height: 6),
          _inputField(
            controller: _titleCtrl,
            hint: 'e.g. 🚚 Driver is coming!',
            icon: Icons.title_rounded,
          ),
          const SizedBox(height: 14),

          // Body field
          Text('Message Body',
              style: GoogleFonts.poppins(
                  fontSize: 12, color: AppColors.textMuted)),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: TextField(
              controller: _bodyCtrl,
              maxLines: 4,
              minLines: 3,
              style: GoogleFonts.poppins(
                  color: AppColors.textPrimary, fontSize: 14),
              onChanged: (_) => setState(() {}),
              textAlignVertical: TextAlignVertical.top,
              decoration: InputDecoration(
                hintText: 'Enter your message here...',
                hintStyle: GoogleFonts.poppins(
                    color: AppColors.textMuted, fontSize: 13),
                prefixIcon: const Align(
                  alignment: Alignment.topCenter,
                  widthFactor: 1.0,
                  heightFactor: 1.0,
                  child: Padding(
                    padding: EdgeInsets.only(top: 14, left: 8, right: 8),
                    child: Icon(Icons.message_rounded,
                        color: AppColors.accent, size: 18),
                  ),
                ),
                prefixIconConstraints: const BoxConstraints(
                  minWidth: 40,
                  minHeight: 40,
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.fromLTRB(0, 14, 12, 14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTargetSelector() {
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
              const Icon(Icons.my_location_rounded,
                  color: AppColors.blue, size: 16),
              const SizedBox(width: 8),
              Text('Target Audience',
                  style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary)),
            ],
          ),
          const SizedBox(height: 14),

          // Send to all toggle
          GestureDetector(
            onTap: () => setState(() => _sendToAll = !_sendToAll),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _sendToAll
                    ? AppColors.accent.withOpacity(0.1)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _sendToAll
                      ? AppColors.accent.withOpacity(0.5)
                      : AppColors.border,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: _sendToAll
                          ? AppColors.accent
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: _sendToAll
                            ? AppColors.accent
                            : AppColors.textMuted,
                        width: 1.5,
                      ),
                    ),
                    child: _sendToAll
                        ? const Icon(Icons.check_rounded,
                            size: 14, color: Colors.white)
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('🌍 Send to ALL customers',
                            style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: _sendToAll
                                    ? AppColors.textPrimary
                                    : AppColors.textMuted)),
                        Text(
                          'Notify all $_totalAreaCustomers customers across ${_areas.length} areas',
                          style: GoogleFonts.poppins(
                              fontSize: 11,
                              color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  if (_sendToAll)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text('$_totalAreaCustomers people',
                          style: GoogleFonts.poppins(
                              fontSize: 10,
                              color: AppColors.accent,
                              fontWeight: FontWeight.w600)),
                    ),
                ],
              ),
            ),
          ),

          if (!_sendToAll) ...[
            const SizedBox(height: 16),

            // Target type selector
            Row(
              children: [
                _typeBtn('area', '📍 By Area'),
                const SizedBox(width: 8),
                _typeBtn('street', '🛣️ By Street'),
                const SizedBox(width: 8),
                _typeBtn('custom', '⚙️ Custom Topic'),
              ],
            ),

            const SizedBox(height: 14),

            if (_targetType == 'area') _buildAreaSelector(),
            if (_targetType == 'street') _buildStreetSelector(),
            if (_targetType == 'custom') _buildCustomTopicField(),
          ],
        ],
      ),
    );
  }

  Widget _typeBtn(String value, String label) {
    final isSelected = _targetType == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() {
          _targetType = value;
          _selectedAreaIds.clear();
          _selectedStreetId = null;
        }),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            gradient: isSelected
                ? const LinearGradient(
                    colors: [AppColors.accent, AppColors.blue])
                : null,
            color: isSelected ? null : Colors.black.withOpacity(0.2),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected
                  ? Colors.transparent
                  : AppColors.border,
            ),
          ),
          child: Center(
            child: Text(label,
                style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: isSelected
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: isSelected
                        ? Colors.white
                        : AppColors.textMuted)),
          ),
        ),
      ),
    );
  }

  Widget _buildAreaSelector() {
    if (_areas.isEmpty) {
      return Text('No areas found',
          style: GoogleFonts.poppins(
              fontSize: 12, color: AppColors.textMuted));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Select Areas (multi-select):',
                style: GoogleFonts.poppins(
                    fontSize: 12, color: AppColors.textMuted)),
            const Spacer(),
            GestureDetector(
              onTap: () => setState(() {
                if (_selectedAreaIds.length == _areas.length) {
                  _selectedAreaIds.clear();
                } else {
                  _selectedAreaIds =
                      _areas.map((a) => a.id).toSet();
                }
              }),
              child: Text(
                _selectedAreaIds.length == _areas.length
                    ? 'Deselect all'
                    : 'Select all',
                style: GoogleFonts.poppins(
                    fontSize: 11, color: AppColors.accent),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _areas.map((area) {
            final isSelected = _selectedAreaIds.contains(area.id);
            return GestureDetector(
              onTap: () => setState(() {
                isSelected
                    ? _selectedAreaIds.remove(area.id)
                    : _selectedAreaIds.add(area.id);
              }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.accent.withOpacity(0.15)
                      : Colors.black.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.accent.withOpacity(0.5)
                        : AppColors.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isSelected)
                      Padding(
                        padding: const EdgeInsets.only(right: 5),
                        child: Icon(Icons.check_rounded,
                            size: 12,
                            color: AppColors.accent),
                      ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(area.name,
                            style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isSelected
                                    ? AppColors.textPrimary
                                    : AppColors.textMuted)),
                        Text('${area.customerCount} customers',
                            style: GoogleFonts.poppins(
                                fontSize: 9,
                                color: isSelected
                                    ? AppColors.accent
                                    : AppColors.textMuted
                                        .withOpacity(0.6))),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        if (_selectedAreaIds.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.accent.withOpacity(0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${_selectedAreaIds.length} areas selected • ~${_areas.where((a) => _selectedAreaIds.contains(a.id)).fold(0, (s, a) => s + a.customerCount)} customers',
              style: GoogleFonts.poppins(
                  fontSize: 11, color: AppColors.accent),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildStreetSelector() {
    if (_streets.isEmpty) {
      return Text('No streets found',
          style: GoogleFonts.poppins(
              fontSize: 12, color: AppColors.textMuted));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Select Street:',
            style: GoogleFonts.poppins(
                fontSize: 12, color: AppColors.textMuted)),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedStreetId,
              hint: Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Text('Choose a street...',
                    style: GoogleFonts.poppins(
                        fontSize: 13, color: AppColors.textMuted)),
              ),
              isExpanded: true,
              dropdownColor: const Color(0xFF0D1824),
              borderRadius: BorderRadius.circular(12),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              items: _streets.map((street) {
                return DropdownMenuItem<String>(
                  value: street['id'] as String,
                  child: Row(
                    children: [
                      const Icon(Icons.streetview_rounded,
                          size: 14, color: AppColors.accent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(street['name'] ?? '',
                                style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    color: AppColors.textPrimary)),
                            Text(
                                '${street['area']} • ${street['customers'] ?? 0} customers',
                                style: GoogleFonts.poppins(
                                    fontSize: 10,
                                    color: AppColors.textMuted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
              onChanged: (v) =>
                  setState(() => _selectedStreetId = v),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCustomTopicField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Custom FCM Topic:',
            style: GoogleFonts.poppins(
                fontSize: 12, color: AppColors.textMuted)),
        const SizedBox(height: 6),
        _inputField(
          controller: _customTopicCtrl,
          hint: 'e.g. street_abc123_proximity',
          icon: Icons.tag_rounded,
        ),
        const SizedBox(height: 6),
        Text(
          'Customers must be subscribed to this exact topic',
          style: GoogleFonts.poppins(
              fontSize: 10, color: AppColors.textMuted),
        ),
      ],
    );
  }

  Widget _buildSendButton() {
    final canSend = _titleCtrl.text.isNotEmpty &&
        _bodyCtrl.text.isNotEmpty &&
        (_sendToAll ||
            (_targetType == 'area' && _selectedAreaIds.isNotEmpty) ||
            (_targetType == 'street' && _selectedStreetId != null) ||
            (_targetType == 'custom' &&
                _customTopicCtrl.text.isNotEmpty));

    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        gradient: canSend
            ? const LinearGradient(
                colors: [AppColors.accent, AppColors.blue])
            : null,
        color: canSend ? null : AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: canSend
            ? null
            : Border.all(color: AppColors.border),
        boxShadow: canSend
            ? [
                BoxShadow(
                  color: AppColors.accent.withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ]
            : [],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: canSend && !_isSending ? _sendNotification : null,
          borderRadius: BorderRadius.circular(16),
          child: Center(
            child: _isSending
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2.5),
                      ),
                      const SizedBox(width: 12),
                      Text('Sending...',
                          style: GoogleFonts.poppins(
                              fontSize: 15,
                              color: Colors.white,
                              fontWeight: FontWeight.w600)),
                    ],
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.send_rounded,
                        color:
                            canSend ? Colors.white : AppColors.textMuted,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        canSend
                            ? 'Send Notification Now'
                            : 'Fill in all fields to send',
                        style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: canSend
                                ? Colors.white
                                : AppColors.textMuted),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  // ── PREVIEW CARD ──

  Widget _buildPreviewCard() {
    return Container(
      padding: const EdgeInsets.all(16),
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
              const Icon(Icons.phone_android_rounded,
                  color: AppColors.accent, size: 15),
              const SizedBox(width: 6),
              Text('Notification Preview',
                  style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary)),
            ],
          ),
          const SizedBox(height: 12),
          // Phone mockup notification
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.3),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: AppColors.border.withOpacity(0.5)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [AppColors.accent, AppColors.blue]),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.local_shipping_rounded,
                      color: Colors.white, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _titleCtrl.text.isEmpty
                            ? 'Notification title...'
                            : _titleCtrl.text,
                        style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _bodyCtrl.text.isEmpty
                            ? 'Message body...'
                            : _bodyCtrl.text,
                        style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: AppColors.textMuted),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text('WhippyBois • now',
                          style: GoogleFonts.poppins(
                              fontSize: 9,
                              color: AppColors.textMuted
                                  .withOpacity(0.6))),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Target summary
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                _previewRow(Icons.people_rounded, 'Recipients',
                    _getRecipientText()),
                const SizedBox(height: 4),
                _previewRow(
                    Icons.topic_rounded,
                    'FCM Topic',
                    _sendToAll
                        ? 'all_areas'
                        : _targetType == 'area'
                            ? '${_selectedAreaIds.length} topics'
                            : _targetType == 'street'
                                ? 'street_${_selectedStreetId ?? "..."}' .substring(0, 16)
                                : _customTopicCtrl.text.isEmpty
                                    ? '...'
                                    : _customTopicCtrl.text),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getRecipientText() {
    if (_sendToAll) return '$_totalAreaCustomers customers';
    if (_targetType == 'area' && _selectedAreaIds.isNotEmpty) {
      final count = _areas
          .where((a) => _selectedAreaIds.contains(a.id))
          .fold(0, (s, a) => s + a.customerCount);
      return '~$count customers';
    }
    if (_targetType == 'street' && _selectedStreetId != null) {
      final street = _streets
          .firstWhere((s) => s['id'] == _selectedStreetId);
      return '${street['customers'] ?? 0} customers';
    }
    return 'Select target first';
  }

  Widget _previewRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 11, color: AppColors.textMuted),
        const SizedBox(width: 6),
        Text('$label: ',
            style: GoogleFonts.poppins(
                fontSize: 10, color: AppColors.textMuted)),
        Expanded(
          child: Text(value,
              style: GoogleFonts.poppins(
                  fontSize: 10,
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w500),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }

  Widget _buildAreaStatsPanel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.location_city_rounded,
                color: AppColors.blue, size: 15),
            const SizedBox(width: 6),
            Text('Area Overview',
                style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary)),
          ],
        ),
        const SizedBox(height: 10),
        if (_areas.isEmpty)
          Text('No areas found',
              style: GoogleFonts.poppins(
                  fontSize: 12, color: AppColors.textMuted))
        else
          ..._areas.map((area) {
            final maxCount = _areas.isEmpty
                ? 1
                : _areas
                    .map((a) => a.customerCount)
                    .reduce((a, b) => a > b ? a : b);
            final fraction =
                maxCount == 0 ? 0.0 : area.customerCount / maxCount;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(area.name,
                            style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: AppColors.textPrimary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ),
                      Text('${area.customerCount}',
                          style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.accent)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Stack(
                    children: [
                      Container(
                        height: 5,
                        decoration: BoxDecoration(
                            color: AppColors.border,
                            borderRadius: BorderRadius.circular(4)),
                      ),
                      FractionallySizedBox(
                        widthFactor: fraction,
                        child: Container(
                          height: 5,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                                colors: [
                                  AppColors.accent,
                                  AppColors.blue
                                ]),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  // ══════════════════════════════════════════════════════
  //  TAB 2: HISTORY
  // ══════════════════════════════════════════════════════

  Widget _buildHistoryTab() {
    if (_notifHistory.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history_rounded,
                size: 64,
                color: AppColors.textMuted.withOpacity(0.25)),
            const SizedBox(height: 16),
            Text('No notifications sent yet',
                style: GoogleFonts.poppins(
                    fontSize: 15, color: AppColors.textMuted)),
            const SizedBox(height: 6),
            Text('Sent notifications will appear here',
                style: GoogleFonts.poppins(
                    fontSize: 12,
                    color:
                        AppColors.textMuted.withOpacity(0.6))),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 720;
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
              isNarrow ? 12 : 24, isNarrow ? 12 : 24, isNarrow ? 12 : 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Notification History',
                        style: GoogleFonts.poppins(
                            fontSize: isNarrow ? 18 : 20,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text('${_notifHistory.length} records',
                        style: GoogleFonts.poppins(
                            fontSize: 11, color: AppColors.accent)),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text('Last 50 notifications sent',
                  style: GoogleFonts.poppins(
                      fontSize: 12, color: AppColors.textMuted)),
              const SizedBox(height: 16),
              if (isNarrow)
                ..._notifHistory.map(_buildHistoryCard)
              else
                _buildHistoryTable(),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHistoryCard(NotificationRecord n) {
    final statusColor =
        n.status == 'sent' ? Colors.green : Colors.red;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(n.title,
                        style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                    if (n.body.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(n.body,
                          style: GoogleFonts.poppins(
                              fontSize: 11,
                              color: AppColors.textMuted),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      n.status == 'sent'
                          ? Icons.check_rounded
                          : Icons.error_outline_rounded,
                      size: 12,
                      color: statusColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      n.status == 'sent' ? 'Sent' : 'Failed',
                      style: GoogleFonts.poppins(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: statusColor),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _historyMetaChip(
                n.targetType == 'all'
                    ? Icons.public_rounded
                    : n.targetType == 'area'
                        ? Icons.location_city_rounded
                        : Icons.streetview_rounded,
                n.targetName,
              ),
              _historyMetaChip(
                Icons.people_rounded,
                '${n.recipientCount} recipients',
              ),
              _historyMetaChip(
                Icons.schedule_rounded,
                _timeAgo(n.sentAt),
              ),
              _historyMetaChip(
                Icons.person_outline_rounded,
                n.sentBy,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _historyMetaChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.2),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.textMuted),
          const SizedBox(width: 4),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 140),
            child: Text(
              label,
              style: GoogleFonts.poppins(
                  fontSize: 10, color: AppColors.textPrimary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryTable() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 760),
          child: IntrinsicWidth(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  color: AppColors.card,
                  child: Row(
                    children: [
                      SizedBox(
                          width: 220,
                          child: _tableHeader('Notification')),
                      SizedBox(
                          width: 140, child: _tableHeader('Target')),
                      SizedBox(
                          width: 90,
                          child: _tableHeader('Recipients')),
                      SizedBox(
                          width: 90, child: _tableHeader('Status')),
                      SizedBox(
                          width: 140, child: _tableHeader('Sent')),
                    ],
                  ),
                ),
                ...(_notifHistory.asMap().entries.map((entry) {
                  final i = entry.key;
                  final n = entry.value;
                  return Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: i % 2 == 0
                          ? AppColors.card
                          : AppColors.card.withOpacity(0.5),
                      border: Border(
                        top: BorderSide(color: AppColors.border),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 220,
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(n.title,
                                  style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis),
                              Text(n.body,
                                  style: GoogleFonts.poppins(
                                      fontSize: 10,
                                      color: AppColors.textMuted),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 140,
                          child: Row(
                            children: [
                              Icon(
                                n.targetType == 'all'
                                    ? Icons.public_rounded
                                    : n.targetType == 'area'
                                        ? Icons.location_city_rounded
                                        : Icons.streetview_rounded,
                                size: 12,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(n.targetName,
                                    style: GoogleFonts.poppins(
                                        fontSize: 11,
                                        color:
                                            AppColors.textPrimary),
                                    maxLines: 1,
                                    overflow:
                                        TextOverflow.ellipsis),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 90,
                          child: Text('${n.recipientCount}',
                              style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.accent)),
                        ),
                        SizedBox(
                          width: 90,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color: n.status == 'sent'
                                    ? Colors.green.withOpacity(0.12)
                                    : Colors.red.withOpacity(0.12),
                                borderRadius:
                                    BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    n.status == 'sent'
                                        ? Icons.check_rounded
                                        : Icons
                                            .error_outline_rounded,
                                    size: 10,
                                    color: n.status == 'sent'
                                        ? Colors.green
                                        : Colors.red,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    n.status == 'sent'
                                        ? 'Sent'
                                        : 'Failed',
                                    style: GoogleFonts.poppins(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w600,
                                        color: n.status == 'sent'
                                            ? Colors.green
                                            : Colors.red),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 140,
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(_timeAgo(n.sentAt),
                                  style: GoogleFonts.poppins(
                                      fontSize: 11,
                                      color:
                                          AppColors.textPrimary)),
                              Text(n.sentBy,
                                  style: GoogleFonts.poppins(
                                      fontSize: 9,
                                      color: AppColors.textMuted),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                })),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tableHeader(String label) {
    return Text(label,
        style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted));
  }

  // ── REUSABLE ──

  Widget _inputField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: TextField(
        controller: controller,
        style: GoogleFonts.poppins(
            color: AppColors.textPrimary, fontSize: 14),
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          prefixIcon:
              Icon(icon, color: AppColors.accent, size: 18),
          hintText: hint,
          hintStyle: GoogleFonts.poppins(
              color: AppColors.textMuted, fontSize: 13),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }
}