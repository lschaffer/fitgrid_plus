import 'package:flutter/foundation.dart';

import 'fitgrid_plus_column.dart';
import 'fitgrid_plus_filter_builder_options.dart';
import 'fitgrid_plus_filter_expression.dart';

/// Sort descriptor for server-side / DevExtreme-style remote data operations.
@immutable
class FitGridPlusSortDescriptor {
  /// Column field name (`selector` in DevExtreme).
  final String field;

  /// Whether sorting is descending (`desc` in DevExtreme).
  final bool descending;

  const FitGridPlusSortDescriptor({
    required this.field,
    this.descending = false,
  });

  /// Alias for [field] matching DevExtreme's `selector`.
  String get selector => field;

  /// Alias for [descending] matching DevExtreme's `desc`.
  bool get desc => descending;

  Map<String, dynamic> toJson() => {
    'selector': field,
    'field': field,
    'desc': descending,
    'descending': descending,
  };

  /// Converts to DevExtreme `sort` entry JSON: `{"selector": field, "desc": descending}`.
  Map<String, dynamic> toDevExtremeJson() => {
    'selector': field,
    'desc': descending,
  };

  factory FitGridPlusSortDescriptor.fromJson(Map<String, dynamic> json) {
    return FitGridPlusSortDescriptor(
      field: (json['selector'] ?? json['field'] ?? json['column'] ?? '')
          .toString(),
      descending:
          json['desc'] == true ||
          json['descending'] == true ||
          json['dir'] == 'descending' ||
          json['direction'] == 'desc',
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FitGridPlusSortDescriptor &&
          other.field == field &&
          other.descending == descending;

  @override
  int get hashCode => Object.hash(field, descending);

  @override
  String toString() =>
      'FitGridPlusSortDescriptor($field ${descending ? "DESC" : "ASC"})';
}

/// Filter descriptor for server-side / DevExtreme-style remote data operations.
@immutable
class FitGridPlusFilterDescriptor {
  /// Column field name.
  final String field;

  /// Normalized operator name (e.g. `contains`, `equals`, `notEquals`, `startsWith`,
  /// `endsWith`, `greaterThan`, `greaterOrEqual`, `lessThan`, `lessOrEqual`, `between`, `inList`, `isEmpty`, `isNotEmpty`).
  final String operator;

  /// Primary filter value.
  final dynamic value;

  /// Optional upper-bound value for `between` operator.
  final dynamic value2;

  /// Optional list of values for `inList` / checklist filter.
  final List<String> values;

  const FitGridPlusFilterDescriptor({
    required this.field,
    required this.operator,
    this.value,
    this.value2,
    this.values = const [],
  });

  Map<String, dynamic> toJson() => {
    'field': field,
    'operator': operator,
    if (value != null) 'value': value,
    if (value2 != null) 'value2': value2,
    if (values.isNotEmpty) 'values': values,
  };

  /// Converts this filter condition into a DevExtreme filter expression array
  /// (e.g. `["category", "=", "Technology"]` or `[["price", ">=", 100], "and", ["price", "<=", 500]]`).
  List<dynamic> toDevExtremeFilter() {
    final op = operator.toLowerCase().replaceAll('_', '').replaceAll(' ', '');
    switch (op) {
      case 'equals':
      case 'eq':
      case '=':
      case '==':
        return [field, '=', value];
      case 'notequals':
      case 'neq':
      case '!=':
      case '<>':
        return [field, '<>', value];
      case 'greaterthan':
      case 'gt':
      case '>':
        return [field, '>', value];
      case 'greaterorequal':
      case 'greaterthanorequalto':
      case 'gte':
      case '>=':
        return [field, '>=', value];
      case 'lessthan':
      case 'lt':
      case '<':
        return [field, '<', value];
      case 'lessorequal':
      case 'lessthanorequalto':
      case 'lte':
      case '<=':
        return [field, '<=', value];
      case 'startswith':
        return [field, 'startswith', value];
      case 'endswith':
        return [field, 'endswith', value];
      case 'notcontains':
      case 'doesnotcontain':
        return [field, 'notcontains', value];
      case 'between':
        return [
          [field, '>=', value],
          'and',
          [field, '<=', value2],
        ];
      case 'isempty':
        return [field, '=', null];
      case 'isnotempty':
        return [field, '<>', null];
      case 'inlist':
      case 'in':
      case 'oneof':
        final list = values.isNotEmpty
            ? values
            : (value is Iterable
                  ? (value as Iterable).map((e) => e.toString()).toList()
                  : [value?.toString() ?? '']);
        if (list.isEmpty) return [field, '=', value];
        if (list.length == 1) return [field, '=', list.first];
        final orChain = <dynamic>[];
        for (var i = 0; i < list.length; i++) {
          if (i > 0) orChain.add('or');
          orChain.add([field, '=', list[i]]);
        }
        return orChain;
      case 'contains':
      default:
        return [field, 'contains', value];
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FitGridPlusFilterDescriptor &&
          other.field == field &&
          other.operator == operator &&
          other.value == value &&
          other.value2 == value2 &&
          listEquals(other.values, values);

  @override
  int get hashCode =>
      Object.hash(field, operator, value, value2, Object.hashAll(values));

  @override
  String toString() => 'FitGridPlusFilterDescriptor($field $operator $value)';
}

/// DevExtreme-style `LoadOptions` encapsulating server-side pagination (`skip`, `take`, `page`, `pageSize`),
/// multi-column `sort`, structured column `filters`, global `searchQuery`, and `group` descriptors.
@immutable
class FitGridPlusLoadOptions {
  /// Number of records to skip (`(page - 1) * pageSize`).
  final int skip;

  /// Maximum number of records to return in this page (`pageSize`).
  final int take;

  /// 1-based page number (`(skip ~/ take) + 1`).
  final int page;

  /// Number of records per page (`take`).
  final int pageSize;

  /// Prioritized list of sort descriptors (`[{"selector": field, "desc": bool}]`).
  final List<FitGridPlusSortDescriptor> sort;

  /// Structured column filters keyed by column field name.
  final Map<String, FitGridPlusFilterDescriptor> filters;

  /// Global search text entered in the toolbar search box (`searchValue` in DevExtreme).
  final String searchQuery;

  /// Active grouping column field names.
  final List<String> groupFields;

  /// Optional combined nested filter expression array (including Filter Builder
  /// groups and programmatic data-source pre-filters).
  final List<dynamic>? filterExpression;

  /// Whether the remote endpoint should return the total count of matching records (`requireTotalCount` in DevExtreme).
  final bool requireTotalCount;

  /// Custom user parameters or context map.
  final Map<String, dynamic> customParams;

  const FitGridPlusLoadOptions({
    required this.skip,
    required this.take,
    int? page,
    int? pageSize,
    this.sort = const [],
    this.filters = const {},
    this.searchQuery = '',
    this.groupFields = const [],
    this.filterExpression,
    this.requireTotalCount = true,
    this.customParams = const {},
  }) : page = page ?? ((take > 0) ? (skip ~/ take) + 1 : 1),
       pageSize = pageSize ?? take;

  /// Primary sort column field name, or null if unsorted.
  String? get primarySortField => sort.isEmpty ? null : sort.first.field;

  /// Whether the primary sort column is sorted descending.
  bool get isPrimarySortDescending => sort.isNotEmpty && sort.first.descending;

  /// Builds a DevExtreme-compatible filter expression array combining all column [filters]
  /// (and optionally [searchQuery] across [searchableFields]) joined by `"and"`.
  List<dynamic>? toDevExtremeFilterExpression({
    List<String>? searchableFields,
  }) {
    final clauses = <List<dynamic>>[];
    if (filterExpression != null && filterExpression!.isNotEmpty) {
      clauses.add(filterExpression!);
    } else {
      for (final f in filters.values) {
        clauses.add(f.toDevExtremeFilter());
      }
    }
    if (searchQuery.trim().isNotEmpty &&
        searchableFields != null &&
        searchableFields.isNotEmpty) {
      final q = searchQuery.trim();
      if (searchableFields.length == 1) {
        clauses.add([searchableFields.first, 'contains', q]);
      } else {
        final searchOr = <dynamic>[];
        for (var i = 0; i < searchableFields.length; i++) {
          if (i > 0) searchOr.add('or');
          searchOr.add([searchableFields[i], 'contains', q]);
        }
        clauses.add(searchOr);
      }
    }
    if (clauses.isEmpty) return null;
    if (clauses.length == 1) return clauses.first;
    final combined = <dynamic>[];
    for (var i = 0; i < clauses.length; i++) {
      if (i > 0) combined.add('and');
      combined.add(clauses[i]);
    }
    return combined;
  }

  /// Serializes to a DevExtreme `LoadOptions` JSON map (`skip`, `take`, `requireTotalCount`, `sort`, `filter`, `searchValue`, `group`).
  Map<String, dynamic> toDevExtremeParams({List<String>? searchableFields}) {
    final dxFilter = toDevExtremeFilterExpression(
      searchableFields: searchableFields,
    );
    return {
      'skip': skip,
      'take': take,
      'requireTotalCount': requireTotalCount,
      if (sort.isNotEmpty)
        'sort': sort.map((s) => s.toDevExtremeJson()).toList(),
      'filter': ?dxFilter,
      if (searchQuery.trim().isNotEmpty) 'searchValue': searchQuery.trim(),
      if (groupFields.isNotEmpty)
        'group': groupFields.map((g) => {'selector': g}).toList(),
      ...customParams,
    };
  }

  /// Serializes to flat REST query parameters (`Map<String, String>`) suitable for `Uri.replace(queryParameters: ...)`.
  Map<String, String> toRestQueryParameters() {
    final params = <String, String>{
      'skip': '$skip',
      'take': '$take',
      'page': '$page',
      'pageSize': '$pageSize',
      'requireTotalCount': '$requireTotalCount',
    };
    if (sort.isNotEmpty) {
      params['sortBy'] = sort.map((s) => s.field).join(',');
      params['sortDir'] = sort
          .map((s) => s.descending ? 'desc' : 'asc')
          .join(',');
    }
    if (searchQuery.trim().isNotEmpty) {
      params['q'] = searchQuery.trim();
      params['search'] = searchQuery.trim();
    }
    for (final entry in filters.entries) {
      params['filter[${entry.key}][${entry.value.operator}]'] =
          entry.value.value?.toString() ?? '';
    }
    for (final entry in customParams.entries) {
      params[entry.key] = entry.value?.toString() ?? '';
    }
    return params;
  }

  @override
  String toString() =>
      'FitGridPlusLoadOptions(skip: $skip, take: $take, page: $page, sort: $sort, filters: ${filters.length}, search: "$searchQuery")';
}

/// DevExtreme-style `LoadResult` returned by an async paged data loader.
@immutable
class FitGridPlusLoadResult {
  /// The rows for the requested page (`data` in DevExtreme).
  final List<Map<String, dynamic>> rows;

  /// Total number of matching records across all pages on the server (`totalCount` in DevExtreme).
  final int totalCount;

  /// Optional server-computed aggregate summary values (e.g. `{'sales': 125430.50}`).
  final Map<String, dynamic>? summary;

  /// Optional group count when server-side grouping is used.
  final int? groupCount;

  const FitGridPlusLoadResult({
    required this.rows,
    required this.totalCount,
    this.summary,
    this.groupCount,
  });

  /// Alias for [rows] matching DevExtreme's `data` property.
  List<Map<String, dynamic>> get data => rows;

  /// Parses a standard DevExtreme / REST response JSON map (`{"data": [...], "totalCount": 1000}`).
  factory FitGridPlusLoadResult.fromJson(Map<String, dynamic> json) {
    final rawList =
        (json['data'] ?? json['rows'] ?? json['items'] ?? const <dynamic>[])
            as List;
    final parsedRows = rawList
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final total =
        (json['totalCount'] ??
                json['total'] ??
                json['count'] ??
                parsedRows.length)
            as int;
    return FitGridPlusLoadResult(
      rows: parsedRows,
      totalCount: total,
      summary: json['summary'] is Map
          ? Map<String, dynamic>.from(json['summary'] as Map)
          : null,
      groupCount: json['groupCount'] as int?,
    );
  }
}

/// Signature for a DevExtreme-style async paged data loader function.
typedef FitGridPlusAsyncLoadCallback = Future<FitGridPlusLoadResult> Function(
  FitGridPlusLoadOptions options,
);

/// DevExtreme-style Asynchronous Server-Side Paged, Filtered, and Sorted DataSource for [FitGridPlus].
///
/// Whenever the user navigates pages, changes page size, sorts by single or multiple columns,
/// types in the inline column filter row, or searches in the global toolbar, [AsyncPagedFitGridPlusDataSource]
/// automatically invokes [load] with structured [FitGridPlusLoadOptions] (`skip`, `take`, `sort`, `filters`, `searchQuery`)
/// and updates the DataGrid with the returned page of rows and `totalCount`.
///
/// Also supports optional remote CRUD callbacks ([insert], [update], [remove]) similar to DevExtreme `CustomStore`.
class AsyncPagedFitGridPlusDataSource extends FitGridPlusDataSource {
  @override
  final List<FitGridPlusColumn> columns;

  @override
  final bool isReadonly;

  /// Asynchronous loader callback receiving [FitGridPlusLoadOptions] and returning [FitGridPlusLoadResult].
  final FitGridPlusAsyncLoadCallback load;

  /// Optional remote insert handler (`CustomStore.insert`).
  final Future<Map<String, dynamic>?> Function(Map<String, dynamic> values)?
  insert;

  /// Optional remote update handler (`CustomStore.update`).
  final Future<Map<String, dynamic>?> Function(
    Object key,
    Map<String, dynamic> values,
  )?
  update;

  /// Optional remote delete handler (`CustomStore.remove`).
  final Future<bool> Function(Object key, Map<String, dynamic> row)? remove;

  /// Optional primary key field name (default: `'id'`).
  final String keyField;

  /// Initial page size (default: `25`).
  final int initialPageSize;

  List<Map<String, dynamic>> _currentPageRows = const [];
  int _totalCount = 0;
  Map<String, dynamic>? _summary;
  bool _isLoading = false;
  Object? _error;
  FitGridPlusLoadOptions? _lastOptions;
  int _generation = 0;

  AsyncPagedFitGridPlusDataSource({
    required this.columns,
    required this.load,
    this.insert,
    this.update,
    this.remove,
    this.keyField = 'id',
    this.initialPageSize = 25,
    this.isReadonly = false,
    int initialTotalCount = 0,
  }) : _totalCount = initialTotalCount;

  /// Rows currently loaded for the active page.
  List<Map<String, dynamic>> get currentPageRows =>
      List.unmodifiable(_currentPageRows);

  @override
  int get totalRowCount => _totalCount;

  /// Optional server-computed summary values from the most recent [FitGridPlusLoadResult].
  Map<String, dynamic>? get summary => _summary;

  /// Whether an asynchronous page request is currently in flight.
  bool get isLoading => _isLoading;

  /// Error from the last load operation, if any.
  Object? get error => _error;

  /// The [FitGridPlusLoadOptions] used in the most recent request.
  FitGridPlusLoadOptions? get lastOptions => _lastOptions;

  /// Executes an asynchronous page load with the provided [options].
  ///
  /// Drops stale responses if a newer request was triggered while in flight.
  Future<FitGridPlusLoadResult> loadPage(FitGridPlusLoadOptions options) async {
    final gen = ++_generation;
    _lastOptions = options;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await load(options);
      if (gen != _generation) {
        return result;
      }
      _currentPageRows = result.rows
          .map((r) => Map<String, dynamic>.from(r))
          .toList();
      _totalCount = result.totalCount;
      _summary = result.summary;
      _isLoading = false;
      _error = null;
      notifyListeners();
      return result;
    } catch (e) {
      if (gen == _generation) {
        _error = e;
        _isLoading = false;
        notifyListeners();
      }
      rethrow;
    }
  }

  /// Reloads the current page using the last [FitGridPlusLoadOptions] (or page 1 if never loaded).
  Future<FitGridPlusLoadResult> reload() {
    final opts =
        _lastOptions ?? FitGridPlusLoadOptions(skip: 0, take: initialPageSize);
    return loadPage(opts);
  }

  @override
  Future<List<Map<String, dynamic>>> fetchRows() async {
    final opts =
        _lastOptions ?? FitGridPlusLoadOptions(skip: 0, take: initialPageSize);
    final res = await loadPage(opts);
    return res.rows;
  }

  @override
  Future<List<Map<String, dynamic>>> getSampleData({int limit = 5}) async {
    if (_currentPageRows.isNotEmpty) {
      return _currentPageRows.take(limit).toList();
    }
    final res = await loadPage(FitGridPlusLoadOptions(skip: 0, take: limit));
    return res.rows.take(limit).toList();
  }

  /// Helper that simulates a DevExtreme-style remote server over an in-memory [dataset],
  /// performing server-side filtering, global search, multi-column sorting, summary calculation,
  /// and `skip`/`take` slicing with an optional simulated network [delay].
  static FitGridPlusLoadResult executeInMemoryServer(
    List<Map<String, dynamic>> dataset,
    FitGridPlusLoadOptions options, {
    List<FitGridPlusColumn>? columns,
  }) {
    Iterable<Map<String, dynamic>> working = dataset;

    // 1. Global search query
    final q = options.searchQuery.trim().toLowerCase();
    if (q.isNotEmpty) {
      working = working.where((row) {
        if (columns != null && columns.isNotEmpty) {
          for (final col in columns) {
            final val = row[col.field]?.toString().toLowerCase() ?? '';
            if (val.contains(q)) return true;
          }
          return false;
        }
        return row.values.any(
          (v) => v?.toString().toLowerCase().contains(q) ?? false,
        );
      });
    }

    // 2. Column filters or nested filter expression
    if (options.filterExpression != null &&
        options.filterExpression!.isNotEmpty) {
      final node = FitGridPlusFilterNode.fromExpression(
        options.filterExpression,
      );
      if (node != null) {
        final effectiveCols = columns ?? const <FitGridPlusColumn>[];
        working = working.where(
          (row) => FitGridPlusFilterEvaluator.matches(
            row,
            node,
            columns: effectiveCols,
          ),
        );
      }
    } else if (options.filters.isNotEmpty) {
      working = working.where((row) {
        for (final filter in options.filters.values) {
          if (!_matchesFilter(row[filter.field], filter)) {
            return false;
          }
        }
        return true;
      });
    }

    final filteredList = working.toList();
    final totalCount = filteredList.length;

    // 3. Multi-column sorting
    if (options.sort.isNotEmpty) {
      filteredList.sort((a, b) {
        for (final s in options.sort) {
          final va = a[s.field];
          final vb = b[s.field];
          final cmp = _compareDynamic(va, vb);
          if (cmp != 0) {
            return s.descending ? -cmp : cmp;
          }
        }
        return 0;
      });
    }

    // 4. Optional aggregate summaries across all matching records
    Map<String, dynamic>? summary;
    if (columns != null) {
      final sumMap = <String, dynamic>{};
      for (final col in columns) {
        if (col.aggregateType != FitGridPlusAggregateType.none) {
          final nums = <num>[];
          for (final r in filteredList) {
            final v = r[col.field];
            if (v is num) {
              nums.add(v);
            } else if (v != null) {
              final p = num.tryParse(
                v.toString().replaceAll(RegExp(r'[^0-9.-]'), ''),
              );
              if (p != null) nums.add(p);
            }
          }
          if (nums.isNotEmpty) {
            switch (col.aggregateType) {
              case FitGridPlusAggregateType.sum:
                sumMap[col.field] = nums.reduce((a, b) => a + b);
                break;
              case FitGridPlusAggregateType.average:
                sumMap[col.field] = nums.reduce((a, b) => a + b) / nums.length;
                break;
              case FitGridPlusAggregateType.min:
                sumMap[col.field] = nums.reduce((a, b) => a < b ? a : b);
                break;
              case FitGridPlusAggregateType.max:
                sumMap[col.field] = nums.reduce((a, b) => a > b ? a : b);
                break;
              case FitGridPlusAggregateType.count:
                sumMap[col.field] = filteredList.length;
                break;
              case FitGridPlusAggregateType.none:
                break;
            }
          } else if (col.aggregateType == FitGridPlusAggregateType.count) {
            sumMap[col.field] = filteredList.length;
          }
        }
      }
      if (sumMap.isNotEmpty) summary = sumMap;
    }

    // 5. Paging (skip & take)
    final skip = options.skip.clamp(0, totalCount);
    final take = options.take <= 0 ? totalCount : options.take;
    final pageRows = filteredList.skip(skip).take(take).toList();

    return FitGridPlusLoadResult(
      rows: pageRows,
      totalCount: totalCount,
      summary: summary,
    );
  }

  static bool _matchesFilter(
    dynamic rawValue,
    FitGridPlusFilterDescriptor filter,
  ) {
    final op = filter.operator
        .toLowerCase()
        .replaceAll('_', '')
        .replaceAll(' ', '');
    final strVal = rawValue?.toString() ?? '';
    final strLower = strVal.toLowerCase();
    final targetStr = filter.value?.toString() ?? '';
    final targetLower = targetStr.toLowerCase();

    if (op == 'isempty') return strVal.trim().isEmpty;
    if (op == 'isnotempty') return strVal.trim().isNotEmpty;

    if (op == 'inlist' || op == 'in' || op == 'oneof') {
      final candidates = filter.values.isNotEmpty
          ? filter.values.map((e) => e.toLowerCase()).toSet()
          : targetLower
                .split(RegExp(r'\s*,\s*|\s+or\s+'))
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toSet();
      if (candidates.isEmpty) return true;
      return candidates.any((c) => strLower == c || strLower.contains(c));
    }

    final numVal = rawValue is num
        ? rawValue
        : num.tryParse(strVal.replaceAll(RegExp(r'[^0-9.-]'), ''));
    final numTarget = filter.value is num
        ? filter.value as num
        : num.tryParse(targetStr.replaceAll(RegExp(r'[^0-9.-]'), ''));

    switch (op) {
      case 'equals':
      case 'eq':
      case '=':
      case '==':
        if (numVal != null && numTarget != null) return numVal == numTarget;
        return strLower == targetLower;
      case 'notequals':
      case 'neq':
      case '!=':
      case '<>':
        if (numVal != null && numTarget != null) return numVal != numTarget;
        return strLower != targetLower;
      case 'startswith':
        return strLower.startsWith(targetLower);
      case 'endswith':
        return strLower.endsWith(targetLower);
      case 'notcontains':
      case 'doesnotcontain':
        return !strLower.contains(targetLower);
      case 'greaterthan':
      case 'gt':
      case '>':
        if (numVal != null && numTarget != null) return numVal > numTarget;
        return strLower.compareTo(targetLower) > 0;
      case 'greaterorequal':
      case 'greaterthanorequalto':
      case 'gte':
      case '>=':
        if (numVal != null && numTarget != null) return numVal >= numTarget;
        return strLower.compareTo(targetLower) >= 0;
      case 'lessthan':
      case 'lt':
      case '<':
        if (numVal != null && numTarget != null) return numVal < numTarget;
        return strLower.compareTo(targetLower) < 0;
      case 'lessorequal':
      case 'lessthanorequalto':
      case 'lte':
      case '<=':
        if (numVal != null && numTarget != null) return numVal <= numTarget;
        return strLower.compareTo(targetLower) <= 0;
      case 'between':
        final numTarget2 = filter.value2 is num
            ? filter.value2 as num
            : num.tryParse(
                (filter.value2?.toString() ?? '').replaceAll(
                  RegExp(r'[^0-9.-]'),
                  '',
                ),
              );
        if (numVal != null && numTarget != null && numTarget2 != null) {
          return numVal >= numTarget && numVal <= numTarget2;
        }
        return true;
      case 'contains':
      default:
        return strLower.contains(targetLower);
    }
  }

  static int _compareDynamic(dynamic a, dynamic b) {
    if (a == null && b == null) return 0;
    if (a == null) return -1;
    if (b == null) return 1;
    if (a is num && b is num) return a.compareTo(b);
    if (a is DateTime && b is DateTime) return a.compareTo(b);
    if (a is bool && b is bool) return (a ? 1 : 0).compareTo(b ? 1 : 0);
    final na = num.tryParse(a.toString().replaceAll(RegExp(r'[^0-9.-]'), ''));
    final nb = num.tryParse(b.toString().replaceAll(RegExp(r'[^0-9.-]'), ''));
    if (na != null &&
        nb != null &&
        !a.toString().contains('-') &&
        !b.toString().contains('-')) {
      return na.compareTo(nb);
    }
    return a.toString().toLowerCase().compareTo(b.toString().toLowerCase());
  }
}

/// Abstract contract for data sources feeding [FitGridPlus].
///
/// Supports client-side in-memory collections as well as remote/server-side pageable sources.
abstract class FitGridPlusDataSource with ChangeNotifier {
  /// Column definitions for the grid.
  List<FitGridPlusColumn> get columns;

  /// Whether this data source is strictly read-only.
  bool get isReadonly => false;

  /// Total count of rows across all pages (or currently loaded rows).
  int get totalRowCount;

  /// Fetches rows to be displayed in the grid.
  Future<List<Map<String, dynamic>>> fetchRows();

  /// Retrieves a lightweight JSON sample of rows.
  Future<List<Map<String, dynamic>>> getSampleData({int limit = 5});
}

/// In-memory client-side data source for [FitGridPlus].
class LocalFitGridPlusDataSource extends FitGridPlusDataSource {
  @override
  final List<FitGridPlusColumn> columns;

  @override
  final bool isReadonly;

  List<Map<String, dynamic>> _data;

  LocalFitGridPlusDataSource({
    required this.columns,
    required List<Map<String, dynamic>> initialData,
    this.isReadonly = false,
  }) : _data = List<Map<String, dynamic>>.from(initialData);

  @override
  int get totalRowCount => _data.length;

  /// Direct access to underlying data maps.
  List<Map<String, dynamic>> get data => List.unmodifiable(_data);

  /// Updates or replaces the local dataset and notifies listeners.
  void setData(List<Map<String, dynamic>> newData) {
    _data = List<Map<String, dynamic>>.from(newData);
    notifyListeners();
  }

  @override
  Future<List<Map<String, dynamic>>> fetchRows() async {
    return _data;
  }

  @override
  Future<List<Map<String, dynamic>>> getSampleData({int limit = 5}) async {
    return _data.take(limit).toList();
  }
}

/// Dynamic page fetch function signature.
typedef FitGridPlusPaginationFetch =
    Future<List<Map<String, dynamic>>> Function({
      required int page,
      required int pageSize,
      String? sortColumn,
      bool descending,
      String? searchQuery,
    });

/// Server-side / partial data lazy pagination data source for [FitGridPlus].
class LazyFitGridPlusDataSource extends FitGridPlusDataSource {
  @override
  final List<FitGridPlusColumn> columns;

  /// Callback invoked when a page of data, sorting, or filtering is requested.
  final FitGridPlusPaginationFetch fetch;

  /// Optional function returning total count of records across the entire dataset.
  final int Function()? totalRowCountGetter;

  /// Optional sample data.
  final List<Map<String, dynamic>>? sampleData;

  LazyFitGridPlusDataSource({
    required this.columns,
    required this.fetch,
    this.totalRowCountGetter,
    this.sampleData,
  });

  @override
  int get totalRowCount => totalRowCountGetter?.call() ?? 0;

  @override
  Future<List<Map<String, dynamic>>> fetchRows() async {
    return fetch(page: 1, pageSize: 100);
  }

  @override
  Future<List<Map<String, dynamic>>> getSampleData({int limit = 5}) async {
    if (sampleData != null && sampleData!.isNotEmpty) {
      return sampleData!.take(limit).toList();
    }
    try {
      final initialRes = await fetch(page: 1, pageSize: limit);
      return initialRes.take(limit).toList();
    } catch (_) {
      return <Map<String, dynamic>>[];
    }
  }
}
