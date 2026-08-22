import 'package:flutter/material.dart';

import '../../domain/entities/task_status.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final TaskStatus status;

  Color _color(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return switch (status) {
      TaskStatus.todo => scheme.outline,
      TaskStatus.inProgress => Colors.blue,
      TaskStatus.review => Colors.orange,
      TaskStatus.done => Colors.green,
    };
  }

  @override
  Widget build(BuildContext context) {
    final color = _color(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.label,
        style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12),
      ),
    );
  }
}
