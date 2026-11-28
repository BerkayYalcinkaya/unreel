class CommentModel {
  final String commentId;
  final String postId;
  final String uid;
  final String text;
  final DateTime createdAt;

  CommentModel({
    required this.commentId,
    required this.postId,
    required this.uid,
    required this.text,
    required this.createdAt,
  });

  factory CommentModel.fromMap(String id, Map<String, dynamic> data) {
    return CommentModel(
      commentId: id,
      postId: data['postId'] as String? ?? '',
      uid: data['uid'] as String? ?? '',
      text: data['text'] as String? ?? '',
      createdAt: data['createdAt'] is int
          ? DateTime.fromMillisecondsSinceEpoch(data['createdAt'] as int)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'postId': postId,
      'uid': uid,
      'text': text,
      'createdAt': createdAt.millisecondsSinceEpoch,
    };
  }
}
