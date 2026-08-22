import 'package:equatable/equatable.dart';

/// Wraps list data that may have been served from the local offline cache
/// instead of a fresh "network" read, so the UI can show a "showing cached
/// data from ..." banner (Task 08).
class Cached<T> extends Equatable {
  const Cached({required this.data, required this.isStale, this.cachedAt});

  final T data;
  final bool isStale;
  final DateTime? cachedAt;

  @override
  List<Object?> get props => [data, isStale, cachedAt];
}
