import '../../core/network/simulated_network.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notification_repository.dart';
import '../datasources/mock_data_source.dart';

class NotificationRepositoryImpl implements NotificationRepository {
  NotificationRepositoryImpl(this._dataSource, this._simulatedNetwork);

  final MockDataSource _dataSource;
  final SimulatedNetwork _simulatedNetwork;

  @override
  Future<List<AppNotification>> getForUser(String userId) {
    return _simulatedNetwork.run(() async {
      await _dataSource.ensureLoaded();
      final notifications = _dataSource.getNotificationsForUser(userId);
      final sorted = [...notifications]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return sorted.map((n) => n.toEntity()).toList(growable: false);
    });
  }

  @override
  Future<void> markRead(String id) {
    return _simulatedNetwork.run(() async {
      await _dataSource.ensureLoaded();
      _dataSource.markNotificationRead(id);
    });
  }
}
