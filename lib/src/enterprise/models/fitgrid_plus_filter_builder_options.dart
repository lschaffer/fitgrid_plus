import 'package:material_ui/material_ui.dart';

import 'fitgrid_plus_column.dart';
import 'fitgrid_plus_filter_expression.dart';

/// Defines a custom filter operation usable inside the Filter Builder.
class FitGridPlusCustomFilterOperation {
  /// Unique identifier used in filter expressions (e.g. `'isZero'`, `'weekends'`).
  final String name;

  /// Human-readable operation caption shown in the operation menu.
  final String caption;

  /// Column data types this operation applies to. Null enables it for all types.
  final Set<FitGridPlusColumnType>? dataTypes;

  /// Whether this operation accepts an operand value. Set to `false` for unary checks.
  final bool hasValue;

  /// Optional icon shown beside the caption in the operation selector.
  final IconData? icon;

  /// Optional compiler returning a standard filter expression array for this operation.
  final List<dynamic>? Function(dynamic filterValue, FitGridPlusColumn column)?
  calculateFilterExpression;

  /// Optional direct predicate evaluator for in-memory row matching.
  final bool Function(
    dynamic cellValue,
    dynamic filterValue,
    Map<String, dynamic> row,
    FitGridPlusColumn column,
  )?
  evaluate;

  /// Optional custom display formatter for the bottom Filter Panel text.
  final String Function(dynamic filterValue, FitGridPlusColumn column)?
  customizeText;

  /// Optional custom value editor widget builder when [hasValue] is `true`.
  final Widget Function(
    BuildContext context,
    dynamic value,
    ValueChanged<dynamic> onChanged,
    FitGridPlusColumn column,
  )?
  editorBuilder;

  const FitGridPlusCustomFilterOperation({
    required this.name,
    required this.caption,
    this.dataTypes,
    this.hasValue = true,
    this.icon,
    this.calculateFilterExpression,
    this.evaluate,
    this.customizeText,
    this.editorBuilder,
  });

  /// Whether this operation applies to columns of [type].
  bool supportsType(FitGridPlusColumnType type) =>
      dataTypes == null || dataTypes!.contains(type);
}

/// Optional per-field overrides for the Filter Builder.
class FitGridPlusFilterBuilderField {
  final String field;
  final String? caption;
  final FitGridPlusColumnType? type;
  final List<String>? filterOperations;
  final String? defaultFilterOperation;
  final List<String>? lookupValues;
  final Widget Function(
    BuildContext context,
    dynamic value,
    ValueChanged<dynamic> onChanged,
  )?
  editorBuilder;

  const FitGridPlusFilterBuilderField({
    required this.field,
    this.caption,
    this.type,
    this.filterOperations,
    this.defaultFilterOperation,
    this.lookupValues,
    this.editorBuilder,
  });
}

/// Configuration options for the integrated Filter Builder condition tree.
class FitGridPlusFilterBuilderOptions {
  /// Allowed logical group operations in the Filter Builder menu.
  final List<FitGridPlusFilterGroupOperation> groupOperations;

  /// Additional custom operations available in condition operation pickers.
  final List<FitGridPlusCustomFilterOperation> customOperations;

  /// Optional field metadata overrides. When null, filterable grid columns are used.
  final List<FitGridPlusFilterBuilderField>? fields;

  /// Maximum allowed nesting depth for groups (null = unlimited).
  final int? maxGroupLevel;

  const FitGridPlusFilterBuilderOptions({
    this.groupOperations = FitGridPlusFilterGroupOperation.values,
    this.customOperations = const [],
    this.fields,
    this.maxGroupLevel,
  });

  FitGridPlusFilterBuilderOptions copyWith({
    List<FitGridPlusFilterGroupOperation>? groupOperations,
    List<FitGridPlusCustomFilterOperation>? customOperations,
    List<FitGridPlusFilterBuilderField>? fields,
    int? maxGroupLevel,
  }) {
    return FitGridPlusFilterBuilderOptions(
      groupOperations: groupOperations ?? this.groupOperations,
      customOperations: customOperations ?? this.customOperations,
      fields: fields ?? this.fields,
      maxGroupLevel: maxGroupLevel ?? this.maxGroupLevel,
    );
  }
}

/// Configuration options for the modal Filter Builder popup dialog.
class FitGridPlusFilterBuilderPopupOptions {
  /// Title displayed in the Filter Builder dialog header.
  final String title;

  /// Preferred dialog width on desktop and tablet viewports.
  final double width;

  /// Maximum dialog height on desktop and tablet viewports.
  final double maxHeight;

  /// Label for the primary confirmation button.
  final String okText;

  /// Label for the cancellation button.
  final String cancelText;

  /// Whether to show a live expression preview strip inside the dialog.
  final bool showExpressionPreview;

  /// Whether to present the dialog full-screen on compact viewports (`< 600px`).
  final bool fullscreenOnMobile;

  const FitGridPlusFilterBuilderPopupOptions({
    this.title = 'Filter Builder',
    this.width = 580,
    this.maxHeight = 520,
    this.okText = 'OK',
    this.cancelText = 'Cancel',
    this.showExpressionPreview = false,
    this.fullscreenOnMobile = true,
  });

  FitGridPlusFilterBuilderPopupOptions copyWith({
    String? title,
    double? width,
    double? maxHeight,
    String? okText,
    String? cancelText,
    bool? showExpressionPreview,
    bool? fullscreenOnMobile,
  }) {
    return FitGridPlusFilterBuilderPopupOptions(
      title: title ?? this.title,
      width: width ?? this.width,
      maxHeight: maxHeight ?? this.maxHeight,
      okText: okText ?? this.okText,
      cancelText: cancelText ?? this.cancelText,
      showExpressionPreview:
          showExpressionPreview ?? this.showExpressionPreview,
      fullscreenOnMobile: fullscreenOnMobile ?? this.fullscreenOnMobile,
    );
  }
}

/// Configuration options for the bottom Filter Panel bar.
class FitGridPlusFilterPanelOptions {
  /// Whether the bottom Filter Panel is visible.
  final bool visible;

  /// Initial enabled state of the filter toggle checkbox.
  final bool filterEnabled;

  /// Prompt text displayed when no UI filter is active.
  final String createFilterText;

  /// Label for the clear action button.
  final String clearFilterText;

  /// Whether to render the right-aligned Clear button when a filter is active.
  final bool showClearButton;

  /// Optional formatter customizing the active filter summary text.
  final String Function(
    String defaultText,
    List<dynamic>? filterExpression,
  )?
  customizeText;

  const FitGridPlusFilterPanelOptions({
    this.visible = true,
    this.filterEnabled = true,
    this.createFilterText = 'Create Filter',
    this.clearFilterText = 'Clear',
    this.showClearButton = true,
    this.customizeText,
  });

  FitGridPlusFilterPanelOptions copyWith({
    bool? visible,
    bool? filterEnabled,
    String? createFilterText,
    String? clearFilterText,
    bool? showClearButton,
    String Function(String defaultText, List<dynamic>? filterExpression)?
    customizeText,
  }) {
    return FitGridPlusFilterPanelOptions(
      visible: visible ?? this.visible,
      filterEnabled: filterEnabled ?? this.filterEnabled,
      createFilterText: createFilterText ?? this.createFilterText,
      clearFilterText: clearFilterText ?? this.clearFilterText,
      showClearButton: showClearButton ?? this.showClearButton,
      customizeText: customizeText ?? this.customizeText,
    );
  }
}

/// Evaluates [FitGridPlusFilterNode] trees against row maps and expands custom operations.
class FitGridPlusFilterEvaluator {
  FitGridPlusFilterEvaluator._();

  static const int _maxDepth = 10;

  /// Returns whether [row] satisfies [node].
  static bool matches(
    Map<String, dynamic> row,
    FitGridPlusFilterNode node, {
    required List<FitGridPlusColumn> columns,
    List<FitGridPlusCustomFilterOperation> customOperations = const [],
    int depth = 0,
  }) {
    if (depth > _maxDepth) return true;

    if (node is FitGridPlusFilterGroup) {
      if (node.children.isEmpty) return true;
      final isOr =
          node.groupOperation == FitGridPlusFilterGroupOperation.or ||
          node.groupOperation == FitGridPlusFilterGroupOperation.notOr;
      bool combined;
      if (isOr) {
        combined = false;
        for (final child in node.children) {
          if (matches(
            row,
            child,
            columns: columns,
            customOperations: customOperations,
            depth: depth + 1,
          )) {
            combined = true;
            break;
          }
        }
      } else {
        combined = true;
        for (final child in node.children) {
          if (!matches(
            row,
            child,
            columns: columns,
            customOperations: customOperations,
            depth: depth + 1,
          )) {
            combined = false;
            break;
          }
        }
      }
      return node.groupOperation.isNegated ? !combined : combined;
    }

    if (node is FitGridPlusFilterCondition) {
      return _matchesCondition(
        row,
        node,
        columns: columns,
        customOperations: customOperations,
        depth: depth,
      );
    }

    return true;
  }

  /// Expands any custom operations that define `calculateFilterExpression`
  /// into standard expression nodes (useful for remote serialization).
  static FitGridPlusFilterNode? expandCustomOperations(
    FitGridPlusFilterNode node, {
    required List<FitGridPlusColumn> columns,
    List<FitGridPlusCustomFilterOperation> customOperations = const [],
    int depth = 0,
  }) {
    if (depth > _maxDepth) return node;

    if (node is FitGridPlusFilterGroup) {
      final expanded = <FitGridPlusFilterNode>[];
      for (final child in node.children) {
        final next = expandCustomOperations(
          child,
          columns: columns,
          customOperations: customOperations,
          depth: depth + 1,
        );
        if (next != null) expanded.add(next);
      }
      if (expanded.isEmpty) return null;
      return FitGridPlusFilterGroup(
        groupOperation: node.groupOperation,
        children: expanded,
      );
    }

    if (node is FitGridPlusFilterCondition) {
      final custom = customOperations
          .where((c) => c.name == node.operation)
          .firstOrNull;
      if (custom != null && custom.calculateFilterExpression != null) {
        final col = _findColumn(columns, node.field);
        final compiled = custom.calculateFilterExpression!(node.value, col);
        if (compiled != null) {
          final parsed = FitGridPlusFilterNode.fromExpression(
            compiled,
            customOperations: customOperations,
          );
          if (parsed != null) {
            return expandCustomOperations(
              parsed,
              columns: columns,
              customOperations: customOperations,
              depth: depth + 1,
            );
          }
        }
      }
      return node;
    }

    return node;
  }

  static FitGridPlusColumn _findColumn(
    List<FitGridPlusColumn> columns,
    String field,
  ) {
    final clean = field.toLowerCase();
    for (final col in columns) {
      if (col.field == field || col.field.toLowerCase() == clean) {
        return col;
      }
    }
    return FitGridPlusColumn(field: field, title: field);
  }

  static dynamic _lookupRawValue(Map<String, dynamic> row, String field) {
    if (row.containsKey(field)) return row[field];
    final lower = field.toLowerCase();
    for (final entry in row.entries) {
      if (entry.key.toLowerCase() == lower) return entry.value;
    }
    return null;
  }

  static bool _matchesCondition(
    Map<String, dynamic> row,
    FitGridPlusFilterCondition cond, {
    required List<FitGridPlusColumn> columns,
    required List<FitGridPlusCustomFilterOperation> customOperations,
    required int depth,
  }) {
    final col = _findColumn(columns, cond.field);
    final raw = _lookupRawValue(row, col.field);

    // Check custom operation first
    final custom = customOperations
        .where((c) => c.name == cond.operation)
        .firstOrNull;
    if (custom != null) {
      if (custom.evaluate != null) {
        return custom.evaluate!(raw, cond.value, row, col);
      }
      if (custom.calculateFilterExpression != null) {
        final compiled = custom.calculateFilterExpression!(cond.value, col);
        if (compiled != null) {
          final parsed = FitGridPlusFilterNode.fromExpression(
            compiled,
            customOperations: customOperations,
          );
          if (parsed != null) {
            return matches(
              row,
              parsed,
              columns: columns,
              customOperations: customOperations,
              depth: depth + 1,
            );
          }
        }
      }
      return true;
    }

    final op = FitGridPlusFilterOperations.normalize(cond.operation);

    if (op == FitGridPlusFilterOperations.isBlank) {
      return raw == null || raw.toString().trim().isEmpty;
    }
    if (op == FitGridPlusFilterOperations.isNotBlank) {
      return raw != null && raw.toString().trim().isNotEmpty;
    }

    if (op == FitGridPlusFilterOperations.anyOf ||
        op == FitGridPlusFilterOperations.noneOf) {
      final items = _extractMultiValues(cond.value);
      if (items.isEmpty) return true;
      final inSet = _matchesAnyValue(raw, items, col.type);
      return op == FitGridPlusFilterOperations.anyOf ? inSet : !inSet;
    }

    if (op == FitGridPlusFilterOperations.between) {
      final low = cond.value;
      final high = cond.value2;
      if (low == null || high == null) return true;
      final cmpLow = _compareTyped(raw, low, col.type);
      final cmpHigh = _compareTyped(raw, high, col.type);
      if (cmpLow == null || cmpHigh == null) return false;
      return cmpLow >= 0 && cmpHigh <= 0;
    }

    final target = cond.value;
    if (target == null) return true;

    // Text-specific string operators
    final rawStr = raw == null ? '' : col.formatDisplayValue(raw);
    final rawLower = rawStr.toLowerCase();
    final plainRawLower = raw?.toString().toLowerCase() ?? '';
    final targetLower = target.toString().toLowerCase();

    switch (op) {
      case FitGridPlusFilterOperations.contains:
        return plainRawLower.contains(targetLower) ||
            rawLower.contains(targetLower);
      case FitGridPlusFilterOperations.notContains:
        return !plainRawLower.contains(targetLower) &&
            !rawLower.contains(targetLower);
      case FitGridPlusFilterOperations.startsWith:
        return plainRawLower.startsWith(targetLower) ||
            rawLower.startsWith(targetLower);
      case FitGridPlusFilterOperations.endsWith:
        return plainRawLower.endsWith(targetLower) ||
            rawLower.endsWith(targetLower);
      case FitGridPlusFilterOperations.equals:
        if (raw == null) return false;
        final cmp = _compareTyped(raw, target, col.type);
        if (cmp != null) return cmp == 0;
        return plainRawLower == targetLower;
      case FitGridPlusFilterOperations.notEquals:
        if (raw == null) return true;
        final cmp = _compareTyped(raw, target, col.type);
        if (cmp != null) return cmp != 0;
        return plainRawLower != targetLower;
      case FitGridPlusFilterOperations.greaterThan:
        final cmp = _compareTyped(raw, target, col.type);
        return cmp != null && cmp > 0;
      case FitGridPlusFilterOperations.greaterOrEqual:
        final cmp = _compareTyped(raw, target, col.type);
        return cmp != null && cmp >= 0;
      case FitGridPlusFilterOperations.lessThan:
        final cmp = _compareTyped(raw, target, col.type);
        return cmp != null && cmp < 0;
      case FitGridPlusFilterOperations.lessOrEqual:
        final cmp = _compareTyped(raw, target, col.type);
        return cmp != null && cmp <= 0;
      default:
        return plainRawLower.contains(targetLower);
    }
  }

  static List<dynamic> _extractMultiValues(dynamic value) {
    if (value == null) return const [];
    if (value is Iterable) return value.toList();
    if (value is String) {
      if (value.trim().isEmpty) return const [];
      return value
          .split(RegExp(r'\s*,\s*'))
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return [value];
  }

  static bool _matchesAnyValue(
    dynamic raw,
    List<dynamic> candidates,
    FitGridPlusColumnType type,
  ) {
    if (raw == null) return false;
    for (final c in candidates) {
      final cmp = _compareTyped(raw, c, type);
      if (cmp == 0) return true;
    }
    return false;
  }

  static int? _compareTyped(
    dynamic raw,
    dynamic target,
    FitGridPlusColumnType type,
  ) {
    if (raw == null) return null;

    if (type == FitGridPlusColumnType.number ||
        type == FitGridPlusColumnType.currency) {
      final na = _extractNum(raw);
      final nb = _extractNum(target);
      if (na != null && nb != null) return na.compareTo(nb);
      return null;
    }

    if (type == FitGridPlusColumnType.date ||
        type == FitGridPlusColumnType.datetime) {
      final da = _extractDate(raw);
      final db = _extractDate(target);
      if (da != null && db != null) {
        if (type == FitGridPlusColumnType.date) {
          return DateTime(da.year, da.month, da.day).compareTo(
            DateTime(db.year, db.month, db.day),
          );
        }
        return da.compareTo(db);
      }
      return null;
    }

    if (type == FitGridPlusColumnType.boolean) {
      final ba = _extractBool(raw);
      final bb = _extractBool(target);
      if (ba != null && bb != null) {
        return (ba ? 1 : 0).compareTo(bb ? 1 : 0);
      }
      return null;
    }

    // Fallback: if both values are numbers or dates even on untyped/text columns
    if (raw is num && target is num) return raw.compareTo(target);
    if (raw is DateTime && target is DateTime) return raw.compareTo(target);

    return raw
        .toString()
        .toLowerCase()
        .trim()
        .compareTo(target.toString().toLowerCase().trim());
  }

  static num? _extractNum(dynamic v) {
    if (v == null) return null;
    if (v is num) return v;
    final cleaned = v.toString().replaceAll(RegExp(r'[^0-9.-]'), '');
    if (cleaned.isEmpty) return null;
    return num.tryParse(cleaned);
  }

  static DateTime? _extractDate(dynamic v) {
    if (v == null) return null;
    if (v is DateTime) return v;
    return DateTime.tryParse(v.toString().trim());
  }

  static bool? _extractBool(dynamic v) {
    if (v is bool) return v;
    final s = v?.toString().toLowerCase().trim();
    if (s == 'true' || s == '1' || s == 'yes') return true;
    if (s == 'false' || s == '0' || s == 'no') return false;
    return null;
  }
}
