import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Reverse geocoding service.
///
/// Uses the Google Maps Geocoding API when `GOOGLE_MAPS_API_KEY` is supplied
/// at build time (`--dart-define=GOOGLE_MAPS_API_KEY=...`). For local builds
/// without a key it safely falls back to the device geocoder so the app keeps
/// working, but production builds should set the key.
///
/// Results are cached locally to reduce API calls and cost.
class GeocodingService {
  static const String googleMapsApiKey = String.fromEnvironment(
    'GOOGLE_MAPS_API_KEY',
  );
  static const String _prefsKey = 'geocode_cache_';
  static const Duration _cacheTtl = Duration(days: 7);
  static const Duration _requestTimeout = Duration(seconds: 8);
  static const int _maxCacheEntries = 100;

  static bool get hasGoogleApiKey => googleMapsApiKey.trim().isNotEmpty;

  static Future<GeocodeResult?> reverseGeocode({
    required double latitude,
    required double longitude,
    bool forceRefresh = false,
  }) async {
    final cacheKey =
        '${latitude.toStringAsFixed(6)},${longitude.toStringAsFixed(6)}';
    if (!forceRefresh) {
      final cached = await _getFromCache(cacheKey);
      if (cached != null) {
        debugPrint('Geocode cache hit for $cacheKey');
        return cached;
      }
    }

    GeocodeResult? result;
    if (hasGoogleApiKey) {
      result = await _reverseGeocodeGoogle(latitude, longitude);
    } else {
      debugPrint(
        'GeocodingService: GOOGLE_MAPS_API_KEY not configured; using native geocoder fallback',
      );
      result = await _reverseGeocodeNative(latitude, longitude);
    }

    if (result != null) {
      await _saveToCache(cacheKey, result);
    }
    return result;
  }

  static Future<GeocodeResult?> _reverseGeocodeGoogle(
    double latitude,
    double longitude,
  ) async {
    try {
      final uri = Uri.https('maps.googleapis.com', '/maps/api/geocode/json', {
        'latlng': '$latitude,$longitude',
        'key': googleMapsApiKey.trim(),
        'language': 'en',
      });
      final response = await http.get(uri).timeout(_requestTimeout);
      if (response.statusCode != 200) {
        debugPrint(
          'Google reverse geocoding HTTP ${response.statusCode} for $latitude,$longitude',
        );
        return null;
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map) {
        debugPrint('Google reverse geocoding returned malformed JSON');
        return null;
      }
      final json = Map<String, dynamic>.from(decoded);
      final result = parseGoogleResponse(json);
      if (result == null) {
        final status = (json['status'] ?? 'UNKNOWN').toString();
        final message = (json['error_message'] ?? '').toString();
        debugPrint(
          'Google reverse geocoding failed ($status) for $latitude,$longitude'
          '${message.isNotEmpty ? ': $message' : ''}',
        );
      }
      return result;
    } on TimeoutException {
      debugPrint('Google reverse geocoding request timeout');
    } catch (e) {
      debugPrint('Google reverse geocoding error: $e');
    }
    return null;
  }

  /// Parses a Google Maps Geocoding API response. Exposed for tests.
  static GeocodeResult? parseGoogleResponse(Map<String, dynamic> json) {
    final status = (json['status'] ?? '').toString();
    if (status != 'OK') return null;
    final rawResults = json['results'];
    if (rawResults is! List || rawResults.isEmpty) return null;

    Map<String, dynamic>? firstResult;
    Map<String, dynamic>? resultWithRoute;
    for (final raw in rawResults) {
      if (raw is! Map) continue;
      final result = Map<String, dynamic>.from(raw);
      firstResult ??= result;
      final components = result['address_components'];
      final hasRoute =
          components is List &&
          components.any(
            (component) =>
                component is Map &&
                component['types'] is List &&
                (component['types'] as List).contains('route'),
          );
      if (hasRoute) {
        resultWithRoute = result;
        break;
      }
    }

    final chosen = resultWithRoute ?? firstResult;
    if (chosen == null) return null;

    String? streetName;
    String? streetNumber;
    String? neighborhood;
    String? city;
    String? state;
    String? postalCode;
    String? country;

    final components = chosen['address_components'];
    if (components is List) {
      for (final rawComponent in components) {
        if (rawComponent is! Map) continue;
        final typesRaw = rawComponent['types'];
        if (typesRaw is! List) continue;
        final types = typesRaw.map((e) => e.toString()).toSet();
        final longName = (rawComponent['long_name'] ?? '').toString().trim();
        if (longName.isEmpty) continue;

        if (types.contains('route')) {
          streetName ??= longName;
        } else if (types.contains('street_number')) {
          streetNumber ??= longName;
        } else if (types.contains('neighborhood') ||
            types.contains('sublocality') ||
            types.contains('sublocality_level_1')) {
          neighborhood ??= longName;
        } else if (types.contains('locality') ||
            types.contains('postal_town')) {
          city ??= longName;
        } else if (types.contains('administrative_area_level_1')) {
          state ??= longName;
        } else if (types.contains('postal_code')) {
          postalCode ??= longName;
        } else if (types.contains('country')) {
          country ??= longName;
        }
      }
    }

    final geometry = chosen['geometry'];
    final locationType = geometry is Map
        ? (geometry['location_type'] ?? '').toString()
        : '';
    final partialMatch = chosen['partial_match'] == true;
    final formattedAddress = (chosen['formatted_address'] ?? '')
        .toString()
        .trim();

    return GeocodeResult(
      streetName: streetName,
      streetNumber: streetNumber,
      neighborhood: neighborhood,
      city: city,
      state: state,
      postalCode: postalCode,
      country: country,
      formattedAddress: formattedAddress.isEmpty ? null : formattedAddress,
      partialMatch: partialMatch,
      locationType: locationType.isEmpty ? null : locationType,
    );
  }

  static Future<GeocodeResult?> _reverseGeocodeNative(
    double latitude,
    double longitude,
  ) async {
    try {
      final placemarks = await placemarkFromCoordinates(
        latitude,
        longitude,
      ).timeout(const Duration(seconds: 10));

      if (placemarks.isNotEmpty) {
        return _parsePlacemarks(placemarks);
      }
      debugPrint('No geocoding results for $latitude,$longitude');
    } on TimeoutException {
      debugPrint('Geocoding request timeout');
    } catch (e) {
      debugPrint('Geocoding error: $e');
    }
    return null;
  }

  static GeocodeResult _parsePlacemarks(List<Placemark> placemarks) {
    String? streetName;
    String? routeName;
    String? neighborhood;
    String? city;
    String? state;
    String? postalCode;
    String? country;
    String? formattedAddress;

    for (final placemark in placemarks) {
      // Build formatted address
      if (formattedAddress == null) {
        final parts = <String>[
          if (placemark.thoroughfare?.isNotEmpty ?? false)
            placemark.thoroughfare!,
          if (placemark.subThoroughfare?.isNotEmpty ?? false)
            placemark.subThoroughfare!,
          if (placemark.locality?.isNotEmpty ?? false) placemark.locality!,
          if (placemark.administrativeArea?.isNotEmpty ?? false)
            placemark.administrativeArea!,
          if (placemark.postalCode?.isNotEmpty ?? false) placemark.postalCode!,
          if (placemark.country?.isNotEmpty ?? false) placemark.country!,
        ];
        formattedAddress = parts.join(', ');
      }

      // Extract components - thoroughfare is typically the street name
      if (streetName == null && placemark.thoroughfare?.isNotEmpty == true) {
        streetName = placemark.thoroughfare;
      }
      // subThoroughfare can be the street number/name
      if (routeName == null && placemark.subThoroughfare?.isNotEmpty == true) {
        routeName = placemark.subThoroughfare;
      }
      // subLocality is often the neighborhood
      if (neighborhood == null && placemark.subLocality?.isNotEmpty == true) {
        neighborhood = placemark.subLocality;
      }
      // locality is the city
      if (city == null && placemark.locality?.isNotEmpty == true) {
        city = placemark.locality;
      }
      // administrativeArea is the state/province
      if (state == null && placemark.administrativeArea?.isNotEmpty == true) {
        state = placemark.administrativeArea;
      }
      // postalCode
      if (postalCode == null && placemark.postalCode?.isNotEmpty == true) {
        postalCode = placemark.postalCode;
      }
      // country
      if (country == null && placemark.country?.isNotEmpty == true) {
        country = placemark.country;
      }
    }

    return GeocodeResult(
      streetName: streetName,
      routeName: routeName,
      neighborhood: neighborhood,
      city: city,
      state: state,
      postalCode: postalCode,
      country: country,
      formattedAddress: formattedAddress,
    );
  }

  static Future<GeocodeResult?> _getFromCache(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      try {
        await prefs.reload();
      } catch (_) {}
      final jsonStr = prefs.getString('$_prefsKey$key');
      if (jsonStr != null) {
        final data = jsonDecode(jsonStr) as Map<String, dynamic>;
        final timestamp = data['timestamp'] as int;
        if (DateTime.now().millisecondsSinceEpoch - timestamp <
            _cacheTtl.inMilliseconds) {
          return GeocodeResult.fromJson(data['result'] as Map<String, dynamic>);
        } else {
          await prefs.remove('$_prefsKey$key');
        }
      }
    } catch (_) {}
    return null;
  }

  static Future<void> _saveToCache(String key, GeocodeResult result) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      try {
        await prefs.reload();
      } catch (_) {}
      final keys = prefs
          .getKeys()
          .where((k) => k.startsWith(_prefsKey))
          .toList();

      if (keys.length >= _maxCacheEntries) {
        keys.sort((a, b) {
          final aData =
              jsonDecode(prefs.getString(a) ?? '{}') as Map<String, dynamic>;
          final bData =
              jsonDecode(prefs.getString(b) ?? '{}') as Map<String, dynamic>;
          return (aData['timestamp'] as int).compareTo(
            bData['timestamp'] as int,
          );
        });
        await prefs.remove(keys.first);
      }

      final data = {
        'result': result.toJson(),
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      };
      await prefs.setString('$_prefsKey$key', jsonEncode(data));
    } catch (_) {}
  }

  static Future<void> clearCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      try {
        await prefs.reload();
      } catch (_) {}
      final keys = prefs
          .getKeys()
          .where((k) => k.startsWith(_prefsKey))
          .toList();
      for (final key in keys) {
        await prefs.remove(key);
      }
    } catch (_) {}
  }
}

class GeocodeResult {
  final String? streetName;
  final String? routeName;
  final String? streetNumber;
  final String? neighborhood;
  final String? city;
  final String? state;
  final String? postalCode;
  final String? country;
  final String? formattedAddress;
  final bool partialMatch;
  final String? locationType;

  GeocodeResult({
    this.streetName,
    this.routeName,
    this.streetNumber,
    this.neighborhood,
    this.city,
    this.state,
    this.postalCode,
    this.country,
    this.formattedAddress,
    this.partialMatch = false,
    this.locationType,
  });

  String get bestStreetName =>
      streetName ?? routeName ?? neighborhood ?? city ?? 'Unknown Location';

  /// Only a real route/street component returned without a partial-match flag
  /// may be used to change a customer's verified street assignment.
  String get verifiedStreetName => (streetName ?? '').trim();

  bool get hasReliableStreet => verifiedStreetName.isNotEmpty && !partialMatch;

  String get displayName {
    final parts = <String>[];
    if (streetName != null) {
      parts.add(streetName!);
    } else if (routeName != null) {
      parts.add(routeName!);
    }
    if (neighborhood != null && neighborhood != streetName) {
      parts.add(neighborhood!);
    }
    if (city != null) parts.add(city!);
    return parts.isEmpty ? 'Unknown Location' : parts.join(', ');
  }

  Map<String, dynamic> toJson() => {
    'streetName': streetName,
    'routeName': routeName,
    'streetNumber': streetNumber,
    'neighborhood': neighborhood,
    'city': city,
    'state': state,
    'postalCode': postalCode,
    'country': country,
    'formattedAddress': formattedAddress,
    'partialMatch': partialMatch,
    'locationType': locationType,
  };

  factory GeocodeResult.fromJson(Map<String, dynamic> json) => GeocodeResult(
    streetName: json['streetName'] as String?,
    routeName: json['routeName'] as String?,
    streetNumber: json['streetNumber'] as String?,
    neighborhood: json['neighborhood'] as String?,
    city: json['city'] as String?,
    state: json['state'] as String?,
    postalCode: json['postalCode'] as String?,
    country: json['country'] as String?,
    formattedAddress: json['formattedAddress'] as String?,
    partialMatch: json['partialMatch'] == true,
    locationType: json['locationType'] as String?,
  );
}

class StreetChangeDetector {
  static const double _streetChangeThresholdMeters = 50.0;
  static const Duration _minUpdateInterval = Duration(minutes: 5);

  String? _lastStreetName;
  DateTime? _lastUpdateTime;
  GeoPoint? _lastLocation;

  bool shouldUpdateStreet(String newStreetName, GeoPoint newLocation) {
    if (_lastStreetName == null) return true;

    if (_lastStreetName == newStreetName) {
      if (_lastLocation != null) {
        final distance = _calculateDistance(
          _lastLocation!.latitude,
          _lastLocation!.longitude,
          newLocation.latitude,
          newLocation.longitude,
        );
        if (distance < _streetChangeThresholdMeters) {
          return false;
        }
      }

      if (_lastUpdateTime != null &&
          DateTime.now().difference(_lastUpdateTime!) < _minUpdateInterval) {
        return false;
      }
    }

    return true;
  }

  void updateState(String streetName, GeoPoint location) {
    _lastStreetName = streetName;
    _lastLocation = location;
    _lastUpdateTime = DateTime.now();
  }

  void reset() {
    _lastStreetName = null;
    _lastLocation = null;
    _lastUpdateTime = null;
  }

  double _calculateDistance(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const double earthRadius = 6371000;
    final dLat = _toRadians(lat2 - lat1);
    final dLng = _toRadians(lng2 - lng1);
    final a =
        (sin(dLat / 2) * sin(dLat / 2)) +
        (cos(_toRadians(lat1)) *
            cos(_toRadians(lat2)) *
            sin(dLng / 2) *
            sin(dLng / 2));
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadius * c;
  }

  double _toRadians(double deg) => deg * (3.14159265359 / 180.0);
}
