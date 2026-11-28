/// In Genso this resolved Firebase Storage paths to download URLs. With the
/// mock backend every post already carries a playable source, so the storage
/// path is returned as-is.
class VideoUrlCache {
  static final VideoUrlCache _instance = VideoUrlCache._internal();
  factory VideoUrlCache() => _instance;
  VideoUrlCache._internal();

  Future<String> getDownloadUrl(String storagePath) async => storagePath;

  Future<void> preloadUrls(List<String> storagePaths) async {}

  void clearExpired() {}

  void clear() {}
}
