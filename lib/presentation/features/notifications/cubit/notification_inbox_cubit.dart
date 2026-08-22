import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../domain/entities/app_notification.dart';
import '../../../../domain/repositories/notification_repository.dart';
import '../../auth/cubit/auth_session_cubit.dart';

sealed class NotificationInboxState extends Equatable {
  const NotificationInboxState();

  @override
  List<Object?> get props => [];
}

class NotificationInboxLoading extends NotificationInboxState {
  const NotificationInboxLoading();
}

class NotificationInboxSuccess extends NotificationInboxState {
  const NotificationInboxSuccess(this.notifications);

  final List<AppNotification> notifications;

  @override
  List<Object?> get props => [notifications];
}

class NotificationInboxEmpty extends NotificationInboxState {
  const NotificationInboxEmpty();
}

class NotificationInboxError extends NotificationInboxState {
  const NotificationInboxError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

/// Task 10 (bonus): a simple inbox over `notifications.json`, scoped to the
/// current user.
class NotificationInboxCubit extends Cubit<NotificationInboxState> {
  NotificationInboxCubit(this._repository, this._authSessionCubit) : super(const NotificationInboxLoading()) {
    load();
  }

  final NotificationRepository _repository;
  final AuthSessionCubit _authSessionCubit;

  Future<void> load() async {
    emit(const NotificationInboxLoading());
    try {
      final session = await _authSessionCubit.ensureValidSession();
      final notifications = await _repository.getForUser(session.user.id);
      emit(notifications.isEmpty ? const NotificationInboxEmpty() : NotificationInboxSuccess(notifications));
    } on AppException catch (e) {
      emit(NotificationInboxError(e.message));
    } catch (_) {
      emit(const NotificationInboxError('Something went wrong. Please try again.'));
    }
  }

  Future<void> markRead(String id) async {
    await _repository.markRead(id);
    await load();
  }
}
