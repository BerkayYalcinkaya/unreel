import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/notifications_repository.dart';

final notificationsRepositoryProvider = Provider<NotificationsRepository>(
  (ref) => NotificationsRepository(),
);

final unreadCountProvider = StreamProvider<int>(
  (ref) => ref.watch(notificationsRepositoryProvider).streamUnreadCount(),
);
