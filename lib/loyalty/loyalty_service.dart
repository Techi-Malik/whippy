import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:whippy_bois/loyalty/loyalty_models.dart';
import 'package:whippy_bois/utlis/customer_push_service.dart';
import 'package:whippy_bois/utlis/fcm_sender.dart';

class LoyaltyService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static const String _configPath = 'loyalty_config/default';

  static String customerQrPayload(String customerId) => 'WHIPPY|C|$customerId';
  static String voucherQrPayload(String code) =>
      'WHIPPY|V|${code.toUpperCase()}';

  static String? payloadValue(String raw, String prefix) {
    final text = raw.trim();
    if (!text.startsWith(prefix)) return null;
    final value = text.substring(prefix.length).trim();
    return value.isEmpty ? null : value;
  }

  static Stream<LoyaltyConfig> configStream() {
    return _db
        .doc(_configPath)
        .snapshots()
        .map((snap) => LoyaltyConfig.fromMap(snap.data()));
  }

  static Future<LoyaltyConfig> getConfig() async {
    final snap = await _db.doc(_configPath).get();
    return LoyaltyConfig.fromMap(snap.data());
  }

  static Future<void> saveConfig(LoyaltyConfig config) async {
    await _db.doc(_configPath).set(config.toMap(), SetOptions(merge: true));
  }

  static Stream<CustomerLoyalty> customerLoyaltyStream(String customerId) {
    return _db
        .collection('customers')
        .doc(customerId)
        .snapshots()
        .map(CustomerLoyalty.fromDoc);
  }

  static Future<CustomerLoyalty> getCustomerLoyalty(String customerId) async {
    final snap = await _db.collection('customers').doc(customerId).get();
    return CustomerLoyalty.fromDoc(snap);
  }

  /// Resolve a shared referral code to the customer who owns it.
  static Future<String?> resolveReferralCode(String rawCode) async {
    final code = rawCode.trim().toUpperCase();
    if (code.isEmpty) return null;
    final snap = await _db.collection('referral_codes').doc(code).get();
    if (!snap.exists) return null;
    final customerId = stringOf(snap.data()?['customerId']);
    return customerId.isEmpty ? null : customerId;
  }

  /// Make sure a customer has a shareable referral code. Safe to call on every
  /// app open — it is idempotent and only writes when a code is missing.
  static Future<String> ensureReferralCode(String customerId) async {
    if (customerId.isEmpty) return '';
    final customerRef = _db.collection('customers').doc(customerId);
    final snap = await customerRef.get();
    if (!snap.exists) return '';

    final data = snap.data() ?? <String, dynamic>{};
    final customerName = stringOf(
      data['name'] ?? data['fullName'],
      'Whippy customer',
    );
    final existing = stringOf(data['referralCode']).toUpperCase();
    if (existing.isNotEmpty) {
      await _db.collection('referral_codes').doc(existing).set({
        'customerId': customerId,
        'customerName': customerName,
      }, SetOptions(merge: true));
      return existing;
    }

    for (var attempt = 0; attempt < 6; attempt++) {
      final code = _generateReferralCode();
      final codeRef = _db.collection('referral_codes').doc(code);
      final codeSnap = await codeRef.get();
      if (codeSnap.exists &&
          stringOf(codeSnap.data()?['customerId']) != customerId) {
        continue;
      }
      final batch = _db.batch();
      batch.set(customerRef, {
        'referralCode': code,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      batch.set(codeRef, {
        'customerId': customerId,
        'customerName': customerName,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await batch.commit();
      return code;
    }
    return '';
  }

  static Stream<List<IssuedVoucher>> issuedVouchersStream(String customerId) {
    return _db
        .collection('voucher_issues')
        .where('userId', isEqualTo: customerId)
        .snapshots()
        .map((snap) {
          final list = snap.docs.map(IssuedVoucher.fromDoc).toList();
          list.sort((a, b) {
            final aTime = a.issuedAt?.millisecondsSinceEpoch ?? 0;
            final bTime = b.issuedAt?.millisecondsSinceEpoch ?? 0;
            return bTime.compareTo(aTime);
          });
          return list;
        });
  }

  static Stream<List<VoucherDefinition>> voucherDefinitionsStream() {
    return _db.collection('voucher_definitions').snapshots().map((snap) {
      final list = snap.docs.map(VoucherDefinition.fromDoc).toList();
      list.sort((a, b) => a.title.compareTo(b.title));
      return list;
    });
  }

  static Future<void> saveVoucherDefinition(VoucherDefinition voucher) async {
    final ref = voucher.id.isEmpty
        ? _db.collection('voucher_definitions').doc()
        : _db.collection('voucher_definitions').doc(voucher.id);
    await ref.set({
      'title': voucher.title,
      'description': voucher.description,
      'type': voucher.type,
      'value': voucher.value,
      'minSpend': voucher.minSpend,
      'expiresAt': voucher.expiresAt == null
          ? null
          : Timestamp.fromDate(voucher.expiresAt!),
      'isActive': voucher.isActive,
      'updatedAt': FieldValue.serverTimestamp(),
      if (voucher.id.isEmpty)
        'createdAt': FieldValue.serverTimestamp()
      else
        'updatedBy': _auth.currentUser?.uid,
    }, SetOptions(merge: true));
  }

  static Future<void> deleteVoucherDefinition(String voucherId) async {
    await _db.collection('voucher_definitions').doc(voucherId).delete();
  }

  static Future<String> issueVoucher({
    required String voucherId,
    required String userId,
    required String userLabel,
  }) async {
    final definitionSnap = await _db
        .collection('voucher_definitions')
        .doc(voucherId)
        .get();
    if (!definitionSnap.exists) {
      throw Exception('Voucher no longer exists');
    }
    final voucher = VoucherDefinition.fromDoc(definitionSnap);

    String code = _generateCode();
    for (var attempt = 0; attempt < 4; attempt++) {
      final existing = await _db
          .collection('voucher_issues')
          .where('code', isEqualTo: code)
          .limit(1)
          .get();
      if (existing.docs.isEmpty) break;
      code = _generateCode();
    }

    final batch = _db.batch();
    final issueRef = _db.collection('voucher_issues').doc();
    batch.set(issueRef, {
      'code': code,
      'voucherId': voucherId,
      'userId': userId,
      'userLabel': userLabel,
      'title': voucher.title,
      'description': voucher.description,
      'type': voucher.type,
      'value': voucher.value,
      'minSpend': voucher.minSpend,
      'expiresAt': voucher.expiresAt == null
          ? null
          : Timestamp.fromDate(voucher.expiresAt!),
      'status': 'active',
      'issuedBy': _auth.currentUser?.uid,
      'issuedAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.update(_db.collection('voucher_definitions').doc(voucherId), {
      'issuedCount': FieldValue.increment(1),
    });
    await batch.commit();

    await _notifyCustomer(
      customerId: userId,
      type: 'voucher_issued',
      title: voucherIssuedNotificationTitle(voucher.title),
      body:
          '${voucher.valueLabel} is waiting for you. Show the QR to your driver.',
      referenceId: issueRef.id,
      data: {'voucherId': voucherId, 'code': code, 'issueId': issueRef.id},
    );
    return code;
  }

  static Stream<List<LoyaltyReward>> readyRewardsStream(String customerId) {
    return _db
        .collection('loyalty_rewards')
        .where('customerId', isEqualTo: customerId)
        .where('status', isEqualTo: 'ready')
        .snapshots()
        .map((snap) => snap.docs.map(LoyaltyReward.fromDoc).toList());
  }

  static Future<bool> hasReadyReward(String customerId) async {
    final snap = await _db
        .collection('loyalty_rewards')
        .where('customerId', isEqualTo: customerId)
        .where('status', isEqualTo: 'ready')
        .limit(1)
        .get();
    return snap.docs.isNotEmpty;
  }

  static Future<bool> markRewardClaimed(String customerId) async {
    final driverId = _auth.currentUser?.uid;
    if (driverId == null) return false;
    final snap = await _db
        .collection('loyalty_rewards')
        .where('customerId', isEqualTo: customerId)
        .where('status', isEqualTo: 'ready')
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return false;

    final rewardRef = snap.docs.first.reference;
    final activityRef = _db.collection('loyalty_activity').doc();
    var claimed = false;
    String product = 'free treat';

    await _db.runTransaction((tx) async {
      final fresh = await tx.get(rewardRef);
      final data = fresh.data();
      if (!fresh.exists || stringOf(data?['status'], '') != 'ready') return;

      claimed = true;
      final name = stringOf(data?['customerName'], 'Customer');
      product = stringOf(data?['product'], 'free treat');
      tx.update(rewardRef, {
        'status': 'claimed',
        'claimedAt': FieldValue.serverTimestamp(),
        'claimedByDriverId': driverId,
      });
      tx.set(activityRef, {
        'type': 'reward_claimed',
        'title': 'Free product given',
        'detail': 'Reward claimed for $name',
        'customerId': customerId,
        'customerName': name,
        'driverId': driverId,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });

    if (claimed) {
      await _notifyCustomer(
        customerId: customerId,
        type: 'reward_claimed',
        title: rewardClaimedNotificationTitle(),
        body: 'Your $product was marked as given. Enjoy every bite!',
        referenceId: rewardRef.id,
        data: {'rewardId': rewardRef.id, 'product': product},
      );
    }
    return claimed;
  }

  static Future<int> issueVoucherToAll(String voucherId) async {
    final customers = await _db.collection('customers').get();
    var issued = 0;
    for (final doc in customers.docs) {
      if (doc.data()['isActive'] == false) continue;
      try {
        await issueVoucher(
          voucherId: voucherId,
          userId: doc.id,
          userLabel: stringOf(doc.data()['name'], 'Customer'),
        );
        issued++;
      } catch (e) {
        debugPrint('issueVoucherToAll skipped ${doc.id}: $e');
      }
    }
    return issued;
  }

  static Stream<List<LoyaltyActivity>> activityStream({
    int limit = 40,
    String? driverId,
  }) {
    Query<Map<String, dynamic>> query = _db.collection('loyalty_activity');
    // Filter by driver in the query (no orderBy) so a driver's own history is
    // never pushed out by scans made by other drivers.
    if (driverId != null && driverId.isNotEmpty) {
      query = query.where('driverId', isEqualTo: driverId);
    }
    return query.limit(limit).snapshots().map((snap) {
      final list = snap.docs.map(LoyaltyActivity.fromDoc).toList();
      list.sort((a, b) {
        final aTime = a.createdAt?.millisecondsSinceEpoch ?? 0;
        final bTime = b.createdAt?.millisecondsSinceEpoch ?? 0;
        return bTime.compareTo(aTime);
      });
      return list;
    });
  }

  static Stream<List<RouteTimeSlot>> routeSlotsStream({
    String? driverId,
    String? dateKey,
  }) {
    var query = _db
        .collection('route_time_slots')
        .where('status', whereIn: ['scheduled', 'active']);
    if (driverId != null && driverId.isNotEmpty) {
      query = query.where('driverId', isEqualTo: driverId);
    }
    if (dateKey != null && dateKey.isNotEmpty) {
      query = query.where('dateKey', isEqualTo: dateKey);
    }
    return query.snapshots().map((snap) {
      final list = snap.docs.map(RouteTimeSlot.fromDoc).toList();
      list.sort((a, b) => a.windowStart.compareTo(b.windowStart));
      return list;
    });
  }

  static Future<ScanOutcome> scanCustomerQr(String raw) async {
    final customerId = payloadValue(raw, 'WHIPPY|C|');
    if (customerId == null) {
      return const ScanOutcome(
        status: ScanStatus.invalid,
        title: 'Invalid QR',
        message: 'This is not a Whippy loyalty card.',
      );
    }

    final driverId = _auth.currentUser?.uid;
    if (driverId == null) {
      return const ScanOutcome(
        status: ScanStatus.error,
        title: 'Not signed in',
        message: 'Please sign in again to scan visits.',
      );
    }

    final now = DateTime.now();
    final dayKey = dayKeyOf(now);
    final visitRef = _db
        .collection('loyalty_visits')
        .doc('${customerId}_$dayKey');
    final customerRef = _db.collection('customers').doc(customerId);
    final activityRef = _db.collection('loyalty_activity').doc();
    final rewardRef = _db.collection('loyalty_rewards').doc();

    String? referralNotifyCustomerId;
    String? referralNotifyName;
    bool referralUnlockedReward = false;

    try {
      final outcome = await _db.runTransaction<ScanOutcome>((tx) async {
        final visitSnap = await tx.get(visitRef);
        if (visitSnap.exists) {
          return ScanOutcome(
            status: ScanStatus.duplicate,
            title: 'Already counted today',
            message:
                'One visit per day is allowed. Next visit counts after midnight.',
          );
        }

        final configSnap = await tx.get(_db.doc(_configPath));
        final config = LoyaltyConfig.fromMap(configSnap.data());
        if (!config.isActive) {
          return const ScanOutcome(
            status: ScanStatus.inactive,
            title: 'Program paused',
            message: 'The loyalty program is currently disabled by admin.',
          );
        }

        final customerSnap = await tx.get(customerRef);
        if (!customerSnap.exists) {
          return const ScanOutcome(
            status: ScanStatus.invalid,
            title: 'Customer not found',
            message: 'No customer matches this loyalty card.',
          );
        }

        if (customerSnap.data()?['isActive'] == false) {
          return const ScanOutcome(
            status: ScanStatus.inactive,
            title: 'Customer inactive',
            message: 'This account is disabled, so no visit was counted.',
          );
        }

        final customer = CustomerLoyalty.fromDoc(customerSnap);
        final customerData = customerSnap.data() ?? <String, dynamic>{};

        // Referral: the referred customer gets 2 visits on their very first
        // scan, and the referrer gets 1 bonus visit at the same moment.
        final referrerId = stringOf(customerData['referredByCustomerId']);
        final referralApplied = customerData['referralRewardApplied'] == true;
        final isReferredFirstVisit =
            referrerId.isNotEmpty &&
            referrerId != customerId &&
            !referralApplied &&
            customer.totalVisits == 0;

        DocumentSnapshot? referrerSnap;
        CustomerLoyalty? referrer;
        if (isReferredFirstVisit) {
          referrerSnap = await tx.get(
            _db.collection('customers').doc(referrerId),
          );
          if (referrerSnap.exists) {
            referrer = CustomerLoyalty.fromDoc(referrerSnap);
          }
        }

        final visitPoints = isReferredFirstVisit ? 2 : 1;
        final nextCycle = customer.cycleVisits + visitPoints;
        final unlocked =
            config.requiredVisits > 0 && nextCycle >= config.requiredVisits;
        final firstName = customer.name.split(' ').first;

        tx.set(visitRef, {
          'customerId': customerId,
          'customerName': customer.name,
          'driverId': driverId,
          'visitDate': dayKey,
          'countedAt': FieldValue.serverTimestamp(),
          if (isReferredFirstVisit) 'referralBonus': true,
        });

        // Keep any visits beyond the threshold (referral bonus / lowered
        // threshold) so the new cycle starts with the leftover count.
        final nextCycleLeftover = nextCycle - config.requiredVisits;
        tx.update(customerRef, {
          'loyaltyVisits': FieldValue.increment(visitPoints),
          'loyaltyCycleVisits': unlocked
              ? (nextCycleLeftover > 0 ? nextCycleLeftover : 0)
              : FieldValue.increment(visitPoints),
          if (unlocked) 'loyaltyRewardsEarned': FieldValue.increment(1),
          'loyaltyLastVisitDate': dayKey,
          'loyaltyUpdatedAt': FieldValue.serverTimestamp(),
          if (isReferredFirstVisit) 'referralRewardApplied': true,
          if (isReferredFirstVisit)
            'referralAppliedAt': FieldValue.serverTimestamp(),
        });

        if (unlocked) {
          tx.set(rewardRef, {
            'customerId': customerId,
            'customerName': customer.name,
            'product': config.freeProduct,
            'description': config.freeProductDescription,
            'status': 'ready',
            'earnedAt': FieldValue.serverTimestamp(),
          });
        }

        tx.set(activityRef, {
          'type': unlocked ? 'reward_unlocked' : 'visit',
          'title': unlocked ? 'Reward unlocked' : 'Visit counted',
          'detail': unlocked
              ? '$firstName unlocked ${config.freeProduct}'
              : isReferredFirstVisit
              ? '$firstName earned 2 visits (referral bonus)'
              : '$firstName earned a loyalty visit',
          'customerId': customerId,
          'customerName': customer.name,
          'driverId': driverId,
          'createdAt': FieldValue.serverTimestamp(),
        });

        if (isReferredFirstVisit && referrer != null && referrerSnap != null) {
          referralNotifyCustomerId = referrerId;
          referralNotifyName = referrer.name;

          final referrerCycle = referrer.cycleVisits + 1;
          final referrerUnlocked =
              config.requiredVisits > 0 &&
              referrerCycle >= config.requiredVisits;
          referralUnlockedReward = referrerUnlocked;
          final referrerLeftover = referrerCycle - config.requiredVisits;

          tx.update(referrerSnap.reference, {
            'loyaltyVisits': FieldValue.increment(1),
            'loyaltyCycleVisits': referrerUnlocked
                ? (referrerLeftover > 0 ? referrerLeftover : 0)
                : FieldValue.increment(1),
            if (referrerUnlocked)
              'loyaltyRewardsEarned': FieldValue.increment(1),
            'referralsCount': FieldValue.increment(1),
            'loyaltyUpdatedAt': FieldValue.serverTimestamp(),
          });

          if (referrerUnlocked) {
            tx.set(_db.collection('loyalty_rewards').doc(), {
              'customerId': referrerId,
              'customerName': referrer.name,
              'product': config.freeProduct,
              'description': config.freeProductDescription,
              'status': 'ready',
              'earnedAt': FieldValue.serverTimestamp(),
            });
          }

          tx.set(_db.collection('loyalty_activity').doc(), {
            'type': 'referral_bonus',
            'title': 'Referral bonus',
            'detail':
                '${customer.name} joined with ${referrer.name.split(' ').first}\'s code',
            'customerId': referrerId,
            'customerName': referrer.name,
            'driverId': driverId,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }

        return ScanOutcome(
          status: ScanStatus.success,
          title: unlocked
              ? 'Reward unlocked!'
              : isReferredFirstVisit
              ? 'First visit bonus!'
              : 'Visit counted',
          message: unlocked
              ? isReferredFirstVisit
                    ? '${config.freeProduct} is now ready for $firstName. 2 visits added (referral bonus).'
                    : '${config.freeProduct} is now ready for $firstName.'
              : isReferredFirstVisit
              ? '2 visits added for $firstName. Referral bonus sent.'
              : '$firstName now has ${customer.totalVisits + visitPoints} total visits.',
          totalVisits: customer.totalVisits + visitPoints,
          rewardName: unlocked ? config.freeProduct : null,
        );
      });

      if (outcome.status == ScanStatus.success && outcome.rewardName != null) {
        await _notifyCustomer(
          customerId: customerId,
          type: 'reward_unlocked',
          title: rewardReadyNotificationTitle(outcome.rewardName!),
          body:
              'You did it! Show your loyalty card to claim your free product.',
          referenceId: rewardRef.id,
          data: {
            'rewardId': rewardRef.id,
            'product': outcome.rewardName!,
            'totalVisits': '${outcome.totalVisits ?? 0}',
          },
        );
      }

      if (outcome.status == ScanStatus.success &&
          referralNotifyCustomerId != null) {
        final friendName = referralNotifyName ?? 'Your friend';
        await _notifyCustomer(
          customerId: referralNotifyCustomerId!,
          type: 'referral_bonus',
          title: 'You earned a bonus visit!',
          body: referralUnlockedReward
              ? '$friendName joined with your code. You also unlocked a free treat!'
              : '$friendName joined with your code. 1 bonus visit was added.',
          data: {'type': 'referral_bonus'},
        );
      }
      return outcome;
    } catch (e) {
      debugPrint('scanCustomerQr error: $e');
      return const ScanOutcome(
        status: ScanStatus.error,
        title: 'Could not save visit',
        message: 'Check your connection and try again.',
      );
    }
  }

  static Future<ScanOutcome> scanVoucherQr(String raw) async {
    final code = payloadValue(raw, 'WHIPPY|V|')?.toUpperCase();
    if (code == null) {
      return const ScanOutcome(
        status: ScanStatus.invalid,
        title: 'Invalid voucher',
        message: 'This is not a Whippy voucher code.',
      );
    }

    final driverId = _auth.currentUser?.uid;
    if (driverId == null) {
      return const ScanOutcome(
        status: ScanStatus.error,
        title: 'Not signed in',
        message: 'Please sign in again to scan vouchers.',
      );
    }

    try {
      final snap = await _db
          .collection('voucher_issues')
          .where('code', isEqualTo: code)
          .limit(1)
          .get();
      if (snap.docs.isEmpty) {
        return ScanOutcome(
          status: ScanStatus.invalid,
          title: 'Voucher not found',
          message: 'No voucher matches $code.',
        );
      }

      final issueRef = snap.docs.first.reference;
      final activityRef = _db.collection('loyalty_activity').doc();
      IssuedVoucher? redeemedIssue;

      final outcome = await _db.runTransaction<ScanOutcome>((tx) async {
        final issueSnap = await tx.get(issueRef);
        final issue = IssuedVoucher.fromDoc(issueSnap);

        if (issue.isUsed) {
          return ScanOutcome(
            status: ScanStatus.used,
            title: 'Voucher already used',
            message: '${issue.code} was redeemed before.',
          );
        }
        if (issue.isExpired) {
          return ScanOutcome(
            status: ScanStatus.expired,
            title: 'Voucher expired',
            message: '${issue.code} passed its expiry date.',
          );
        }

        final definitionRef = _db
            .collection('voucher_definitions')
            .doc(issue.voucherId);
        final definitionSnap = await tx.get(definitionRef);

        tx.update(issueRef, {
          'status': 'used',
          'usedAt': FieldValue.serverTimestamp(),
          'usedByDriverId': driverId,
        });
        if (definitionSnap.exists) {
          tx.update(definitionRef, {'usedCount': FieldValue.increment(1)});
        }
        tx.set(activityRef, {
          'type': 'voucher_used',
          'title': 'Voucher redeemed',
          'detail': '${issue.code} · ${issue.valueLabel}',
          'customerId': issue.userId,
          'customerName': stringOf(issueSnap.data()?['userLabel'], 'Customer'),
          'driverId': driverId,
          'createdAt': FieldValue.serverTimestamp(),
        });

        redeemedIssue = issue;
        return ScanOutcome(
          status: ScanStatus.success,
          title: 'Voucher redeemed',
          message: '${issue.title} · ${issue.valueLabel} applied successfully.',
        );
      });

      if (outcome.status == ScanStatus.success && redeemedIssue != null) {
        final issue = redeemedIssue!;
        await _notifyCustomer(
          customerId: issue.userId,
          type: 'voucher_redeemed',
          title: voucherRedeemedNotificationTitle(),
          body: '${issue.title} · ${issue.valueLabel} was applied. Enjoy!',
          referenceId: snap.docs.first.id,
          data: {
            'voucherId': issue.voucherId,
            'code': issue.code,
            'issueId': snap.docs.first.id,
          },
        );
      }
      return outcome;
    } catch (e) {
      debugPrint('scanVoucherQr error: $e');
      return const ScanOutcome(
        status: ScanStatus.error,
        title: 'Could not redeem',
        message: 'Check your connection and try again.',
      );
    }
  }

  static Future<RouteTimeSlot> scheduleRoute({
    required String streetId,
    required String streetName,
    required String area,
    required String windowStart,
    required String windowEnd,
    required String dateKey,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Not authenticated');

    final driverSnap = await _db.collection('drivers').doc(user.uid).get();
    final driverName = stringOf(
      driverSnap.data()?['name'],
      user.displayName ?? 'Driver',
    );

    // Reuse the existing slot for this driver + street + day so re-saving the
    // same visit never creates duplicate slots or duplicate notifications.
    final existingSnap = await _db
        .collection('route_time_slots')
        .where('driverId', isEqualTo: user.uid)
        .where('streetId', isEqualTo: streetId)
        .where('dateKey', isEqualTo: dateKey)
        .get();
    final liveSlots =
        existingSnap.docs
            .map(RouteTimeSlot.fromDoc)
            .where((s) => s.status == 'scheduled' || s.status == 'active')
            .toList()
          ..sort((a, b) => b.id.compareTo(a.id));

    final existing = liveSlots.isEmpty ? null : liveSlots.first;
    final windowUnchanged =
        existing != null &&
        existing.windowStart == windowStart &&
        existing.windowEnd == windowEnd;

    final String slotId;
    String routeId;
    // True only when this schedule creates the route document itself (i.e.
    // the driver has no other active route for the day).
    var creatingRoute = false;
    final batch = _db.batch();

    if (existing != null) {
      slotId = existing.id;
      routeId = existing.routeId;
      if (routeId.isEmpty) {
        routeId = _db.collection('active_routes').doc().id;
        creatingRoute = true;
      }
      batch.update(_db.collection('route_time_slots').doc(slotId), {
        'driverName': driverName,
        'streetName': streetName,
        'area': area,
        'windowStart': windowStart,
        'windowEnd': windowEnd,
        'status': 'scheduled',
        'routeId': routeId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } else {
      // Reuse the driver's already-running route instead of creating a second
      // active route document for the same driver.
      final currentRouteId = stringOf(driverSnap.data()?['currentRouteId']);
      var reuseActiveRoute = false;
      if (currentRouteId.isNotEmpty) {
        final currentSnap = await _db
            .collection('active_routes')
            .doc(currentRouteId)
            .get();
        reuseActiveRoute =
            currentSnap.exists &&
            stringOf(currentSnap.data()?['status']) == 'active';
      }

      final slotRef = _db.collection('route_time_slots').doc();
      slotId = slotRef.id;
      if (reuseActiveRoute) {
        routeId = currentRouteId;
      } else {
        routeId = _db.collection('active_routes').doc().id;
        creatingRoute = true;
      }
      batch.set(slotRef, {
        'driverId': user.uid,
        'driverName': driverName,
        'streetId': streetId,
        'streetName': streetName,
        'area': area,
        'dateKey': dateKey,
        'windowStart': windowStart,
        'windowEnd': windowEnd,
        'status': 'scheduled',
        'routeId': routeId,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    // Retire any legacy duplicate slots for the same street/day.
    for (final duplicate in liveSlots.skip(1)) {
      batch.update(_db.collection('route_time_slots').doc(duplicate.id), {
        'status': 'superseded',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (duplicate.routeId.isNotEmpty && duplicate.routeId != routeId) {
        batch.set(
          _db.collection('active_routes').doc(duplicate.routeId),
          {
            'status': 'completed',
            'completedAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
      }
    }

    if (creatingRoute) {
      batch.set(_db.collection('active_routes').doc(routeId), {
        'driverId': user.uid,
        'driverName': driverName,
        'selectedStreetIds': [streetId],
        'selectedStreetNames': [streetName],
        'selectedAreas': [area],
        'completedStreetIds': [],
        'status': 'active',
        'dateKey': dateKey,
        'timeWindowStart': windowStart,
        'timeWindowEnd': windowEnd,
        'routeTimeSlotId': slotId,
        'updatedAt': FieldValue.serverTimestamp(),
        'startedAt': FieldValue.serverTimestamp(),
        'totalNotificationsSent': 0,
        'totalResponses': 0,
      }, SetOptions(merge: true));
    } else {
      // Shared/route-planning route: append this street without wiping the
      // driver's existing progress.
      batch.set(_db.collection('active_routes').doc(routeId), {
        'driverId': user.uid,
        'driverName': driverName,
        'selectedStreetIds': FieldValue.arrayUnion([streetId]),
        'selectedStreetNames': FieldValue.arrayUnion([streetName]),
        'selectedAreas': FieldValue.arrayUnion([area]),
        'status': 'active',
        'dateKey': dateKey,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    batch.set(_db.collection('drivers').doc(user.uid), {
      'currentRouteId': routeId,
      'status': 'on_route',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await batch.commit();

    // Nothing changed -> do not spam customers with a second notification.
    if (windowUnchanged) {
      return RouteTimeSlot.fromDoc(
        await _db.collection('route_time_slots').doc(slotId).get(),
      );
    }

    final windowLabel = _windowLabel(windowStart, windowEnd);
    final title = '🚚 Driver coming to $streetName';
    final body = '$driverName will be on $streetName between $windowLabel.';
    final data = <String, String>{
      'type': 'route_time_slot',
      'routeId': routeId,
      'streetId': streetId,
      'streetName': streetName,
      'area': area,
      'driverName': driverName,
      'windowStart': windowStart,
      'windowEnd': windowEnd,
      'action': 'show_response_screen',
    };

    final delivered = await CustomerPushService.sendToStreet(
      streetId: streetId,
      streetName: streetName,
      title: title,
      body: body,
      data: data,
      inbox: {
        'type': 'route_time_slot',
        'title': title,
        'body': body,
        'message': body,
        'routeId': routeId,
        'streetId': streetId,
        'streetName': streetName,
        'area': area,
        'targetType': 'street',
        'targetId': streetId,
        'targetName': streetName,
        'driverName': driverName,
        'windowStart': windowStart,
        'windowEnd': windowEnd,
        'senderDriverId': user.uid,
        'forAdmin': false,
      },
    );
    var topicSent = false;
    if (delivered == 0) {
      topicSent = await FcmSender.sendToTopic(
        topic: 'street_$streetId',
        title: title,
        body: body,
        data: data,
      );
    }
    // Track success on the slot so starting the route later does not resend
    // the same alert. Failed sends stay unflagged and are retried at start.
    if (delivered > 0 || topicSent) {
      try {
        await _db.collection('route_time_slots').doc(slotId).update({
          'notificationSent': true,
          'notifiedAt': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        debugPrint('scheduleRoute notification flag error: $e');
      }
    }
    await _db.collection('active_routes').doc(routeId).set({
      'totalNotificationsSent': creatingRoute
          ? delivered
          : FieldValue.increment(delivered),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // Admin audit trail only — customers got their own inbox docs above.
    await _db.collection('notifications').add({
      'type': 'route_time_slot',
      'title': title,
      'body': body,
      'message': body,
      'routeId': routeId,
      'streetId': streetId,
      'streetName': streetName,
      'area': area,
      'targetType': 'street',
      'targetId': streetId,
      'targetName': streetName,
      'driverName': driverName,
      'windowStart': windowStart,
      'windowEnd': windowEnd,
      'senderDriverId': user.uid,
      'audience': 'admin',
      'forAdmin': true,
      'forCustomer': false,
      'forDriver': false,
      'read': false,
      'recipientCount': delivered,
      'delivery': delivered > 0
          ? 'token'
          : topicSent
          ? 'topic'
          : 'failed',
      'sentAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    });

    return RouteTimeSlot.fromDoc(
      await _db.collection('route_time_slots').doc(slotId).get(),
    );
  }

  static Future<void> completeSlot(String slotId, {String? routeId}) async {
    final user = _auth.currentUser;
    final slotSnap = await _db.collection('route_time_slots').doc(slotId).get();
    final slotData = slotSnap.data() ?? <String, dynamic>{};
    final ownerId = stringOf(slotData['driverId']);
    if (user != null && ownerId.isNotEmpty && ownerId != user.uid) {
      throw Exception('This route belongs to another driver');
    }
    final resolvedRouteId = (routeId != null && routeId.isNotEmpty)
        ? routeId
        : stringOf(slotData['routeId']);

    final batch = _db.batch();
    batch.update(_db.collection('route_time_slots').doc(slotId), {
      'status': 'completed',
      'completedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    if (resolvedRouteId.isNotEmpty) {
      batch.update(_db.collection('active_routes').doc(resolvedRouteId), {
        'status': 'completed',
        'completedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (user != null) {
        final driverSnap = await _db.collection('drivers').doc(user.uid).get();
        final currentRouteId = stringOf(driverSnap.data()?['currentRouteId']);
        if (currentRouteId == resolvedRouteId) {
          batch.set(_db.collection('drivers').doc(user.uid), {
            'currentRouteId': null,
            'status': 'offline',
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }
      }
    }
    await batch.commit();
  }

  static String rewardReadyNotificationTitle(String product) =>
      'Congratulations! $product unlocked';

  static String voucherIssuedNotificationTitle(String title) =>
      'A new offer just dropped: $title';

  static String voucherRedeemedNotificationTitle() =>
      'Voucher redeemed successfully';

  static String rewardClaimedNotificationTitle() =>
      'Your treat is ready to enjoy';

  static Future<void> _notifyCustomer({
    required String customerId,
    required String type,
    required String title,
    required String body,
    String? referenceId,
    Map<String, String> data = const {},
  }) async {
    try {
      final customerSnap = await _db
          .collection('customers')
          .doc(customerId)
          .get();
      final token = stringOf(customerSnap.data()?['fcmToken']);
      // Always include the notification type in the push payload so tapping
      // the banner can open the right screen.
      final pushData = <String, String>{'type': type, ...data};
      final delivered = token.isEmpty
          ? false
          : await FcmSender.sendToToken(
              fcmToken: token,
              title: title,
              body: body,
              data: pushData,
              channelId: FcmSender.customerChannel,
            );
      await _db.collection('notifications').add({
        'type': type,
        'title': title,
        'body': body,
        'message': body,
        'customerId': customerId,
        'audience': 'customer',
        'forCustomer': true,
        'forDriver': false,
        'read': false,
        'delivery': delivered ? 'token' : 'no_token',
        if (referenceId != null) 'referenceId': referenceId,
        if ((data['code'] ?? '').isNotEmpty) 'code': data['code'],
        if ((data['voucherId'] ?? '').isNotEmpty)
          'voucherId': data['voucherId'],
        if ((data['issueId'] ?? '').isNotEmpty) 'issueId': data['issueId'],
        if ((data['rewardId'] ?? '').isNotEmpty) 'rewardId': data['rewardId'],
        'sentAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('loyalty notification error: $e');
    }
  }

  static String _generateCode() {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random.secure();
    final buffer = StringBuffer('WB-');
    for (var i = 0; i < 6; i++) {
      buffer.write(alphabet[random.nextInt(alphabet.length)]);
    }
    return buffer.toString();
  }

  static String _generateReferralCode() {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random.secure();
    final buffer = StringBuffer();
    for (var i = 0; i < 6; i++) {
      buffer.write(alphabet[random.nextInt(alphabet.length)]);
    }
    return buffer.toString();
  }

  static String _windowLabel(String start, String end) {
    return '${_prettyTime(start)} to ${_prettyTime(end)}';
  }

  static String _prettyTime(String value) {
    final parts = value.split(':');
    if (parts.length != 2) return value;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return value;
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;
    return '$displayHour:${minute.toString().padLeft(2, '0')} ${hour >= 12 ? 'PM' : 'AM'}';
  }
}
