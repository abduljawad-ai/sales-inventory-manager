import 'package:supabase_flutter/supabase_flutter.dart';

import '../l10n/gen/app_localizations.dart';

/// Thrown when a screen needs the internet and this device has no saved copy
/// of that data yet.
class OfflineUnavailableException implements Exception {
  const OfflineUnavailableException();

  @override
  String toString() => 'OfflineUnavailableException';
}

bool isNetworkFailure(Object error) {
  final s = error.toString().toLowerCase();
  return s.contains('socketexception') ||
      s.contains('sockettception') ||
      s.contains('failed host lookup') ||
      s.contains('clientexception') ||
      s.contains('connection refused') ||
      s.contains('connection timed out') ||
      s.contains('network is unreachable') ||
      s.contains('xmlhttprequest error');
}

/// Turns an online-only setup action failure into a plain message. Network
/// failures use the same "needs internet" sentence as the offline guard so
/// the user knows the change was not saved.
String setupError(Object error, AppLocalizations l10n) {
  if (isNetworkFailure(error)) return l10n.offlineOnlineOnly;
  return friendlyError(error, l10n);
}

/// Turns a backend/network error into a short plain-English message.
///
/// RPC errors raised by our SQL functions are already written in plain words
/// (plan wording guide), so those messages are shown as they are.
String friendlyError(Object error, AppLocalizations l10n) {
  if (error is OfflineUnavailableException) {
    return l10n.offlineNoSavedData;
  }
  if (isNetworkFailure(error)) {
    return l10n.noInternetTryAgain;
  }
  if (error is PostgrestException) {
    final msg = error.message.trim();
    if (msg.isNotEmpty && !msg.toLowerCase().contains('not allowed')) {
      return msg;
    }
    return l10n.somethingWentWrong;
  }
  if (error is FunctionException) {
    final details = error.details;
    String? msg;
    if (details is Map && details['error'] is String) {
      msg = (details['error'] as String).trim();
    } else if (details is String) {
      msg = details.trim();
    }
    if (msg != null && msg.isNotEmpty) {
      final lower = msg.toLowerCase();
      if (lower.contains('already used')) return l10n.nameAlreadyUsed;
      if (!lower.contains('not allowed') &&
          !lower.contains('function') &&
          !lower.contains('stack') &&
          !lower.contains('exception') &&
          msg.length <= 160) {
        return msg;
      }
    }
    return l10n.somethingWentWrong;
  }
  return l10n.somethingWentWrong;
}
