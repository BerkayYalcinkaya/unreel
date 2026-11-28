import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

/// Media in Unreel can come from three places while the backend is mocked:
///   - `asset:assets/...`  → bundled asset (mock content)
///   - `/var/.../file.jpg` → local file (photos the user picked)
///   - `https://...`       → network (real backend later)
const String kAssetPrefix = 'asset:';

bool isAssetSource(String src) => src.startsWith(kAssetPrefix);
bool isNetworkSource(String src) =>
    src.startsWith('http://') || src.startsWith('https://');
bool isFileSource(String src) => !isAssetSource(src) && !isNetworkSource(src);

String assetSource(String assetPath) => '$kAssetPrefix$assetPath';

VideoPlayerController videoControllerFor(String src) {
  if (isAssetSource(src)) {
    return VideoPlayerController.asset(src.substring(kAssetPrefix.length));
  }
  if (isNetworkSource(src)) {
    return VideoPlayerController.networkUrl(
      Uri.parse(src),
      httpHeaders: const {'Connection': 'keep-alive'},
    );
  }
  return VideoPlayerController.file(File(src));
}

/// Copies any media source into a temp file (for share sheet / gallery).
Future<String> materializeToTempFile(String src, {String ext = 'mp4'}) async {
  final dir = await getTemporaryDirectory();
  final path = '${dir.path}/unreel_${DateTime.now().millisecondsSinceEpoch}.$ext';
  if (isAssetSource(src)) {
    final data = await rootBundle.load(src.substring(kAssetPrefix.length));
    await File(path).writeAsBytes(data.buffer.asUint8List());
  } else if (isNetworkSource(src)) {
    final response = await http.get(Uri.parse(src));
    if (response.statusCode != 200) {
      throw Exception('Failed to download: ${response.statusCode}');
    }
    await File(path).writeAsBytes(response.bodyBytes);
  } else {
    await File(src).copy(path);
  }
  return path;
}

ImageProvider mediaImageProvider(String src) {
  if (isAssetSource(src)) return AssetImage(src.substring(kAssetPrefix.length));
  if (isNetworkSource(src)) return CachedNetworkImageProvider(src);
  return FileImage(File(src));
}

/// Drop-in replacement for `CachedNetworkImage` that also understands asset
/// and file sources.
class MediaImage extends StatelessWidget {
  final String imageUrl;
  final BoxFit? fit;
  final double? width;
  final double? height;
  final Alignment alignment;
  final Widget Function(BuildContext context, String url)? placeholder;
  final Widget Function(BuildContext context, String url, Object error)?
      errorWidget;

  // Accepted for API compatibility with CachedNetworkImage; ignored.
  final int? memCacheWidth;
  final int? memCacheHeight;
  final Duration? fadeInDuration;
  final Duration? fadeOutDuration;

  const MediaImage({
    super.key,
    required this.imageUrl,
    this.fit,
    this.width,
    this.height,
    this.alignment = Alignment.center,
    this.placeholder,
    this.errorWidget,
    this.memCacheWidth,
    this.memCacheHeight,
    this.fadeInDuration,
    this.fadeOutDuration,
  });

  @override
  Widget build(BuildContext context) {
    if (isNetworkSource(imageUrl)) {
      return CachedNetworkImage(
        imageUrl: imageUrl,
        fit: fit,
        width: width,
        height: height,
        alignment: alignment,
        placeholder: placeholder,
        errorWidget: errorWidget,
      );
    }
    return Image(
      image: mediaImageProvider(imageUrl),
      fit: fit,
      width: width,
      height: height,
      alignment: alignment,
      gaplessPlayback: true,
      frameBuilder: (context, child, frame, wasSync) {
        if (wasSync || frame != null || placeholder == null) return child;
        return placeholder!(context, imageUrl);
      },
      errorBuilder: (context, error, _) =>
          errorWidget?.call(context, imageUrl, error) ??
          const SizedBox.shrink(),
    );
  }
}
