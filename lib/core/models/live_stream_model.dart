import '../config/app_constants.dart';

DateTime _date(dynamic v) =>
    v is int ? DateTime.fromMillisecondsSinceEpoch(v) : DateTime.now();

/// One generated clip of an endless live stream. A clip plays during its
/// `slot` (slot × [AppConstants.liveClipSeconds] after the start). When no
/// new clip is queued the last clip's prompt keeps going.
class LiveClip {
  final int slot;

  /// Full scene prompt the clip is generated from (shown on NOW / NEXT).
  final String prompt;

  /// What the user actually typed ("make it snow"); null for seed scenes.
  final String? request;
  final String byUid;

  /// The paid prompt comment that produced this clip, if any.
  final String? commentId;
  final String? videoUrl;
  final String? thumbnailUrl;

  /// `generating` | `ready` | `error`; `pending` for a prompt still waiting
  /// for its slot.
  final String status;

  const LiveClip({
    required this.slot,
    required this.prompt,
    required this.byUid,
    this.request,
    this.commentId,
    this.videoUrl,
    this.thumbnailUrl,
    this.status = 'ready',
  });

  bool get isReady =>
      status == 'ready' && videoUrl != null && videoUrl!.isNotEmpty;

  factory LiveClip.fromMap(Map<String, dynamic> m) => LiveClip(
        status: m['status'] as String? ?? 'ready',
        slot: (m['slot'] as num?)?.toInt() ?? 0,
        prompt: m['prompt'] as String? ?? '',
        request: m['request'] as String?,
        byUid: m['byUid'] as String? ?? '',
        commentId: m['commentId'] as String?,
        videoUrl: m['videoUrl'] as String?,
        thumbnailUrl: m['thumbnailUrl'] as String?,
      );

  Map<String, dynamic> toMap() => {
        'slot': slot,
        'prompt': prompt,
        if (request != null) 'request': request,
        'byUid': byUid,
        if (commentId != null) 'commentId': commentId,
        if (videoUrl != null) 'videoUrl': videoUrl,
        if (thumbnailUrl != null) 'thumbnailUrl': thumbnailUrl,
      };
}

enum LiveCommentKind {
  /// Free message. Does not affect the stream.
  chat,

  /// Paid. Becomes the next clip's request and adds one clip of time.
  prompt,
}

class LiveComment {
  final String id;
  final String uid;
  final String text;
  final LiveCommentKind kind;
  final int coins;
  final DateTime createdAt;

  const LiveComment({
    required this.id,
    required this.uid,
    required this.text,
    required this.kind,
    required this.coins,
    required this.createdAt,
  });

  bool get isPrompt => kind == LiveCommentKind.prompt;

  factory LiveComment.fromMap(Map<String, dynamic> m) {
    final coins = m['coins'] as int? ?? 0;
    final kindName = m['kind'] as String?;
    return LiveComment(
      id: m['id'] as String? ?? '',
      uid: m['uid'] as String? ?? '',
      text: m['text'] as String? ?? '',
      // Older saves had no kind; paid ones were prompts.
      kind: kindName == null
          ? (coins > 0 ? LiveCommentKind.prompt : LiveCommentKind.chat)
          : LiveCommentKind.values.firstWhere(
              (k) => k.name == kindName,
              orElse: () => LiveCommentKind.chat,
            ),
      coins: coins,
      createdAt: _date(m['createdAt']),
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'uid': uid,
        'text': text,
        'kind': kind.name,
        'coins': coins,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };
}

enum LivePromptStatus { now, queued, played }

class LiveStreamModel {
  final String liveId;
  final String hostUid;
  final String modelId;

  /// `starting` | `live` | `ended`.
  final String status;

  /// Playback clock origin: slot n plays from startedAt + n × 5 s.
  final DateTime startedAt;

  /// Moves forward by one clip for every paid prompt.
  final DateTime endsAt;
  final int totalCoins;
  final int viewerCount;

  /// Generated (or generating) clips, ordered by slot.
  final List<LiveClip> clips;

  /// Paid prompts still waiting for a slot (no scene prompt yet).
  final List<LiveClip> pendingPrompts;

  /// Recent chat + prompt comments, oldest first.
  final List<LiveComment> comments;

  /// Presentation live: never calls fal, loops its first [demoClipCount]
  /// clips; prompt answers are extra clips at exact slots.
  final bool isDemo;
  final int demoClipCount;

  const LiveStreamModel({
    required this.liveId,
    required this.hostUid,
    required this.modelId,
    required this.startedAt,
    required this.endsAt,
    this.status = 'live',
    this.totalCoins = 0,
    this.viewerCount = 0,
    this.clips = const [],
    this.pendingPrompts = const [],
    this.comments = const [],
    this.isDemo = false,
    this.demoClipCount = 0,
  });

  LiveModel get model => AppConstants.liveModelById(modelId);

  bool isLiveAt(DateTime now) => status != 'ended' && now.isBefore(endsAt);
  bool get isLive => isLiveAt(DateTime.now());

  /// Before the first clip is on screen.
  bool isWarmingUpAt(DateTime now) =>
      now.isBefore(startedAt) || !clips.any((c) => c.isReady);

  /// A demo live runs for a year so a presentation never hits the end; it
  /// shows a rolling timer inside this window instead of "8,759 h left".
  static const Duration demoTimerWindow = Duration(hours: 3);

  Duration remainingAt(DateTime now) {
    final d = endsAt.difference(now);
    if (d.isNegative) return Duration.zero;
    if (isDemo && d > demoTimerWindow) {
      final ms = d.inMilliseconds % demoTimerWindow.inMilliseconds;
      // Never show 0:00:00 mid-loop; wrap back to the full window.
      return Duration(milliseconds: ms == 0 ? demoTimerWindow.inMilliseconds : ms);
    }
    return d;
  }

  Duration get totalDuration {
    final d = endsAt.difference(startedAt);
    return d.isNegative ? Duration.zero : d;
  }

  int slotAt(DateTime now) {
    final ms = now.difference(startedAt).inMilliseconds;
    if (ms <= 0) return 0;
    return ms ~/ (AppConstants.liveClipSeconds * 1000);
  }

  /// The clip on screen at [now]: the latest ready clip whose slot has
  /// started. If the current slot is not ready yet, the previous one keeps
  /// looping.
  LiveClip? clipAt(DateTime now) {
    final slot = slotAt(now);
    if (isDemo && demoClipCount > 0) return _demoClipAt(slot);
    LiveClip? current;
    for (final c in clips) {
      if (c.slot <= slot && c.isReady) current = c;
    }
    if (current != null) return current;
    for (final c in clips) {
      if (c.isReady) return c;
    }
    return null;
  }

  LiveClip? _demoClipAt(int slot) {
    for (final c in clips) {
      if (c.slot == slot && c.slot >= demoClipCount && c.isReady) return c;
    }
    final loop = clips.where((c) => c.slot < demoClipCount && c.isReady);
    for (final c in loop) {
      if (c.slot == slot % demoClipCount) return c;
    }
    return loop.isEmpty ? null : loop.first;
  }

  /// What plays next: generated clips after the current slot, then paid
  /// prompts still waiting for a slot.
  List<LiveClip> upcomingAt(DateTime now) {
    final slot = slotAt(now);
    if (isDemo) {
      return clips.where((c) => c.slot >= demoClipCount && c.slot > slot).toList();
    }
    return [
      ...clips.where((c) => c.slot > slot && c.status != 'error'),
      ...pendingPrompts,
    ];
  }

  /// Where a prompt comment stands: playing now, queued, or already played.
  LivePromptStatus promptStatusAt(String commentId, DateTime now) {
    if (pendingPrompts.any((p) => p.commentId == commentId)) {
      return LivePromptStatus.queued;
    }
    final current = clipAt(now);
    if (current?.commentId == commentId) return LivePromptStatus.now;
    final slot = slotAt(now);
    for (final c in clips) {
      if (c.commentId == commentId && c.slot > slot) {
        return LivePromptStatus.queued;
      }
    }
    return LivePromptStatus.played;
  }

  int get promptCount => comments.where((c) => c.isPrompt).length;

  LiveStreamModel copyWith({
    List<LiveClip>? clips,
    List<LiveComment>? comments,
  }) {
    return LiveStreamModel(
      liveId: liveId,
      hostUid: hostUid,
      modelId: modelId,
      status: status,
      startedAt: startedAt,
      endsAt: endsAt,
      totalCoins: totalCoins,
      viewerCount: viewerCount,
      clips: clips ?? this.clips,
      pendingPrompts: pendingPrompts,
      comments: comments ?? this.comments,
      isDemo: isDemo,
      demoClipCount: demoClipCount,
    );
  }

  /// From the `lives/{id}` doc (Timestamps already converted to millis).
  factory LiveStreamModel.fromMap(String id, Map<String, dynamic> m) {
    return LiveStreamModel(
      liveId: id,
      hostUid: m['hostUid'] as String? ?? '',
      modelId: m['modelId'] as String? ?? AppConstants.liveModels.first.id,
      status: m['status'] as String? ?? 'live',
      startedAt: _date(m['startedAt']),
      endsAt: _date(m['endsAt']),
      totalCoins: (m['totalCoins'] as num?)?.toInt() ?? 0,
      viewerCount: (m['viewerCount'] as num?)?.toInt() ?? 0,
      isDemo: m['isDemo'] as bool? ?? false,
      demoClipCount: (m['demoClipCount'] as num?)?.toInt() ?? 0,
      pendingPrompts: (m['pendingPrompts'] as List? ?? [])
          .map((e) {
            final p = (e as Map).cast<String, dynamic>();
            final text = p['text'] as String? ?? '';
            return LiveClip(
              slot: -1,
              prompt: text,
              request: text,
              byUid: p['uid'] as String? ?? '',
              commentId: p['commentId'] as String?,
              status: 'pending',
            );
          })
          .toList(),
    );
  }
}
