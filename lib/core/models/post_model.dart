enum PostStatus {
  generating,
  ready,
  error;

  String get storageValue => switch (this) {
        PostStatus.generating => 'generating',
        PostStatus.ready => 'ready',
        PostStatus.error => 'error',
      };

  static PostStatus fromStorage(String? value) => switch (value) {
        'ready' => PostStatus.ready,
        'error' => PostStatus.error,
        _ => PostStatus.generating,
      };
}

DateTime? _date(dynamic v) =>
    v is int ? DateTime.fromMillisecondsSinceEpoch(v) : null;

class PostModel {
  final String postId;
  final String uid;
  final String? prompt;
  final String? description;
  final String? modelId;
  final String storagePath;

  /// Playable source. `asset:` prefix → bundled asset, otherwise a file path
  /// or URL (see core/utils/media_source.dart).
  final String? videoUrl;
  final String? thumbnailUrl;
  final PostStatus status;
  final bool isPublished;
  final DateTime? publishedAt;
  final DateTime? createdAt;
  final int likesCount;
  final int commentsCount;
  final String visibility; // 'public' | 'followers' | 'private'
  final List<String> hashtags;
  final String? falRequestId;
  final DateTime? generationStartedAt;
  final String? errorMessage;
  final int viewCount;

  PostModel({
    required this.postId,
    required this.uid,
    this.prompt,
    this.description,
    this.modelId,
    this.storagePath = '',
    this.videoUrl,
    this.thumbnailUrl,
    required this.status,
    this.isPublished = true,
    this.publishedAt,
    this.createdAt,
    this.likesCount = 0,
    this.commentsCount = 0,
    this.visibility = 'public',
    this.hashtags = const [],
    this.falRequestId,
    this.generationStartedAt,
    this.errorMessage,
    this.viewCount = 0,
  });

  factory PostModel.fromMap(String id, Map<String, dynamic> data) {
    return PostModel(
      postId: id,
      uid: data['uid'] as String? ?? '',
      prompt: data['prompt'] as String?,
      description: data['description'] as String?,
      modelId: data['modelId'] as String?,
      storagePath: data['storagePath'] as String? ?? '',
      videoUrl: data['videoUrl'] as String?,
      thumbnailUrl: data['thumbnailUrl'] as String?,
      status: PostStatus.fromStorage(data['status'] as String?),
      isPublished: data['isPublished'] as bool? ?? true,
      publishedAt: _date(data['publishedAt']),
      createdAt: _date(data['createdAt']),
      likesCount: data['likesCount'] as int? ?? 0,
      commentsCount: data['commentsCount'] as int? ?? 0,
      visibility: data['visibility'] as String? ?? 'public',
      hashtags: (data['hashtags'] as List<dynamic>?)?.cast<String>() ?? [],
      falRequestId: data['falRequestId'] as String?,
      generationStartedAt: _date(data['generationStartedAt']),
      errorMessage: data['errorMessage'] as String?,
      viewCount: data['viewCount'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      if (prompt != null) 'prompt': prompt,
      if (description != null) 'description': description,
      if (modelId != null) 'modelId': modelId,
      'storagePath': storagePath,
      if (videoUrl != null) 'videoUrl': videoUrl,
      if (thumbnailUrl != null) 'thumbnailUrl': thumbnailUrl,
      'status': status.storageValue,
      'isPublished': isPublished,
      if (publishedAt != null) 'publishedAt': publishedAt!.millisecondsSinceEpoch,
      if (createdAt != null) 'createdAt': createdAt!.millisecondsSinceEpoch,
      'likesCount': likesCount,
      'commentsCount': commentsCount,
      'visibility': visibility,
      'hashtags': hashtags,
      if (falRequestId != null) 'falRequestId': falRequestId,
      if (generationStartedAt != null)
        'generationStartedAt': generationStartedAt!.millisecondsSinceEpoch,
      if (errorMessage != null) 'errorMessage': errorMessage,
      'viewCount': viewCount,
    };
  }

  PostModel copyWith({
    String? description,
    String? videoUrl,
    String? thumbnailUrl,
    PostStatus? status,
    bool? isPublished,
    DateTime? publishedAt,
    int? likesCount,
    int? commentsCount,
    String? visibility,
    List<String>? hashtags,
    String? errorMessage,
    int? viewCount,
  }) {
    return PostModel(
      postId: postId,
      uid: uid,
      prompt: prompt,
      description: description ?? this.description,
      modelId: modelId,
      storagePath: storagePath,
      videoUrl: videoUrl ?? this.videoUrl,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      status: status ?? this.status,
      isPublished: isPublished ?? this.isPublished,
      publishedAt: publishedAt ?? this.publishedAt,
      createdAt: createdAt,
      likesCount: likesCount ?? this.likesCount,
      commentsCount: commentsCount ?? this.commentsCount,
      visibility: visibility ?? this.visibility,
      hashtags: hashtags ?? this.hashtags,
      falRequestId: falRequestId,
      generationStartedAt: generationStartedAt,
      errorMessage: errorMessage ?? this.errorMessage,
      viewCount: viewCount ?? this.viewCount,
    );
  }

  bool get hasVideoSource {
    if (videoUrl != null && videoUrl!.isNotEmpty) return true;
    return storagePath.isNotEmpty;
  }

  bool get isReadyForPlayback => status == PostStatus.ready && hasVideoSource;

  static List<String> extractHashtags(String text) {
    final regex = RegExp(r'#(\w+)');
    return regex
        .allMatches(text.toLowerCase())
        .map((m) => m.group(1)!)
        .toSet()
        .toList();
  }

  bool isVisibleTo(String? viewerUid, List<String> viewerFollowing) {
    if (visibility == 'public') return true;
    if (viewerUid == uid) return true;
    if (visibility == 'followers' && viewerFollowing.contains(uid)) return true;
    return false;
  }
}
