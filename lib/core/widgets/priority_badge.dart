import 'package:flutter/material.dart';

import '../../domain/entities/task_priority.dart';

class PriorityBadge extends StatelessWidget {
  const PriorityBadge({super.key, required this.priority});

  final TaskPriority priority;

  Color _color(BuildContext context) {
    return switch (priority) {
      TaskPriority.low => Colors.grey,
      TaskPriority.medium => Colors.blueGrey,
      TaskPriority.high => Colors.deepOrange,
      TaskPriority.urgent => Colors.red,
    };
  }

  IconData get _icon => switch (priority) {
        TaskPriority.low => Icons.keyboard_arrow_down,
        TaskPriority.medium => Icons.remove,
        TaskPriority.high => Icons.keyboard_arrow_up,
        TaskPriority.urgent => Icons.priority_high,
      };

  @override
  Widget build(BuildContext context) {
    final color = _color(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(_icon, size: 16, color: color),
        const SizedBox(width: 2),
        Text(priority.label, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12)),
      ],
    );
  }
}
