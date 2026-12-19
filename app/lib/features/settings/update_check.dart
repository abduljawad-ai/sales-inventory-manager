import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/models.dart';
import '../../core/supabase_provider.dart';
import '../../l10n/gen/app_localizations.dart';

bool _launchChecked = false;

/// Compares dotted versions like 1.2.10 > 1.2.9. Missing parts count as 0.
int compareVersions(String a, String b) {
  List<int> parts(String raw) {
    final clean = raw.trim().replaceFirst(RegExp(r'^[vV]'), '');
    final core = clean.split(RegExp(r'[-+]')).first;
    final nums = core
        .split('.')
        .map((p) => int.tryParse(p.trim()) ?? 0)
        .toList();
    while (nums.length < 3) {
      nums.add(0);
    }
    return nums.take(3).toList();
  }

  final pa = parts(a);
  final pb = parts(b);
  for (var i = 0; i < 3; i++) {
    if (pa[i] != pb[i]) return pa[i] > pb[i] ? 1 : -1;
  }
  return 0;
}

/// Picks the download link for the current platform. Never falls back to the
/// other platform's installer (an Android APK must not open on Windows).
@visibleForTesting
String? downloadUrlForPlatform(ShopSettings settings, TargetPlatform platform) {
  final url = switch (platform) {
    TargetPlatform.android => settings.androidUrl,
    TargetPlatform.windows => settings.windowsUrl,
    _ => null,
  };
  if (url == null || url.isEmpty) return null;
  return url;
}

String? _downloadUrl(ShopSettings settings) =>
    downloadUrlForPlatform(settings, defaultTargetPlatform);

/// Checks `shop_settings` for a newer app version and shows the update dialog.
/// `onLaunch` (silent) only speaks up when an update is available.
Future<void> checkForUpdates(
  BuildContext context,
  WidgetRef ref, {
  bool onLaunch = false,
}) async {
  if (onLaunch) {
    if (_launchChecked) return;
    _launchChecked = true;
  }
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  try {
    final info = await PackageInfo.fromPlatform();
    final client = ref.read(supabaseProvider);
    final row = await client
        .from('shop_settings')
        .select('shop_name, default_low_stock, latest_version, min_version, android_url, windows_url')
        .eq('id', 1)
        .maybeSingle();
    if (row == null) {
      if (!onLaunch) messenger?.showSnackBar(SnackBar(content: Text(l10n.updateCheckFailed)));
      return;
    }
    final settings = ShopSettings.fromMap(Map<String, dynamic>.from(row));
    final latest = settings.latestVersion;
    final current = info.version;
    if (latest == null || compareVersions(latest, current) <= 0) {
      if (!onLaunch) messenger?.showSnackBar(SnackBar(content: Text(l10n.updateUpToDate)));
      return;
    }
    final minVersion = settings.minVersion;
    final url = _downloadUrl(settings);
    // Only force an update when this platform actually has a download link,
    // otherwise the user would be stuck on a dialog they cannot complete.
    final force =
        url != null &&
        minVersion != null &&
        compareVersions(current, minVersion) < 0;
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: !force,
      builder: (_) => _UpdateDialog(
        version: latest,
        url: url,
        force: force,
      ),
    );
  } catch (_) {
    if (!onLaunch) messenger?.showSnackBar(SnackBar(content: Text(l10n.updateCheckFailed)));
  }
}

class _UpdateDialog extends StatefulWidget {
  const _UpdateDialog({
    required this.version,
    required this.url,
    required this.force,
  });

  final String version;
  final String? url;
  final bool force;

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  bool _busy = false;

  Future<void> _download() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final raw = widget.url;
    if (raw == null || raw.isEmpty) {
      messenger?.showSnackBar(SnackBar(content: Text(l10n.updateOpenFailed)));
      return;
    }
    setState(() => _busy = true);
    var ok = false;
    try {
      ok = await launchUrl(
        Uri.parse(raw),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      Navigator.of(context).pop();
    } else {
      messenger?.showSnackBar(SnackBar(content: Text(l10n.updateOpenFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopScope(
      canPop: !widget.force,
      child: AlertDialog(
        title: Text(l10n.updateAvailableTitle),
        content: Text(
          widget.force
              ? l10n.updateForceBody
              : l10n.updateAvailableBody(widget.version),
        ),
        actions: [
          if (!widget.force)
            TextButton(
              onPressed: _busy ? null : () => Navigator.of(context).pop(),
              child: Text(l10n.updateLater),
            ),
          FilledButton(
            onPressed: _busy ? null : _download,
            child: Text(
              _busy ? l10n.loading : l10n.updateDownloadButton,
            ),
          ),
        ],
      ),
    );
  }
}
