import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';

import '../../../core/config/app_constants.dart';
import '../../../core/backend/app_auth.dart';
import '../../../core/models/live_stream_model.dart';
import '../../../core/models/user_model.dart';
import '../../../core/widgets/kit.dart';
import '../../create/providers/coin_provider.dart';
import '../../create/widgets/coin_gate.dart';
import '../../profile/data/user_repository.dart';
import '../data/live_repository.dart';
import '../widgets/live_widgets.dart';

/// Plain text for an error thrown by the live callables.
String liveErrorText(Object e) {
  var s = e.toString();
  s = s.replaceFirst(RegExp(r'^\w*Exception:\s*'), '');
  s = s.replaceFirst(RegExp(r'^\[[^\]]*\]\s*'), '');
  return s.trim().isEmpty ? 'Try again in a moment.' : s.trim();
}

/// Full-screen vertical live: current clip, countdown, prompt queue, chat
/// and the paid prompt box.
class LiveStreamPage extends ConsumerStatefulWidget {
  final String liveId;
  const LiveStreamPage({super.key, required this.liveId});

  @override
  ConsumerState<LiveStreamPage> createState() => _LiveStreamPageState();
}

class _LiveStreamPageState extends ConsumerState<LiveStreamPage>
    with SingleTickerProviderStateMixin {
  final _repo = LiveRepository();
  final _users = UserRepository();
  final _commentController = TextEditingController();
  final _focusNode = FocusNode();
  final Map<String, UserModel?> _userCache = {};

  StreamSubscription<LiveStreamModel?>? _sub;
  Timer? _clock;
  LiveStreamModel? _live;
  bool _resolved = false;
  DateTime _now = DateTime.now();
  DateTime? _lastEndsAt;
  bool _sending = false;

  /// Paid actions must be explicit, so the box starts in free chat mode.
  LiveCommentKind _mode = LiveCommentKind.chat;

  /// Watch mode: a tap on the video hides the prompt card, chat and the
  /// input so the clip fills the screen; another tap brings them back.
  bool _immersive = false;

  void _onBackgroundTap() {
    if (_focusNode.hasFocus) {
      _focusNode.unfocus();
      return;
    }
    setState(() => _immersive = !_immersive);
  }

  late final AnimationController _bump = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    _live = _repo.getLive(widget.liveId);
    _resolved = _live != null;
    _lastEndsAt = _live?.endsAt;
    _sub = _repo.streamLive(widget.liveId).listen(_onLive);
    _clock = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
    _commentController.addListener(() => setState(() {}));
    // Viewer presence drives viewerCount (server trigger).
    _repo.joinLive(widget.liveId);
  }

  void _onLive(LiveStreamModel? live) {
    if (!mounted) return;
    final prev = _lastEndsAt;
    if (live != null && prev != null && live.endsAt.isAfter(prev)) {
      _bump.forward(from: 0);
    }
    _lastEndsAt = live?.endsAt;
    _resolved = true;
    for (final c in live?.comments ?? const <LiveComment>[]) {
      _loadUser(c.uid);
    }
    if (live != null) _loadUser(live.hostUid);
    setState(() => _live = live);
  }

  void _loadUser(String uid) {
    if (_userCache.containsKey(uid)) return;
    _userCache[uid] = null;
    _users.getUserDocument(uid).then((u) {
      if (mounted) setState(() => _userCache[uid] = u);
    });
  }

  @override
  void dispose() {
    _repo.leaveLive(widget.liveId);
    _sub?.cancel();
    _clock?.cancel();
    _bump.dispose();
    _commentController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final live = _live;
    final text = _commentController.text.trim();
    if (live == null || text.isEmpty || _sending) return;

    if (_mode == LiveCommentKind.chat) {
      setState(() => _sending = true);
      try {
        await _repo.addChat(live.liveId, text);
        _commentController.clear();
      } catch (e) {
        _toastError("That didn't send.", e);
      } finally {
        if (mounted) setState(() => _sending = false);
      }
      return;
    }

    final cost = live.model.coinsPerClip;
    final balance = ref.read(coinBalanceProvider).valueOrNull ?? 0;
    if (balance < cost) {
      _focusNode.unfocus();
      await handleShortOnCoins(
        context,
        isPlus: ref.read(isProProvider),
        cost: cost,
        balance: balance,
      );
      return;
    }
    if (!await ensureLiveAiConsent(context)) return;
    setState(() => _sending = true);
    try {
      await _repo.addPrompt(live.liveId, text);
      _commentController.clear();
      // Back to free chat after a paid prompt.
      if (mounted) setState(() => _mode = LiveCommentKind.chat);
    } catch (e) {
      _toastError("That prompt didn't go through.", e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _toastError(String message, Object e) {
    if (!mounted) return;
    showToast(
      context,
      message,
      detail: liveErrorText(e),
      tone: ToastTone.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final live = _live;
    if (live == null && !_resolved) {
      // First snapshot still loading.
      return const Scaffold(
        backgroundColor: AppColors.night,
        body: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.apricot,
            ),
          ),
        ),
      );
    }
    if (live == null) {
      return Scaffold(
        backgroundColor: AppColors.night,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  "This live isn't available.",
                  textAlign: TextAlign.center,
                  style: AppText.title,
                ),
                const SizedBox(height: AppSpace.s2),
                Text(
                  'It may have ended already.',
                  textAlign: TextAlign.center,
                  style: AppText.body.copyWith(color: AppColors.text2),
                ),
                const SizedBox(height: AppSpace.s6),
                UnreelButton.secondary(
                  label: 'Close',
                  expand: false,
                  size: UnreelButtonSize.compact,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final isLive = live.isLiveAt(_now);
    final clip = live.clipAt(_now);
    final upcoming = live.upcomingAt(_now);
    final remaining = live.remainingAt(_now);
    final host = _userCache[live.hostUid];
    final isHost = live.hostUid == AppAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: AppColors.night,
      resizeToAvoidBottomInset: true,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _onBackgroundTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            LiveClipPlayer(
              videoUrl: clip?.videoUrl,
              thumbnailUrl: clip?.thumbnailUrl,
              // Preload the next slot's clip for a seamless cut.
              nextVideoUrl:
                  live
                      .clipAt(
                        _now.add(
                          const Duration(seconds: AppConstants.liveClipSeconds),
                        ),
                      )
                      ?.videoUrl,
              playing: isLive,
              muted: !live.model.hasAudio,
            ),
            // Readability scrims.
            const _Scrims(),
            SafeArea(
              child: Column(
                children: [
                  _topBar(live, host, isHost),
                  const SizedBox(height: AppSpace.s2),
                  _timerRow(live, remaining, isLive),
                  if (isLive) ...[
                    // Shrinks with the keyboard; chat gives up space first.
                    Expanded(
                      child: IgnorePointer(
                        ignoring: _immersive,
                        child: AnimatedOpacity(
                          opacity: _immersive ? 0 : 1,
                          duration: AppDuration.micro,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              _promptCard(clip, upcoming),
                              const SizedBox(height: 6),
                              Flexible(child: _chat(live)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: AppDuration.micro,
                      child:
                          _immersive
                              ? _showChatPill(live)
                              : Column(
                                key: const ValueKey('composer'),
                                mainAxisSize: MainAxisSize.min,
                                children: [_modeSwitch(live), _inputBar(live)],
                              ),
                    ),
                  ] else
                    const Spacer(),
                ],
              ),
            ),
            if (!isLive) _EndedOverlay(live: live),
          ],
        ),
      ),
    );
  }

  Widget _topBar(LiveStreamModel live, UserModel? host, bool isHost) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s3, AppSpace.s2, 4, 0),
      child: Row(
        children: [
          // Host pill and viewers share all the space left of the close
          // button, so the host name is only cut when it really is long.
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Container(
                    height: 36,
                    padding: const EdgeInsets.fromLTRB(3, 3, 5, 3),
                    decoration: BoxDecoration(
                      color: AppColors.scrim,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        UnreelAvatar(
                          url: host?.photoURL,
                          name: host?.username,
                          size: 30,
                        ),
                        const SizedBox(width: AppSpace.s2),
                        Flexible(
                          child: Text(
                            isHost ? 'You' : (host?.username ?? ''),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.label.copyWith(
                              color: AppColors.onVideo,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpace.s2),
                        const LiveBadge(),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppSpace.s2),
                LivePill(
                  icon: PhosphorIconsFill.eye,
                  label: formatViewerCount(live.viewerCount),
                ),
              ],
            ),
          ),
          UnreelIconButton(
            icon: PhosphorIconsRegular.x,
            size: 26,
            color: AppColors.onVideo,
            shadows: AppEffects.videoIconShadow,
            semanticLabel: 'Close',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _timerRow(LiveStreamModel live, Duration remaining, bool isLive) {
    final low = remaining.inSeconds <= 10;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s3),
      child: Row(
        children: [
          LivePill(
            icon: PhosphorIconsFill.timer,
            label: formatLiveDuration(remaining),
            highlight: low && isLive,
          ),
          // "+5s" floats up next to the timer whenever someone extends the
          // live.
          AnimatedBuilder(
            animation: _bump,
            builder: (context, _) {
              final t = _bump.value;
              if (t == 0 || t == 1) return const SizedBox(width: AppSpace.s2);
              final eased = AppCurves.float.transform(t);
              return Opacity(
                opacity: (1 - t).clamp(0, 1),
                child: Transform.translate(
                  offset: Offset(6, -12 * eased),
                  child: Text(
                    '+${AppConstants.liveClipSeconds}s',
                    style: AppText.label.copyWith(
                      color: AppColors.success,
                      fontWeight: FontWeight.w700,
                      shadows: AppText.videoTextShadow,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: AppSpace.s2),
          LivePill(
            icon:
                live.model.hasAudio
                    ? PhosphorIconsFill.speakerHigh
                    : PhosphorIconsFill.filmStrip,
            label: live.model.name,
          ),
        ],
      ),
    );
  }

  /// Compact Now / Next card: one line each, so the video stays visible.
  Widget _promptCard(LiveClip? clip, List<LiveClip> upcoming) {
    if (clip == null) return const SizedBox.shrink();
    final request = clip.request?.trim() ?? '';
    final hasRequest = request.isNotEmpty;
    final isMe = clip.byUid == AppAuth.instance.currentUser?.uid;
    final author = _userCache[clip.byUid]?.username ?? '';
    final who = isMe ? 'You' : (author.isEmpty ? '' : '@$author');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s3),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(8, 7, 10, 7),
        decoration: BoxDecoration(
          color: AppColors.surface1.withValues(alpha: 0.86),
          borderRadius: BorderRadius.circular(AppRadius.field),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _queueLine(
              LiveTagKind.now,
              who: hasRequest ? who : '',
              text: hasRequest ? request : clip.prompt,
              strong: true,
            ),
            if (upcoming.isNotEmpty) ...[
              const SizedBox(height: 6),
              _queueLine(
                LiveTagKind.next,
                who: '',
                text:
                    upcoming.first.request?.trim().isNotEmpty == true
                        ? upcoming.first.request!.trim()
                        : upcoming.first.prompt,
                trailing:
                    upcoming.length > 1
                        ? '+${upcoming.length - 1} in queue'
                        : null,
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// One queue line: tag, optional "@name" in text-2, then the text.
  Widget _queueLine(
    LiveTagKind tag, {
    required String who,
    required String text,
    bool strong = false,
    String? trailing,
  }) {
    return Row(
      children: [
        LiveTag(tag),
        const SizedBox(width: AppSpace.s2),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                if (who.isNotEmpty)
                  TextSpan(
                    text: '$who  ',
                    style: AppText.caption.copyWith(color: AppColors.text2),
                  ),
                TextSpan(
                  text: text,
                  style:
                      strong
                          ? AppText.caption.copyWith(
                            color: AppColors.moon,
                            fontWeight: FontWeight.w600,
                          )
                          : AppText.caption.copyWith(color: AppColors.text2),
                ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: AppSpace.s2),
          Text(trailing, style: AppText.micro.copyWith(color: AppColors.text3)),
        ],
      ],
    );
  }

  Widget _chat(LiveStreamModel live) {
    final recent = live.comments.reversed.take(4).toList().reversed.toList();
    return Container(
      constraints: const BoxConstraints(maxHeight: 128),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s3),
      alignment: Alignment.bottomLeft,
      child: ShaderMask(
        shaderCallback:
            (rect) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, Colors.white, Colors.white],
              stops: [0, 0.2, 1],
            ).createShader(rect),
        blendMode: BlendMode.dstIn,
        // Reversed so the newest message stays pinned to the bottom and the
        // oldest ones are the first to be cut when space is tight.
        child: ListView(
          reverse: true,
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final c in recent.reversed)
              c.isPrompt ? _promptRow(live, c) : _chatRow(c),
          ],
        ),
      ),
    );
  }

  String _nameOf(String uid) {
    if (uid == AppAuth.instance.currentUser?.uid) return 'You';
    return _userCache[uid]?.username ?? '…';
  }

  /// Free chat: one plain line.
  Widget _chatRow(LiveComment c) {
    final user = _userCache[c.uid];
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          UnreelAvatar(url: user?.photoURL, name: user?.username, size: 22),
          const SizedBox(width: AppSpace.s2),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${_nameOf(c.uid)}  ',
                    style: AppText.caption.copyWith(
                      color: AppColors.text2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  TextSpan(
                    text: c.text,
                    style: AppText.caption.copyWith(color: AppColors.onVideo),
                  ),
                ],
                style: const TextStyle(shadows: AppText.videoTextShadow),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  /// Paid prompt: one highlighted line with its place in the queue.
  Widget _promptRow(LiveStreamModel live, LiveComment c) {
    final status = live.promptStatusAt(c.id, _now);
    final tag = switch (status) {
      LivePromptStatus.now => LiveTagKind.now,
      LivePromptStatus.queued => LiveTagKind.next,
      LivePromptStatus.played => LiveTagKind.played,
    };
    final active = status != LivePromptStatus.played;
    final user = _userCache[c.uid];
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Container(
        padding: const EdgeInsets.fromLTRB(4, 4, 6, 4),
        decoration: BoxDecoration(
          color: AppColors.surface1.withValues(alpha: active ? 0.86 : 0.6),
          borderRadius: BorderRadius.circular(AppRadius.field),
          border: Border.all(
            color:
                active
                    ? AppColors.apricot.withValues(alpha: 0.55)
                    : AppColors.line,
          ),
        ),
        child: Row(
          children: [
            UnreelAvatar(url: user?.photoURL, name: user?.username, size: 22),
            const SizedBox(width: AppSpace.s2),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${_nameOf(c.uid)}  ',
                      style: AppText.caption.copyWith(
                        color: AppColors.text2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    TextSpan(
                      text: c.text,
                      style: AppText.caption.copyWith(
                        color: active ? AppColors.moon : AppColors.text2,
                      ),
                    ),
                    TextSpan(
                      text: '  +${AppConstants.liveClipSeconds}s',
                      style: AppText.caption.copyWith(
                        color: AppColors.success,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: AppSpace.s2),
            LiveTag(tag),
          ],
        ),
      ),
    );
  }

  /// Chat (free) vs Prompt (paid, becomes the next scene).
  /// Shown in watch mode instead of the composer: the chat is one tap away.
  Widget _showChatPill(LiveStreamModel live) {
    return Align(
      key: const ValueKey('show-chat'),
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s3, 0, AppSpace.s3, 10),
        child: Pressable(
          onTap: () => setState(() => _immersive = false),
          semanticLabel: 'Show chat',
          child: LivePill(
            icon: PhosphorIconsFill.chatCircle,
            label:
                live.comments.isEmpty
                    ? 'Show chat'
                    : 'Show chat · ${live.comments.length}',
          ),
        ),
      ),
    );
  }

  Widget _modeSwitch(LiveStreamModel live) {
    final isPrompt = _mode == LiveCommentKind.prompt;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s3, 4, AppSpace.s3, 6),
      child: Row(
        children: [
          // Bounded: the kit chip uses a Flexible label internally.
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 140),
            child: UnreelChip(
              label: 'Chat',
              icon: PhosphorIconsRegular.chatCircle,
              variant:
                  isPrompt
                      ? UnreelChipVariant.normal
                      : UnreelChipVariant.selected,
              onTap: () => setState(() => _mode = LiveCommentKind.chat),
            ),
          ),
          const SizedBox(width: AppSpace.s2),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 170),
            child: UnreelChip(
              label: 'Prompt · ${UnreelFormat.number(live.model.coinsPerClip)}',
              icon: PhosphorIconsRegular.coins,
              variant:
                  isPrompt
                      ? UnreelChipVariant.selected
                      : UnreelChipVariant.normal,
              onTap: () => setState(() => _mode = LiveCommentKind.prompt),
            ),
          ),
          const SizedBox(width: AppSpace.s2),
          if (isPrompt)
            Expanded(
              child: Text(
                'Next scene · +${AppConstants.liveClipSeconds}s',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: AppText.caption.copyWith(
                  color: AppColors.text2,
                  shadows: AppText.videoTextShadow,
                ),
              ),
            )
          else
            const Spacer(),
        ],
      ),
    );
  }

  Widget _inputBar(LiveStreamModel live) {
    final cost = live.model.coinsPerClip;
    final isPrompt = _mode == LiveCommentKind.prompt;
    final canSend = _commentController.text.trim().isNotEmpty && !_sending;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s3, 0, AppSpace.s3, 6),
      child: Row(
        children: [
          Expanded(
            child: AnimatedContainer(
              duration: AppDuration.micro,
              curve: AppCurves.float,
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
              decoration: BoxDecoration(
                color: AppColors.surface1.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(
                  color: isPrompt ? AppColors.apricot : AppColors.line,
                ),
              ),
              child: TextField(
                controller: _commentController,
                focusNode: _focusNode,
                maxLength: isPrompt ? 120 : 200,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                style: AppText.body,
                cursorColor: AppColors.apricot,
                decoration: InputDecoration(
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  counterText: '',
                  hintText:
                      isPrompt ? 'Describe the next scene…' : 'Say something…',
                  hintStyle: AppText.body.copyWith(color: AppColors.text3),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpace.s2),
          if (isPrompt)
            // Bounded: the kit button uses a Flexible label internally.
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 180),
              child: UnreelButton.primary(
                label: 'Send',
                cost: cost,
                size: UnreelButtonSize.compact,
                expand: false,
                loading: _sending,
                onPressed: canSend ? _send : null,
              ),
            )
          else
            AnimatedOpacity(
              duration: AppDuration.micro,
              opacity: canSend ? 1 : 0.5,
              child: Pressable(
                onTap: canSend ? _send : null,
                semanticLabel: 'Send',
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: const BoxDecoration(
                    color: AppColors.surface2,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child:
                      _sending
                          ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.apricot,
                            ),
                          )
                          : const Icon(
                            PhosphorIconsFill.paperPlaneRight,
                            color: AppColors.apricot,
                            size: 22,
                          ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Scrims extends StatelessWidget {
  const _Scrims();

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 180,
            child: DecoratedBox(
              decoration: BoxDecoration(gradient: AppEffects.scrimTop),
            ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: 460,
            child: DecoratedBox(
              decoration: BoxDecoration(gradient: AppEffects.scrimBottom),
            ),
          ),
        ],
      ),
    );
  }
}

class _EndedOverlay extends StatelessWidget {
  final LiveStreamModel live;
  const _EndedOverlay({required this.live});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.night.withValues(alpha: 0.86),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Live ended', style: AppText.display),
          const SizedBox(height: AppSpace.s2),
          Text(
            "That's a wrap. Thanks for watching.",
            textAlign: TextAlign.center,
            style: AppText.body.copyWith(color: AppColors.text2),
          ),
          const SizedBox(height: AppSpace.s6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _stat(formatLiveDuration(live.totalDuration), 'length'),
              _stat(UnreelFormat.number(live.slotAt(live.endsAt)), 'clips'),
              _stat(UnreelFormat.number(live.promptCount), 'prompts'),
            ],
          ),
          const SizedBox(height: AppSpace.s8),
          UnreelButton.primary(
            label: 'Back',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _stat(String value, String label) => Column(
    children: [
      Text(
        value,
        style: AppText.title.copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      const SizedBox(height: 2),
      Text(label, style: AppText.caption.copyWith(color: AppColors.text3)),
    ],
  );
}
