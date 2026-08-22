import 'package:equatable/equatable.dart';

/// A plain-Dart date range so the filtering logic in `domain/` doesn't need
/// to depend on Flutter's `DateTimeRange`.
class DateRange extends Equatable {
  const DateRange({required this.start, required this.end});

  final DateTime start;
  final DateTime end;

  bool contains(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    final startDay = DateTime(start.year, start.month, start.day);
    final endDay = DateTime(end.year, end.month, end.day);
    return !day.isBefore(startDay) && !day.isAfter(endDay);
  }

  @override
  List<Object?> get props => [start, end];
}
