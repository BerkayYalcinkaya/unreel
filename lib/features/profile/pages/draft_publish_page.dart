import 'dart:async';

import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';

import '../../../core/config/feature_flags.dart';
import '../../../core/models/post_model.dart';
import '../../../core/services/video_download_service.dart';
import '../../../core/utils/keyboard_utils.dart';
import '../../../core/widgets/kit.dart';
import '../../feed/data/feed_video_orchestrator.dart';
import '../../feed/pages/instagram_post_view.dart';
import '../../feed/widgets/share_sheet.dart';
import '../widgets/profile_grid.dart';

/// Release details for an Unreleased reel: caption, hashtags, who can see
/// it. Shown as a kit BottomSheet via [DraftPublishPage.show].
class DraftPublishPage extends StatefulWidget {
  final PostModel post;
  final FeedVideoOrchestrator orchestrator;
  final Future<void> Function({
    required String postId,
    String? description,
    List<String>? hashtags,
  }) onPublish;

  const DraftPublishPage({
    super.key,
    required this.post,
    required this.orchestrator,
    required this.onPublish,
  });

  /// Opens the Release sheet.
  static Future<void> show(
    BuildContext context, {
    required PostModel post,
    required FeedVideoOrchestrator orchestrator,
    required Future<void> Function({
      required String postId,
      String? description,
      List<String>? hashtags,
    }) onPublish,
  }) {
    return showUnreelSheet<void>(
      context: context,
      builder: (_) => DraftPublishPage(
        post: post,
        orchestrator: orchestrator,
        onPublish: onPublish,
      ),
    );
  }

  @override
  State<DraftPublishPage> createState() => _DraftPublishPageState();
}

class _DraftPublishPageState extends State<DraftPublishPage> {
  static final RegExp _hashtag = RegExp(r'#(\w+)');
  static final RegExp _trailingTags = RegExp(r'(\s*#\w+)+\s*$');

  late final TextEditingController _descriptionController;
  late final TextEditingController _hashtagController;
  bool _isPublishing = false;

  @override
  void initState() {
    super.initState();
    final description = widget.post.description ?? '';
    _descriptionController = TextEditingController(
      text: description.replaceAll(_trailingTags, '').trim(),
    );
    _hashtagController = TextEditingController(
      text: widget.post.hashtags.isNotEmpty
          ? widget.post.hashtags.map((h) => '#$h').join(' ')
          : '',
    );
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _hashtagController.dispose();
    super.dispose();
  }

  List<String> _parseHashtags(String text) {
    return _hashtag
        .allMatches(text.toLowerCase())
        .map((m) => m.group(1)!)
        .toSet()
        .toList();
  }

  /// Caption plus any hashtags not already in it. Hashtags are read from the
  /// caption when the reel is released, so they travel together.
  String _composeDescription() {
    final caption = _descriptionController.text.trim();
    final inCaption = _parseHashtags(caption).toSet();
    final extra = _parseHashtags(_hashtagController.text)
        .where((tag) => !inCaption.contains(tag))
        .map((tag) => '#$tag')
        .join(' ');
    return [caption, extra].where((s) => s.isNotEmpty).join(' ');
  }

  Future<void> _handlePublish() async {
    if (_isPublishing) return;
    setState(() => _isPublishing = true);
    dismissKeyboard(context);

    await widget.onPublish(
      postId: widget.post.postId,
      description: _composeDescription(),
      hashtags: _parseHashtags(_hashtagController.text),
    );

    if (mounted) setState(() => _isPublishing = false);
  }

  void _openVideoPreview() {
    if (FeatureFlags.kProfileExpandVideoV2Enabled) {
      unawaited(
        widget.orchestrator.prime(posts: [widget.post], currentIndex: 0),
      );
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => InstagramPostView(
          posts: [widget.post],
          initialIndex: 0,
          orchestrator: FeatureFlags.kProfileExpandVideoV2Enabled
              ? widget.orchestrator
              : null,
          showDownload: true,
        ),
      ),
    );
  }

  Future<void> _saveToPhotos() async {
    final videoUrl = widget.post.videoUrl ?? '';
    if (videoUrl.isEmpty) return;
    await VideoDownloadService.saveToGallery(context, videoUrl);
  }

  Widget _buildThumbnail() {
    return GestureDetector(
      onTap: _openVideoPreview,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.thumb),
        child: SizedBox(
          width: 92,
          height: 164,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ReelThumbnail(post: widget.post),
              Center(
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: AppColors.scrim,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    PhosphorIconsFill.play,
                    color: AppColors.onVideo,
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration(String hint, {Widget? prefixIcon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: AppText.body.copyWith(color: AppColors.text2),
      prefixIcon: prefixIcon,
      filled: true,
      fillColor: AppColors.surface3,
      counterStyle: AppText.micro.copyWith(color: AppColors.text2),
      contentPadding: const EdgeInsets.all(AppSpace.s3),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.field),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.field),
        borderSide: const BorderSide(color: AppColors.apricot, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return UnreelSheet(
      title: 'Release this reel',
      scrollable: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildThumbnail(),
              const SizedBox(width: AppSpace.s3),
              Expanded(
                child: SizedBox(
                  height: 164,
                  child: TextField(
                    controller: _descriptionController,
                    maxLines: null,
                    expands: true,
                    maxLength: 200,
                    textAlignVertical: TextAlignVertical.top,
                    onTapOutside: (_) => dismissKeyboard(context),
                    style: AppText.body,
                    cursorColor: AppColors.apricot,
                    decoration: _fieldDecoration('Say something about it…'),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s3),
          TextField(
            controller: _hashtagController,
            maxLines: 1,
            style: AppText.body,
            cursorColor: AppColors.apricot,
            textInputAction: TextInputAction.done,
            onTapOutside: (_) => dismissKeyboard(context),
            onSubmitted: (_) => dismissKeyboard(context),
            decoration: _fieldDecoration(
              '#night #lanterns',
              prefixIcon: const Icon(
                PhosphorIconsRegular.hash,
                color: AppColors.text2,
                size: 20,
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s3),
          // TODO(data): reels are public only for now (backend contract);
          // add a visibility picker here when the backend supports more.
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.s3,
              vertical: 14,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface3,
              borderRadius: BorderRadius.circular(AppRadius.field),
            ),
            child: Row(
              children: [
                const Icon(
                  PhosphorIconsRegular.globe,
                  size: 20,
                  color: AppColors.text2,
                ),
                const SizedBox(width: AppSpace.s3),
                Expanded(
                  child: const Text('Who can see it', style: AppText.label),
                ),
                Text(
                  'Everyone',
                  style: AppText.caption.copyWith(color: AppColors.text2),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.s3),
          UnreelButton.secondary(
            label: 'Save to photos',
            icon: PhosphorIconsRegular.downloadSimple,
            size: UnreelButtonSize.compact,
            inSheet: true,
            onPressed: _saveToPhotos,
          ),
          const SizedBox(height: AppSpace.s4),
          ShareTargetRow(
            content:
                () => ShareContent.reel(
                  widget.post,
                  caption: _composeDescription(),
                ),
          ),
          const SizedBox(height: AppSpace.s6),
          UnreelButton.primary(
            label: 'Release',
            loading: _isPublishing,
            onPressed: _handlePublish,
          ),
        ],
      ),
    );
  }
}
