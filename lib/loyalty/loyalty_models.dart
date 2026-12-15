import 'package:cloud_firestore/cloud_firestore.dart';

enum ScanStatus { success, duplicate, used, expired, invalid, inactive, error }

class ScanOutcome {
  final ScanStatus status;
  final String title;
  final String message;
  final int? totalVisits;
  final String? rewardName;

  const ScanOutcome({
    required this.status,
    required this.title,
    required this.message,
    this.totalVisits,
    this.rewardName,
  });

  bool get isSuccess => status == ScanStatus.success;
  bool get unlockedReward => rewardName != null && rewardName!.isNotEmpty;
}

int intOf(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

double doubleOf(dynamic value, [double fallback = 0]) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}

String stringOf(dynamic value, [String fallback = '']) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? fallback : text;
}

bool boolOf(dynamic value) => value == true;

DateTime? dateOf(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}

String dayKeyOf(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

String clockOf(DateTime time) {
  final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
  final minute = time.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${time.hour >= 12 ? 'PM' : 'AM'}';
}

String shortDateOf(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[date.month - 1]} ${date.day}, ${date.year}';
}

class LoyaltyConfig {
  final int requiredVisits;
  final String freeProduct;
  final String freeProductDescription;
  final bool isActive;
  final DateTime? updatedAt;

  const LoyaltyConfig({
    this.requiredVisits = 8,
    this.freeProduct = 'Free treat',
    this.freeProductDescription = '',
    this.isActive = true,
    this.updatedAt,
  });

  factory LoyaltyConfig.fromMap(Map<String, dynamic>? data) {
    final map = data ?? const <String, dynamic>{};
    return LoyaltyConfig(
      requiredVisits: intOf(map['requiredVisits'], 8) < 1
          ? 8
          : intOf(map['requiredVisits'], 8),
      freeProduct: stringOf(map['freeProduct'], 'Free treat'),
      freeProductDescription: stringOf(map['freeProductDescription']),
      isActive: map.containsKey('isActive') ? boolOf(map['isActive']) : true,
      updatedAt: dateOf(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() => {
    'requiredVisits': requiredVisits,
    'freeProduct': freeProduct,
    'freeProductDescription': freeProductDescription,
    'isActive': isActive,
    'updatedAt': FieldValue.serverTimestamp(),
  };
}

class CustomerLoyalty {
  final String customerId;
  final String name;
  final int totalVisits;
  final int cycleVisits;
  final int rewardsEarned;
  final String? lastVisitDate;
  final String referralCode;
  final int referralsCount;
  final bool referralRewardApplied;
  final bool hasReferrer;

  const CustomerLoyalty({
    required this.customerId,
    this.name = 'Member',
    this.totalVisits = 0,
    this.cycleVisits = 0,
    this.rewardsEarned = 0,
    this.lastVisitDate,
    this.referralCode = '',
    this.referralsCount = 0,
    this.referralRewardApplied = false,
    this.hasReferrer = false,
  });

  factory CustomerLoyalty.fromDoc(DocumentSnapshot doc) {
    final map = doc.data() as Map<String, dynamic>? ?? {};
    return CustomerLoyalty(
      customerId: doc.id,
      name: stringOf(map['name'] ?? map['fullName'], 'Member'),
      totalVisits: intOf(map['loyaltyVisits']),
      cycleVisits: intOf(map['loyaltyCycleVisits']),
      rewardsEarned: intOf(map['loyaltyRewardsEarned']),
      lastVisitDate: stringOf(map['loyaltyLastVisitDate']),
      referralCode: stringOf(map['referralCode']).toUpperCase(),
      referralsCount: intOf(map['referralsCount']),
      referralRewardApplied: map['referralRewardApplied'] == true,
      hasReferrer: stringOf(map['referredByCustomerId']).isNotEmpty,
    );
  }

  bool visitedToday([DateTime? now]) =>
      lastVisitDate == dayKeyOf(now ?? DateTime.now());
}

class VoucherDefinition {
  final String id;
  final String title;
  final String description;
  final String type;
  final double value;
  final double minSpend;
  final DateTime? expiresAt;
  final bool isActive;
  final int issuedCount;
  final int usedCount;

  const VoucherDefinition({
    required this.id,
    required this.title,
    this.description = '',
    this.type = 'amount',
    this.value = 0,
    this.minSpend = 0,
    this.expiresAt,
    this.isActive = true,
    this.issuedCount = 0,
    this.usedCount = 0,
  });

  factory VoucherDefinition.fromDoc(DocumentSnapshot doc) {
    final map = doc.data() as Map<String, dynamic>? ?? {};
    return VoucherDefinition(
      id: doc.id,
      title: stringOf(map['title'], 'Voucher'),
      description: stringOf(map['description']),
      type: stringOf(map['type'], 'amount'),
      value: doubleOf(map['value']),
      minSpend: doubleOf(map['minSpend']),
      expiresAt: dateOf(map['expiresAt']),
      isActive: map.containsKey('isActive') ? boolOf(map['isActive']) : true,
      issuedCount: intOf(map['issuedCount']),
      usedCount: intOf(map['usedCount']),
    );
  }

  String get valueLabel {
    switch (type) {
      case 'percent':
        return '${value.toStringAsFixed(0)}% OFF';
      case 'bogo':
        return 'BUY 1 GET 1';
      default:
        return '£${value.toStringAsFixed(0)} OFF';
    }
  }

  bool get isExpired {
    final expiry = expiresAt;
    return expiry != null && expiry.isBefore(DateTime.now());
  }
}

class IssuedVoucher {
  final String id;
  final String code;
  final String voucherId;
  final String userId;
  final String title;
  final String description;
  final String type;
  final double value;
  final double minSpend;
  final DateTime? issuedAt;
  final DateTime? expiresAt;
  final DateTime? usedAt;
  final String status;

  const IssuedVoucher({
    required this.id,
    required this.code,
    required this.voucherId,
    required this.userId,
    required this.title,
    this.description = '',
    this.type = 'amount',
    this.value = 0,
    this.minSpend = 0,
    this.issuedAt,
    this.expiresAt,
    this.usedAt,
    this.status = 'active',
  });

  factory IssuedVoucher.fromDoc(DocumentSnapshot doc) {
    final map = doc.data() as Map<String, dynamic>? ?? {};
    return IssuedVoucher(
      id: doc.id,
      code: stringOf(map['code']).toUpperCase(),
      voucherId: stringOf(map['voucherId']),
      userId: stringOf(map['userId']),
      title: stringOf(map['title'], 'Voucher'),
      description: stringOf(map['description']),
      type: stringOf(map['type'], 'amount'),
      value: doubleOf(map['value']),
      minSpend: doubleOf(map['minSpend']),
      issuedAt: dateOf(map['issuedAt']),
      expiresAt: dateOf(map['expiresAt']),
      usedAt: dateOf(map['usedAt']),
      status: stringOf(map['status'], 'active'),
    );
  }

  bool get isUsed => status == 'used';

  bool get isExpired {
    final expiry = expiresAt;
    return expiry != null && expiry.isBefore(DateTime.now());
  }

  bool get isActive => !isUsed && !isExpired;

  String get valueLabel {
    switch (type) {
      case 'percent':
        return '${value.toStringAsFixed(0)}% OFF';
      case 'bogo':
        return 'BUY 1 GET 1';
      default:
        return '£${value.toStringAsFixed(0)} OFF';
    }
  }

  String get statusLabel {
    if (isUsed) return 'Used';
    if (isExpired) return 'Expired';
    return 'Active';
  }
}

class RouteTimeSlot {
  final String id;
  final String driverId;
  final String driverName;
  final String streetId;
  final String streetName;
  final String area;
  final String windowStart;
  final String windowEnd;
  final String dateKey;
  final String status;
  final String routeId;
  final DateTime? createdAt;

  const RouteTimeSlot({
    required this.id,
    required this.driverId,
    required this.driverName,
    required this.streetId,
    required this.streetName,
    required this.area,
    required this.windowStart,
    required this.windowEnd,
    required this.dateKey,
    required this.status,
    this.routeId = '',
    this.createdAt,
  });

  factory RouteTimeSlot.fromDoc(DocumentSnapshot doc) {
    final map = doc.data() as Map<String, dynamic>? ?? {};
    return RouteTimeSlot(
      id: doc.id,
      driverId: stringOf(map['driverId']),
      driverName: stringOf(map['driverName'], 'Driver'),
      streetId: stringOf(map['streetId']),
      streetName: stringOf(map['streetName']),
      area: stringOf(map['area']),
      windowStart: stringOf(map['windowStart'], '00:00'),
      windowEnd: stringOf(map['windowEnd'], '00:00'),
      dateKey: stringOf(map['dateKey']),
      status: stringOf(map['status'], 'scheduled'),
      routeId: stringOf(map['routeId']),
      createdAt: dateOf(map['createdAt']),
    );
  }

  String get windowLabel {
    final start = _formatWindow(windowStart);
    final end = _formatWindow(windowEnd);
    return '$start – $end';
  }

  bool get isLive => status == 'active';

  bool isWithinWindow([DateTime? now]) {
    final moment = now ?? DateTime.now();
    if (dateKey.isNotEmpty && dateKey != dayKeyOf(moment)) return false;
    final start = _minutesOf(windowStart);
    final end = _minutesOf(windowEnd);
    if (start == null || end == null || end <= start) return false;
    final current = moment.hour * 60 + moment.minute;
    return current >= start && current <= end;
  }

  bool get isArriving => isLive || isWithinWindow();

  String get arrivalLabel => isArriving ? 'ON THE WAY' : 'SCHEDULED';
}

int? _minutesOf(String value) {
  final parts = value.split(':');
  if (parts.length != 2) return null;
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  if (hour == null || minute == null) return null;
  if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
  return hour * 60 + minute;
}

class LoyaltyReward {
  final String id;
  final String customerId;
  final String customerName;
  final String product;
  final String description;
  final String status;
  final String? claimedByDriverId;
  final DateTime? earnedAt;
  final DateTime? claimedAt;

  const LoyaltyReward({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.product,
    this.description = '',
    this.status = 'ready',
    this.claimedByDriverId,
    this.earnedAt,
    this.claimedAt,
  });

  factory LoyaltyReward.fromDoc(DocumentSnapshot doc) {
    final map = doc.data() as Map<String, dynamic>? ?? {};
    return LoyaltyReward(
      id: doc.id,
      customerId: stringOf(map['customerId']),
      customerName: stringOf(map['customerName'], 'Customer'),
      product: stringOf(map['product'], 'Free treat'),
      description: stringOf(map['description']),
      status: stringOf(map['status'], 'ready'),
      claimedByDriverId: map['claimedByDriverId']?.toString(),
      earnedAt: dateOf(map['earnedAt']),
      claimedAt: dateOf(map['claimedAt']),
    );
  }

  bool get isReady => status == 'ready';
}

String _formatWindow(String value) {
  final parts = value.split(':');
  if (parts.length != 2) return value;
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  if (hour == null || minute == null) return value;
  final displayHour = hour % 12 == 0 ? 12 : hour % 12;
  return '$displayHour:${minute.toString().padLeft(2, '0')} ${hour >= 12 ? 'PM' : 'AM'}';
}

class LoyaltyActivity {
  final String id;
  final String type;
  final String title;
  final String detail;
  final String customerId;
  final String customerName;
  final String? driverId;
  final DateTime? createdAt;

  const LoyaltyActivity({
    required this.id,
    required this.type,
    required this.title,
    required this.detail,
    required this.customerId,
    required this.customerName,
    this.driverId,
    this.createdAt,
  });

  factory LoyaltyActivity.fromDoc(DocumentSnapshot doc) {
    final map = doc.data() as Map<String, dynamic>? ?? {};
    return LoyaltyActivity(
      id: doc.id,
      type: stringOf(map['type'], 'visit'),
      title: stringOf(map['title'], 'Activity'),
      detail: stringOf(map['detail']),
      customerId: stringOf(map['customerId']),
      customerName: stringOf(map['customerName'], 'Customer'),
      driverId: map['driverId']?.toString(),
      createdAt: dateOf(map['createdAt']),
    );
  }
}
