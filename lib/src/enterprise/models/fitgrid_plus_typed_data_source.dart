import 'package:flutter/foundation.dart';

import 'fitgrid_plus_data_source.dart';

/// Strongly typed wrapper around [LocalFitGridPlusDataSource] allowing hosts to
/// bind domain models of type [T] directly to [FitGridPlus] while preserving
/// two-way synchronization on inline edits, insertions, deletions, and undo/redo.
class TypedFitGridPlusDataSource<T> extends LocalFitGridPlusDataSource {
  /// Serializes a domain model instance [T] into a grid row map.
  final Map<String, dynamic> Function(T item) toMap;

  /// Deserializes an updated grid row map back into [T].
  ///
  /// When provided, edits, inserts, deletes, and undo/redo operations rebuild
  /// [items] and invoke [onItemsChanged]. The optional [previous] argument is
  /// the matching pre-edit model instance when found by [idOf] or row index.
  final T Function(Map<String, dynamic> map, T? previous)? fromMap;

  /// Extracts a stable identity key from [item] so [fromMap] matches the right
  /// pre-edit model even after sorting or filtering.
  final Object Function(T item)? idOf;

  /// Row map key corresponding to [idOf] (defaults to `'id'`).
  final String idField;

  /// Optional callback fired whenever [items] are replaced or synced back from grid edits.
  final ValueChanged<List<T>>? onItemsChanged;

  List<T> _items;

  /// Creates a typed data source backed by [items].
  TypedFitGridPlusDataSource({
    required super.columns,
    required List<T> items,
    required this.toMap,
    this.fromMap,
    this.idOf,
    this.idField = 'id',
    this.onItemsChanged,
    super.isReadonly = false,
  }) : _items = List<T>.from(items),
       super(
         initialData: items
             .map((item) => Map<String, dynamic>.from(toMap(item)))
             .toList(),
       );

  /// Current typed model list backing this data source.
  List<T> get items => List<T>.unmodifiable(_items);

  /// Returns the model instance at [index], or `null` if out of bounds.
  T? itemAt(int index) {
    if (index < 0 || index >= _items.length) return null;
    return _items[index];
  }

  /// Replaces the typed model collection, refreshes grid row maps without
  /// re-running [fromMap], and notifies listeners and [onItemsChanged].
  void setItems(List<T> newItems) {
    _items = List<T>.from(newItems);
    final maps = _items
        .map((item) => Map<String, dynamic>.from(toMap(item)))
        .toList();
    super.setData(maps);
    onItemsChanged?.call(items);
  }

  @override
  void setData(List<Map<String, dynamic>> newData) {
    if (fromMap != null) {
      final previousById = <Object, T>{};
      if (idOf != null) {
        for (final item in _items) {
          previousById[idOf!(item)] = item;
        }
      }
      final rebuilt = <T>[];
      for (var i = 0; i < newData.length; i++) {
        final rowMap = Map<String, dynamic>.from(newData[i]);
        T? previous;
        if (idOf != null && rowMap.containsKey(idField)) {
          final idVal = rowMap[idField];
          if (idVal != null) {
            previous = previousById[idVal];
          }
        }
        if (previous == null && i < _items.length && idOf == null) {
          previous = _items[i];
        }
        rebuilt.add(fromMap!(rowMap, previous));
      }
      _items = rebuilt;
      super.setData(newData);
      onItemsChanged?.call(items);
      return;
    }
    super.setData(newData);
  }
}
