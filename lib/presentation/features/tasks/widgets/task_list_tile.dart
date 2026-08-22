import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/priority_badge.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../domain/entities/app_user.dart';
import '../../../../domain/entities/task_item.dart';
import '../../../../domain/entities/task_status.dart';

class TaskListTile extends StatelessWidget {
  const TaskListTile({super.key, required this.task, required this.assignee, this.onTap});

  final TaskItem task;
  final AppUser? assignee;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final overdue = task.dueDate != null &&
        task.status != TaskStatus.done &&
        task.dueDate!.isBefore(DateTime.now());
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(task.title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StatusBadge(status: task.status),
                  PriorityBadge(priority: task.priority),
                  if (task.dueDate != null)
                    _MetaChip(
                      icon: Icons.event_outlined,
                      label: DateFormat.yMMMd().format(task.dueDate!),
                      emphasize: overdue,
                    ),
                  _MetaChip(
                    icon: Icons.person_outline,
                    label: assignee?.name ?? 'Unassigned',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label, this.emphasize = false});

  final IconData icon;
  final String label;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final color = emphasize ? Theme.of(context).colorScheme.error : Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 12, color: color)),
      ],
    );
  }
}
