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
  group('Google reverse geocoding parsing', () {
    Map<String, dynamic> googleOk({
      bool partial = false,
      bool withRoute = true,
    }) {
      final components = <Map<String, dynamic>>[
        {
          'long_name': '12',
          'types': ['street_number'],
        },
        if (withRoute)
          {
            'long_name': 'Bower Way',
            'types': ['route'],
          },
        {
          'long_name': 'Cippenham',
          'types': ['neighborhood'],
        },
        {
          'long_name': 'Slough',
          'types': ['postal_town'],
        },
        {
          'long_name': 'England',
          'types': ['administrative_area_level_1'],
        },
        {
          'long_name': 'SL1 5AA',
          'types': ['postal_code'],
        },
        {
          'long_name': 'United Kingdom',
          'types': ['country'],
        },
      ];
      return {
        'status': 'OK',
        'results': [
          {
            'formatted_address': '12 Bower Way, Slough SL1 5AA, UK',
            'partial_match': partial,
            'geometry': {'location_type': 'ROOFTOP'},
            'address_components': components,
          },
        ],
      };
    }

    test('extracts street and locality fields from Google response', () {
      final result = GeocodingService.parseGoogleResponse(googleOk());
      expect(result, isNotNull);
      expect(result!.streetName, 'Bower Way');
      expect(result.verifiedStreetName, 'Bower Way');
      expect(result.streetNumber, '12');
      expect(result.neighborhood, 'Cippenham');
      expect(result.city, 'Slough');
      expect(result.state, 'England');
      expect(result.postalCode, 'SL1 5AA');
      expect(result.country, 'United Kingdom');
      expect(result.formattedAddress, '12 Bower Way, Slough SL1 5AA, UK');
      expect(result.hasReliableStreet, isTrue);
    });

    test('prefers a result containing a route component', () {
      final json = googleOk();
      final results = json['results'] as List;
      results.insert(0, {
        'formatted_address': 'Somewhere',
        'geometry': {'location_type': 'APPROXIMATE'},
        'address_components': [
          {
            'long_name': 'Slough',
            'types': ['locality'],
          },
        ],
      });
      final result = GeocodingService.parseGoogleResponse(json);
      expect(result?.streetName, 'Bower Way');
    });

    test('partial match is not treated as reliable for street updates', () {
      final result = GeocodingService.parseGoogleResponse(
        googleOk(partial: true),
      );
      expect(result, isNotNull);
      expect(result!.partialMatch, isTrue);
      expect(result.verifiedStreetName, 'Bower Way');
      expect(result.hasReliableStreet, isFalse);
    });

    test('route-less or missing responses cannot verify a street', () {
      expect(
        GeocodingService.parseGoogleResponse(
          googleOk(withRoute: false),
        )?.hasReliableStreet,
        isFalse,
      );
      expect(
        GeocodingService.parseGoogleResponse({'status': 'ZERO_RESULTS'}),
        isNull,
      );
      expect(GeocodingService.parseGoogleResponse({'status': 'OK'}), isNull);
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
