import 'dart:async';

import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';

import '../../../core/config/app_constants.dart';
import '../../../core/models/live_stream_model.dart';
import '../../../core/models/user_model.dart';
import '../../../core/widgets/kit.dart';
import '../../create/pages/create_page.dart';
import '../../feed/widgets/feed_overlay.dart';
import '../../feed/widgets/share_sheet.dart';
import '../../profile/data/user_repository.dart';
import '../../profile/pages/profile_page.dart';
import '../data/live_repository.dart';
import '../pages/live_stream_page.dart';
import 'live_widgets.dart';

/// A running live stream inside the vertical feed. Plays a muted preview
/// while it is the visible page; tap to join. Same rail and caption
/// layout as a reel.
class LiveFeedItem extends StatefulWidget {
  final String liveId;
  final bool isActive;

  const LiveFeedItem({super.key, required this.liveId, required this.isActive});

  @override
  State<LiveFeedItem> createState() => _LiveFeedItemState();
}

class _LiveFeedItemState extends State<LiveFeedItem> {
  final _repo = LiveRepository();
  StreamSubscription<LiveStreamModel?>? _sub;
  Timer? _clock;
  LiveStreamModel? _live;
  UserModel? _host;
  DateTime _now = DateTime.now();

  /// Another screen (the live itself or the host's profile) is on top.
  bool _covered = false;

  @override
  void initState() {
    super.initState();
    _live = _repo.getLive(widget.liveId);
    _loadHost();
    _sub = _repo.streamLive(widget.liveId).listen((l) {
      if (!mounted) return;
      final hadHost = _live?.hostUid;
      setState(() => _live = l);
      if (_host == null || hadHost != l?.hostUid) _loadHost();
    });
    // Half-second ticks so the cut to the next clip lands on the slot edge.
    _clock = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (mounted && widget.isActive) setState(() => _now = DateTime.now());
    });
  }

  Future<void> _loadHost() async {
    final hostUid = _live?.hostUid;
    if (hostUid == null) return;
    final u = await UserRepository().getUserDocument(hostUid);
    if (mounted) setState(() => _host = u);
  }

  @override
  void dispose() {
    _sub?.cancel();
    _clock?.cancel();
    super.dispose();
  }

  Future<void> _cover(Route<void> route) async {
    setState(() => _covered = true);
    await Navigator.of(context).push(route);
    if (mounted) setState(() => _covered = false);
  }

  Future<void> _join() => _cover(
    MaterialPageRoute(builder: (_) => LiveStreamPage(liveId: widget.liveId)),
  );

  Future<void> _openHost(String uid) =>
      _cover(MaterialPageRoute(builder: (_) => ProfilePage(userId: uid)));

  @override
  Widget build(BuildContext context) {
    final live = _live;
    if (live == null) {
      return const SkeletonBox(radius: 0, color: AppColors.surface1);
    }
    final now = widget.isActive ? DateTime.now() : _now;
    final clip = live.clipAt(now);
    final isLive = live.isLiveAt(now);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final handle = _host?.username ?? '';

    return GestureDetector(
      onTap: isLive ? _join : null,
      child: Stack(
        fit: StackFit.expand,
        children: [
          LiveClipPlayer(
            videoUrl: clip?.videoUrl,
            thumbnailUrl: clip?.thumbnailUrl,
            nextVideoUrl:
                widget.isActive
                    ? live
                        .clipAt(
                          now.add(
                            const Duration(
                              seconds: AppConstants.liveClipSeconds,
                            ),
                          ),
                        )
                        ?.videoUrl
                    : null,
            playing: widget.isActive && !_covered && isLive,
            muted: true,
          ),
          const FeedBottomScrim(),
          const FeedRailScrim(),
          FeedBottomOverlay(
            bottom: bottomInset + 20,
            rail: [
              RailCreatorAvatar(
                uid: live.hostUid,
                photoUrl: _host?.photoURL,
                name: handle.isEmpty ? null : handle,
                onTap: () => _openHost(live.hostUid),
              ),
              RailAction(
                icon: PhosphorIconsFill.eye,
                label: formatViewerCount(live.viewerCount),
                semanticLabel: 'Watching',
                onTap: isLive ? _join : null,
              ),
              RailAction(
                icon: PhosphorIconsFill.timer,
                label: formatLiveDuration(live.remainingAt(now)),
                semanticLabel: 'Time left',
                onTap: isLive ? _join : null,
              ),
              RailAction(
                icon: PhosphorIconsFill.shareFat,
                label: 'Share',
                semanticLabel: 'Share',
                onTap: () => showLiveShareSheet(context, handle),
              ),
              if (clip != null && clip.prompt.trim().isNotEmpty)
                RailUnreelThis(
                  onTap:
                      () => _cover(
                        MaterialPageRoute(
                          builder:
                              (_) => CreatePage(initialPrompt: clip.prompt),
                        ),
                      ),
                ),
            ],
            caption: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const LiveBadge(),
                    const SizedBox(width: AppSpace.s2),
                    Flexible(
                      child: Text(
                        live.model.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption.copyWith(
                          color: AppColors.onVideo,
                          shadows: AppText.videoTextShadow,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (handle.isNotEmpty)
                  Text(
                    '@$handle is live',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.buttonLabel.copyWith(
                      color: AppColors.onVideo,
                      shadows: AppText.videoTextShadow,
                    ),
                  ),
                if (clip != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    clip.prompt,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body.copyWith(
                      color: AppColors.onVideo,
                      shadows: AppText.videoTextShadow,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpace.s3),
                isLive
                    ? UnreelChip(
                      label: 'Join live',
                      icon: PhosphorIconsRegular.broadcast,
                      variant: UnreelChipVariant.accent,
                      onTap: _join,
                    )
                    : const UnreelChip(label: 'Live ended'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
