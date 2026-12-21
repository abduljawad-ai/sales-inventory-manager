import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'errors.dart';
import 'models.dart';

/// One saved device snapshot: when it was stored and the decoded JSON.
class OfflineSnapshot {
  const OfflineSnapshot({required this.savedAt, required this.data});

  final DateTime savedAt;
  final Object? data;
}

/// Per-user offline snapshots and the signed-in profile cache, stored as JSON
/// in SharedPreferences. Every key includes the user id so switching accounts
/// can never expose another user's saved data.
class OfflineCacheStore {
  static const schemaVersion = 1;
  static const cachePrefix = 'cache_v1_';
  static const profilePrefix = 'auth_profile_v1_';
  static const outboxPrefix = 'outbox_v1_';
  static const legacyOutboxPrefix = 'queued_sales_v1_';

  static String keyFor(String userId, String key) =>
      '$cachePrefix${userId}_$key';

  /// Saves [data] (JSON-safe) with the current UTC time.
  static Future<void> write(String userId, String key, Object? data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      keyFor(userId, key),
      jsonEncode({
        'v': schemaVersion,
        'saved_at': DateTime.now().toUtc().toIso8601String(),
        'data': data,
      }),
    );
  }

  /// Reads a snapshot. Incompatible schema versions are discarded.
  static Future<OfflineSnapshot?> read(String userId, String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final fullKey = keyFor(userId, key);
      final raw = prefs.getString(fullKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        await prefs.remove(fullKey);
        return null;
      }
      final v = (decoded['v'] as num?)?.toInt();
      if (v != schemaVersion) {
        await prefs.remove(fullKey);
        return null;
      }
      final savedAt =
          DateTime.tryParse((decoded['saved_at'] as String?) ?? '')?.toUtc() ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
      return OfflineSnapshot(savedAt: savedAt, data: decoded['data']);
    } catch (_) {
      return null;
    }
  }

  /// Most recent snapshot save time for [userId], or null when nothing saved.
  static Future<DateTime?> latestSavedAt(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final prefix = '$cachePrefix${userId}_';
      DateTime? latest;
      for (final key in prefs.getKeys()) {
        if (!key.startsWith(prefix)) continue;
        final raw = prefs.getString(key);
        if (raw == null || raw.isEmpty) continue;
        try {
          final decoded = jsonDecode(raw);
          if (decoded is! Map) continue;
          if ((decoded['v'] as num?)?.toInt() != schemaVersion) continue;
          final at = DateTime.tryParse(
            (decoded['saved_at'] as String?) ?? '',
          )?.toUtc();
          if (at != null && (latest == null || at.isAfter(latest))) {
            latest = at;
          }
        } catch (_) {
          // Skip malformed entry.
        }
      }
      return latest;
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveProfile(AppProfile profile) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        '$profilePrefix${profile.id}',
        jsonEncode({
          'v': schemaVersion,
          'saved_at': DateTime.now().toUtc().toIso8601String(),
          'data': {
            'id': profile.id,
            'full_name': profile.fullName,
            'role': profile.role.name,
            'active': profile.active,
            if (profile.username != null) 'username': profile.username,
          },
        }),
      );
    } catch (_) {
      // Profile cache is best-effort.
    }
  }

  static Future<AppProfile?> readProfile(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$profilePrefix$userId');
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      if ((decoded['v'] as num?)?.toInt() != schemaVersion) return null;
      final data = decoded['data'];
      if (data is! Map) return null;
      final map = Map<String, dynamic>.from(data);
      if (map['id'] != userId) return null;
      if (map['active'] != true) return null;
      return AppProfile.fromMap(map);
    } catch (_) {
      return null;
    }
  }

  /// Removes every cached snapshot, the saved profile and outbox for [userId].
  static Future<void> clearUser(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final prefixes = [
        '$cachePrefix${userId}_',
        '$profilePrefix$userId',
        '$outboxPrefix$userId',
        '$legacyOutboxPrefix$userId',
      ];
      final keys = prefs.getKeys().where((k) {
        for (final p in prefixes) {
          if (k == p || k.startsWith(p)) return true;
        }
        return false;
      }).toList();
      for (final key in keys) {
        await prefs.remove(key);
      }
    } catch (_) {
      // Nothing else can be done if local storage is unavailable.
    }
  }
}

/// Runs [fetch] and saves its raw JSON result under [key] for [userId]. When
/// the network is down and a saved snapshot exists, returns that snapshot's
/// data instead. Server/RLS errors are never hidden behind the cache.
Future<Object?> cachedRaw({
  required String? userId,
  required String key,
  required Future<Object?> Function() fetch,
}) async {
  try {
    final data = await fetch();
    if (userId != null) {
      try {
        await OfflineCacheStore.write(userId, key, data);
      } catch (_) {
        // Saving the snapshot is best-effort.
      }
    }
    return data;
  } catch (e) {
    if (userId == null || !isNetworkFailure(e)) rethrow;
    final snap = await OfflineCacheStore.read(userId, key);
    if (snap == null) throw const OfflineUnavailableException();
    return snap.data;
  }
}
