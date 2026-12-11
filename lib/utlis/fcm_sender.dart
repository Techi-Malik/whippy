import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Single source of truth for sending FCM v1 push notifications.
///
/// IMPORTANT: The service-account private key below ships inside the app
/// binary. It must be rotated and moved to a trusted backend (Cloud Function)
/// before production. Kept here so existing admin/driver flows keep working.
class FcmSender {
  static const String highImportanceChannel = 'high_importance_channel';
  static const String customerChannel = 'customer_alerts';
  static const String driverChannel = 'driver_alerts';

  static const _projectId = 'whippy-bois';
  static const _clientEmail =
      'firebase-adminsdk-fbsvc@whippy-bois.iam.gserviceaccount.com';
  static const _tokenUri = 'https://oauth2.googleapis.com/token';
  static const _privateKey =
      "-----BEGIN PRIVATE KEY-----\nMIIEvQIBADANBgkqhkiG9w0BAQEFAASCBKcwggSjAgEAAoIBAQDOyrrz0Mf8Ckdr\nxSNT10VKd8e9vv9RTyEvAt+ipYCGFW0t3j9p9FkZ2CAw/CI08hudGrJhp2UnyKTG\nXkwEjlD5QqPd9wJ4DVmTmnuXTzSu697FIBX/yo10wLFPOgFM0em1mBlcIZTZoLgb\nmuX8o884tg4YXXpxo4z9G/h5D77y9GB7tzXdFnBMhUhOnvSr1x6ZLZt1m8DU6kYJ\nL2xSLJO6gtoVtIYt9Tv16Ytl5906fSbs+Dy/sQcI2WiGA2WDqhsh/Dax5NaYW5Lv\nHLVRA5xciayFE6YBox/iGNrnG/bBNvUpjdeU48OGJkvJSssy9TQwTXlbX0Kh3gfi\nYWtvKBeVAgMBAAECggEABUvW7vCtdoyS2LVDWt3cFfSsZnUyV9RFfs09ig5gFM8O\nrUqQaDfMYmeRJ4AFpkJ/J45r/ClL43F1mukGXGWCuGeXB9PQOd/pp+igercaG9LJ\nsVXJinQXHGLlB6juKJgFutNq7tujUtGVdYuJkWdmosay5LfcL3XnYgIp4nvfQZyp\n46T4jhv0eqKWJR4oFiI1snu5xy3yRCYGNTiqhOW3V8wtt5yBOIGK4XhUAZo+ZHHt\n2rL9BqaUVmWDzkzInlnf3G2DkHAdOsjtjbFnMx1Jun5EnL7cLCZ5z9QoodXn7L1C\nGrLOuEEDsQgc7rCa4XKDpweQudIsxtHG22RxtIyiIQKBgQDsfsAIyj7OSsmdqLj4\nJSn1c4+X7T1SviY3igSOZrnRlErImD+5lFi58l+XOPre50BAiXEMENBNJXA87Lcm\nAIAJGEce/PGADh4lzP/MRv6EjK4tyd2FRvr+B8Rcg15/hla+GWfayKZUBZNL3kAs\njwIYTfD7ks/U4cRyi0VfVolgUQKBgQDf2Ncd9lHwKHZhj6lA4sBnWDA85MKQ2S5O\nhDhAb6UNahX6ffTJZUIBl61q66/CNGFh1PLVOlazLmVAEHnwfOmF+yk8UXtvHFPL\nclfzaFqGzTBaz7qtgDhXzCaECJr1CNKDLPzSAePqk5eoLLHEiG+zQDPOe3pd0C6u\nGTfKXL5WBQKBgF+BKEfkdMyWQylaE6iSSYmH63stIVCi3YgcQo7HSU8rla/AXCuz\njsk46gWFyzntJXNqja6Ts6sT7WmNJsE//nStyzrmZxiRmvck/EAgg3Q/4682EDFc\nYsvnkxLRMn5JYApQ9DHUSecwgTVoQX49Gll6UFEoDqonqk+fkppXtg6hAoGAM2Tu\n5xMx9ujjXT0FyD8Hm/K0iJahUW574k0bOTgo9i6AQ1X+COt1vzXa/CyG2xj5ruOc\nqXZOh69EUfQ2ew/C8h8bdZzjsTwYxSJIrTstZbvguUjufH1u8kGOKkxrf4z6AGIo\n3fLPKIGglV1Fp3EH7Gj2PBc/niB5R0HE/HJUxR0CgYEAoLR6cnMreMWDFzIO61yp\ngO2Dp3Oa0+T1InvKkrMispgOxs2gbZQa2nBB4UcGMAB/oVeO+SwPIenzVxAsm5xR\nWApShm1HQG9DGSz73j+cHhd5s/xWK1qcSYhvEYbi38FFdI5b/EGWQKi0VqYBvzfL\nGuAaqIpMbduMQeC5eQmBR74=\n-----END PRIVATE KEY-----\n";

  static const _scope = 'https://www.googleapis.com/auth/firebase.messaging';

  static String? _cachedToken;
  static DateTime? _tokenExpiry;

  static Future<String?> _getAccessToken() async {
    if (_cachedToken != null &&
        _tokenExpiry != null &&
        DateTime.now().isBefore(_tokenExpiry!)) {
      return _cachedToken;
    }
    try {
      final now = DateTime.now();
      final exp = now.add(const Duration(hours: 1));
      final jwt = JWT({
        'iss': _clientEmail,
        'sub': _clientEmail,
        'aud': _tokenUri,
        'iat': now.millisecondsSinceEpoch ~/ 1000,
        'exp': exp.millisecondsSinceEpoch ~/ 1000,
        'scope': _scope,
      });
      final signed = jwt.sign(
        RSAPrivateKey(_privateKey),
        algorithm: JWTAlgorithm.RS256,
      );
      final res = await http.post(
        Uri.parse(_tokenUri),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'grant_type': 'urn:ietf:params:oauth:grant-type:jwt-bearer',
          'assertion': signed,
        },
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        _cachedToken = data['access_token'] as String;
        _tokenExpiry =
            now.add(Duration(seconds: (data['expires_in'] as int) - 60));
        return _cachedToken;
      }
      debugPrint('FCM token error ${res.statusCode}: ${res.body}');
    } catch (e) {
      debugPrint('FCM access token error: $e');
    }
    return null;
  }

  static Map<String, dynamic> _androidBlock(String channelId) => {
        'priority': 'high',
        'notification': {
          'sound': 'default',
          'channel_id': channelId,
        },
      };

  /// Custom apns.payload overrides FCM's default alert mapping on iOS.
  /// Without `aps.alert`, iOS often shows no banner (especially with
  /// content-available). Always include title/body here.
  static Map<String, dynamic> _apnsBlock(String title, String body) => {
        'headers': {
          'apns-priority': '10',
          'apns-push-type': 'alert',
        },
        'payload': {
          'aps': {
            'alert': {'title': title, 'body': body},
            'sound': 'default',
            'badge': 1,
          },
        },
      };

  /// Remove a dead token from Firestore so we stop retrying it.
  /// Called only on permanent FCM failures (unregistered / wrong platform);
  /// the app re-saves a fresh token next time it opens.
  static Future<void> _purgeStaleToken(String fcmToken) async {
    try {
      final db = FirebaseFirestore.instance;
      for (final collection in const ['customers', 'drivers']) {
        final snap = await db
            .collection(collection)
            .where('fcmToken', isEqualTo: fcmToken)
            .get();
        for (final doc in snap.docs) {
          await doc.reference.update({'fcmToken': FieldValue.delete()});
          debugPrint('Purged stale fcmToken from $collection/${doc.id}');
        }
      }
    } catch (e) {
      debugPrint('purge stale token error: $e');
    }
  }

  /// Send a push to a topic.
  static Future<bool> sendToTopic({
    required String topic,
    required String title,
    required String body,
    Map<String, String> data = const {},
    String channelId = customerChannel,
  }) async {
    try {
      final token = await _getAccessToken();
      if (token == null) return false;

      final res = await http.post(
        Uri.parse(
            'https://fcm.googleapis.com/v1/projects/$_projectId/messages:send'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'message': {
            'topic': topic,
            'notification': {'title': title, 'body': body},
            'data': data,
            'android': _androidBlock(channelId),
            'apns': _apnsBlock(title, body),
          },
        }),
      );
      if (res.statusCode == 200) return true;
      debugPrint('FCM topic error ${res.statusCode}: ${res.body}');
      return false;
    } catch (e) {
      debugPrint('sendToTopic error: $e');
      return false;
    }
  }

  /// Send a push to a single device token.
  static Future<bool> sendToToken({
    required String fcmToken,
    required String title,
    required String body,
    Map<String, String> data = const {},
    String channelId = customerChannel,
  }) async {
    if (fcmToken.trim().isEmpty) return false;
    try {
      final token = await _getAccessToken();
      if (token == null) return false;

      final res = await http.post(
        Uri.parse(
            'https://fcm.googleapis.com/v1/projects/$_projectId/messages:send'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'message': {
            'token': fcmToken,
            'notification': {'title': title, 'body': body},
            'data': data,
            'android': _androidBlock(channelId),
            'apns': _apnsBlock(title, body),
          },
        }),
      );
      if (res.statusCode == 200) return true;
      debugPrint('FCM token error ${res.statusCode}: ${res.body}');
      // THIRD_PARTY_AUTH_ERROR = Firebase cannot talk to APNs (missing/wrong
      // APNs Auth Key in Firebase Console). Do NOT purge — the token is fine;
      // fixing the APNs key restores delivery.
      if (res.body.contains('THIRD_PARTY_AUTH_ERROR') ||
          res.body.contains('Auth error from APNS')) {
        debugPrint(
          '❌ APNs auth failed. Upload an APNs Auth Key (.p8) in Firebase '
          'Console → Project Settings → Cloud Messaging for com.whippybois.app',
        );
        return false;
      }
      // Only purge truly dead device tokens.
      if (res.body.contains('UNREGISTERED') || res.body.contains('NOT_FOUND')) {
        await _purgeStaleToken(fcmToken);
      }
      return false;
    } catch (e) {
      debugPrint('sendToToken error: $e');
      return false;
    }
  }
}
