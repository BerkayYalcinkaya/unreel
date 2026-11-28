/// Represents a category/tab in the Inspirations page (e.g., "Still With You", "Trends")
class InspirationCategory {
  final String id;
  final String title;
  final int order;
  final bool isActive;

  const InspirationCategory({
    required this.id,
    required this.title,
    required this.order,
    required this.isActive,
  });

  factory InspirationCategory.fromMap(String id, Map<String, dynamic> data) {
    return InspirationCategory(
      id: id,
      title: data['title'] as String? ?? '',
      order: data['order'] as int? ?? 0,
      isActive: data['isActive'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'order': order,
      'isActive': isActive,
    };
  }
}

/// Represents a card within an inspiration category
/// Contains the prompt template and model settings for I2V generation
class InspirationCard {
  final String id;
  final String title;
  final String prompt;
  final String? thumbnailUrl;
  final String? videoUrl;
  final String modelId;
  final int order;
  final bool isActive;
  final String nanobananaPrompt;
  final String grokPrompt;

  /// Default fal.ai model for image-to-video
  static const String defaultModelId = 'xai/grok-imagine-video/image-to-video';

  const InspirationCard({
    required this.id,
    required this.title,
    required this.prompt,
    this.thumbnailUrl,
    this.videoUrl,
    this.modelId = defaultModelId,
    required this.order,
    required this.isActive,
    this.nanobananaPrompt = '',
    this.grokPrompt = '',
  });

  factory InspirationCard.fromMap(String id, Map<String, dynamic> data) {
    return InspirationCard(
      id: id,
      title: data['title'] as String? ?? '',
      prompt: data['prompt'] as String? ?? '',
      thumbnailUrl: data['thumbnailUrl'] as String?,
      // videoUrl: yeni alan adı; eski belgeler previewVideoUrl kullanıyordu
      videoUrl: data['videoUrl'] as String? ?? data['previewVideoUrl'] as String?,
      modelId: data['modelId'] as String? ?? defaultModelId,
      order: data['order'] as int? ?? 0,
      isActive: data['isActive'] as bool? ?? true,
      nanobananaPrompt: data['nanobananaPrompt'] as String? ?? '',
      grokPrompt: data['grokPrompt'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'prompt': prompt,
      'thumbnailUrl': thumbnailUrl,
      'videoUrl': videoUrl,
      'modelId': modelId,
      'order': order,
      'isActive': isActive,
      'nanobananaPrompt': nanobananaPrompt,
      'grokPrompt': grokPrompt,
    };
  }
}
