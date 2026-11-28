import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:share_plus/share_plus.dart';

import '../utils/media_source.dart';

class VideoDownloadService {
  /// Copies the video (asset, file or URL) to a temp file and returns the path.
  static Future<String> _downloadToTemp(String url) => materializeToTempFile(url);

  /// Downloads the video and shares it as a file via the system share sheet.
  static Future<void> shareAsFile(
    BuildContext context,
    String videoUrl, {
    String? text,
  }) async {
    final snackBar = ScaffoldMessenger.of(context);
    try {
      snackBar.showSnackBar(
        const SnackBar(content: Text('Preparing video...'), duration: Duration(seconds: 30)),
      );
      final filePath = await _downloadToTemp(videoUrl);
      snackBar.hideCurrentSnackBar();
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(filePath, mimeType: 'video/mp4')],
          text: text,
        ),
      );
    } catch (_) {
      snackBar.hideCurrentSnackBar();
      snackBar.showSnackBar(
        const SnackBar(content: Text('Failed to prepare video for sharing.')),
      );
    }
  }

  /// Downloads the video and saves it to the device gallery.
  static Future<void> saveToGallery(BuildContext context, String videoUrl) async {
    final snackBar = ScaffoldMessenger.of(context);
    try {
      final hasAccess = await Gal.hasAccess(toAlbum: false);
      if (!hasAccess) {
        final granted = await Gal.requestAccess(toAlbum: false);
        if (!granted) {
          snackBar.showSnackBar(
            const SnackBar(content: Text('Photo library access denied.')),
          );
          return;
        }
      }
      snackBar.showSnackBar(
        const SnackBar(content: Text('Downloading...'), duration: Duration(seconds: 30)),
      );
      final filePath = await _downloadToTemp(videoUrl);
      await Gal.putVideo(filePath);
      snackBar.hideCurrentSnackBar();
      snackBar.showSnackBar(
        const SnackBar(content: Text('Video saved to gallery.')),
      );
    } catch (_) {
      snackBar.hideCurrentSnackBar();
      snackBar.showSnackBar(
        const SnackBar(content: Text('Failed to save video.')),
      );
    }
  }
}
