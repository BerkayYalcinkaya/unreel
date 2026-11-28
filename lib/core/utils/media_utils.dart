import '../models/inspiration_model.dart';

bool isVideoUrl(String? url) {
  if (url == null) return false;
  final lower = url.toLowerCase();
  return lower.contains('.mp4') ||
      lower.contains('.mov') ||
      lower.contains('.webm');
}

String? getPreviewVideoUrl(InspirationCard card) {
  if (card.videoUrl != null && card.videoUrl!.isNotEmpty) {
    return card.videoUrl;
  }
  // Eski belgeler videoUrl'yi thumbnailUrl'de saklıyordu
  if (isVideoUrl(card.thumbnailUrl)) {
    return card.thumbnailUrl;
  }
  return null;
}
