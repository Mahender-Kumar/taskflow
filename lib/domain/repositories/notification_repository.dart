import '../entities/app_notification.dart';

abstract class NotificationRepository {
  Future<List<AppNotification>> getForUser(String userId);

  Future<void> markRead(String id);
}
