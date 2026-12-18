import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:whippy_bois/driver_app/proximity_engine.dart';
import 'package:whippy_bois/utlis/background_tracking_role.dart';
import 'package:whippy_bois/utlis/customer_location_processor.dart';
import 'package:whippy_bois/utlis/customer_push_service.dart';
import 'package:whippy_bois/utlis/geocoding_service.dart';
import 'package:whippy_bois/utlis/location_freshness.dart';
import 'package:whippy_bois/utlis/street_matcher.dart';

void main() {
  group('free native reverse geocoding result semantics', () {
    test('verified street uses only the street component', () {
      final result = GeocodeResult(
        streetName: 'Bower Way',
        streetNumber: '12',
        neighborhood: 'Cippenham',
        city: 'Slough',
        state: 'England',
        postalCode: 'SL1 5AA',
        country: 'United Kingdom',
        formattedAddress: '12 Bower Way, Slough SL1 5AA, UK',
      );
      expect(result.verifiedStreetName, 'Bower Way');
      expect(result.hasReliableStreet, isTrue);
      expect(result.bestStreetName, 'Bower Way');
    });

    test('partial result cannot verify a street', () {
      final result = GeocodeResult(streetName: 'Bower Way', partialMatch: true);
      expect(result.verifiedStreetName, 'Bower Way');
      expect(result.hasReliableStreet, isFalse);
    });

    test('missing street component cannot verify a street', () {
      final result = GeocodeResult(neighborhood: 'Cippenham', city: 'Slough');
      expect(result.verifiedStreetName, isEmpty);
      expect(result.hasReliableStreet, isFalse);
    });

    test('bestStreetName is not the verified street name', () {
      final result = GeocodeResult(neighborhood: 'Cippenham', city: 'Slough');
      expect(result.bestStreetName, 'Cippenham');
      expect(result.verifiedStreetName, isEmpty);
      expect(result.hasReliableStreet, isFalse);
    });
  });

  group('exact street matching', () {
    const streets = [
      StreetRecord(
        id: 's1',
        name: 'Bower Way',
        area: 'Cippenham',
        city: 'Slough',
        latitude: 51.51,
        longitude: -0.60,
      ),
      StreetRecord(
        id: 's2',
        name: 'Burnham Lane',
        area: 'Burnham',
        city: 'Slough',
        latitude: 51.53,
        longitude: -0.58,
      ),
      StreetRecord(id: 's3', name: 'Old Street', isActive: false),
    ];

    test('matches case and whitespace normalized exact names', () {
      final match = StreetMatcher.findVerifiedStreet(
        detectedStreetName: '  bower   WAY ',
        streets: streets,
      );
      expect(match?.id, 's1');
    });

    test('rejects fuzzy, partial and inactive street matches', () {
      expect(
        StreetMatcher.findVerifiedStreet(
          detectedStreetName: 'Bower',
          streets: streets,
        ),
        isNull,
      );
      expect(
        StreetMatcher.findVerifiedStreet(
          detectedStreetName: 'Old Street',
          streets: streets,
        ),
        isNull,
      );
      expect(
        StreetMatcher.findVerifiedStreet(
          detectedStreetName: '',
          streets: streets,
        ),
        isNull,
      );
    });

    test('duplicate names resolve by nearest coordinates', () {
      final duplicates = [
        const StreetRecord(
          id: 'a',
          name: 'High Street',
          latitude: 51.50,
          longitude: -0.60,
        ),
        const StreetRecord(
          id: 'b',
          name: 'High Street',
          latitude: 53.48,
          longitude: -2.24,
        ),
      ];
      expect(
        StreetMatcher.findVerifiedStreet(
          detectedStreetName: 'High Street',
          streets: duplicates,
          latitude: 51.5001,
          longitude: -0.6001,
        )?.id,
        'a',
      );
      expect(
        StreetMatcher.findVerifiedStreet(
          detectedStreetName: 'High Street',
          streets: duplicates,
          latitude: 53.4801,
          longitude: -2.2401,
        )?.id,
        'b',
      );
    });

    test('ambiguous or unlocatable duplicates are not guessed', () {
      const at = StreetRecord(
        id: 'a',
        name: 'High Street',
        latitude: 51.50,
        longitude: -0.60,
      );
      const sameSpot = StreetRecord(
        id: 'b',
        name: 'High Street',
        latitude: 51.50,
        longitude: -0.60,
      );
      expect(
        StreetMatcher.findVerifiedStreet(
          detectedStreetName: 'High Street',
          streets: const [at, sameSpot],
          latitude: 51.50,
          longitude: -0.60,
        ),
        isNull,
      );
      expect(
        StreetMatcher.findVerifiedStreet(
          detectedStreetName: 'High Street',
          streets: const [at, sameSpot],
        ),
        isNull,
      );
    });

    test('StreetRecord parses coordinates and status', () {
      final record = StreetRecord.fromMap('s1', {
        'name': ' Bower Way ',
        'area': 'Cippenham',
        'status': 'inactive',
        'coordinates': const GeoPoint(51.51, -0.60),
      });
      expect(record.name, 'Bower Way');
      expect(record.isActive, isFalse);
      expect(record.latitude, 51.51);
      expect(record.longitude, -0.60);
    });

    test('nearest active street is used only within the safe radius', () {
      expect(
        StreetMatcher.findNearestStreet(
          latitude: 51.5102,
          longitude: -0.6001,
          streets: streets,
        )?.id,
        's1',
      );
      expect(
        StreetMatcher.findNearestStreet(
          latitude: 51.5200,
          longitude: -0.5000,
          streets: streets,
        ),
        isNull,
      );
      const nearInactive = StreetRecord(
        id: 'inactive',
        name: 'Closed Road',
        latitude: 51.5102,
        longitude: -0.6001,
        isActive: false,
      );
      expect(
        StreetMatcher.findNearestStreet(
          latitude: 51.5102,
          longitude: -0.6001,
          streets: const [nearInactive],
        ),
        isNull,
      );
    });

    test('ambiguous nearest streets are not guessed', () {
      const a = StreetRecord(
        id: 'a',
        name: 'First Street',
        latitude: 51.51,
        longitude: -0.60,
      );
      const b = StreetRecord(
        id: 'b',
        name: 'Second Street',
        latitude: 51.51,
        longitude: -0.60,
      );
      expect(
        StreetMatcher.findNearestStreet(
          latitude: 51.5102,
          longitude: -0.6001,
          streets: const [a, b],
        ),
        isNull,
      );
    });
  });

  group('location freshness', () {
    final now = DateTime(2026, 12, 16, 12, 0);

    test('fresh accurate fix is confirmed current', () {
      final data = {
        'lastLocationUpdate': Timestamp.fromDate(
          now.subtract(const Duration(minutes: 2)),
        ),
        'locationAccuracy': 35.0,
      };
      expect(LocationFreshness.isFresh(data, now: now), isTrue);
      expect(LocationFreshness.isConfirmedCurrent(data, now: now), isTrue);
    });

    test('stale, future, missing or poor accuracy fixes are rejected', () {
      expect(
        LocationFreshness.isConfirmedCurrent({
          'lastLocationUpdate': Timestamp.fromDate(
            now.subtract(const Duration(minutes: 6)),
          ),
          'locationAccuracy': 10,
        }, now: now),
        isFalse,
      );
      expect(
        LocationFreshness.isConfirmedCurrent({
          'lastLocationUpdate': Timestamp.fromDate(
            now.add(const Duration(minutes: 2)),
          ),
          'locationAccuracy': 10,
        }, now: now),
        isFalse,
      );
      expect(LocationFreshness.isConfirmedCurrent({}, now: now), isFalse);
      expect(
        LocationFreshness.isConfirmedCurrent({
          'lastLocationUpdate': Timestamp.fromDate(now),
          'locationAccuracy': 150,
        }, now: now),
        isFalse,
      );
    });

    test('prefers lastLocationUpdate over lastSeen', () {
      final data = {
        'lastLocationUpdate': Timestamp.fromDate(
          now.subtract(const Duration(minutes: 10)),
        ),
        'lastSeen': Timestamp.fromDate(now),
      };
      expect(LocationFreshness.isFresh(data, now: now), isFalse);
    });

    test('request fix requires fresh accurate coordinates', () {
      expect(
        LocationFreshness.isUsableRequestFix(
          latitude: 51.509865,
          longitude: -0.118092,
          accuracy: 12,
          capturedAt: now.subtract(const Duration(seconds: 20)),
          now: now,
        ),
        isTrue,
      );
      expect(
        LocationFreshness.isUsableRequestFix(
          latitude: 51.509865,
          longitude: -0.118092,
          accuracy: 12,
          capturedAt: now.subtract(const Duration(days: 1)),
          now: now,
        ),
        isFalse,
      );
      expect(
        LocationFreshness.isUsableRequestFix(
          latitude: 51.509865,
          longitude: -0.118092,
          accuracy: 30,
          capturedAt: now,
          now: now,
        ),
        isTrue,
      );
      expect(
        LocationFreshness.isUsableRequestFix(
          latitude: 51.509865,
          longitude: -0.118092,
          accuracy: 100,
          capturedAt: now,
          now: now,
        ),
        isTrue,
      );
      expect(
        LocationFreshness.isUsableRequestFix(
          latitude: 51.509865,
          longitude: -0.118092,
          accuracy: 101,
          capturedAt: now,
          now: now,
        ),
        isFalse,
      );
      expect(
        LocationFreshness.isUsableRequestFix(
          latitude: 0,
          longitude: 0,
          accuracy: 10,
          capturedAt: now,
          now: now,
        ),
        isFalse,
      );
      expect(
        LocationFreshness.isUsableRequestFix(
          latitude: 51.509865,
          longitude: -0.118092,
          accuracy: 10,
          capturedAt: now.add(const Duration(minutes: 2)),
          now: now,
        ),
        isFalse,
      );
      expect(
        LocationFreshness.isUsableRequestFix(
          latitude: 51.509865,
          longitude: -0.118092,
          accuracy: 10,
          capturedAt: now.subtract(const Duration(seconds: 10)),
          now: now,
        ),
        isTrue,
      );
    });

    test(
      'request location fields store exact GPS point and capture metadata',
      () {
        final capturedAt = now.subtract(const Duration(seconds: 15));
        final fields = LocationFreshness.requestLocationFields(
          latitude: 51.509865,
          longitude: -0.118092,
          accuracy: 18.5,
          capturedAt: capturedAt,
        );
        final point = fields['location'] as GeoPoint;
        expect(point.latitude, 51.509865);
        expect(point.longitude, -0.118092);
        expect(fields['locationAccuracy'], 18.5);
        expect(
          (fields['locationCapturedAt'] as Timestamp).toDate(),
          capturedAt,
        );
        expect(fields['locationSource'], 'gps');
        expect(LocationFreshness.isFresh(fields, now: now), isTrue);
      },
    );

    test('only verified GPS request locations are displayable', () {
      final capturedAt = now.subtract(const Duration(seconds: 15));
      final fields = LocationFreshness.requestLocationFields(
        latitude: 51.509865,
        longitude: -0.118092,
        accuracy: 12,
        capturedAt: capturedAt,
      );
      expect(LocationFreshness.hasVerifiedRequestLocation(fields), isTrue);
      expect(
        LocationFreshness.hasVerifiedRequestLocation({
          'location': fields['location'],
          'currentLocation': fields['location'],
        }),
        isFalse,
      );
      expect(
        LocationFreshness.hasVerifiedRequestLocation({
          ...fields,
          'locationAccuracy': 101,
        }),
        isFalse,
      );
      expect(
        LocationFreshness.hasVerifiedRequestLocation({
          ...fields,
          'locationSource': 'profile',
        }),
        isFalse,
      );
    });
  });

  group('background tracking coordination', () {
    test(
      'role marker is read, set and cleared only for its own role',
      () async {
        SharedPreferences.setMockInitialValues({});
        expect(await BackgroundTrackingRole.read(), isEmpty);
        await BackgroundTrackingRole.set(BackgroundTrackingRole.customer);
        expect(
          await BackgroundTrackingRole.read(),
          BackgroundTrackingRole.customer,
        );
        await BackgroundTrackingRole.clearIf(BackgroundTrackingRole.driver);
        expect(
          await BackgroundTrackingRole.read(),
          BackgroundTrackingRole.customer,
        );
        await BackgroundTrackingRole.clearIf(BackgroundTrackingRole.customer);
        expect(await BackgroundTrackingRole.read(), isEmpty);
      },
    );

    test('waitUntilStopped polls until the service is gone', () async {
      var calls = 0;
      final stopped = await BackgroundTrackingRole.waitUntilStopped(
        () async {
          calls++;
          return calls < 3;
        },
        attempts: 5,
        interval: Duration.zero,
      );
      expect(stopped, isTrue);
      expect(calls, 3);
      expect(
        await BackgroundTrackingRole.waitUntilStopped(
          () async => true,
          attempts: 1,
          interval: Duration.zero,
        ),
        isFalse,
      );
    });

    test(
      'runExclusive serializes operations and recovers after errors',
      () async {
        final order = <int>[];
        final first = BackgroundTrackingRole.runExclusive(() async {
          await Future<void>.delayed(const Duration(milliseconds: 10));
          order.add(1);
          return 1;
        });
        final second = BackgroundTrackingRole.runExclusive(() async {
          order.add(2);
          return 2;
        });
        expect(await Future.wait([first, second]), [1, 2]);
        expect(order, [1, 2]);

        await expectLater(
          BackgroundTrackingRole.runExclusive<int>(() async {
            throw StateError('boom');
          }),
          throwsStateError,
        );
        expect(await BackgroundTrackingRole.runExclusive(() async => 3), 3);
      },
    );
  });

  group('customer location processor helpers', () {
    final now = DateTime(2026, 12, 16, 12, 0);

    test('cancelled processing stops before touching Firestore', () async {
      final result = await CustomerLocationProcessor.processPosition(
        customerId: 'customer_1',
        latitude: 51.51,
        longitude: -0.60,
        accuracy: 15,
        timestamp: now,
        shouldContinue: () => false,
      );
      expect(result.saved, isFalse);
      expect(result.reason, 'cancelled');
    });

    test('validates coordinates, accuracy and timestamp', () {
      expect(
        CustomerLocationProcessor.validateFix(
          latitude: 51.51,
          longitude: -0.60,
          accuracy: 20,
          timestamp: now.subtract(const Duration(seconds: 20)),
          now: now,
        ),
        isNull,
      );
      expect(
        CustomerLocationProcessor.validateFix(
          latitude: 0,
          longitude: 0,
          accuracy: 10,
          now: now,
        ),
        'invalid_coordinates',
      );
      expect(
        CustomerLocationProcessor.validateFix(
          latitude: 95,
          longitude: 0,
          accuracy: 10,
          now: now,
        ),
        'invalid_coordinates',
      );
      expect(
        CustomerLocationProcessor.validateFix(
          latitude: 51.51,
          longitude: -0.60,
          accuracy: 120,
          now: now,
        ),
        'poor_accuracy',
      );
      expect(
        CustomerLocationProcessor.validateFix(
          latitude: 51.51,
          longitude: -0.60,
          accuracy: 10,
          timestamp: now.subtract(const Duration(minutes: 3)),
          now: now,
        ),
        'stale_fix',
      );
    });

    test('builds location fields with both location keys and accuracy', () {
      final fields = CustomerLocationProcessor.buildLocationFields(
        latitude: 51.51,
        longitude: -0.60,
        accuracy: 18,
      );
      final point = fields['currentLocation'] as GeoPoint;
      expect(point.latitude, 51.51);
      expect(point.longitude, -0.60);
      expect((fields['location'] as GeoPoint).latitude, 51.51);
      expect(fields['lastLatitude'], 51.51);
      expect(fields['lastLongitude'], -0.60);
      expect(fields['locationAccuracy'], 18);
      expect(fields.containsKey('lastLocationUpdate'), isTrue);
      expect(fields.containsKey('lastSeen'), isTrue);
    });

    test('verified street update writes only confirmed street data', () {
      const street = StreetRecord(
        id: 'street_1',
        name: 'Bower Way',
        area: 'Cippenham',
        city: 'Slough',
      );
      final geocode = GeocodeResult(
        streetName: 'Bower Way',
        neighborhood: 'Cippenham',
        city: 'Slough',
        postalCode: 'SL1 5AA',
        formattedAddress: '12 Bower Way, Slough SL1 5AA, UK',
      );
      final fields = CustomerLocationProcessor.buildVerifiedStreetUpdate(
        street: street,
        geocode: geocode,
        currentArea: '',
      );
      expect(fields['street'], 'Bower Way');
      expect(fields['streetId'], 'street_1');
      expect(fields['streetIds'], ['street_1']);
      expect(fields['detectedStreet'], 'Bower Way');
      expect(fields['streetAutoDetected'], isTrue);
      expect(fields['streetArea'], 'cippenham');
      expect(fields['area'], 'Cippenham');
      expect(fields['detectedArea'], 'Cippenham');
      expect(fields['detectedCity'], 'Slough');
      expect(fields['postalCode'], 'SL1 5AA');
      expect(fields['formattedAddress'], '12 Bower Way, Slough SL1 5AA, UK');
      expect(fields.containsKey('streetDetectedAt'), isTrue);
    });

    test('verified street update keeps an existing customer area', () {
      const street = StreetRecord(id: 's1', name: 'Twelve Lane');
      final fields = CustomerLocationProcessor.buildVerifiedStreetUpdate(
        street: street,
        currentArea: 'Existing Area',
      );
      expect(fields.containsKey('area'), isFalse);
      expect(fields['street'], 'Twelve Lane');
      expect(fields['formattedAddress'], FieldValue.delete());
    });

    test('geocoded but unconfigured street replaces stale stored street', () {
      final fields = CustomerLocationProcessor.buildVerifiedStreetUpdate(
        street: null,
        geocode: GeocodeResult(
          streetName: 'Shahrah-e-Faisal',
          neighborhood: 'Saddar',
          city: 'Karachi',
          postalCode: '74200',
          formattedAddress: 'Shahrah-e-Faisal, Karachi, Pakistan',
        ),
        currentArea: 'Karachi',
      );
      expect(fields['street'], 'Shahrah-e-Faisal');
      expect(fields['streetId'], isNot('STR_DEMO_AMP'));
      expect(fields['streetIds'], isEmpty);
      expect(fields['streetArea'], FieldValue.delete());
      expect(fields['streetCity'], FieldValue.delete());
      expect(fields['detectedStreet'], 'Shahrah-e-Faisal');
      expect(fields['formattedAddress'], 'Shahrah-e-Faisal, Karachi, Pakistan');
      expect(fields['postalCode'], '74200');
    });

    test('undetected street clears stale street and address metadata', () {
      final fields = CustomerLocationProcessor.buildVerifiedStreetUpdate(
        street: null,
        geocode: null,
        currentArea: 'Karachi',
        clearUnmatchedStreet: true,
      );
      expect(fields['street'], FieldValue.delete());
      expect(fields['streetId'], FieldValue.delete());
      expect(fields['streetIds'], isEmpty);
      expect(fields['detectedStreet'], FieldValue.delete());
      expect(fields['formattedAddress'], FieldValue.delete());
      expect(fields['detectedCity'], FieldValue.delete());
      expect(fields['postalCode'], FieldValue.delete());
    });
  });

  group('authoritative primary street matching', () {
    test(
      'primaryStreetId prefers streetId and falls back only to a single id',
      () {
        expect(
          CustomerPushService.primaryStreetId({
            'streetId': 'main',
            'streetIds': ['legacy1', 'legacy2'],
          }),
          'main',
        );
        expect(
          CustomerPushService.primaryStreetId({
            'streetIds': ['only'],
          }),
          'only',
        );
        expect(
          CustomerPushService.primaryStreetId({
            'streetIds': ['a', 'b'],
          }),
          isEmpty,
        );
      },
    );

    test('saved street id is authoritative over a stale street name', () {
      final data = {'streetId': 'NEW_STREET', 'street': 'Old Name'};
      expect(
        CustomerPushService.customerMatchesStreet(
          data,
          streetId: 'OTHER_STREET',
          streetName: 'Old Name',
        ),
        isFalse,
      );
      expect(
        CustomerPushService.customerMatchesStreet(
          data,
          streetId: 'NEW_STREET',
          streetName: 'Old Name',
        ),
        isTrue,
      );
      expect(
        CustomerPushService.customerMatchesStreet(
          data,
          streetId: '',
          streetName: 'Old Name',
        ),
        isFalse,
      );
    });

    test('driver proximity route matching uses primary street id first', () {
      final customer = {'streetId': 'STREET_A', 'street': 'Saved Street Name'};
      expect(
        DriverProximityEngine.customerOnActiveRoute(
          customer,
          streetIds: const {'STREET_A'},
          streetNames: const {'saved street name'},
        ),
        isTrue,
      );
      expect(
        DriverProximityEngine.customerOnActiveRoute(
          customer,
          streetIds: const {'STREET_B'},
          streetNames: const {'saved street name'},
        ),
        isFalse,
      );
    });

    test('legacy name-only customers still match by exact normalized name', () {
      expect(
        DriverProximityEngine.customerOnActiveRoute(
          {'street': '  Bower   Way '},
          streetIds: const {'STREET_B'},
          streetNames: const {'bower way'},
        ),
        isTrue,
      );
      expect(
        DriverProximityEngine.customerOnActiveRoute(
          {'street': 'Bower'},
          streetIds: const {'STREET_B'},
          streetNames: const {'bower way'},
        ),
        isFalse,
      );
    });

    test('proximity eligibility requires a fresh accurate location', () {
      final fresh = {
        'currentLocation': const GeoPoint(51.51, -0.60),
        'lastLocationUpdate': Timestamp.fromDate(
          DateTime.now().subtract(const Duration(seconds: 30)),
        ),
        'locationAccuracy': 15,
      };
      expect(DriverProximityEngine.customerHasFreshLocation(fresh), isTrue);
      expect(
        DriverProximityEngine.customerHasFreshLocation({
          ...fresh,
          'lastLocationUpdate': Timestamp.fromDate(
            DateTime.now().subtract(const Duration(minutes: 10)),
          ),
        }),
        isFalse,
      );
      expect(
        DriverProximityEngine.customerHasFreshLocation({
          ...fresh,
          'locationAccuracy': 250,
        }),
        isFalse,
      );
      expect(
        DriverProximityEngine.customerHasFreshLocation({
          ...fresh,
          'currentLocation': const GeoPoint(0, 0),
        }),
        isFalse,
      );
    });
  });
}
