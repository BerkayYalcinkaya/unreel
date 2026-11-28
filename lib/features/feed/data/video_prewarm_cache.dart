import 'package:video_player/video_player.dart';

class VideoPrewarmCache {
  static final VideoPrewarmCache _instance = VideoPrewarmCache._internal();
  factory VideoPrewarmCache() => _instance;
  VideoPrewarmCache._internal();

  final Map<String, VideoPlayerController> _controllers = {};

  void put(String url, VideoPlayerController controller) {
    _controllers[url] = controller;
  }

  VideoPlayerController? take(String url) {
    return _controllers.remove(url);
  }

  void clear() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    _controllers.clear();
  }
}
