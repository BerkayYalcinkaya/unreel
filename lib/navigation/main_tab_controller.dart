import 'dart:async';

class MainTabController {
  MainTabController._internal();
  static final MainTabController _instance = MainTabController._internal();
  factory MainTabController() => _instance;

  final StreamController<int> _tabRequests = StreamController<int>.broadcast();
  Stream<int> get tabRequests => _tabRequests.stream;

  void openHome() => _tabRequests.add(0);
  void openInspiration() => _tabRequests.add(1);
  void openCreate() => _tabRequests.add(2);
  void openNotifications() => _tabRequests.add(3);
  void openProfile() => _tabRequests.add(4);
}
