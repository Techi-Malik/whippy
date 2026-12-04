import 'package:flutter_test/flutter_test.dart';
import 'package:whippy_bois/loyalty/loyalty_models.dart';
import 'package:whippy_bois/loyalty/loyalty_service.dart';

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
}
