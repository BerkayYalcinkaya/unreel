import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/models/notification_model.dart';
import '../../../core/models/post_model.dart';
import '../../../core/widgets/kit.dart';
import '../../../navigation/main_tab_controller.dart';
import '../../../navigation/profile_tab_controller.dart';
import '../../feed/data/post_repository.dart';
import '../../feed/pages/instagram_post_view.dart';
import '../../live/data/live_repository.dart';
import '../../live/pages/live_stream_page.dart';
import '../../profile/pages/profile_page.dart';
import '../data/notifications_repository.dart';
import '../widgets/notification_row.dart';

/// Activity: notifications grouped under Today, This week and Earlier.
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final NotificationsRepository _repository = NotificationsRepository();
  final PostRepository _postRepository = PostRepository();
  StreamSubscription<List<NotificationModel>>? _subscription;
  List<NotificationModel> _notifications = const [];
  bool _loading = true;
  bool _failed = false;
  bool _hasMarkedAsRead = false;

  @override
  void initState() {
    super.initState();
    _subscription = _repository.streamNotifications().listen(
      _onNotifications,
      onError: (Object _) {
        if (!mounted) return;
        setState(() {
          _loading = false;
          _failed = true;
        });
      },
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  void _onNotifications(List<NotificationModel> notifications) {
    if (!mounted) return;
    setState(() {
      _notifications = notifications;
      _loading = false;
      _failed = false;
    });
    if (notifications.isNotEmpty && !_hasMarkedAsRead) {
      _hasMarkedAsRead = true;
      unawaited(_repository.markAllAsRead(notifications));
    }
  }

  Future<void> _openPost(String postId) async {
    PostModel? post;
    try {
      post = await _postRepository.getPost(postId);
    } catch (_) {}
    if (!mounted || post == null) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => InstagramPostView(posts: [post!], initialIndex: 0),
      ),
    );
  }

  Future<void> _openLive(String? liveId) async {
    final repo = LiveRepository();
    final live = liveId == null
        ? null
        : (repo.getLive(liveId) ?? await repo.fetchLive(liveId));
    if (!mounted) return;
    if (live == null || !live.isLive) {
      showToast(context, 'This live has ended.');
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => LiveStreamPage(liveId: live.liveId)),
    );
  }

  void _openActorProfile(NotificationModel notification) {
    if (notification.actorUid.isEmpty) return;
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ProfilePage(userId: notification.actorUid),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom + 24;

    return Scaffold(
      backgroundColor: AppColors.night,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            const SliverToBoxAdapter(child: ScreenHeader(title: 'Activity')),
            ..._buildContent(),
            SliverToBoxAdapter(child: SizedBox(height: bottomInset)),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildContent() {
    if (_loading) {
      return [
        SliverList.builder(
          itemCount: 6,
          itemBuilder: (_, __) => const NotificationRowSkeleton(),
        ),
      ];
    }
    if (_failed) {
      return [
        SliverToBoxAdapter(
          child: _Message(
            text: 'Activity didn\'t load.',
            detail: 'Check your connection and try again.',
          ),
        ),
      ];
    }
    if (_notifications.isEmpty) {
      return const [
        SliverToBoxAdapter(
          child: _Message(
            text: 'Quiet for now. Release a reel and the reactions land here.',
          ),
        ),
      ];
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekStart = today.subtract(const Duration(days: 6));
    final groups = <String, List<NotificationModel>>{
      'Today': [],
      'This week': [],
      'Earlier': [],
    };
    for (final n in _notifications) {
      final at = n.createdAt;
      final day = DateTime(at.year, at.month, at.day);
      if (!day.isBefore(today)) {
        groups['Today']!.add(n);
      } else if (!day.isBefore(weekStart)) {
        groups['This week']!.add(n);
      } else {
        groups['Earlier']!.add(n);
      }
    }

    final slivers = <Widget>[];
    groups.forEach((title, items) {
      if (items.isEmpty) return;
      slivers.add(
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpace.edge,
              slivers.isEmpty ? 0 : AppSpace.s5,
              AppSpace.edge,
              AppSpace.s1,
            ),
            child: Text(
              title,
              style: AppText.caption.copyWith(color: AppColors.text3),
            ),
          ),
        ),
      );
      slivers.add(
        SliverList.builder(
          itemCount: items.length,
          itemBuilder: (context, index) => _buildRow(items[index]),
        ),
      );
    });
    return slivers;
  }

  Widget _buildRow(NotificationModel notification) {
    switch (notification.type) {
      case NotificationType.generationComplete:
        void openUnreleased() {
          MainTabController().openProfile();
          ProfileTabController().openDrafts();
        }
        return NotificationRow(
          notification: notification,
          onTap: openUnreleased,
          onThumbnailTap: notification.postId != null
              ? () => _openPost(notification.postId!)
              : openUnreleased,
        );
      case NotificationType.follow:
        return NotificationRow(
          notification: notification,
          onTap: () => _openActorProfile(notification),
        );
      case NotificationType.liveStarted:
        return NotificationRow(
          notification: notification,
          onTap: () => _openLive(notification.liveId),
          onJoinLive: () => _openLive(notification.liveId),
        );
      case NotificationType.like:
      case NotificationType.comment:
        return NotificationRow(
          notification: notification,
          onTap: () => _openActorProfile(notification),
          onThumbnailTap: notification.postId != null
              ? () => _openPost(notification.postId!)
              : null,
        );
    }
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.detail});

  final String text;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.edge,
        AppSpace.s12,
        AppSpace.edge,
        AppSpace.s8,
      ),
      child: Column(
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: AppText.body.copyWith(color: AppColors.text2),
          ),
          if (detail != null) ...[
            const SizedBox(height: AppSpace.s1),
            Text(
              detail!,
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(color: AppColors.text3),
            ),
          ],
        ],
      ),
    );
  }
}
