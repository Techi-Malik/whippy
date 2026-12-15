import 'package:flutter_test/flutter_test.dart';
import 'package:whippy_bois/loyalty/loyalty_models.dart';
import 'package:whippy_bois/loyalty/loyalty_service.dart';
import 'package:whippy_bois/utlis/customer_push_service.dart';

void main() {
  test('day key rolls over at midnight', () {
    expect(dayKeyOf(DateTime(2026, 11, 25, 23, 59)), '2026-11-25');
    expect(dayKeyOf(DateTime(2026, 11, 26, 0, 1)), '2026-11-26');
  });

  test('loyalty config falls back to safe defaults', () {
    final config = LoyaltyConfig.fromMap(null);
    expect(config.requiredVisits, 8);
    expect(config.isActive, isTrue);
    expect(config.freeProduct, 'Free treat');
  });

  test('voucher labels match offer type', () {
    const amount = IssuedVoucher(
      id: '1',
      code: 'WB-ABC123',
      voucherId: 'v1',
      userId: 'c1',
      title: 'Friday offer',
      type: 'amount',
      value: 100,
    );
    const percent = IssuedVoucher(
      id: '2',
      code: 'WB-DEF456',
      voucherId: 'v2',
      userId: 'c1',
      title: 'Weekend offer',
      type: 'percent',
      value: 20,
    );

    expect(amount.valueLabel, '£100 OFF');
    expect(percent.valueLabel, '20% OFF');
    expect(amount.statusLabel, 'Active');
  });

  test('qr payloads use the shared prefix', () {
    expect(LoyaltyService.customerQrPayload('abc'), 'WHIPPY|C|abc');
    expect(LoyaltyService.voucherQrPayload('wb-abc123'), 'WHIPPY|V|WB-ABC123');
    expect(
      LoyaltyService.payloadValue('WHIPPY|V|WB-ABC123', 'WHIPPY|V|'),
      'WB-ABC123',
    );
    expect(LoyaltyService.payloadValue('RANDOM', 'WHIPPY|C|'), isNull);
  });

  test('route slot window is evaluated against its own day', () {
    const slot = RouteTimeSlot(
      id: 's1',
      driverId: 'd1',
      driverName: 'Driver',
      streetId: 'st1',
      streetName: 'Main Street',
      area: 'Lahore',
      windowStart: '14:00',
      windowEnd: '14:30',
      dateKey: '2026-11-25',
      status: 'scheduled',
    );

    expect(slot.isWithinWindow(DateTime(2026, 11, 25, 14, 15)), isTrue);
    expect(slot.isWithinWindow(DateTime(2026, 11, 25, 14, 45)), isFalse);
    expect(slot.isWithinWindow(DateTime(2026, 11, 26, 14, 15)), isFalse);
    expect(slot.arrivalLabel, 'SCHEDULED');
  });

  test('customer visit state resets after midnight', () {
    const loyalty = CustomerLoyalty(
      customerId: 'c1',
      lastVisitDate: '2026-11-25',
    );

    expect(loyalty.visitedToday(DateTime(2026, 11, 25, 23, 59)), isTrue);
    expect(loyalty.visitedToday(DateTime(2026, 11, 26, 0, 1)), isFalse);
  });

  test('rewards stay ready until a driver marks them claimed', () {
    const reward = LoyaltyReward(
      id: 'r1',
      customerId: 'c1',
      customerName: 'Customer',
      product: 'Free fries',
    );

    expect(reward.isReady, isTrue);
    expect(
      LoyaltyReward(
        id: 'r1',
        customerId: 'c1',
        customerName: 'Customer',
        product: 'Free fries',
        status: 'claimed',
      ).isReady,
      isFalse,
    );
  });

  test('celebration notification copy is customer friendly', () {
    expect(
      LoyaltyService.rewardReadyNotificationTitle('Free fries'),
      'Congratulations! Free fries unlocked',
    );
    expect(
      LoyaltyService.voucherIssuedNotificationTitle('Weekend deal'),
      contains('Weekend deal'),
    );
    expect(LoyaltyService.voucherRedeemedNotificationTitle(), isNotEmpty);
    expect(LoyaltyService.rewardClaimedNotificationTitle(), contains('treat'));
  });

  group('customer street matching', () {
    test('primary street id matches even when the saved name differs', () {
      final data = {'streetId': 'STR_A', 'street': 'Old Name'};
      expect(
        CustomerPushService.customerMatchesStreet(
          data,
          streetId: 'STR_A',
          streetName: 'Bower Way',
        ),
        isTrue,
      );
      expect(
        CustomerPushService.customerMatchesStreet(
          data,
          streetId: 'STR_B',
          streetName: 'Burnham Lane',
        ),
        isFalse,
      );
    });

    test('legacy multi-street array never fans out by id', () {
      final data = {
        'streetIds': ['STR_A', 'STR_B'],
      };
      expect(
        CustomerPushService.customerMatchesStreet(
          data,
          streetId: 'STR_A',
          streetName: 'Alpha',
        ),
        isFalse,
      );
      expect(
        CustomerPushService.customerMatchesStreet(
          data,
          streetId: 'STR_B',
          streetName: 'Beta',
        ),
        isFalse,
      );
    });

    test('single-entry legacy array still matches its street id', () {
      final data = {
        'streetIds': ['STR_A'],
      };
      expect(
        CustomerPushService.customerMatchesStreet(
          data,
          streetId: 'STR_A',
          streetName: 'Alpha',
        ),
        isTrue,
      );
    });

    test('name-only profiles match exactly after normalizing case/space', () {
      final data = {'street': '  bower   WAY '};
      expect(
        CustomerPushService.customerMatchesStreet(
          data,
          streetId: 'STR_NEW',
          streetName: 'Bower Way',
        ),
        isTrue,
      );
      expect(
        CustomerPushService.customerMatchesStreet(
          data,
          streetId: 'STR_OTHER',
          streetName: 'Burnham Lane',
        ),
        isFalse,
      );
    });

    test('inactive customers are never matched', () {
      final data = {'isActive': false, 'streetId': 'STR_A'};
      expect(
        CustomerPushService.customerMatchesStreet(
          data,
          streetId: 'STR_A',
          streetName: 'Alpha',
        ),
        isFalse,
      );
    });
  });
}
