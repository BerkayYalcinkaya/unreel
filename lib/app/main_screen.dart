import 'dart:async';

import 'package:flutter/material.dart';

import '../core/services/rating_service.dart';
import '../core/widgets/glass_tab_bar.dart';
import '../core/widgets/toast.dart';
import '../features/create/data/generation_job_manager.dart';
import '../features/create/pages/create_page.dart';
import '../features/feed/data/feed_video_orchestrator.dart';
import '../features/feed/pages/home_page.dart';
import '../features/inspirations/pages/inspirations_page.dart';
import '../features/notifications/data/notifications_repository.dart';
import '../features/notifications/pages/notifications_page.dart';
import '../features/profile/pages/profile_page.dart';
import '../navigation/main_tab_controller.dart';
import '../navigation/profile_tab_controller.dart';
import 'splash_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  int _currentIndex = 0;

  final FeedVideoOrchestrator _feedOrchestrator = FeedVideoOrchestrator();
  final NotificationsRepository _notificationsService =
      NotificationsRepository();
  final GenerationJobManager _generationJobManager = GenerationJobManager();

  StreamSubscription<GenerationResultEvent>? _generationResultSubscription;
  StreamSubscription<int>? _mainTabRequestSubscription;
  bool _isGenerationResultDialogOpen = false;
  bool _entryFlowComplete = false;

  late final List<Widget> _pages;
  late final Stream<int> _unreadCount =
      _notificationsService.streamUnreadCount();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pages = [
      HomePage(orchestrator: _feedOrchestrator),
      const InspirationsPage(),
      const CreatePage(),
      const NotificationsPage(),
      const ProfilePage(),
    ];

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_runEntryFlow());
    });

    _generationResultSubscription = _generationJobManager.events.listen(
      _handleGenerationResult,
    );
    _mainTabRequestSubscription = MainTabController().tabRequests.listen(
      _handleTabChange,
    );
  }

  Future<void> _runEntryFlow() async {
    // Genso logged into RevenueCat and showed the entry paywall here.
    // Unreel has no launch paywall; Home opens directly.
    if (!mounted) return;
    setState(() => _entryFlowComplete = true);
    if (_currentIndex == 0) _feedOrchestrator.setPageVisible(true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _generationResultSubscription?.cancel();
    _mainTabRequestSubscription?.cancel();
    _feedOrchestrator.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      unawaited(_feedOrchestrator.setPageVisible(false));
    } else if (state == AppLifecycleState.resumed &&
        _currentIndex == 0 &&
        _entryFlowComplete) {
      unawaited(_feedOrchestrator.setPageVisible(true));
    }
  }

  Future<void> _handleGenerationResult(GenerationResultEvent event) async {
    if (!mounted || _isGenerationResultDialogOpen) return;

    if (event.isSuccess) {
      // Take the user straight to the new reel in You > Unreleased: close
      // anything pushed on top of the tabs (sheets, live, settings) first.
      Navigator.of(context, rootNavigator: true).popUntil((r) => r.isFirst);
      _handleTabChange(4);
      ProfileTabController().openDrafts();
      showToast(
        context,
        'Poof. Your reel is ready.',
        detail: 'Release it when you like.',
      );
      _isGenerationResultDialogOpen = true;
      await Future<void>.delayed(const Duration(seconds: 4));
      _isGenerationResultDialogOpen = false;
      if (!mounted) return;
      unawaited(
        RatingService.instance.maybeRequestReview(
          canPresent: () => mounted && !_isGenerationResultDialogOpen,
        ),
      );
    } else {
      showToast(
        context,
        'That reel got tangled. Try again?',
        detail: event.errorMessage,
        tone: ToastTone.error,
      );
    }
  }

  void _handleTabChange(int newIndex) {
    if (_currentIndex == newIndex) return;

    final previousIndex = _currentIndex;
    setState(() => _currentIndex = newIndex);

    if (previousIndex == 0 && newIndex != 0) {
      _feedOrchestrator.setPageVisible(false);
    } else if (newIndex == 0 && previousIndex != 0) {
      _feedOrchestrator.setPageVisible(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_entryFlowComplete) return const SplashScreen();
    return Scaffold(
      // The glass tab bar floats over the feed video and page content.
      extendBody: true,
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: StreamBuilder<int>(
        stream: _unreadCount,
        builder: (context, snapshot) => GlassTabBar(
          currentIndex: _currentIndex,
          onTap: _handleTabChange,
          unreadActivity: (snapshot.data ?? 0) > 0,
          overVideo: _currentIndex == 0,
        ),
      ),
    );
  }
}
