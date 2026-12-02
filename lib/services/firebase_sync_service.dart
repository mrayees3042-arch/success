import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:shared_preferences/shared_preferences.dart';
import 'bluetooth_sync_engine.dart';

class FirebaseSyncResult {
  final bool success;
  final bool usernameMatched;
  final String message;
  final int syncedItems;
  final DateTime? lastSyncedAt;

  FirebaseSyncResult({
    required this.success,
    required this.usernameMatched,
    required this.message,
    this.syncedItems = 0,
    this.lastSyncedAt,
  });
}

class FirebaseSyncService {
  static final FirebaseSyncService instance = FirebaseSyncService._internal();
  FirebaseSyncService._internal();

  Timer? _autoSyncTimer;

  /// Debounced background upload whenever local data changes and a username is set.
  void scheduleAutoSyncUp() {
    _autoSyncTimer?.cancel();
    _autoSyncTimer = Timer(const Duration(seconds: 3), () async {
      try {
        final prefs = await SharedPreferences.getInstance();
        final username = prefs.getString('user_name')?.trim() ?? '';
        if (username.isEmpty) return;
        await uploadDataForUsername(username);
      } catch (_) {}
    });
  }

  static const String defaultProjectId = 'muttaqin-studio';
  static const String prefKeyProjectId = 'firebase_project_id';
  static const String prefKeyApiKey = 'firebase_api_key';
  static const String prefKeyDbType = 'firebase_db_type'; // 'firestore' or 'rtdb'
  static const String prefKeyLastSync = 'firebase_last_sync_time';

  /// Sanitize username for URL path safety (alphanumeric, underscore, hyphen)
  String sanitizeUsername(String username) {
    return username.trim().toLowerCase().replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');
  }

  Future<String> getProjectId() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString(prefKeyProjectId);
    return (id != null && id.trim().isNotEmpty) ? id.trim() : defaultProjectId;
  }

  Future<void> setProjectId(String projectId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(prefKeyProjectId, projectId.trim());
  }

  Future<String?> getApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(prefKeyApiKey);
  }

  Future<void> setApiKey(String? apiKey) async {
    final prefs = await SharedPreferences.getInstance();
    if (apiKey != null && apiKey.trim().isNotEmpty) {
      await prefs.setString(prefKeyApiKey, apiKey.trim());
    } else {
      await prefs.remove(prefKeyApiKey);
    }
  }

  Future<String> getDatabaseType() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(prefKeyDbType) ?? 'firestore';
  }

  Future<void> setDatabaseType(String type) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(prefKeyDbType, type);
  }

  Future<DateTime?> getLastSyncTime() async {
    final prefs = await SharedPreferences.getInstance();
    final str = prefs.getString(prefKeyLastSync);
    return str != null ? DateTime.tryParse(str) : null;
  }

  /// Check if the username exists in Firebase Studio / Firestore / RTDB
  Future<bool> checkUsernameExists(String username) async {
    final cleanName = sanitizeUsername(username);
    if (cleanName.isEmpty) return false;

    final projectId = await getProjectId();
    final apiKey = await getApiKey();
    final dbType = await getDatabaseType();

    try {
      if (dbType == 'rtdb') {
        return await _checkUsernameRtdb(projectId, cleanName, apiKey);
      } else {
        return await _checkUsernameFirestore(projectId, cleanName, apiKey);
      }
    } catch (_) {
      return false;
    }
  }

  Future<bool> _checkUsernameFirestore(String projectId, String cleanName, String? apiKey) async {
    final queryParam = (apiKey != null && apiKey.isNotEmpty) ? '?key=$apiKey' : '';
    final url = 'https://firestore.googleapis.com/v1/projects/$projectId/databases/(default)/documents/users/$cleanName$queryParam';

    final client = HttpClient();
    try {
      final request = await client.getUrl(Uri.parse(url));
      final response = await request.close().timeout(const Duration(seconds: 10));
      return response.statusCode == 200;
    } finally {
      client.close();
    }
  }

  Future<bool> _checkUsernameRtdb(String projectId, String cleanName, String? apiKey) async {
    final queryParam = (apiKey != null && apiKey.isNotEmpty) ? '?auth=$apiKey' : '';
    final url = 'https://$projectId-default-rtdb.firebaseio.com/users/$cleanName.json$queryParam';

    final client = HttpClient();
    try {
      final request = await client.getUrl(Uri.parse(url));
      final response = await request.close().timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return false;

      final body = await response.transform(utf8.decoder).join();
      final trimmed = body.trim();
      return trimmed.isNotEmpty && trimmed != 'null';
    } finally {
      client.close();
    }
  }

  /// Sync data down from Firebase IF AND ONLY IF the username is matching
  Future<FirebaseSyncResult> syncDownIfUsernameMatches(String rawUsername) async {
    final username = rawUsername.trim();
    final cleanName = sanitizeUsername(username);

    if (cleanName.isEmpty) {
      return FirebaseSyncResult(
        success: false,
        usernameMatched: false,
        message: 'Please enter a valid username.',
      );
    }

    final projectId = await getProjectId();
    final apiKey = await getApiKey();
    final dbType = await getDatabaseType();

    try {
      String? bundleJson;

      if (dbType == 'rtdb') {
        final queryParam = (apiKey != null && apiKey.isNotEmpty) ? '?auth=$apiKey' : '';
        final url = 'https://$projectId-default-rtdb.firebaseio.com/users/$cleanName.json$queryParam';
        final client = HttpClient();
        try {
          final request = await client.getUrl(Uri.parse(url));
          final response = await request.close().timeout(const Duration(seconds: 12));
          if (response.statusCode == 200) {
            final body = await response.transform(utf8.decoder).join();
            if (body.trim().isNotEmpty && body.trim() != 'null') {
              final parsed = jsonDecode(body);
              if (parsed is Map && parsed.containsKey('bundleJson')) {
                bundleJson = parsed['bundleJson']?.toString();
              } else if (parsed is Map) {
                bundleJson = body;
              }
            }
          }
        } finally {
          client.close();
        }
      } else {
        // Firestore REST API
        final queryParam = (apiKey != null && apiKey.isNotEmpty) ? '?key=$apiKey' : '';
        final url = 'https://firestore.googleapis.com/v1/projects/$projectId/databases/(default)/documents/users/$cleanName$queryParam';
        final client = HttpClient();
        try {
          final request = await client.getUrl(Uri.parse(url));
          final response = await request.close().timeout(const Duration(seconds: 12));

          if (response.statusCode == 200) {
            final body = await response.transform(utf8.decoder).join();
            final doc = jsonDecode(body);
            if (doc is Map && doc.containsKey('fields')) {
              final fields = doc['fields'] as Map<String, dynamic>;
              if (fields.containsKey('bundleJson')) {
                bundleJson = fields['bundleJson']?['stringValue'];
              }
            }
          } else if (response.statusCode == 404) {
            // Username does not exist in Firebase
            return FirebaseSyncResult(
              success: false,
              usernameMatched: false,
              message: 'Username "$username" does not match any record in the Firebase database.',
            );
          }
        } finally {
          client.close();
        }
      }

      if (bundleJson == null || bundleJson.isEmpty) {
        return FirebaseSyncResult(
          success: false,
          usernameMatched: false,
          message: 'Username "$username" does not match any record in the Firebase database.',
        );
      }

      // Username matched! Proceed to sync app data
      final rawBytes = Uint8List.fromList(utf8.encode(bundleJson));
      final importResult = await BluetoothSyncEngine.instance.importAndMergeSyncBundle(rawBytes);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_name', username);
      await prefs.setBool('first_boot_completed', true);
      final now = DateTime.now();
      await prefs.setString(prefKeyLastSync, now.toUtc().toIso8601String());

      return FirebaseSyncResult(
        success: importResult.success,
        usernameMatched: true,
        message: importResult.success
            ? 'Matching username verified! Successfully synced app data for "$username".'
            : 'Username matched, but data bundle parsing failed: ${importResult.message}',
        syncedItems: importResult.prefsCount + importResult.todosCount + importResult.nativeStorageCount,
        lastSyncedAt: now,
      );
    } catch (e) {
      return FirebaseSyncResult(
        success: false,
        usernameMatched: false,
        message: 'Could not connect to Firebase: ${e.toString()}',
      );
    }
  }

  /// Upload / backup current app data to Firebase under the specified username
  Future<FirebaseSyncResult> uploadDataForUsername(String rawUsername) async {
    final username = rawUsername.trim();
    final cleanName = sanitizeUsername(username);

    if (cleanName.isEmpty) {
      return FirebaseSyncResult(
        success: false,
        usernameMatched: false,
        message: 'Please provide a valid username.',
      );
    }

    final projectId = await getProjectId();
    final apiKey = await getApiKey();
    final dbType = await getDatabaseType();

    try {
      final bundleBytes = await BluetoothSyncEngine.instance.exportSyncBundle();
      final bundleJson = utf8.decode(bundleBytes);
      final now = DateTime.now();
      final nowIso = now.toUtc().toIso8601String();

      final client = HttpClient();
      try {
        if (dbType == 'rtdb') {
          final queryParam = (apiKey != null && apiKey.isNotEmpty) ? '?auth=$apiKey' : '';
          final url = 'https://$projectId-default-rtdb.firebaseio.com/users/$cleanName.json$queryParam';
          final request = await client.putUrl(Uri.parse(url));
          request.headers.contentType = ContentType.json;

          final payload = jsonEncode({
            'username': username,
            'cleanName': cleanName,
            'bundleJson': bundleJson,
            'updatedAt': nowIso,
          });
          request.write(payload);
          final response = await request.close().timeout(const Duration(seconds: 15));

          if (response.statusCode >= 200 && response.statusCode < 300) {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString('user_name', username);
            await prefs.setString(prefKeyLastSync, nowIso);
            return FirebaseSyncResult(
              success: true,
              usernameMatched: true,
              message: 'App data successfully synced to Firebase under "$username".',
              lastSyncedAt: now,
            );
          } else {
            final err = await response.transform(utf8.decoder).join();
            return FirebaseSyncResult(
              success: false,
              usernameMatched: false,
              message: 'Firebase upload failed (HTTP ${response.statusCode}): $err',
            );
          }
        } else {
          // Firestore REST API (PATCH will create or overwrite the document)
          final queryParam = (apiKey != null && apiKey.isNotEmpty) ? '?key=$apiKey' : '';
          final url = 'https://firestore.googleapis.com/v1/projects/$projectId/databases/(default)/documents/users/$cleanName$queryParam';
          final request = await client.patchUrl(Uri.parse(url));
          request.headers.contentType = ContentType.json;

          final payload = jsonEncode({
            'fields': {
              'username': {'stringValue': username},
              'cleanName': {'stringValue': cleanName},
              'bundleJson': {'stringValue': bundleJson},
              'updatedAt': {'stringValue': nowIso},
            }
          });
          request.write(payload);
          final response = await request.close().timeout(const Duration(seconds: 15));

          if (response.statusCode >= 200 && response.statusCode < 300) {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString('user_name', username);
            await prefs.setString(prefKeyLastSync, nowIso);
            return FirebaseSyncResult(
              success: true,
              usernameMatched: true,
              message: 'App data successfully uploaded to Firebase under "$username".',
              lastSyncedAt: now,
            );
          } else {
            final err = await response.transform(utf8.decoder).join();
            return FirebaseSyncResult(
              success: false,
              usernameMatched: false,
              message: 'Firestore upload failed (HTTP ${response.statusCode}): $err',
            );
          }
        }
      } finally {
        client.close();
      }
    } catch (e) {
      return FirebaseSyncResult(
        success: false,
        usernameMatched: false,
        message: 'Failed to upload to Firebase: ${e.toString()}',
      );
    }
  }

  /// Two-way sync: If matching username exists, downloads latest; otherwise uploads local data
  Future<FirebaseSyncResult> syncCurrentActiveUser() async {
    final prefs = await SharedPreferences.getInstance();
    final currentName = prefs.getString('user_name');
    if (currentName == null || currentName.trim().isEmpty) {
      return FirebaseSyncResult(
        success: false,
        usernameMatched: false,
        message: 'No active username set. Please configure username first.',
      );
    }

    final exists = await checkUsernameExists(currentName);
    if (exists) {
      return await syncDownIfUsernameMatches(currentName);
    } else {
      return await uploadDataForUsername(currentName);
    }
  }
}
