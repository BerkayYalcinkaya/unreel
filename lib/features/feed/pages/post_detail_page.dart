import 'package:flutter/material.dart';

import '../../../core/widgets/kit.dart';
import '../../../core/models/post_model.dart';
import 'instagram_post_view.dart';

/// Deep-link entry point for a single post.
///
/// Since the caller already provides the full [PostModel], this page
/// immediately redirects to [InstagramPostView] without making any
/// additional network requests.
class PostDetailPage extends StatefulWidget {
  final PostModel post;

  const PostDetailPage({super.key, required this.post});

  @override
  State<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends State<PostDetailPage> {
  @override
  void initState() {
    super.initState();
    _navigate();
  }

  Future<void> _navigate() async {
    await Future.microtask(() {});
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder:
            (context) =>
                InstagramPostView(posts: [widget.post], initialIndex: 0),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.night,
      body: SkeletonBox(radius: 0, color: AppColors.surface1),
    );
  }
}
