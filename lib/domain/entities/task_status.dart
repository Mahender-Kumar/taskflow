enum TaskStatus {
  todo,
  inProgress,
  review,
  done;

  static TaskStatus fromJson(String value) {
    switch (value) {
      case 'todo':
        return TaskStatus.todo;
      case 'in_progress':
        return TaskStatus.inProgress;
      case 'review':
        return TaskStatus.review;
      case 'done':
        return TaskStatus.done;
      default:
        throw ArgumentError('Unknown task status: $value');
    }
  }

  String toJson() => switch (this) {
        TaskStatus.todo => 'todo',
        TaskStatus.inProgress => 'in_progress',
        TaskStatus.review => 'review',
        TaskStatus.done => 'done',
      };

  String get label => switch (this) {
        TaskStatus.todo => 'To do',
        TaskStatus.inProgress => 'In progress',
        TaskStatus.review => 'Review',
        TaskStatus.done => 'Done',
      };
}
