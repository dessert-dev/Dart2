import 'dart:async';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The smallest key-value API the vault needs, so tests can use a map.
abstract class SecureStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// Android Keystore / iOS Keychain / WebCrypto via flutter_secure_storage.
class PlatformSecureStore implements SecureStore {
  const PlatformSecureStore();

  static const _storage = FlutterSecureStorage();

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// For tests and as a fallback.
class MemorySecureStore implements SecureStore {
  final Map<String, String> values;
  MemorySecureStore([Map<String, String>? values]) : values = values ?? {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}

/// Logged-in user, restored from the vault at start-up.
class Session {
  final String email;
  final String token;
  const Session({required this.email, required this.token});
}

/// LW11, Feature 4: secrets live only in encrypted storage, never in
/// SharedPreferences. The password itself is never stored.
class SecureVault {
  static const _emailKey = 'session.email';
  static const _tokenKey = 'session.token';
  static const _apiTokenKey = 'vault.partnerApiToken';

  final SecureStore store;
  const SecureVault([this.store = const PlatformSecureStore()]);

  /// Never throws and never hangs start-up: a broken keystore just means
  /// "nobody is logged in".
  Future<Session?> readSession() async {
    try {
      final email = await store.read(_emailKey).timeout(_limit);
      final token = await store.read(_tokenKey).timeout(_limit);
      if (email == null || token == null) return null;
      return Session(email: email, token: token);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSession(Session session) async {
    await store.write(_emailKey, session.email);
    await store.write(_tokenKey, session.token);
  }

  Future<void> clearSession() async {
    await store.delete(_emailKey);
    await store.delete(_tokenKey);
  }

  /// The mock partner API token. Created on first use.
  Future<String> readApiToken() async {
    try {
      final saved = await store.read(_apiTokenKey).timeout(_limit);
      if (saved != null) return saved;
    } catch (_) {}
    return regenerateApiToken();
  }

  Future<String> regenerateApiToken() async {
    final token = 'st_live_${randomToken(24)}';
    await store.write(_apiTokenKey, token);
    return token;
  }

  static const _limit = Duration(seconds: 3);

  static String randomToken(int length) {
    const chars =
        'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random.secure();
    return List.generate(
      length,
      (_) => chars[random.nextInt(chars.length)],
    ).join();
  }
}
