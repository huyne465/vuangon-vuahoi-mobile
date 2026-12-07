import 'package:equatable/equatable.dart';

import '../../domain/entities/bag_query.dart';

sealed class DiscoverEvent extends Equatable {
  const DiscoverEvent();

  @override
  List<Object?> get props => [];
}

/// First load, retry and pull-to-refresh: fetch again with the current query.
class DiscoverRequested extends DiscoverEvent {
  const DiscoverRequested();

  @override
  String toString() => 'DiscoverRequested';
}

/// From the filter sheet or a removed chip. Keeps the search text.
class DiscoverFiltersChanged extends DiscoverEvent {
  const DiscoverFiltersChanged({required this.category, required this.sort});
  final String? category;
  final BagSort sort;

  @override
  List<Object?> get props => [category, sort];

  @override
  String toString() => 'DiscoverFiltersChanged(${category ?? 'all'}, ${sort.name})';
}

/// Every keystroke in the search box; the bloc waits for a pause before fetching.
class DiscoverSearchChanged extends DiscoverEvent {
  const DiscoverSearchChanged(this.text);
  final String text;

  @override
  List<Object?> get props => [text];

  @override
  String toString() => 'DiscoverSearchChanged("$text")';
}

/// The map was opened: find the phone (asks for permission if needed).
class DiscoverLocationRequested extends DiscoverEvent {
  const DiscoverLocationRequested();

  @override
  String toString() => 'DiscoverLocationRequested';
}
