import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/injector.dart';
import '../../../core/network/debug_settings_store.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../domain/repositories/connectivity_repository.dart';
import '../../../domain/repositories/task_repository.dart';
import '../auth/cubit/auth_session_cubit.dart';
import 'cubit/profile_cubit.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ProfileCubit(sl<DebugSettingsStore>(), sl<ConnectivityRepository>(), sl<TaskRepository>()),
      child: const _ProfileView(),
    );
  }
}

class _ProfileView extends StatelessWidget {
  const _ProfileView();

  /// Explains why "Sync now" is greyed out — it isn't a stalled/broken
  /// button, there's just genuinely nothing to sync in that state.
  String _pendingOpsSubtitle(ProfileState state) {
    if (state.offline) return "${state.pendingOpsCount} queued — go back online, then tap Sync now";
    if (state.pendingOpsCount == 0) return 'Nothing queued — make an edit while offline to test this';
    return '${state.pendingOpsCount} queued — tap Sync now to apply them';
  }

  /// Screens that were already loaded before a toggle changes (e.g. a shell
  /// tab visited earlier) don't automatically react to it — they only pick
  /// up the new setting on their next fetch. This snackbar makes clear the
  /// toggle *did* take effect immediately, even though nothing visibly
  /// changes on this screen.
  void _confirmToggle(BuildContext context, bool value, String onLabel, String offLabel) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('${value ? onLabel : offLabel} Pull to refresh on other tabs to see it take effect.'),
        duration: const Duration(seconds: 3),
      ));
  }

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Log out?',
      message: 'You will need to sign in again to access your projects.',
      confirmLabel: 'Log out',
    );
    if (!confirmed) return;
    if (!context.mounted) return;
    await context.read<AuthSessionCubit>().logout();
    if (context.mounted) context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthSessionCubit>().state;
    final session = authState is AuthSessionAuthenticated ? authState.session : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        key: const Key('profileListView'),
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          if (session != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      child: Text(session.user.name.isNotEmpty ? session.user.name[0].toUpperCase() : '?'),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(session.user.name, style: Theme.of(context).textTheme.titleMedium),
                          Text(session.user.email, style: Theme.of(context).textTheme.bodySmall),
                          const SizedBox(height: 4),
                          Chip(visualDensity: VisualDensity.compact, label: Text(session.role.label)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.lg),
          Text('Developer options', style: Theme.of(context).textTheme.titleSmall),
          Text(
            'Used to demonstrate the simulated network conditions required by the assignment. '
            'Screens already open elsewhere only pick up a change on their next pull-to-refresh.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          BlocBuilder<ProfileCubit, ProfileState>(
            builder: (context, state) {
              final cubit = context.read<ProfileCubit>();
              return Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text('Simulate offline mode'),
                      subtitle: const Text('Serves cached projects/tasks; queues task edits to sync later'),
                      value: state.offline,
                      onChanged: (value) {
                        cubit.setOffline(value);
                        _confirmToggle(
                          context,
                          value,
                          'Now offline.',
                          "Back online — tap 'Sync now' below to apply any queued edits.",
                        );
                      },
                    ),
                    SwitchListTile(
                      title: const Text('Force network errors'),
                      subtitle: const Text('Every data call fails with a simulated timeout'),
                      value: state.forceErrors,
                      onChanged: (value) {
                        cubit.setForceErrors(value);
                        _confirmToggle(context, value, 'Now forcing errors.', 'No longer forcing errors.');
                      },
                    ),
                    SwitchListTile(
                      title: const Text('Force slow network'),
                      subtitle: const Text('Stretches the simulated delay to ~2.5s'),
                      value: state.forceSlow,
                      onChanged: (value) {
                        cubit.setForceSlow(value);
                        _confirmToggle(context, value, 'Now forcing a slow network.', 'No longer forcing a slow network.');
                      },
                    ),
                    ListTile(
                      title: const Text('Pending offline changes'),
                      subtitle: Text(_pendingOpsSubtitle(state)),
                      trailing: FilledButton(
                        onPressed: state.syncing || state.offline || state.pendingOpsCount == 0
                            ? null
                            : () async {
                                final synced = await cubit.sync();
                                if (context.mounted && synced > 0) {
                                  ScaffoldMessenger.of(context)
                                      .showSnackBar(SnackBar(content: Text('Synced $synced change${synced == 1 ? '' : 's'}.')));
                                }
                              },
                        child: state.syncing
                            ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Text('Sync now'),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.xl),
          OutlinedButton.icon(
            onPressed: () => _logout(context),
            icon: const Icon(Icons.logout),
            label: const Text('Log out'),
          ),
        ],
      ),
    );
  }
}
