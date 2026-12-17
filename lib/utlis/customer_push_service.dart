import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:whippy_bois/utlis/fcm_sender.dart';

/// Single fan-out point for customer push notifications.
///
/// Matching is exact and street-first: a customer only receives a street alert
/// when their saved street id matches, or their saved street name matches the
/// target street exactly (case/space-insensitive). Area matching is used only
/// for explicit admin area broadcasts.
class CustomerPushService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static String normalize(String value) =>
      value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  static List<String> _stringList(dynamic raw) {
    if (raw is Iterable) {
      return raw
          .map((e) => e?.toString().trim() ?? '')
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return const [];
  }

  /// The single street a customer is assigned to.
  ///
  /// Legacy profiles may contain a multi-entry `streetIds` array. Treating
  /// every entry as a match fanned one person out to several different street
  /// notifications, so only the primary id (or a single-entry array) counts.
  static String primaryStreetId(Map<String, dynamic> data) {
    final primary = (data['streetId'] ?? '').toString().trim();
    if (primary.isNotEmpty) return primary;
    final ids = _stringList(data['streetIds']);
    return ids.length == 1 ? ids.first : '';
  }

  /// Customers living on exactly this street (by saved id or exact name).
  static Future<List<QueryDocumentSnapshot>> customersForStreet({
    required String streetId,
    required String streetName,
  }) async {
    final snap = await _db.collection('customers').get();
    return snap.docs
        .where(
          (doc) => customerMatchesStreet(
            doc.data(),
            streetId: streetId,
            streetName: streetName,
          ),
        )
        .toList();
  }

  /// Pure matching rule used by [customersForStreet].
  static bool customerMatchesStreet(
    Map<String, dynamic> data, {
    required String streetId,
    required String streetName,
  }) {
    if (data['isActive'] == false) return false;

    final primaryId = primaryStreetId(data);
    final targetId = streetId.trim();
    if (primaryId.isNotEmpty) {
      // Saved street id is authoritative; never fall back to a stale name
      // when the profile already has a primary street id.
      return targetId.isNotEmpty && primaryId == targetId;
    }

    // Older profiles only have the free-text street name, so an exact
    // normalized name match is the fallback. A legacy multi-street array is
    // never matched entry-by-entry.
    final targetName = normalize(streetName);
    if (targetName.isEmpty) return false;
    final savedStreet = normalize(
      (data['street'] ?? data['streetName'] ?? '').toString(),
    );
    return savedStreet == targetName;
  }

  /// Customers whose saved area/city matches exactly.
  static Future<List<QueryDocumentSnapshot>> customersForArea(
    String area,
  ) async {
    final target = normalize(area);
    if (target.isEmpty) return const [];
    final snap = await _db.collection('customers').get();
    return snap.docs.where((doc) {
      final data = doc.data();
      if (data['isActive'] == false) return false;
      final candidates = [
        data['area'],
        data['city'],
        data['streetArea'],
      ].map((v) => normalize((v ?? '').toString()));
      return candidates.any((v) => v.isNotEmpty && v == target);
    }).toList();
  }

  static Future<List<QueryDocumentSnapshot>> allCustomers() async {
    final snap = await _db.collection('customers').get();
    return snap.docs.where((doc) {
      final data = doc.data();
      return data['isActive'] != false;
    }).toList();
  }

  /// One inbox document per recipient. Shared broadcast docs cannot be used:
  /// the customer app only listens on `userId`/`customerId == uid` (plus a
  /// read-only legacy `streetId` fallback), so every alert is fanned out.
  ///
  /// Title/body are always injected so an inbox card can never render empty
  /// (admin callers used to pass a payload map without them).
  static Future<void> _writeInbox(
    List<QueryDocumentSnapshot> docs,
    Map<String, dynamic> data, {
    required String title,
    required String body,
  }) async {
    final inboxData = Map<String, dynamic>.from(data);
    if ((inboxData['title'] ?? '').toString().trim().isEmpty) {
      inboxData['title'] = title;
    }
    if ((inboxData['body'] ?? '').toString().trim().isEmpty) {
      inboxData['body'] = body;
    }
    if ((inboxData['message'] ?? '').toString().trim().isEmpty) {
      inboxData['message'] = body;
    }
    const chunk = 400;
    for (var i = 0; i < docs.length; i += chunk) {
      final batch = _db.batch();
      for (final doc in docs.skip(i).take(chunk)) {
        batch.set(_db.collection('notifications').doc(), {
          ...inboxData,
          'userId': doc.id,
          'customerId': doc.id,
          'audience': 'customer',
          'forCustomer': true,
          'forDriver': false,
          'read': false,
          // No sentAt: admin history/dashboard queries orderBy('sentAt') and
          // would otherwise be flooded by thousands of per-recipient copies.
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    }
  }

  static Future<int> _sendToDocs(
    List<QueryDocumentSnapshot> docs, {
    required String title,
    required String body,
    Map<String, String> data = const {},
    String channelId = FcmSender.customerChannel,
  }) async {
    var sent = 0;
    for (final doc in docs) {
      final map = doc.data() as Map<String, dynamic>;
      final token = (map['fcmToken'] ?? '').toString().trim();
      if (token.isEmpty) continue;
      final ok = await FcmSender.sendToToken(
        fcmToken: token,
        title: title,
        body: body,
        data: data,
        channelId: channelId,
      );
      if (ok) sent++;
    }
    return sent;
  }

  /// Send directly to the device tokens of customers on this street.
  ///
  /// [alreadyNotified] lets a multi-street route start dedupe recipients so a
  /// customer can never receive more than one announcement per route.
  static Future<int> sendToStreet({
    required String streetId,
    required String streetName,
    required String title,
    required String body,
    Map<String, String> data = const {},
    Map<String, dynamic>? inbox,
    Set<String>? alreadyNotified,
    String channelId = FcmSender.customerChannel,
  }) async {
    try {
      var docs = await customersForStreet(
        streetId: streetId,
        streetName: streetName,
      );
      if (alreadyNotified != null) {
        docs = docs.where((doc) => !alreadyNotified.contains(doc.id)).toList();
      }
      if (inbox != null) {
        try {
          await _writeInbox(docs, inbox, title: title, body: body);
        } catch (e) {
          debugPrint('Street inbox error ($streetName): $e');
        }
      }
      if (alreadyNotified != null) {
        alreadyNotified.addAll(docs.map((doc) => doc.id));
      }
      final sent = await _sendToDocs(
        docs,
        title: title,
        body: body,
        data: data,
        channelId: channelId,
      );
      debugPrint('Street push "$streetName": $sent/${docs.length} delivered');
      return sent;
    } catch (e) {
      debugPrint('Street push error ($streetName): $e');
      return 0;
    }
  }

  /// Send directly to the device tokens of customers in this area.
  static Future<int> sendToArea({
    required String area,
    required String title,
    required String body,
    Map<String, String> data = const {},
    Map<String, dynamic>? inbox,
    String channelId = FcmSender.customerChannel,
  }) async {
    try {
      final docs = await customersForArea(area);
      if (inbox != null) {
        await _writeInbox(docs, inbox, title: title, body: body);
      }
      final sent = await _sendToDocs(
        docs,
        title: title,
        body: body,
        data: data,
        channelId: channelId,
      );
      debugPrint('Area push "$area": $sent/${docs.length} delivered');
      return sent;
    } catch (e) {
      debugPrint('Area push error ($area): $e');
      return 0;
    }
  }

  /// Send directly to every active customer device token.
  static Future<int> sendToAll({
    required String title,
    required String body,
    Map<String, String> data = const {},
    Map<String, dynamic>? inbox,
    String channelId = FcmSender.customerChannel,
  }) async {
    try {
      final docs = await allCustomers();
      if (inbox != null) {
        await _writeInbox(docs, inbox, title: title, body: body);
      }
      final sent = await _sendToDocs(
        docs,
        title: title,
        body: body,
        data: data,
        channelId: channelId,
      );
      debugPrint('All-customer push: $sent/${docs.length} delivered');
      return sent;
    } catch (e) {
      debugPrint('All-customer push error: $e');
      return 0;
    }
  }

  /// Resolve the street document id saved on a customer profile when only the
  /// free-text street name is known.
  static Future<String> resolveStreetIdForName(String streetName) async {
    final name = streetName.trim();
    if (name.isEmpty) return '';
    try {
      final snap = await _db
          .collection('streets')
          .where('name', isEqualTo: name)
          .limit(1)
          .get();
      if (snap.docs.isNotEmpty) return snap.docs.first.id;
    } catch (e) {
      debugPrint('resolveStreetIdForName error: $e');
    }
    return '';
  }

  static Future<DocumentSnapshot<Map<String, dynamic>>?> _streetDocByName(
    String streetName,
  ) async {
    final name = streetName.trim();
    if (name.isEmpty) return null;
    try {
      final snap = await _db
          .collection('streets')
          .where('name', isEqualTo: name)
          .limit(1)
          .get();
      if (snap.docs.isNotEmpty) return snap.docs.first;
    } catch (e) {
      debugPrint('_streetDocByName error: $e');
    }
    return null;
  }

  static Future<DocumentSnapshot<Map<String, dynamic>>?> _streetDocById(
    String id,
  ) async {
    if (id.isEmpty) return null;
    try {
      final snap = await _db.collection('streets').doc(id).get();
      if (snap.exists) return snap;
    } catch (e) {
      debugPrint('_streetDocById error: $e');
    }
    return null;
  }

  /// Resolve and persist `streetId`/`streetIds` (plus the street's area) on the
  /// customer document so later street-targeted pushes and the in-app inbox
  /// can match reliably. Also refreshes this device's FCM topics.
  static Future<void> syncCustomerStreetId({
    required String customerId,
    required String streetName,
    String streetId = '',
  }) async {
    try {
      final providedId = streetId.trim();
      DocumentSnapshot<Map<String, dynamic>>? street;
      if (providedId.isNotEmpty) {
        street = await _streetDocById(providedId);
      }
      street ??= await _streetDocByName(streetName);
      final id = street?.id ?? providedId;
      if (id.isNotEmpty) {
        final streetData = street?.data();
        final update = <String, dynamic>{
          'streetId': id,
          'streetIds': [id],
          'updatedAt': FieldValue.serverTimestamp(),
        };
        final area = normalize((streetData?['area'] ?? '').toString());
        if (area.isNotEmpty) update['streetArea'] = area;
        final city = (streetData?['city'] ?? '').toString().trim();
        if (city.isNotEmpty) update['streetCity'] = city;
        await _db
            .collection('customers')
            .doc(customerId)
            .set(update, SetOptions(merge: true));
      }
      await syncCustomerTopics(customerId);
    } catch (e) {
      debugPrint('syncCustomerStreetId error: $e');
    }
  }

  static const String _topicsPrefsKey = 'customer_push_topics';

  static String _areaTopic(String area) =>
      'area_${normalize(area).replaceAll(' ', '_')}';

  /// Subscribe this device to exactly the area/street topics of [customerId],
  /// unsubscribing from stale ones left over from a previous account or an
  /// old street. Token sends remain the primary channel; topics are fallback.
  static Future<void> syncCustomerTopics(String customerId) async {
    try {
      final doc = await _db.collection('customers').doc(customerId).get();
      if (!doc.exists) return;
      final data = doc.data() ?? <String, dynamic>{};

      final desired = <String>{};
      for (final value in [data['area'], data['streetArea']]) {
        final area = normalize((value ?? '').toString());
        if (area.isNotEmpty) desired.add(_areaTopic(area));
      }
      final ids = <String>{};
      final primaryId = primaryStreetId(data);
      if (primaryId.isNotEmpty) {
        ids.add(primaryId);
      } else {
        // Only fall back to name resolution when the profile has no single
        // authoritative street id. Never subscribe a legacy multi-street
        // profile to every one of those street topics.
        final nameId = await resolveStreetIdForName(
          (data['street'] ?? data['streetName'] ?? '').toString(),
        );
        if (nameId.isNotEmpty) ids.add(nameId);
      }
      for (final id in ids) {
        desired.add('street_$id');
        desired.add('street_${id}_proximity');
      }

      final prefs = await SharedPreferences.getInstance();
      try {
        await prefs.reload();
      } catch (_) {}
      final previous = (prefs.getStringList(_topicsPrefsKey) ?? const [])
          .toSet();
      final messaging = FirebaseMessaging.instance;
      for (final topic in previous.difference(desired)) {
        try {
          await messaging.unsubscribeFromTopic(topic);
        } catch (_) {}
      }
      for (final topic in desired.difference(previous)) {
        try {
          await messaging.subscribeToTopic(topic);
        } catch (_) {}
      }
      await prefs.setStringList(_topicsPrefsKey, desired.toList());
    } catch (e) {
      debugPrint('syncCustomerTopics error: $e');
    }
  }

  /// Drop every topic this device subscribed to for the signed-out customer.
  static Future<void> clearCustomerTopics() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final topics = prefs.getStringList(_topicsPrefsKey) ?? const [];
      final messaging = FirebaseMessaging.instance;
      for (final topic in topics) {
        try {
          await messaging.unsubscribeFromTopic(topic);
        } catch (_) {}
      }
      await prefs.remove(_topicsPrefsKey);
    } catch (e) {
      debugPrint('clearCustomerTopics error: $e');
    }
  }
}
