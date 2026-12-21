import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/models.dart';
import '../../core/offline_cache.dart';

enum AuthStatus { unknown, signedOut, signedIn, turnedOff }

enum SignInError { missingFields, wrongDetails, noInternet, problem }

enum PasswordChangeError { weak, noInternet, problem }

/// Owns the signed-in session and the caller's profile (role decides the shell).
class AuthController extends ChangeNotifier {
  AuthController(this._client);

  static const _rememberKey = 'remember_me';
  static const _domain = 'shop.local';

  final SupabaseClient _client;
  StreamSubscription<AuthState>? _sub;
  final _profileChanges = StreamController<AppProfile?>.broadcast();

  AuthStatus _status = AuthStatus.unknown;
  AppProfile? _profile;

  /// Emits the current profile (or null) whenever sign-in state changes.
  Stream<AppProfile?> get profileChanges => _profileChanges.stream;

  AuthStatus get status => _status;
  AppProfile? get profile => _profile;
  SupabaseClient get client => _client;

  /// Restores a saved session (unless "Remember me" was off last time).
  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final remember = prefs.getBool(_rememberKey) ?? true;
      if (!remember && _client.auth.currentSession != null) {
        await _client.auth.signOut();
      }
    } catch (_) {
      // Local prefs unavailable — continue with the saved Supabase session.
    }

    _sub = _client.auth.onAuthStateChange.listen((state) {
      if (state.event == AuthChangeEvent.signedOut) {
        _setSignedOut();
      }
    });

    if (_client.auth.currentSession == null) {
      _setSignedOut();
      return;
    }
    await _restoreProfile();
  }

  Future<void> _restoreProfile() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      _setSignedOut();
      return;
    }
    try {
      final row = await _client
          .from('profiles')
          .select('id, full_name, role, active')
          .eq('id', userId)
          .maybeSingle();
      if (row == null || (row['active'] as bool?) != true) {
        await OfflineCacheStore.clearUser(userId);
        await _client.auth.signOut();
        _setTurnedOff();
        return;
      }
      final profile = AppProfile.fromMap(Map<String, dynamic>.from(row));
      await OfflineCacheStore.saveProfile(profile);
      _setProfile(profile);
      _status = AuthStatus.signedIn;
      notifyListeners();
    } catch (e) {
      if (_isNetworkFailure(e)) {
        final cached = await OfflineCacheStore.readProfile(userId);
        if (cached != null) {
          _setProfile(cached);
          _status = AuthStatus.signedIn;
          notifyListeners();
          return;
        }
      }
      // Could not reach the server and no saved profile: show sign-in again.
      _setSignedOut();
    }
  }

  /// Re-checks the saved profile when internet returns after an offline cold
  /// start. A turned-off or deleted account signs out and clears its cache.
  Future<void> revalidateProfile() async {
    if (_status != AuthStatus.signedIn) return;
    final userId = _profile?.id ?? _client.auth.currentUser?.id;
    if (userId == null) return;
    try {
      final row = await _client
          .from('profiles')
          .select('id, full_name, role, active')
          .eq('id', userId)
          .maybeSingle();
      if (row == null || (row['active'] as bool?) != true) {
        await OfflineCacheStore.clearUser(userId);
        try {
          await _client.auth.signOut();
        } catch (_) {}
        _setTurnedOff();
        return;
      }
      final profile = AppProfile.fromMap(Map<String, dynamic>.from(row));
      await OfflineCacheStore.saveProfile(profile);
      _profile = profile;
      if (!_profileChanges.isClosed) _profileChanges.add(profile);
      notifyListeners();
    } catch (_) {
      // Still offline/unreachable; keep the cached profile.
    }
  }

  /// Returns null on success (including "account turned off"), else the error.
  Future<SignInError?> signIn({
    required String username,
    required String password,
    required bool rememberMe,
  }) async {
    final user = username.trim().toLowerCase();
    if (user.isEmpty || password.isEmpty) {
      return SignInError.missingFields;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_rememberKey, rememberMe);
    } catch (_) {
      // Not fatal — session persistence falls back to the default.
    }

    try {
      final res = await _client.auth.signInWithPassword(
        email: '$user@$_domain',
        password: password,
      );
      final userId = res.user?.id;
      if (userId == null) return SignInError.problem;

      final row = await _client
          .from('profiles')
          .select('id, full_name, role, active')
          .eq('id', userId)
          .maybeSingle();

      if (row == null || (row['active'] as bool?) != true) {
        await _client.auth.signOut();
        _setTurnedOff();
        return null;
      }

      final profile = AppProfile.fromMap(Map<String, dynamic>.from(row));
      await OfflineCacheStore.saveProfile(profile);
      _setProfile(profile);
      _status = AuthStatus.signedIn;
      notifyListeners();
      return null;
    } on AuthException catch (e) {
      return _mapAuthError(e.message);
    } catch (e) {
      return _isNetworkFailure(e)
          ? SignInError.noInternet
          : SignInError.problem;
    }
  }

  /// Changes the signed-in user's own password.
  Future<PasswordChangeError?> changePassword(String newPassword) async {
    try {
      if (_client.auth.currentUser == null) {
        return PasswordChangeError.problem;
      }
      await _client.auth.updateUser(UserAttributes(password: newPassword));
      return null;
    } on AuthException catch (e) {
      final m = e.message.toLowerCase();
      if (m.contains('password') &&
          (m.contains('weak') ||
              m.contains('short') ||
              m.contains('at least') ||
              m.contains('length'))) {
        return PasswordChangeError.weak;
      }
      return _isNetworkFailure(e)
          ? PasswordChangeError.noInternet
          : PasswordChangeError.problem;
    } catch (e) {
      return _isNetworkFailure(e)
          ? PasswordChangeError.noInternet
          : PasswordChangeError.problem;
    }
  }

  SignInError _mapAuthError(String message) {
    final m = message.toLowerCase();
    if (m.contains('invalid login') ||
        m.contains('invalid_credentials') ||
        m.contains('invalid credentials')) {
      return SignInError.wrongDetails;
    }
    if (m.contains('socket') ||
        m.contains('failed host') ||
        m.contains('network') ||
        m.contains('timeout')) {
      return SignInError.noInternet;
    }
    return SignInError.problem;
  }

  bool _isNetworkFailure(Object e) {
    final s = e.toString().toLowerCase();
    return s.contains('sockettception') ||
        s.contains('socketexception') ||
        s.contains('failed host lookup') ||
        s.contains('clientexception') ||
        s.contains('connection refused') ||
        s.contains('network');
  }

  Future<void> signOut() async {
    final userId = _profile?.id ?? _client.auth.currentUser?.id;
    try {
      await _client.auth.signOut();
    } catch (_) {
      // Even if the network call fails, clear local auth state.
    }
    if (userId != null) await OfflineCacheStore.clearUser(userId);
    _setSignedOut();
  }

  void _setProfile(AppProfile? profile) {
    _profile = profile;
    if (!_profileChanges.isClosed) _profileChanges.add(profile);
  }

  void _setSignedOut() {
    _setProfile(null);
    if (_status != AuthStatus.signedOut) {
      _status = AuthStatus.signedOut;
      notifyListeners();
    }
  }

  void _setTurnedOff() {
    _setProfile(null);
    _status = AuthStatus.turnedOff;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _profileChanges.close();
    super.dispose();
  }
}
