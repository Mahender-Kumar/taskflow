import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../domain/entities/date_range.dart';
import '../../../../domain/entities/org_member_info.dart';
import '../../../../domain/entities/task_priority.dart';
import '../../../../domain/entities/task_status.dart';
import '../../../../domain/usecases/task_filters.dart';

Future<TaskFilters?> showTaskFilterSheet(
  BuildContext context, {
  required TaskFilters current,
  required List<OrgMemberInfo> members,
}) {
  return showModalBottomSheet<TaskFilters>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _TaskFilterSheet(initial: current, members: members),
  );
}

class _TaskFilterSheet extends StatefulWidget {
  const _TaskFilterSheet({required this.initial, required this.members});

  final TaskFilters initial;
  final List<OrgMemberInfo> members;

  @override
  State<_TaskFilterSheet> createState() => _TaskFilterSheetState();
}

class _TaskFilterSheetState extends State<_TaskFilterSheet> {
  late TaskStatus? _status = widget.initial.status;
  late TaskPriority? _priority = widget.initial.priority;
  late String? _assigneeId = widget.initial.assigneeId;
  late DateRange? _dueDateRange = widget.initial.dueDateRange;

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
      initialDateRange: _dueDateRange == null
          ? null
          : DateTimeRange(start: _dueDateRange!.start, end: _dueDateRange!.end),
    );
    if (picked != null) {
      setState(() => _dueDateRange = DateRange(start: picked.start, end: picked.end));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        top: AppSpacing.lg,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text('Filter tasks', style: Theme.of(context).textTheme.titleLarge),
              const Spacer(),
              TextButton(
                onPressed: () => setState(() {
                  _status = null;
                  _priority = null;
                  _assigneeId = null;
                  _dueDateRange = null;
                }),
                child: const Text('Clear all'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<TaskStatus?>(
            initialValue: _status,
            decoration: const InputDecoration(labelText: 'Status'),
            items: [
              const DropdownMenuItem(value: null, child: Text('Any status')),
              for (final s in TaskStatus.values) DropdownMenuItem(value: s, child: Text(s.label)),
            ],
            onChanged: (value) => setState(() => _status = value),
          ),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<TaskPriority?>(
            initialValue: _priority,
            decoration: const InputDecoration(labelText: 'Priority'),
            items: [
              const DropdownMenuItem(value: null, child: Text('Any priority')),
              for (final p in TaskPriority.values) DropdownMenuItem(value: p, child: Text(p.label)),
            ],
            onChanged: (value) => setState(() => _priority = value),
          ),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<String?>(
            initialValue: _assigneeId,
            decoration: const InputDecoration(labelText: 'Assignee'),
            items: [
              const DropdownMenuItem(value: null, child: Text('Any assignee')),
              const DropdownMenuItem(value: '', child: Text('Unassigned')),
              for (final m in widget.members) DropdownMenuItem(value: m.user.id, child: Text(m.user.name)),
            ],
            onChanged: (value) => setState(() => _assigneeId = value),
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            onPressed: _pickDateRange,
            icon: const Icon(Icons.date_range_outlined),
            label: Text(
              _dueDateRange == null
                  ? 'Any due date'
                  : '${DateFormat.yMd().format(_dueDateRange!.start)} – ${DateFormat.yMd().format(_dueDateRange!.end)}',
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(TaskFilters(
              status: _status,
              priority: _priority,
              assigneeId: _assigneeId,
              dueDateRange: _dueDateRange,
            )),
            child: const Text('Apply filters'),
          ),
        ],
      ),
    );
  }
}
