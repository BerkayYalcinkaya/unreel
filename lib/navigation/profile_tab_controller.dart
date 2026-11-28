import 'dart:async';

class ProfileTabController {
  ProfileTabController._internal();
  static final ProfileTabController _instance =
      ProfileTabController._internal();
  factory ProfileTabController() => _instance;

  final StreamController<int> _tabRequests = StreamController<int>.broadcast();
  Stream<int> get tabRequests => _tabRequests.stream;

  void openPublic() => _tabRequests.add(0);
  void openDrafts() => _tabRequests.add(1);
}
