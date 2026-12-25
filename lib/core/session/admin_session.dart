import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The admin's login on this phone. Only the session is kept, never the password.
class AdminSession extends ChangeNotifier {
  AdminSession({FlutterSecureStorage storage = const FlutterSecureStorage()}) : _storage = storage;

  static const _key = 'admin_token';
  final FlutterSecureStorage _storage;
  String? _token;
  bool _serverIsOpen = false;

  String? get token => _token;
  bool get isLoggedIn => _token != null || _serverIsOpen;

  /// Never throws or hangs: an unreadable session only means logging in again.
  Future<void> restore() async {
    try {
      _token = await _storage.read(key: _key).timeout(const Duration(seconds: 5));
    } on TimeoutException {
      _token = null;
    } catch (_) {
      await _quietly(_storage.deleteAll);
    }
  }

  /// The server has no admin login yet, so there is nothing to log in to.
  void allowWithoutLogin() {
    _serverIsOpen = true;
    notifyListeners();
  }

  Future<void> start(String token) async {
    _token = token;
    await _quietly(() => _storage.write(key: _key, value: token));
    notifyListeners();
  }

  /// Logged out, or the server no longer accepts the session.
  Future<void> end() async {
    if (!isLoggedIn) return;
    _token = null;
    _serverIsOpen = false;
    notifyListeners();
    await _quietly(() => _storage.delete(key: _key));
  }

  Future<void> _quietly(Future<void> Function() action) async {
    try {
      await action().timeout(const Duration(seconds: 5));
    } catch (_) {
      // Storage problem: the session still works until the app is closed.
    }
  }
}
