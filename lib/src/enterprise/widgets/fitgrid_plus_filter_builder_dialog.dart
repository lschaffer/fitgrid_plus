import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../controllers/fitgrid_plus_controller.dart';
import '../models/fitgrid_plus_column.dart';
import '../models/fitgrid_plus_events.dart';
import '../models/fitgrid_plus_filter_builder_options.dart';
import '../models/fitgrid_plus_filter_expression.dart';

/// Visual tree editor for building nested filter groups and conditions.
class FitGridPlusFilterBuilder extends StatefulWidget {
  final List<FitGridPlusColumn> columns;
  final List<Map<String, dynamic>> rows;
  final FitGridPlusFilterNode? initialNode;
  final FitGridPlusFilterBuilderOptions options;
  final ValueChanged<FitGridPlusFilterNode> onChanged;

  const FitGridPlusFilterBuilder({
    super.key,
    required this.columns,
    this.rows = const [],
    this.initialNode,
    this.options = const FitGridPlusFilterBuilderOptions(),
    required this.onChanged,
  });

  @override
  State<FitGridPlusFilterBuilder> createState() =>
      _FitGridPlusFilterBuilderState();
}

class _FitGridPlusFilterBuilderState extends State<FitGridPlusFilterBuilder> {
  late FitGridPlusFilterGroup _root;

  @override
  void initState() {
    super.initState();
    _root = _toRootGroup(widget.initialNode);
  }

  @override
  void didUpdateWidget(covariant FitGridPlusFilterBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialNode != oldWidget.initialNode) {
      _root = _toRootGroup(widget.initialNode);
    }
  }

  FitGridPlusFilterGroup _toRootGroup(FitGridPlusFilterNode? node) {
    if (node is FitGridPlusFilterGroup) return node;
    if (node is FitGridPlusFilterCondition) {
      return FitGridPlusFilterGroup(
        groupOperation: widget.options.groupOperations.isNotEmpty
            ? widget.options.groupOperations.first
            : FitGridPlusFilterGroupOperation.and,
        children: [node],
      );
    }
    return FitGridPlusFilterGroup(
      groupOperation: widget.options.groupOperations.isNotEmpty
          ? widget.options.groupOperations.first
          : FitGridPlusFilterGroupOperation.and,
      children: const [],
    );
  }

  void _updateRoot(FitGridPlusFilterGroup next) {
    setState(() {
      _root = next;
    });
    widget.onChanged(_root);
  }

  List<_EffectiveFilterField> get _effectiveFields {
    final byField = <String, FitGridPlusColumn>{
      for (final col in widget.columns) col.field: col,
    };

    if (widget.options.fields != null && widget.options.fields!.isNotEmpty) {
      return widget.options.fields!.map((f) {
        final col =
            byField[f.field] ??
            FitGridPlusColumn(
              field: f.field,
              title: f.caption ?? f.field,
              type: f.type ?? FitGridPlusColumnType.text,
            );
        return _EffectiveFilterField(
          column: col.copyWith(
            title: f.caption ?? col.title,
            type: f.type ?? col.type,
            selectOptions: f.lookupValues ?? col.selectOptions,
          ),
          override: f,
        );
      }).toList();
    }

    return widget.columns
        .where(
          (c) =>
              c.isFilterable &&
              c.type != FitGridPlusColumnType.sparkline &&
              c.field != '__actions__',
        )
        .map((c) => _EffectiveFilterField(column: c))
        .toList();
  }

  _EffectiveFilterField? _fieldInfo(String fieldName) {
    final fields = _effectiveFields;
    final clean = fieldName.toLowerCase();
    for (final f in fields) {
      if (f.column.field == fieldName ||
          f.column.field.toLowerCase() == clean) {
        return f;
      }
    }
    return fields.isNotEmpty ? fields.first : null;
  }

  FitGridPlusFilterCondition _createDefaultCondition() {
    final fields = _effectiveFields;
    if (fields.isEmpty) {
      return const FitGridPlusFilterCondition(
        field: 'id',
        operation: FitGridPlusFilterOperations.equals,
      );
    }
    final first = fields.first;
    final defaultOp =
        first.override?.defaultFilterOperation ??
        first.override?.filterOperations?.firstOrNull ??
        FitGridPlusFilterOperations.defaultOperatorForType(first.column.type);
    return FitGridPlusFilterCondition(
      field: first.column.field,
      operation: defaultOp,
    );
  }

  List<_OperationOption> _operationsForField(_EffectiveFilterField info) {
    final type = info.column.type;
    final standardOps =
        info.override?.filterOperations ??
        FitGridPlusFilterOperations.operatorsForType(type);

    final list = <_OperationOption>[
      for (final op in standardOps)
        _OperationOption(
          name: op,
          caption: FitGridPlusFilterOperations.labelOf(op),
          hasValue: !FitGridPlusFilterOperations.isUnary(op),
          isCustom: false,
        ),
    ];

    for (final custom in widget.options.customOperations) {
      if (custom.supportsType(type)) {
        list.add(
          _OperationOption(
            name: custom.name,
            caption: custom.caption,
            hasValue: custom.hasValue,
            isCustom: true,
            custom: custom,
          ),
        );
      }
    }
    return list;
  }

  FitGridPlusFilterNode _replaceAtPath(
    FitGridPlusFilterNode current,
    List<int> path,
    FitGridPlusFilterNode? replacement,
  ) {
    if (path.isEmpty) {
      return replacement is FitGridPlusFilterGroup ? replacement : current;
    }
    if (current is! FitGridPlusFilterGroup) return current;

    final idx = path.first;
    final nextChildren = List<FitGridPlusFilterNode>.from(current.children);
    if (idx < 0 || idx >= nextChildren.length) return current;

    if (path.length == 1) {
      if (replacement == null) {
        nextChildren.removeAt(idx);
      } else {
        nextChildren[idx] = replacement;
      }
    } else {
      nextChildren[idx] = _replaceAtPath(
        nextChildren[idx],
        path.sublist(1),
        replacement,
      );
    }
    return current.copyWith(children: nextChildren);
  }

  void _updateNodeAt(List<int> path, FitGridPlusFilterNode? replacement) {
    final updated = _replaceAtPath(_root, path, replacement);
    if (updated is FitGridPlusFilterGroup) {
      _updateRoot(updated);
    }
  }

  void _addConditionToGroup(List<int> groupPath, FitGridPlusFilterGroup group) {
    final next = group.copyWith(
      children: [...group.children, _createDefaultCondition()],
    );
    _updateNodeAt(groupPath, next);
  }

  void _addSubgroupToGroup(List<int> groupPath, FitGridPlusFilterGroup group) {
    final defaultOp = widget.options.groupOperations.isNotEmpty
        ? widget.options.groupOperations.first
        : FitGridPlusFilterGroupOperation.and;
    final sub = FitGridPlusFilterGroup(
      groupOperation: defaultOp,
      children: [_createDefaultCondition()],
    );
    final next = group.copyWith(children: [...group.children, sub]);
    _updateNodeAt(groupPath, next);
  }

  @override
  Widget build(BuildContext context) {
    return _buildGroupNode(context, _root, const <int>[], 0);
  }

  Widget _buildGroupNode(
    BuildContext context,
    FitGridPlusFilterGroup group,
    List<int> path,
    int depth,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final maxLevel = widget.options.maxGroupLevel;
    final canAddSubgroup = maxLevel == null || depth < maxLevel;

    final groupPillBg = isDark
        ? const Color(0xFF4A252B)
        : const Color(0xFFF6D5D8);
    final groupPillFg = isDark
        ? const Color(0xFFFFB4BC)
        : const Color(0xFF8B2E38);
    final addColor = isDark ? const Color(0xFF7FD192) : const Color(0xFF2E7D32);
    final removeColor = isDark
        ? const Color(0xFFF28B82)
        : const Color(0xFFD9534F);
    final guideColor = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : Colors.grey.shade300;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (depth > 0) ...[
                _CompactIconButton(
                  icon: Icons.close,
                  color: removeColor,
                  tooltip: 'Remove group',
                  onTap: () => _updateNodeAt(path, null),
                ),
                const SizedBox(width: 4),
              ],
              PopupMenuButton<String>(
                tooltip: 'Change logical operator',
                padding: EdgeInsets.zero,
                onSelected: (action) {
                  if (action == '__add_cond__') {
                    _addConditionToGroup(path, group);
                  } else if (action == '__add_group__') {
                    _addSubgroupToGroup(path, group);
                  } else if (action == '__remove__') {
                    _updateNodeAt(path, null);
                  } else {
                    final parsed = FitGridPlusFilterGroupOperation.tryParse(
                      action,
                    );
                    if (parsed != null) {
                      _updateNodeAt(
                        path,
                        group.copyWith(groupOperation: parsed),
                      );
                    }
                  }
                },
                itemBuilder: (ctx) => [
                  for (final op in widget.options.groupOperations)
                    PopupMenuItem<String>(
                      value: op.name,
                      height: 34,
                      child: Row(
                        children: [
                          if (op == group.groupOperation)
                            Icon(
                              Icons.check,
                              size: 16,
                              color: theme.colorScheme.primary,
                            )
                          else
                            const SizedBox(width: 16),
                          const SizedBox(width: 8),
                          Text(op.label, style: const TextStyle(fontSize: 13)),
                        ],
                      ),
                    ),
                  const PopupMenuDivider(height: 8),
                  const PopupMenuItem<String>(
                    value: '__add_cond__',
                    height: 34,
                    child: Row(
                      children: [
                        Icon(Icons.add, size: 16),
                        SizedBox(width: 8),
                        Text('Add Condition', style: TextStyle(fontSize: 13)),
                      ],
                    ),
                  ),
                  if (canAddSubgroup)
                    const PopupMenuItem<String>(
                      value: '__add_group__',
                      height: 34,
                      child: Row(
                        children: [
                          Icon(Icons.account_tree_outlined, size: 16),
                          SizedBox(width: 8),
                          Text('Add Group', style: TextStyle(fontSize: 13)),
                        ],
                      ),
                    ),
                  if (depth > 0) ...[
                    const PopupMenuDivider(height: 8),
                    PopupMenuItem<String>(
                      value: '__remove__',
                      height: 34,
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline, size: 16, color: removeColor),
                          const SizedBox(width: 8),
                          Text(
                            'Remove Group',
                            style: TextStyle(fontSize: 13, color: removeColor),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: groupPillBg,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    group.groupOperation.label,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: groupPillFg,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              PopupMenuButton<String>(
                tooltip: 'Add condition or group',
                padding: EdgeInsets.zero,
                onSelected: (action) {
                  if (action == 'condition') {
                    _addConditionToGroup(path, group);
                  } else if (action == 'group') {
                    _addSubgroupToGroup(path, group);
                  }
                },
                itemBuilder: (ctx) => [
                  const PopupMenuItem<String>(
                    value: 'condition',
                    height: 34,
                    child: Row(
                      children: [
                        Icon(Icons.add, size: 16),
                        SizedBox(width: 8),
                        Text('Add Condition', style: TextStyle(fontSize: 13)),
                      ],
                    ),
                  ),
                  if (canAddSubgroup)
                    const PopupMenuItem<String>(
                      value: 'group',
                      height: 34,
                      child: Row(
                        children: [
                          Icon(Icons.account_tree_outlined, size: 16),
                          SizedBox(width: 8),
                          Text('Add Group', style: TextStyle(fontSize: 13)),
                        ],
                      ),
                    ),
                ],
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(Icons.add, size: 18, color: addColor),
                ),
              ),
            ],
          ),
        ),
        if (group.children.isEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 20, top: 4, bottom: 4),
            child: InkWell(
              borderRadius: BorderRadius.circular(4),
              onTap: () => _addConditionToGroup(path, group),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Text(
                  '+ Click + to add a condition',
                  style: TextStyle(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          )
        else
          Container(
            margin: const EdgeInsets.only(left: 10),
            padding: const EdgeInsets.only(left: 14),
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: guideColor, width: 1.5),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < group.children.length; i++)
                  _buildChildNode(
                    context,
                    group.children[i],
                    [...path, i],
                    depth + 1,
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildChildNode(
    BuildContext context,
    FitGridPlusFilterNode node,
    List<int> path,
    int depth,
  ) {
    if (node is FitGridPlusFilterGroup) {
      return _buildGroupNode(context, node, path, depth);
    }
    if (node is FitGridPlusFilterCondition) {
      return _buildConditionRow(context, node, path);
    }
    return const SizedBox.shrink();
  }

  Widget _buildConditionRow(
    BuildContext context,
    FitGridPlusFilterCondition cond,
    List<int> path,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final fields = _effectiveFields;
    final fieldInfo = _fieldInfo(cond.field);
    final col =
        fieldInfo?.column ??
        FitGridPlusColumn(field: cond.field, title: cond.field);
    final ops = fieldInfo != null
        ? _operationsForField(fieldInfo)
        : const <_OperationOption>[];

    final currentOp = ops.firstWhere(
      (o) =>
          o.name == cond.operation ||
          FitGridPlusFilterOperations.normalize(o.name) ==
              FitGridPlusFilterOperations.normalize(cond.operation),
      orElse: () => _OperationOption(
        name: cond.operation,
        caption: FitGridPlusFilterOperations.labelOf(cond.operation),
        hasValue: !FitGridPlusFilterOperations.isUnary(cond.operation),
        isCustom: false,
      ),
    );

    final removeColor = isDark
        ? const Color(0xFFF28B82)
        : const Color(0xFFD9534F);
    final fieldBg = isDark
        ? const Color(0xFF1E3A5F)
        : const Color(0xFFCEE3F8);
    final fieldFg = isDark
        ? const Color(0xFF9ECAFF)
        : const Color(0xFF144B80);
    final opBg = isDark ? const Color(0xFF1E4328) : const Color(0xFFD0EAD5);
    final opFg = isDark ? const Color(0xFF9CE2AC) : const Color(0xFF1E5E2E);

    final standardOps = ops.where((o) => !o.isCustom).toList();
    final customOps = ops.where((o) => o.isCustom).toList();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _CompactIconButton(
            icon: Icons.close,
            color: removeColor,
            tooltip: 'Remove condition',
            onTap: () => _updateNodeAt(path, null),
          ),
          // Field pill
          PopupMenuButton<String>(
            tooltip: 'Select field',
            padding: EdgeInsets.zero,
            onSelected: (newField) {
              final nextInfo = _fieldInfo(newField);
              final nextOps = nextInfo != null
                  ? _operationsForField(nextInfo)
                  : const <_OperationOption>[];
              final keepsOp = nextOps.any(
                (o) =>
                    o.name == cond.operation ||
                    FitGridPlusFilterOperations.normalize(o.name) ==
                        FitGridPlusFilterOperations.normalize(cond.operation),
              );
              final nextOp = keepsOp
                  ? cond.operation
                  : (nextInfo?.override?.defaultFilterOperation ??
                        nextOps.firstOrNull?.name ??
                        FitGridPlusFilterOperations.equals);
              _updateNodeAt(
                path,
                FitGridPlusFilterCondition(
                  field: newField,
                  operation: nextOp,
                ),
              );
            },
            itemBuilder: (ctx) => [
              for (final f in fields)
                PopupMenuItem<String>(
                  value: f.column.field,
                  height: 34,
                  child: Row(
                    children: [
                      if (f.column.field == col.field)
                        Icon(
                          Icons.check,
                          size: 16,
                          color: theme.colorScheme.primary,
                        )
                      else
                        const SizedBox(width: 16),
                      const SizedBox(width: 8),
                      Text(
                        f.column.title,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                ),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: fieldBg,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                col.title,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: fieldFg,
                ),
              ),
            ),
          ),
          // Operation pill
          PopupMenuButton<String>(
            tooltip: 'Select operation',
            padding: EdgeInsets.zero,
            onSelected: (newOp) {
              final normNew = FitGridPlusFilterOperations.normalize(newOp);
              final normOld = FitGridPlusFilterOperations.normalize(
                cond.operation,
              );
              final selectedOpt = ops.firstWhere(
                (o) => o.name == newOp,
                orElse: () => currentOp,
              );
              dynamic nextVal = cond.value;
              dynamic nextVal2 = cond.value2;

              if (!selectedOpt.hasValue) {
                nextVal = null;
                nextVal2 = null;
              } else if (FitGridPlusFilterOperations.isRange(normNew) &&
                  !FitGridPlusFilterOperations.isRange(normOld)) {
                nextVal2 = null;
              } else if (FitGridPlusFilterOperations.isMultiValue(normNew) &&
                  !FitGridPlusFilterOperations.isMultiValue(normOld)) {
                nextVal = nextVal is List
                    ? nextVal
                    : (nextVal != null && nextVal.toString().isNotEmpty
                          ? [nextVal.toString()]
                          : <String>[]);
                nextVal2 = null;
              } else if (!FitGridPlusFilterOperations.isMultiValue(normNew) &&
                  FitGridPlusFilterOperations.isMultiValue(normOld)) {
                nextVal = (nextVal is List && nextVal.isNotEmpty)
                    ? nextVal.first
                    : null;
                nextVal2 = null;
              } else if (!FitGridPlusFilterOperations.isRange(normNew)) {
                nextVal2 = null;
              }

              _updateNodeAt(
                path,
                cond.copyWith(
                  operation: newOp,
                  value: nextVal,
                  value2: nextVal2,
                ),
              );
            },
            itemBuilder: (ctx) => [
              for (final o in standardOps)
                PopupMenuItem<String>(
                  value: o.name,
                  height: 34,
                  child: Row(
                    children: [
                      if (o.name == currentOp.name)
                        Icon(
                          Icons.check,
                          size: 16,
                          color: theme.colorScheme.primary,
                        )
                      else
                        const SizedBox(width: 16),
                      const SizedBox(width: 8),
                      Text(o.caption, style: const TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
              if (customOps.isNotEmpty) const PopupMenuDivider(height: 8),
              for (final o in customOps)
                PopupMenuItem<String>(
                  value: o.name,
                  height: 34,
                  child: Row(
                    children: [
                      if (o.name == currentOp.name)
                        Icon(
                          Icons.check,
                          size: 16,
                          color: theme.colorScheme.primary,
                        )
                      else if (o.custom?.icon != null)
                        Icon(
                          o.custom!.icon,
                          size: 16,
                          color: theme.colorScheme.primary,
                        )
                      else
                        const SizedBox(width: 16),
                      const SizedBox(width: 8),
                      Text(o.caption, style: const TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: opBg,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                currentOp.caption,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: opFg,
                ),
              ),
            ),
          ),
          // Value editor(s)
          if (currentOp.hasValue)
            _buildValueSection(
              context,
              cond: cond,
              path: path,
              col: col,
              fieldOverride: fieldInfo?.override,
              customOp: currentOp.custom,
            ),
        ],
      ),
    );
  }

  Widget _buildValueSection(
    BuildContext context, {
    required FitGridPlusFilterCondition cond,
    required List<int> path,
    required FitGridPlusColumn col,
    FitGridPlusFilterBuilderField? fieldOverride,
    FitGridPlusCustomFilterOperation? customOp,
  }) {
    if (customOp?.editorBuilder != null) {
      return customOp!.editorBuilder!(
        context,
        cond.value,
        (v) => _updateNodeAt(path, cond.copyWith(value: v)),
        col,
      );
    }
    if (fieldOverride?.editorBuilder != null) {
      return fieldOverride!.editorBuilder!(
        context,
        cond.value,
        (v) => _updateNodeAt(path, cond.copyWith(value: v)),
      );
    }

    final op = FitGridPlusFilterOperations.normalize(cond.operation);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final valBg = isDark ? const Color(0xFF2E3238) : const Color(0xFFEDEDED);
    final valFg = isDark ? const Color(0xFFE2E8F0) : const Color(0xFF334155);
    final hintFg = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    if (op == FitGridPlusFilterOperations.between) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildSingleValueControl(
            context,
            keySuffix: '${path.join("_")}_v1',
            col: col,
            value: cond.value,
            valBg: valBg,
            valFg: valFg,
            hintFg: hintFg,
            onChanged: (v) => _updateNodeAt(path, cond.copyWith(value: v)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              'and',
              style: TextStyle(fontSize: 12, color: hintFg),
            ),
          ),
          _buildSingleValueControl(
            context,
            keySuffix: '${path.join("_")}_v2',
            col: col,
            value: cond.value2,
            valBg: valBg,
            valFg: valFg,
            hintFg: hintFg,
            onChanged: (v) => _updateNodeAt(path, cond.copyWith(value2: v)),
          ),
        ],
      );
    }

    if (op == FitGridPlusFilterOperations.anyOf ||
        op == FitGridPlusFilterOperations.noneOf) {
      final selected = <String>[
        if (cond.value is Iterable)
          ...(cond.value as Iterable).map((e) => e.toString())
        else if (cond.value != null && cond.value.toString().isNotEmpty)
          cond.value.toString(),
      ];
      final display = selected.isEmpty
          ? '<select values>'
          : selected.join(', ');

      return InkWell(
        borderRadius: BorderRadius.circular(4),
        onTap: () async {
          final options = _distinctOptionsForColumn(col, fieldOverride);
          final picked = await _MultiValuePickerDialog.show(
            context,
            title: col.title,
            options: options,
            initialSelected: selected,
            allowCustomEntry:
                col.type == FitGridPlusColumnType.text ||
                col.type == FitGridPlusColumnType.date ||
                col.type == FitGridPlusColumnType.datetime,
          );
          if (picked != null) {
            _updateNodeAt(path, cond.copyWith(value: picked));
          }
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 220),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: valBg,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              display,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                color: selected.isEmpty ? hintFg : valFg,
                fontStyle: selected.isEmpty
                    ? FontStyle.italic
                    : FontStyle.normal,
              ),
            ),
          ),
        ),
      );
    }

    return _buildSingleValueControl(
      context,
      keySuffix: '${path.join("_")}_v1',
      col: col,
      value: cond.value,
      valBg: valBg,
      valFg: valFg,
      hintFg: hintFg,
      fieldOverride: fieldOverride,
      onChanged: (v) => _updateNodeAt(path, cond.copyWith(value: v)),
    );
  }

  List<String> _distinctOptionsForColumn(
    FitGridPlusColumn col,
    FitGridPlusFilterBuilderField? fieldOverride,
  ) {
    final set = <String>{};
    if (fieldOverride?.lookupValues != null) {
      set.addAll(fieldOverride!.lookupValues!);
    } else if (col.selectOptions != null) {
      set.addAll(col.selectOptions!);
    }
    for (final row in widget.rows) {
      final raw = row[col.field];
      if (raw != null) {
        final str = col.type == FitGridPlusColumnType.date && raw is DateTime
            ? DateFormat('yyyy-MM-dd').format(raw)
            : (col.type == FitGridPlusColumnType.datetime && raw is DateTime
                  ? DateFormat('yyyy-MM-dd HH:mm').format(raw)
                  : raw.toString());
        if (str.trim().isNotEmpty) set.add(str);
      }
    }
    final list = set.toList()..sort();
    return list;
  }

  Widget _buildSingleValueControl(
    BuildContext context, {
    required String keySuffix,
    required FitGridPlusColumn col,
    required dynamic value,
    required Color valBg,
    required Color valFg,
    required Color hintFg,
    FitGridPlusFilterBuilderField? fieldOverride,
    required ValueChanged<dynamic> onChanged,
  }) {
    if (col.type == FitGridPlusColumnType.boolean) {
      final bool? boolVal = value is bool
          ? value
          : (value?.toString().toLowerCase() == 'true'
                ? true
                : (value?.toString().toLowerCase() == 'false' ? false : null));
      return PopupMenuButton<bool>(
        tooltip: 'Select boolean value',
        padding: EdgeInsets.zero,
        onSelected: onChanged,
        itemBuilder: (_) => const [
          PopupMenuItem<bool>(value: true, height: 32, child: Text('True')),
          PopupMenuItem<bool>(value: false, height: 32, child: Text('False')),
        ],
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: valBg,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            boolVal == null ? '<select>' : (boolVal ? 'True' : 'False'),
            style: TextStyle(
              fontSize: 12.5,
              color: boolVal == null ? hintFg : valFg,
              fontStyle: boolVal == null ? FontStyle.italic : FontStyle.normal,
            ),
          ),
        ),
      );
    }

    if (col.type == FitGridPlusColumnType.select) {
      final options = _distinctOptionsForColumn(col, fieldOverride);
      final currentStr = value?.toString();
      return PopupMenuButton<String>(
        tooltip: 'Select value',
        padding: EdgeInsets.zero,
        onSelected: onChanged,
        itemBuilder: (_) => [
          for (final opt in options)
            PopupMenuItem<String>(
              value: opt,
              height: 34,
              child: Text(opt, style: const TextStyle(fontSize: 13)),
            ),
        ],
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: valBg,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            (currentStr == null || currentStr.isEmpty)
                ? '<select value>'
                : currentStr,
            style: TextStyle(
              fontSize: 12.5,
              color: (currentStr == null || currentStr.isEmpty)
                  ? hintFg
                  : valFg,
              fontStyle: (currentStr == null || currentStr.isEmpty)
                  ? FontStyle.italic
                  : FontStyle.normal,
            ),
          ),
        ),
      );
    }

    if (col.type == FitGridPlusColumnType.date ||
        col.type == FitGridPlusColumnType.datetime) {
      final isDateTime = col.type == FitGridPlusColumnType.datetime;
      String dateLabel = '';
      if (value is DateTime) {
        dateLabel = isDateTime
            ? DateFormat('yyyy-MM-dd HH:mm').format(value)
            : DateFormat('yyyy-MM-dd').format(value);
      } else if (value != null && value.toString().isNotEmpty) {
        dateLabel = value.toString();
      }

      return InkWell(
        borderRadius: BorderRadius.circular(4),
        onTap: () async {
          DateTime initial = DateTime.now();
          if (value is DateTime) {
            initial = value;
          } else if (value != null) {
            initial = DateTime.tryParse(value.toString()) ?? DateTime.now();
          }
          final picked = await showDatePicker(
            context: context,
            initialDate: initial,
            firstDate: DateTime(1900),
            lastDate: DateTime(2150),
          );
          if (picked == null) return;
          if (isDateTime) {
            if (!context.mounted) return;
            final pickedTime = await showTimePicker(
              context: context,
              initialTime: TimeOfDay.fromDateTime(initial),
            );
            final dt = DateTime(
              picked.year,
              picked.month,
              picked.day,
              pickedTime?.hour ?? 0,
              pickedTime?.minute ?? 0,
            );
            onChanged(DateFormat('yyyy-MM-dd HH:mm').format(dt));
          } else {
            onChanged(DateFormat('yyyy-MM-dd').format(picked));
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: valBg,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                dateLabel.isEmpty ? '<select date>' : dateLabel,
                style: TextStyle(
                  fontSize: 12.5,
                  color: dateLabel.isEmpty ? hintFg : valFg,
                  fontStyle: dateLabel.isEmpty
                      ? FontStyle.italic
                      : FontStyle.normal,
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                isDateTime
                    ? Icons.access_time_outlined
                    : Icons.calendar_today_outlined,
                size: 13,
                color: hintFg,
              ),
            ],
          ),
        ),
      );
    }

    final isNumeric =
        col.type == FitGridPlusColumnType.number ||
        col.type == FitGridPlusColumnType.currency;

    return _ConditionValuePillInput(
      key: ValueKey('cond_val_${col.field}_$keySuffix'),
      value: value,
      isNumeric: isNumeric,
      backgroundColor: valBg,
      textColor: valFg,
      hintColor: hintFg,
      onChanged: onChanged,
    );
  }
}

class _ConditionValuePillInput extends StatefulWidget {
  final dynamic value;
  final bool isNumeric;
  final Color backgroundColor;
  final Color textColor;
  final Color hintColor;
  final ValueChanged<dynamic> onChanged;

  const _ConditionValuePillInput({
    super.key,
    required this.value,
    required this.isNumeric,
    required this.backgroundColor,
    required this.textColor,
    required this.hintColor,
    required this.onChanged,
  });

  @override
  State<_ConditionValuePillInput> createState() =>
      _ConditionValuePillInputState();
}

class _ConditionValuePillInputState extends State<_ConditionValuePillInput> {
  late final TextEditingController _ctrl;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.value?.toString() ?? '');
  }

  @override
  void didUpdateWidget(covariant _ConditionValuePillInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextText = widget.value?.toString() ?? '';
    if (!_focusNode.hasFocus && _ctrl.text != nextText) {
      _ctrl.text = nextText;
    }
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 96, maxWidth: 180),
      decoration: BoxDecoration(
        color: widget.backgroundColor,
        borderRadius: BorderRadius.circular(4),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: IntrinsicWidth(
        child: TextField(
          controller: _ctrl,
          focusNode: _focusNode,
          keyboardType: widget.isNumeric
              ? const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                )
              : TextInputType.text,
          style: TextStyle(fontSize: 12.5, color: widget.textColor),
          decoration: InputDecoration(
            isDense: true,
            hintText: '<enter a value>',
            hintStyle: TextStyle(
              fontSize: 12,
              color: widget.hintColor,
              fontStyle: FontStyle.italic,
            ),
            contentPadding: const EdgeInsets.symmetric(vertical: 4),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
          ),
          onChanged: (text) {
            if (text.isEmpty) {
              widget.onChanged(null);
            } else if (widget.isNumeric) {
              final parsed = num.tryParse(text.replaceAll(',', '').trim());
              widget.onChanged(parsed ?? text);
            } else {
              widget.onChanged(text);
            }
          },
        ),
      ),
    );
  }
}

class _CompactIconButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback onTap;

  const _CompactIconButton({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(4),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Icon(icon, size: 15, color: color),
        ),
      ),
    );
  }
}

class _EffectiveFilterField {
  final FitGridPlusColumn column;
  final FitGridPlusFilterBuilderField? override;

  const _EffectiveFilterField({required this.column, this.override});
}

class _OperationOption {
  final String name;
  final String caption;
  final bool hasValue;
  final bool isCustom;
  final FitGridPlusCustomFilterOperation? custom;

  const _OperationOption({
    required this.name,
    required this.caption,
    required this.hasValue,
    required this.isCustom,
    this.custom,
  });
}

/// Modal popup dialog hosting [FitGridPlusFilterBuilder].
class FitGridPlusFilterBuilderDialog extends StatefulWidget {
  final FitGridPlusController controller;
  final FitGridPlusFilterBuilderOptions builderOptions;
  final FitGridPlusFilterBuilderPopupOptions popupOptions;

  const FitGridPlusFilterBuilderDialog({
    super.key,
    required this.controller,
    this.builderOptions = const FitGridPlusFilterBuilderOptions(),
    this.popupOptions = const FitGridPlusFilterBuilderPopupOptions(),
  });

  /// Opens the Filter Builder modal popup for [controller].
  static Future<List<dynamic>?> show(
    BuildContext context, {
    required FitGridPlusController controller,
    FitGridPlusFilterBuilderOptions? builderOptions,
    FitGridPlusFilterBuilderPopupOptions? popupOptions,
  }) {
    final effectiveBuilder = builderOptions ?? controller.filterBuilderOptions;
    final effectivePopup = popupOptions ?? controller.filterBuilderPopupOptions;

    return showGeneralDialog<List<dynamic>?>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: const Color(0x80000000),
      transitionDuration: const Duration(milliseconds: 150),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        Widget content = FitGridPlusFilterBuilderDialog(
          controller: controller,
          builderOptions: effectiveBuilder,
          popupOptions: effectivePopup,
        );

        final hasLoc =
            Localizations.of<MaterialLocalizations>(
              dialogContext,
              MaterialLocalizations,
            ) !=
            null;
        if (!hasLoc) {
          content = Localizations(
            locale: const Locale('en', 'US'),
            delegates: const [
              DefaultMaterialLocalizations.delegate,
              DefaultWidgetsLocalizations.delegate,
            ],
            child: content,
          );
        }

        return SafeArea(child: content);
      },
      transitionBuilder: (context, anim1, anim2, child) {
        return FadeTransition(
          opacity: anim1,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1.0).animate(
              CurvedAnimation(parent: anim1, curve: Curves.easeOutCubic),
            ),
            child: child,
          ),
        );
      },
    );
  }

  @override
  State<FitGridPlusFilterBuilderDialog> createState() =>
      _FitGridPlusFilterBuilderDialogState();
}

class _FitGridPlusFilterBuilderDialogState
    extends State<FitGridPlusFilterBuilderDialog> {
  late FitGridPlusFilterNode _draftNode;

  @override
  void initState() {
    super.initState();
    _draftNode = _initialDraftNode();
  }

  FitGridPlusFilterNode _initialDraftNode() {
    final existing = widget.controller.filterNode;
    if (existing is FitGridPlusFilterGroup) return existing;
    final defaultGroupOp = widget.builderOptions.groupOperations.isNotEmpty
        ? widget.builderOptions.groupOperations.first
        : FitGridPlusFilterGroupOperation.and;
    if (existing is FitGridPlusFilterCondition) {
      return FitGridPlusFilterGroup(
        groupOperation: defaultGroupOp,
        children: [existing],
      );
    }
    return FitGridPlusFilterGroup(
      groupOperation: defaultGroupOp,
      children: const [],
    );
  }

  bool get _hasAnyConditions {
    final normalized = _draftNode.normalize(
      customOperations: widget.builderOptions.customOperations,
    );
    return normalized != null;
  }

  void _clearAllDraft() {
    final defaultGroupOp = widget.builderOptions.groupOperations.isNotEmpty
        ? widget.builderOptions.groupOperations.first
        : FitGridPlusFilterGroupOperation.and;
    setState(() {
      _draftNode = FitGridPlusFilterGroup(
        groupOperation: defaultGroupOp,
        children: const [],
      );
    });
  }

  void _apply() {
    final normalized = _draftNode.normalize(
      customOperations: widget.builderOptions.customOperations,
    );
    final expr = normalized?.toExpression();
    widget.controller.setFilterValue(
      expr,
      source: FitGridPlusFilterSource.filterBuilder,
    );
    Navigator.of(context).pop(expr);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;
    final isMobile =
        widget.popupOptions.fullscreenOnMobile &&
        MediaQuery.sizeOf(context).width < 600;

    final cols = widget.controller.originalColumns.isNotEmpty
        ? widget.controller.originalColumns
        : widget.controller.columns;
    final rows = widget.controller.rows;

    final normalizedDraft = _draftNode.normalize(
      customOperations: widget.builderOptions.customOperations,
    );
    final previewText = normalizedDraft?.formatDisplayText(
      columns: cols,
      customOperations: widget.builderOptions.customOperations,
    );

    final bodyContent = Column(
      mainAxisSize: isMobile ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  widget.popupOptions.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 17,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 20),
                tooltip: 'Close',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
        Divider(
          height: 1,
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
        // Scrollable tree
        Flexible(
          fit: isMobile ? FlexFit.tight : FlexFit.loose,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: FitGridPlusFilterBuilder(
              columns: cols,
              rows: rows,
              initialNode: _draftNode,
              options: widget.builderOptions,
              onChanged: (next) {
                setState(() {
                  _draftNode = next;
                });
              },
            ),
          ),
        ),
        if (widget.popupOptions.showExpressionPreview &&
            previewText != null &&
            previewText.isNotEmpty) ...[
          Container(
            margin: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isDark
                  ? colorScheme.surfaceContainerHighest
                  : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color: colorScheme.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: Text(
              previewText,
              style: TextStyle(
                fontSize: 11.5,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
        Divider(
          height: 1,
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
        // Footer
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 20, 14),
          child: Row(
            children: [
              if (_hasAnyConditions ||
                  (_draftNode is FitGridPlusFilterGroup &&
                      (_draftNode as FitGridPlusFilterGroup)
                          .children
                          .isNotEmpty))
                TextButton(
                  onPressed: _clearAllDraft,
                  child: const Text('Clear All'),
                ),
              const Spacer(),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(84, 36),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                onPressed: _apply,
                child: Text(widget.popupOptions.okText),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(84, 36),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                onPressed: () => Navigator.of(context).pop(),
                child: Text(widget.popupOptions.cancelText),
              ),
            ],
          ),
        ),
      ],
    );

    if (isMobile) {
      return Dialog.fullscreen(
        backgroundColor: isDark ? colorScheme.surface : Colors.white,
        child: bodyContent,
      );
    }

    return Dialog(
      backgroundColor: isDark ? colorScheme.surface : Colors.white,
      elevation: 10,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: widget.popupOptions.width,
          minWidth: 360,
          maxHeight: widget.popupOptions.maxHeight,
        ),
        child: bodyContent,
      ),
    );
  }
}

class _MultiValuePickerDialog extends StatefulWidget {
  final String title;
  final List<String> options;
  final List<String> initialSelected;
  final bool allowCustomEntry;

  const _MultiValuePickerDialog({
    required this.title,
    required this.options,
    required this.initialSelected,
    required this.allowCustomEntry,
  });

  static Future<List<String>?> show(
    BuildContext context, {
    required String title,
    required List<String> options,
    required List<String> initialSelected,
    bool allowCustomEntry = false,
  }) {
    return showDialog<List<String>>(
      context: context,
      builder: (_) => _MultiValuePickerDialog(
        title: title,
        options: options,
        initialSelected: initialSelected,
        allowCustomEntry: allowCustomEntry,
      ),
    );
  }

  @override
  State<_MultiValuePickerDialog> createState() =>
      _MultiValuePickerDialogState();
}

class _MultiValuePickerDialogState extends State<_MultiValuePickerDialog> {
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _customCtrl = TextEditingController();
  late List<String> _allOptions;
  late Set<String> _selected;

  @override
  void initState() {
    super.initState();
    _selected = Set<String>.from(widget.initialSelected);
    _allOptions = <String>{
      ...widget.options,
      ...widget.initialSelected,
    }.toList()..sort();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _customCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchCtrl.text.trim().toLowerCase();
    final shown = _allOptions
        .where((o) => query.isEmpty || o.toLowerCase().contains(query))
        .toList();
    final allShownSelected =
        shown.isNotEmpty && shown.every(_selected.contains);

    return AlertDialog(
      title: Text('Select ${widget.title}'),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _searchCtrl,
              decoration: const InputDecoration(
                isDense: true,
                prefixIcon: Icon(Icons.search, size: 18),
                hintText: 'Search values...',
              ),
              onChanged: (_) => setState(() {}),
            ),
            if (widget.allowCustomEntry) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _customCtrl,
                      decoration: const InputDecoration(
                        isDense: true,
                        hintText: 'Add custom value...',
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline, size: 20),
                    tooltip: 'Add value',
                    onPressed: () {
                      final val = _customCtrl.text.trim();
                      if (val.isEmpty) return;
                      setState(() {
                        if (!_allOptions.contains(val)) {
                          _allOptions.add(val);
                          _allOptions.sort();
                        }
                        _selected.add(val);
                        _customCtrl.clear();
                      });
                    },
                  ),
                ],
              ),
            ],
            CheckboxListTile(
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              value: shown.isEmpty
                  ? false
                  : allShownSelected
                  ? true
                  : (shown.any(_selected.contains) ? null : false),
              tristate: true,
              title: const Text('Select All'),
              onChanged: (_) {
                setState(() {
                  if (allShownSelected) {
                    _selected.removeAll(shown);
                  } else {
                    _selected.addAll(shown);
                  }
                });
              },
            ),
            const Divider(height: 1),
            SizedBox(
              height: 220,
              child: shown.isEmpty
                  ? const Center(
                      child: Text(
                        'No matching values',
                        style: TextStyle(fontSize: 12),
                      ),
                    )
                  : ListView.builder(
                      itemCount: shown.length,
                      itemBuilder: (ctx, i) {
                        final item = shown[i];
                        return CheckboxListTile(
                          dense: true,
                          controlAffinity: ListTileControlAffinity.leading,
                          value: _selected.contains(item),
                          title: Text(item, style: const TextStyle(fontSize: 13)),
                          onChanged: (checked) {
                            setState(() {
                              if (checked ?? false) {
                                _selected.add(item);
                              } else {
                                _selected.remove(item);
                              }
                            });
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_selected.toList()),
          child: const Text('OK'),
        ),
      ],
    );
  }
}
