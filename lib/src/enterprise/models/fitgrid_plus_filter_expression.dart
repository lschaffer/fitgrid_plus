import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../../core/fitgrid_table.dart';
import 'fitgrid_plus_column.dart';
import 'fitgrid_plus_filter_builder_options.dart';

/// Logical group operators combining conditions or nested groups in a filter tree.
enum FitGridPlusFilterGroupOperation {
  and,
  or,
  notAnd,
  notOr;

  /// Human-readable caption displayed in the filter builder and filter panel.
  String get label => switch (this) {
    and => 'And',
    or => 'Or',
    notAnd => 'Not And',
    notOr => 'Not Or',
  };

  /// Binary connector token emitted into array filter expressions.
  String get binaryToken => switch (this) {
    and || notAnd => 'and',
    or || notOr => 'or',
  };

  /// Whether this group negates its combined child result.
  bool get isNegated => this == notAnd || this == notOr;

  /// Parses a group connector string (`'and'`, `'or'`, `'notAnd'`, `'notOr'`).
  static FitGridPlusFilterGroupOperation? tryParse(String token) {
    final clean = token.trim().toLowerCase().replaceAll(RegExp(r'[\s_-]+'), '');
    return switch (clean) {
      'and' || '&&' => FitGridPlusFilterGroupOperation.and,
      'or' || '||' => FitGridPlusFilterGroupOperation.or,
      'notand' || '!and' => FitGridPlusFilterGroupOperation.notAnd,
      'notor' || '!or' => FitGridPlusFilterGroupOperation.notOr,
      _ => null,
    };
  }
}

/// Standard filter operation identifiers and helpers for [FitGridPlusFilterCondition].
class FitGridPlusFilterOperations {
  FitGridPlusFilterOperations._();

  static const String equals = '=';
  static const String notEquals = '<>';
  static const String lessThan = '<';
  static const String lessOrEqual = '<=';
  static const String greaterThan = '>';
  static const String greaterOrEqual = '>=';
  static const String between = 'between';
  static const String contains = 'contains';
  static const String notContains = 'notcontains';
  static const String startsWith = 'startswith';
  static const String endsWith = 'endswith';
  static const String anyOf = 'anyof';
  static const String noneOf = 'noneof';
  static const String isBlank = 'isblank';
  static const String isNotBlank = 'isnotblank';

  static const Set<String> standardOperations = <String>{
    equals,
    notEquals,
    lessThan,
    lessOrEqual,
    greaterThan,
    greaterOrEqual,
    between,
    contains,
    notContains,
    startsWith,
    endsWith,
    anyOf,
    noneOf,
    isBlank,
    isNotBlank,
  };

  /// Normalizes operator aliases to canonical operation identifiers.
  ///
  /// Unknown names are preserved as-is so custom operations remain intact.
  static String normalize(String op) {
    final trimmed = op.trim();
    final clean = trimmed.toLowerCase().replaceAll(RegExp(r'[\s_-]+'), '');
    return switch (clean) {
      '=' || '==' || 'eq' || 'equals' => equals,
      '<>' ||
      '!=' ||
      'neq' ||
      'ne' ||
      'notequals' ||
      'doesnotequal' => notEquals,
      '<' || 'lt' || 'lessthan' || 'islessthan' => lessThan,
      '<=' ||
      'lte' ||
      'lessorequal' ||
      'lessthanorequalto' ||
      'islessthanorequalto' => lessOrEqual,
      '>' || 'gt' || 'greaterthan' || 'isgreaterthan' => greaterThan,
      '>=' ||
      'gte' ||
      'greaterorequal' ||
      'greaterthanorequalto' ||
      'isgreaterthanorequalto' => greaterOrEqual,
      'between' || 'isbetween' => between,
      'contains' => contains,
      'notcontains' || 'doesnotcontain' => notContains,
      'startswith' => startsWith,
      'endswith' => endsWith,
      'anyof' || 'in' || 'inlist' || 'oneof' || 'isanyof' || 'isoneof' => anyOf,
      'noneof' || 'notin' || 'isnoneof' => noneOf,
      'isblank' || 'isempty' || 'blank' || 'empty' => isBlank,
      'isnotblank' || 'isnotempty' || 'notblank' || 'notempty' => isNotBlank,
      _ => trimmed,
    };
  }

  /// Human-readable caption for a standard operation identifier.
  static String labelOf(String op) {
    final norm = normalize(op);
    return switch (norm) {
      equals => 'Equals',
      notEquals => 'Does not equal',
      lessThan => 'Is less than',
      lessOrEqual => 'Is less than or equal to',
      greaterThan => 'Is greater than',
      greaterOrEqual => 'Is greater than or equal to',
      between => 'Is between',
      contains => 'Contains',
      notContains => 'Does not contain',
      startsWith => 'Starts with',
      endsWith => 'Ends with',
      anyOf => 'Is any of',
      noneOf => 'Is none of',
      isBlank => 'Is blank',
      isNotBlank => 'Is not blank',
      _ => op,
    };
  }

  /// Short panel label for display in the bottom filter panel.
  static String panelLabelOf(String op) {
    final norm = normalize(op);
    return switch (norm) {
      equals => '=',
      notEquals => '<>',
      lessThan => '<',
      lessOrEqual => '<=',
      greaterThan => '>',
      greaterOrEqual => '>=',
      between => 'Is between',
      contains => 'Contains',
      notContains => 'Does not contain',
      startsWith => 'Starts with',
      endsWith => 'Ends with',
      anyOf => 'Any of',
      noneOf => 'None of',
      isBlank => 'Is blank',
      isNotBlank => 'Is not blank',
      _ => op,
    };
  }

  /// Whether [op] takes no operand value (`isblank` / `isnotblank`).
  static bool isUnary(String op) {
    final norm = normalize(op);
    return norm == isBlank || norm == isNotBlank;
  }

  /// Whether [op] expects two range bounds (`between`).
  static bool isRange(String op) => normalize(op) == between;

  /// Whether [op] expects a list of values (`anyof` / `noneof`).
  static bool isMultiValue(String op) {
    final norm = normalize(op);
    return norm == anyOf || norm == noneOf;
  }

  /// Standard operations offered for a given [FitGridPlusColumnType].
  static List<String> operatorsForType(FitGridPlusColumnType type) {
    return switch (type) {
      FitGridPlusColumnType.text => const [
        contains,
        notContains,
        startsWith,
        endsWith,
        equals,
        notEquals,
        anyOf,
        noneOf,
        isBlank,
        isNotBlank,
      ],
      FitGridPlusColumnType.number || FitGridPlusColumnType.currency => const [
        equals,
        notEquals,
        lessThan,
        lessOrEqual,
        greaterThan,
        greaterOrEqual,
        between,
        isBlank,
        isNotBlank,
      ],
      FitGridPlusColumnType.date || FitGridPlusColumnType.datetime => const [
        equals,
        notEquals,
        lessThan,
        lessOrEqual,
        greaterThan,
        greaterOrEqual,
        between,
        anyOf,
        noneOf,
        isBlank,
        isNotBlank,
      ],
      FitGridPlusColumnType.boolean => const [
        equals,
        notEquals,
        isBlank,
        isNotBlank,
      ],
      FitGridPlusColumnType.select => const [
        equals,
        notEquals,
        anyOf,
        noneOf,
        isBlank,
        isNotBlank,
      ],
      FitGridPlusColumnType.sparkline => const [isBlank, isNotBlank],
    };
  }

  /// Default initial operation for a given [FitGridPlusColumnType].
  static String defaultOperatorForType(FitGridPlusColumnType type) {
    return switch (type) {
      FitGridPlusColumnType.text => contains,
      _ => equals,
    };
  }

  /// Maps a canonical expression operation to [FitGridFilterOperator], or null
  /// when the core filter row cannot directly represent it (e.g. `noneof`).
  static FitGridFilterOperator? toCoreOperator(String op) {
    return switch (normalize(op)) {
      contains => FitGridFilterOperator.contains,
      notContains => FitGridFilterOperator.notContains,
      equals => FitGridFilterOperator.equals,
      notEquals => FitGridFilterOperator.notEquals,
      startsWith => FitGridFilterOperator.startsWith,
      endsWith => FitGridFilterOperator.endsWith,
      greaterThan => FitGridFilterOperator.greaterThan,
      greaterOrEqual => FitGridFilterOperator.greaterOrEqual,
      lessThan => FitGridFilterOperator.lessThan,
      lessOrEqual => FitGridFilterOperator.lessOrEqual,
      between => FitGridFilterOperator.between,
      anyOf => FitGridFilterOperator.inList,
      isBlank => FitGridFilterOperator.isEmpty,
      isNotBlank => FitGridFilterOperator.isNotEmpty,
      _ => null,
    };
  }

  /// Maps a [FitGridFilterOperator] to a canonical expression operation.
  static String fromCoreOperator(FitGridFilterOperator op) {
    return switch (op) {
      FitGridFilterOperator.contains => contains,
      FitGridFilterOperator.notContains => notContains,
      FitGridFilterOperator.equals => equals,
      FitGridFilterOperator.notEquals => notEquals,
      FitGridFilterOperator.startsWith => startsWith,
      FitGridFilterOperator.endsWith => endsWith,
      FitGridFilterOperator.greaterThan => greaterThan,
      FitGridFilterOperator.greaterOrEqual => greaterOrEqual,
      FitGridFilterOperator.lessThan => lessThan,
      FitGridFilterOperator.lessOrEqual => lessOrEqual,
      FitGridFilterOperator.between => between,
      FitGridFilterOperator.inList => anyOf,
      FitGridFilterOperator.isEmpty => isBlank,
      FitGridFilterOperator.isNotEmpty => isNotBlank,
    };
  }
}

/// Abstract syntax node for a structured filter expression tree.
@immutable
sealed class FitGridPlusFilterNode {
  const FitGridPlusFilterNode();

  /// Parses either a nested filter expression array (e.g. `[['Cost', '>', 1000], 'and', ['Cost', '<=', 2000]]`),
  /// an existing [FitGridPlusFilterNode], or a JSON AST map into a [FitGridPlusFilterNode].
  static FitGridPlusFilterNode? fromExpression(
    dynamic expr, {
    List<FitGridPlusCustomFilterOperation> customOperations = const [],
  }) {
    if (expr == null) return null;
    if (expr is FitGridPlusFilterNode) return expr;
    if (expr is Map<String, dynamic>) {
      return FitGridPlusFilterNode.fromJson(
        expr,
        customOperations: customOperations,
      );
    }
    if (expr is Map) {
      return FitGridPlusFilterNode.fromJson(
        Map<String, dynamic>.from(expr),
        customOperations: customOperations,
      );
    }
    if (expr is! List) return null;
    if (expr.isEmpty) return null;

    // 1. Negation form: ['!', innerExpr]
    if (expr.length == 2 &&
        expr[0] is String &&
        (expr[0] as String).trim() == '!') {
      final inner = fromExpression(expr[1], customOperations: customOperations);
      if (inner == null) return null;
      if (inner is FitGridPlusFilterGroup) {
        final negatedOp = switch (inner.groupOperation) {
          FitGridPlusFilterGroupOperation.and =>
            FitGridPlusFilterGroupOperation.notAnd,
          FitGridPlusFilterGroupOperation.or =>
            FitGridPlusFilterGroupOperation.notOr,
          FitGridPlusFilterGroupOperation.notAnd =>
            FitGridPlusFilterGroupOperation.and,
          FitGridPlusFilterGroupOperation.notOr =>
            FitGridPlusFilterGroupOperation.or,
        };
        return FitGridPlusFilterGroup(
          groupOperation: negatedOp,
          children: inner.children,
        );
      }
      return FitGridPlusFilterGroup(
        groupOperation: FitGridPlusFilterGroupOperation.notAnd,
        children: [inner],
      );
    }

    // 2. Single-element wrapper: [[...]]
    if (expr.length == 1) {
      return fromExpression(expr[0], customOperations: customOperations);
    }

    // 3. Compound array: starts with a nested expression/node or uses a group connector
    final isCompound =
        expr.first is List ||
        expr.first is FitGridPlusFilterNode ||
        (expr.length >= 3 &&
            expr[1] is String &&
            FitGridPlusFilterGroupOperation.tryParse(expr[1] as String) !=
                null &&
            expr.any((e) => e is List || e is FitGridPlusFilterNode));
    if (isCompound) {
      return _parseCompound(expr, customOperations: customOperations);
    }

    // 4. Leaf condition: [field, op, value] or [field, op] or [field, value]
    if (expr[0] is String) {
      final field = (expr[0] as String).trim();
      if (field.isEmpty) return null;

      if (expr.length == 2) {
        final second = expr[1];
        if (second is String) {
          final norm = FitGridPlusFilterOperations.normalize(second);
          final isCustom = customOperations.any(
            (c) => c.name == second || c.name == norm,
          );
          if (FitGridPlusFilterOperations.isUnary(norm) || isCustom) {
            return FitGridPlusFilterCondition(
              field: field,
              operation: isCustom ? second : norm,
            );
          }
        }
        return FitGridPlusFilterCondition(
          field: field,
          operation: FitGridPlusFilterOperations.equals,
          value: second,
        );
      }

      if (expr.length >= 3) {
        final rawOp = expr[1]?.toString() ?? '=';
        final isCustom = customOperations.any((c) => c.name == rawOp);
        final op = isCustom
            ? rawOp
            : FitGridPlusFilterOperations.normalize(rawOp);
        final rawVal = expr[2];

        if (op == FitGridPlusFilterOperations.between) {
          if (rawVal is List && rawVal.length >= 2) {
            return FitGridPlusFilterCondition(
              field: field,
              operation: op,
              value: rawVal[0],
              value2: rawVal[1],
            );
          }
          if (expr.length >= 4) {
            return FitGridPlusFilterCondition(
              field: field,
              operation: op,
              value: rawVal,
              value2: expr[3],
            );
          }
        }

        if (FitGridPlusFilterOperations.isUnary(op)) {
          return FitGridPlusFilterCondition(field: field, operation: op);
        }

        return FitGridPlusFilterCondition(
          field: field,
          operation: op,
          value: rawVal,
        );
      }
    }

    return null;
  }

  static FitGridPlusFilterNode? _parseCompound(
    List<dynamic> tokens, {
    required List<FitGridPlusCustomFilterOperation> customOperations,
  }) {
    final nodes = <FitGridPlusFilterNode>[];
    final connectors = <FitGridPlusFilterGroupOperation>[];

    for (final token in tokens) {
      if (token is String) {
        final op = FitGridPlusFilterGroupOperation.tryParse(token);
        if (op != null) {
          connectors.add(op);
        }
      } else {
        final child = fromExpression(token, customOperations: customOperations);
        if (child != null) {
          nodes.add(child);
        }
      }
    }

    if (nodes.isEmpty) return null;
    if (nodes.length == 1) return nodes.first;

    // Ensure connector count matches nodes.length - 1
    while (connectors.length < nodes.length - 1) {
      connectors.add(FitGridPlusFilterGroupOperation.and);
    }

    final hasOr = connectors.any(
      (c) => c == FitGridPlusFilterGroupOperation.or,
    );
    final hasAnd = connectors.any(
      (c) => c == FitGridPlusFilterGroupOperation.and,
    );

    if (!hasOr) {
      return FitGridPlusFilterGroup(
        groupOperation: FitGridPlusFilterGroupOperation.and,
        children: nodes,
      );
    }
    if (!hasAnd) {
      return FitGridPlusFilterGroup(
        groupOperation: FitGridPlusFilterGroupOperation.or,
        children: nodes,
      );
    }

    // Mixed AND / OR: group AND runs tighter than OR.
    final orChildren = <FitGridPlusFilterNode>[];
    var currentAndRun = <FitGridPlusFilterNode>[nodes.first];
    for (var i = 0; i < nodes.length - 1; i++) {
      if (connectors[i] == FitGridPlusFilterGroupOperation.or) {
        orChildren.add(
          currentAndRun.length == 1
              ? currentAndRun.first
              : FitGridPlusFilterGroup(
                  groupOperation: FitGridPlusFilterGroupOperation.and,
                  children: currentAndRun,
                ),
        );
        currentAndRun = <FitGridPlusFilterNode>[nodes[i + 1]];
      } else {
        currentAndRun.add(nodes[i + 1]);
      }
    }
    orChildren.add(
      currentAndRun.length == 1
          ? currentAndRun.first
          : FitGridPlusFilterGroup(
              groupOperation: FitGridPlusFilterGroupOperation.and,
              children: currentAndRun,
            ),
    );
    return FitGridPlusFilterGroup(
      groupOperation: FitGridPlusFilterGroupOperation.or,
      children: orChildren,
    );
  }

  /// Serializes this node to the canonical nested array filter expression format.
  List<dynamic>? toExpression();

  /// Returns a normalized tree removing empty groups and incomplete conditions.
  FitGridPlusFilterNode? normalize({
    List<FitGridPlusCustomFilterOperation> customOperations = const [],
  });

  /// Formats this node as a human-readable expression string for display.
  String formatDisplayText({
    required List<FitGridPlusColumn> columns,
    List<FitGridPlusCustomFilterOperation> customOperations = const [],
  });

  /// Serializes this node as a JSON-friendly map.
  Map<String, dynamic> toJson();

  /// Restores a [FitGridPlusFilterNode] from a JSON map or array expression.
  static FitGridPlusFilterNode? fromJson(
    dynamic json, {
    List<FitGridPlusCustomFilterOperation> customOperations = const [],
  }) {
    if (json == null) return null;
    if (json is List) {
      return fromExpression(json, customOperations: customOperations);
    }
    if (json is! Map) return null;
    final kind = json['kind']?.toString();
    if (kind == 'group' || json.containsKey('groupOperation')) {
      final opStr = json['groupOperation']?.toString() ?? 'and';
      final op =
          FitGridPlusFilterGroupOperation.tryParse(opStr) ??
          FitGridPlusFilterGroupOperation.and;
      final rawChildren = json['children'] as List? ?? const [];
      final children = <FitGridPlusFilterNode>[];
      for (final c in rawChildren) {
        final parsed = fromJson(c, customOperations: customOperations);
        if (parsed != null) children.add(parsed);
      }
      return FitGridPlusFilterGroup(groupOperation: op, children: children);
    }
    if (kind == 'condition' || json.containsKey('field')) {
      final field = json['field']?.toString() ?? '';
      if (field.isEmpty) return null;
      final op =
          json['operation']?.toString() ?? FitGridPlusFilterOperations.equals;
      return FitGridPlusFilterCondition(
        field: field,
        operation: op,
        value: _decodeJsonValue(json['value']),
        value2: _decodeJsonValue(json['value2']),
      );
    }
    return null;
  }

  static dynamic _encodeJsonValue(dynamic v) {
    if (v is DateTime) return {'__date__': v.toIso8601String()};
    if (v is List) return v.map(_encodeJsonValue).toList();
    return v;
  }

  static dynamic _decodeJsonValue(dynamic v) {
    if (v is Map && v['__date__'] is String) {
      return DateTime.tryParse(v['__date__'] as String);
    }
    if (v is List) return v.map(_decodeJsonValue).toList();
    return v;
  }
}

/// Logical group node combining one or more child nodes with [groupOperation].
@immutable
class FitGridPlusFilterGroup extends FitGridPlusFilterNode {
  final FitGridPlusFilterGroupOperation groupOperation;
  final List<FitGridPlusFilterNode> children;

  const FitGridPlusFilterGroup({
    required this.groupOperation,
    required this.children,
  });

  FitGridPlusFilterGroup copyWith({
    FitGridPlusFilterGroupOperation? groupOperation,
    List<FitGridPlusFilterNode>? children,
  }) {
    return FitGridPlusFilterGroup(
      groupOperation: groupOperation ?? this.groupOperation,
      children: children ?? this.children,
    );
  }

  @override
  List<dynamic>? toExpression() {
    final childExprs = <List<dynamic>>[];
    for (final child in children) {
      final expr = child.toExpression();
      if (expr != null && expr.isNotEmpty) {
        childExprs.add(expr);
      }
    }
    if (childExprs.isEmpty) return null;

    if (childExprs.length == 1) {
      if (groupOperation.isNegated) {
        return <dynamic>['!', childExprs.first];
      }
      return childExprs.first;
    }

    final joined = <dynamic>[];
    final token = groupOperation.binaryToken;
    for (var i = 0; i < childExprs.length; i++) {
      if (i > 0) joined.add(token);
      joined.add(childExprs[i]);
    }
    if (groupOperation.isNegated) {
      return <dynamic>['!', joined];
    }
    return joined;
  }

  @override
  FitGridPlusFilterNode? normalize({
    List<FitGridPlusCustomFilterOperation> customOperations = const [],
  }) {
    final normalizedChildren = <FitGridPlusFilterNode>[];
    for (final child in children) {
      final n = child.normalize(customOperations: customOperations);
      if (n != null) normalizedChildren.add(n);
    }
    if (normalizedChildren.isEmpty) return null;
    if (normalizedChildren.length == 1 && !groupOperation.isNegated) {
      return normalizedChildren.first;
    }
    return FitGridPlusFilterGroup(
      groupOperation: groupOperation,
      children: normalizedChildren,
    );
  }

  @override
  String formatDisplayText({
    required List<FitGridPlusColumn> columns,
    List<FitGridPlusCustomFilterOperation> customOperations = const [],
  }) {
    final parts = <String>[];
    for (final child in children) {
      final text = child.formatDisplayText(
        columns: columns,
        customOperations: customOperations,
      );
      if (text.isEmpty) continue;
      if (child is FitGridPlusFilterGroup && child.children.length > 1) {
        parts.add('($text)');
      } else {
        parts.add(text);
      }
    }
    if (parts.isEmpty) return '';
    final connector = groupOperation.binaryToken == 'or' ? ' Or ' : ' And ';
    final joined = parts.join(connector);
    if (groupOperation.isNegated) {
      return 'Not ($joined)';
    }
    return joined;
  }

  @override
  Map<String, dynamic> toJson() => {
    'kind': 'group',
    'groupOperation': groupOperation.name,
    'children': children.map((c) => c.toJson()).toList(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FitGridPlusFilterGroup &&
          other.groupOperation == groupOperation &&
          listEquals(other.children, children);

  @override
  int get hashCode => Object.hash(groupOperation, Object.hashAll(children));
}

/// Leaf condition comparing [field] against [value] (and optional [value2]) using [operation].
@immutable
class FitGridPlusFilterCondition extends FitGridPlusFilterNode {
  final String field;
  final String operation;
  final dynamic value;
  final dynamic value2;

  const FitGridPlusFilterCondition({
    required this.field,
    required this.operation,
    this.value,
    this.value2,
  });

  FitGridPlusFilterCondition copyWith({
    String? field,
    String? operation,
    Object? value = _sentinel,
    Object? value2 = _sentinel,
  }) {
    return FitGridPlusFilterCondition(
      field: field ?? this.field,
      operation: operation ?? this.operation,
      value: identical(value, _sentinel) ? this.value : value,
      value2: identical(value2, _sentinel) ? this.value2 : value2,
    );
  }

  static const Object _sentinel = Object();

  @override
  List<dynamic>? toExpression() {
    if (field.trim().isEmpty) return null;
    if (FitGridPlusFilterOperations.isUnary(operation)) {
      return <dynamic>[field, operation];
    }
    if (FitGridPlusFilterOperations.isRange(operation)) {
      return <dynamic>[
        field,
        FitGridPlusFilterOperations.between,
        <dynamic>[value, value2],
      ];
    }
    if (value == null &&
        !FitGridPlusFilterOperations.standardOperations.contains(
          FitGridPlusFilterOperations.normalize(operation),
        )) {
      return <dynamic>[field, operation];
    }
    return <dynamic>[field, operation, value];
  }

  @override
  FitGridPlusFilterNode? normalize({
    List<FitGridPlusCustomFilterOperation> customOperations = const [],
  }) {
    if (field.trim().isEmpty) return null;
    final custom = customOperations
        .where((c) => c.name == operation)
        .firstOrNull;
    if (custom != null && !custom.hasValue) {
      return this;
    }
    if (FitGridPlusFilterOperations.isUnary(operation)) {
      return this;
    }
    if (FitGridPlusFilterOperations.isRange(operation)) {
      if (_isValueEmpty(value) || _isValueEmpty(value2)) return null;
      return this;
    }
    if (FitGridPlusFilterOperations.isMultiValue(operation)) {
      if (value is Iterable) {
        final list = (value as Iterable).where((e) => e != null).toList();
        if (list.isEmpty) return null;
        return copyWith(value: list);
      }
      if (_isValueEmpty(value)) return null;
      return copyWith(value: [value]);
    }
    if (_isValueEmpty(value)) return null;
    return this;
  }

  static bool _isValueEmpty(dynamic v) {
    if (v == null) return true;
    if (v is String && v.trim().isEmpty) return true;
    if (v is Iterable && v.isEmpty) return true;
    return false;
  }

  @override
  String formatDisplayText({
    required List<FitGridPlusColumn> columns,
    List<FitGridPlusCustomFilterOperation> customOperations = const [],
  }) {
    final col = columns.where((c) => c.field == field).firstOrNull;
    final title = col?.title ?? field;
    final custom = customOperations
        .where((c) => c.name == operation)
        .firstOrNull;

    if (custom != null) {
      if (custom.customizeText != null && col != null) {
        return custom.customizeText!(value, col);
      }
      if (!custom.hasValue || _isValueEmpty(value)) {
        return '[$title] ${custom.caption}';
      }
      return '[$title] ${custom.caption} ${_formatDisplayValue(value, col)}';
    }

    final op = FitGridPlusFilterOperations.normalize(operation);
    final opLabel = FitGridPlusFilterOperations.panelLabelOf(op);

    if (FitGridPlusFilterOperations.isUnary(op)) {
      return '[$title] $opLabel';
    }

    if (op == FitGridPlusFilterOperations.between) {
      return '[$title] $opLabel ${_formatDisplayValue(value, col)} and ${_formatDisplayValue(value2, col)}';
    }

    if (op == FitGridPlusFilterOperations.anyOf ||
        op == FitGridPlusFilterOperations.noneOf) {
      final list = value is Iterable
          ? (value as Iterable)
                .map((e) => _formatDisplayValue(e, col))
                .join(', ')
          : _formatDisplayValue(value, col);
      return '[$title] $opLabel ($list)';
    }

    return '[$title] $opLabel ${_formatDisplayValue(value, col)}';
  }

  static String _formatDisplayValue(dynamic v, FitGridPlusColumn? col) {
    if (v == null) return '<empty>';
    if (v is DateTime) {
      if (col?.type == FitGridPlusColumnType.datetime) {
        return DateFormat('yyyy-MM-dd HH:mm').format(v);
      }
      return DateFormat('yyyy-MM-dd').format(v);
    }
    if (v is num) {
      if (col?.type == FitGridPlusColumnType.currency) {
        return '\$${NumberFormat(col?.numberFormat ?? '#,##0.##').format(v)}';
      }
      return NumberFormat('#,##0.##').format(v);
    }
    if (v is bool) return v ? 'True' : 'False';
    return "'$v'";
  }

  @override
  Map<String, dynamic> toJson() => {
    'kind': 'condition',
    'field': field,
    'operation': operation,
    if (value != null) 'value': FitGridPlusFilterNode._encodeJsonValue(value),
    if (value2 != null)
      'value2': FitGridPlusFilterNode._encodeJsonValue(value2),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FitGridPlusFilterCondition &&
          other.field == field &&
          other.operation == operation &&
          _deepValueEquals(other.value, value) &&
          _deepValueEquals(other.value2, value2);

  static bool _deepValueEquals(dynamic a, dynamic b) {
    if (a is List && b is List) return listEquals(a, b);
    return a == b;
  }

  @override
  int get hashCode => Object.hash(
    field,
    operation,
    value is List ? Object.hashAll(value as List) : value,
    value2 is List ? Object.hashAll(value2 as List) : value2,
  );
}
