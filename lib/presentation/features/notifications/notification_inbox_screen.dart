import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/di/injector.dart';
import '../../../core/errors/exceptions.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../domain/repositories/notification_repository.dart';
import '../../../domain/repositories/task_repository.dart';
import '../auth/cubit/auth_session_cubit.dart';
import 'cubit/notification_inbox_cubit.dart';

class NotificationInboxScreen extends StatelessWidget {
  const NotificationInboxScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => NotificationInboxCubit(sl<NotificationRepository>(), sl<AuthSessionCubit>()),
      child: const _NotificationInboxView(),
    );
  }
}

class _NotificationInboxView extends StatelessWidget {
  const _NotificationInboxView();

  Future<void> _open(BuildContext context, String notificationId, String? taskId) async {
    // Fire-and-forget: `markRead` reloads the whole list, which replaces
    // this notification's ListTile (and would invalidate its own
    // BuildContext) — using the BlocBuilder's own stable context (passed in
    // by the caller, not the per-item builder context) means navigation
    // below isn't cancelled by that reload, and doesn't have to wait for it.
    unawaited(context.read<NotificationInboxCubit>().markRead(notificationId));
    if (taskId == null) return;
    try {
      final task = await sl<TaskRepository>().getTask(taskId);
      if (context.mounted) context.push(AppRoutes.taskDetails(task.projectId, task.id));
    } on AppException catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: BlocBuilder<NotificationInboxCubit, NotificationInboxState>(
        builder: (context, state) {
          return switch (state) {
            NotificationInboxLoading() => const LoadingView(),
            NotificationInboxError(:final message) =>
              ErrorView(message: message, onRetry: () => context.read<NotificationInboxCubit>().load()),
            NotificationInboxEmpty() => const EmptyView(icon: Icons.notifications_none, message: "You're all caught up."),
            NotificationInboxSuccess(:final notifications) => RefreshIndicator(
                onRefresh: () => context.read<NotificationInboxCubit>().load(),
                child: ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: notifications.length,
                  separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (itemContext, index) {
                    final n = notifications[index];
                    return Card(
                      color: n.read ? null : Theme.of(itemContext).colorScheme.primaryContainer.withValues(alpha: 0.4),
                      child: ListTile(
                        leading: Icon(n.read ? Icons.notifications_none : Icons.notifications_active),
                        title: Text(n.message),
                        subtitle: Text(DateFormat.yMMMd().add_jm().format(n.createdAt)),
                        // Uses the BlocBuilder's own (stable) `context`, not
                        // `itemContext` — see `_open`'s doc comment.
                        onTap: () => _open(context, n.id, n.taskId),
                      ),
                    );
                  },
                ),
              ),
          };
        },
      ),
    );
  }
}
