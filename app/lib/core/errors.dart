import 'package:supabase_flutter/supabase_flutter.dart';

import '../l10n/gen/app_localizations.dart';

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

/// Turns a backend/network error into a short plain-English message.
///
/// RPC errors raised by our SQL functions are already written in plain words
/// (plan wording guide), so those messages are shown as they are.
String friendlyError(Object error, AppLocalizations l10n) {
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
