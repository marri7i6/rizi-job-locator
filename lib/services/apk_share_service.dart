import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/app_constants.dart';

class ApkShareService {
  ApkShareService._();
  static final ApkShareService instance = ApkShareService._();

  /// Shares an actual APK file with the proper Android MIME type via FileProvider,
  /// or falls back cleanly to a direct HTTPS download link on WhatsApp so
  /// recipients can always download & install without corruption or broken links.
  Future<String> shareApkOnWhatsApp({
    String? localApkPath,
    String? downloadUrl,
  }) async {
    // 1. If a real local APK file is provided, copy to cache dir and share with MIME type
    if (localApkPath != null && localApkPath.trim().isNotEmpty) {
      final src = File(localApkPath.trim());
      if (await src.exists()) {
        final cacheDir = await getTemporaryDirectory();
        final shareDir = Directory(p.join(cacheDir.path, 'apk_share'));
        if (!await shareDir.exists()) {
          await shareDir.create(recursive: true);
        }
        final destPath = p.join(shareDir.path, 'Rizi_Job_Locator.apk');
        await src.copy(destPath);

        final xFile = XFile(
          destPath,
          mimeType: 'application/vnd.android.package-archive',
          name: 'Rizi_Job_Locator.apk',
        );

        await SharePlus.instance.share(
          ShareParams(
            files: [xFile],
            subject: 'Rizi Job Locator APK',
            text:
                'Download and install ${AppConstants.appName} (Strict Kohlu Domicile Jobs, Scholarships & Free Schools).',
          ),
        );
        return 'Opened share sheet with Rizi_Job_Locator.apk';
      }
    }

    // 2. Otherwise share a clean direct HTTPS download link (WhatsApp-friendly)
    final link = (downloadUrl != null && downloadUrl.trim().isNotEmpty)
        ? downloadUrl.trim()
        : AppConstants.defaultApkDownloadUrl;

    final message = '${AppConstants.appName}\n'
        'Strict Kohlu Govt Jobs, Scholarships & Free Schools\n\n'
        'Download APK:\n$link\n\n'
        'Tip: Open the link in Chrome if WhatsApp pauses the download, then tap Install.';

    final waUri = Uri.parse(
      'https://wa.me/?text=${Uri.encodeComponent(message)}',
    );

    try {
      final launched = await launchUrl(
        waUri,
        mode: LaunchMode.externalApplication,
      );
      if (launched) {
        return 'Opened WhatsApp with direct APK download link.';
      }
    } catch (e) {
      debugPrint('WhatsApp launch fallback: $e');
    }

    await SharePlus.instance.share(
      ShareParams(
        text: message,
        subject: 'Download ${AppConstants.appName} APK',
      ),
    );
    return 'Opened share sheet with direct APK download link.';
  }
}
