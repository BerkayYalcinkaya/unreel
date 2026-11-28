enum NotificationType {
  like,
  comment,
  generationComplete,
  follow,
  liveStarted,
}

class NotificationModel {
  final String id;
  final NotificationType type;
  final String actorUid;
  final String? actorUsername;
  final String? actorPhotoURL;
  final DateTime createdAt;
  final String? postId;
  final String? postThumbnailUrl;
  final String? commentText;
  final DateTime? readAt;

  const NotificationModel({
    required this.id,
    required this.type,
    required this.actorUid,
    this.actorUsername,
    this.actorPhotoURL,
    required this.createdAt,
    this.postId,
    this.postThumbnailUrl,
    this.commentText,
    this.readAt,
  });

  factory NotificationModel.fromMap(String id, Map<String, dynamic> data) {
    DateTime? d(dynamic v) =>
        v is int ? DateTime.fromMillisecondsSinceEpoch(v) : null;
    return NotificationModel(
      id: id,
      type: NotificationType.values.firstWhere(
        (t) => t.name == data['type'],
        orElse: () => NotificationType.like,
      ),
      actorUid: data['actorUid'] as String? ?? '',
      actorUsername: data['actorUsername'] as String?,
      actorPhotoURL: data['actorPhotoURL'] as String?,
      createdAt: d(data['createdAt']) ?? DateTime.now(),
      postId: data['postId'] as String?,
      postThumbnailUrl: data['postThumbnailUrl'] as String?,
      commentText: data['commentText'] as String?,
      readAt: d(data['readAt']),
    );
  }

  Map<String, dynamic> toMap() => {
        'type': type.name,
        'actorUid': actorUid,
        if (actorUsername != null) 'actorUsername': actorUsername,
        if (actorPhotoURL != null) 'actorPhotoURL': actorPhotoURL,
        'createdAt': createdAt.millisecondsSinceEpoch,
        if (postId != null) 'postId': postId,
        if (postThumbnailUrl != null) 'postThumbnailUrl': postThumbnailUrl,
        if (commentText != null) 'commentText': commentText,
        if (readAt != null) 'readAt': readAt!.millisecondsSinceEpoch,
      };

  bool get isUnread => readAt == null;

  /// For [NotificationType.liveStarted] the live id is kept in [postId].
  String? get liveId =>
      type == NotificationType.liveStarted ? postId : null;

  String get message {
    switch (type) {
      case NotificationType.like:
        return 'liked your video';
      case NotificationType.comment:
        return commentText != null && commentText!.isNotEmpty
            ? 'commented: $commentText'
            : 'commented on your video';
      case NotificationType.generationComplete:
        return 'Your video is ready! Tap to view in drafts.';
      case NotificationType.follow:
        return 'started following you';
      case NotificationType.liveStarted:
        return 'started an endless live 🔴';
    }
  }

  NotificationModel copyWith({
    String? id,
    NotificationType? type,
    String? actorUid,
    String? actorUsername,
    String? actorPhotoURL,
    DateTime? createdAt,
    String? postId,
    String? postThumbnailUrl,
    String? commentText,
    DateTime? readAt,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      type: type ?? this.type,
      actorUid: actorUid ?? this.actorUid,
      actorUsername: actorUsername ?? this.actorUsername,
      actorPhotoURL: actorPhotoURL ?? this.actorPhotoURL,
      createdAt: createdAt ?? this.createdAt,
      postId: postId ?? this.postId,
      postThumbnailUrl: postThumbnailUrl ?? this.postThumbnailUrl,
      commentText: commentText ?? this.commentText,
      readAt: readAt,
    );
  }
}
