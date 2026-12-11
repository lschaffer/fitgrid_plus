import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../core/fitgrid_table.dart';
import 'fitgrid_plus_editing_options.dart';
import 'fitgrid_plus_events.dart';

/// Data type of a FitGridPlus column.
enum FitGridPlusColumnType {
  text,
  number,
  currency,
  date,
  datetime,
  boolean,
  select,
  sparkline,
}

/// Aggregate calculation type for column footers and group summaries.
enum FitGridPlusAggregateType { none, sum, average, min, max, count }

/// Context passed to [FitGridPlusColumn.customEditorBuilder] across cell, row,
/// and modal form editing modes.
class FitGridPlusEditorContext {
  final FitGridPlusColumn column;
  final dynamic value;
  final Map<String, dynamic> row;
  final int? rowIndex;
  final FitGridPlusEditMode mode;
  final bool isNewRow;
  final bool readOnly;
  final bool disabled;
  final String? errorText;
  final Map<String, dynamic>? editorOptions;

  /// Updates the current column's edited value.
  final void Function(dynamic newValue) onChanged;

  /// Updates any field in the active draft row (e.g., resetting dependent fields).
  final void Function(String field, dynamic newValue) setFieldValue;

  /// Optional callback to commit immediately (for example inside single-cell editing).
  final VoidCallback? onCommit;

  /// Optional callback to cancel the active edit session.
  final VoidCallback? onCancel;

  const FitGridPlusEditorContext({
    required this.column,
    required this.value,
    required this.row,
    this.rowIndex,
    required this.mode,
    this.isNewRow = false,
    this.readOnly = false,
    this.disabled = false,
    this.errorText,
    this.editorOptions,
    required this.onChanged,
    required this.setFieldValue,
    this.onCommit,
    this.onCancel,
  });
}

/// Builder signature for rich custom column editors receiving [FitGridPlusEditorContext].
typedef FitGridPlusCustomEditorBuilder = Widget Function(
  BuildContext context,
  FitGridPlusEditorContext editorContext,
);

/// Represents a column in the [FitGridPlus].
class FitGridPlusColumn {
  final String field;
  final String title;
  final FitGridPlusColumnType type;
  final double? width;
  final double minWidth;
  final double? maxWidth;
  final FitGridColumnWidth? columnWidth;
  final bool resizable;
  final bool isGroupable;
  final bool isSortable;
  final bool isFilterable;

  /// Whether this column is editable. If omitted, falls back to [enableEditingMode].
  final bool? editable;

  /// Legacy property for editing. Prefer using [editable].
  final bool enableEditingMode;

  /// Layout order of this column in [FitGridPlusEditMode.form]. Columns with lower indices appear first.
  final int? editorIndex;

  /// Explicit input widget type to use when editing this column. Defaults to matching [type].
  final FitGridPlusEditorType? editorType;

  /// Optional parameters for the editor (e.g. min, max, step, placeholder, or custom options).
  final Map<String, dynamic>? editorOptions;

  /// Validation function that returns an error message if [value] is invalid, or null if valid.
  final String? Function(dynamic value)? validator;

  /// Whether a value is mandatory. Empty values fail with "`title` is required".
  final bool required;

  /// Called whenever the value of this column changes during editing.
  final void Function(dynamic value, Map<String, dynamic> draftRow)? onChanged;

  /// Bespoke editor widget builder for custom input controls.
  final Widget Function(
    BuildContext context,
    dynamic value,
    ValueChanged<dynamic> onChanged,
  )? editorBuilder;

  /// Rich custom editor builder receiving [FitGridPlusEditorContext] across
  /// cell, row, and form editing modes.
  final FitGridPlusCustomEditorBuilder? customEditorBuilder;

  final FitGridPlusAggregateType aggregateType;
  final String? numberFormat;
  final List<String>? selectOptions;

  /// Optional custom widget cell builder.
  final FitGridCellBuilder<Map<String, dynamic>>? cellBuilder;

  /// A chart painted directly on canvas into each cell of this column: a data bar, a progress track or a sparkline.
  final FitGridCellVisual<Map<String, dynamic>>? visual;

  /// Per-cell text style override for conditional formatting.
  final TextStyle? Function(dynamic value, Map<String, dynamic> row)? cellStyle;

  /// Per-cell text color override for conditional formatting.
  final Color? Function(dynamic value, Map<String, dynamic> row)? cellColor;

  const FitGridPlusColumn({
    required this.field,
    required this.title,
    this.type = FitGridPlusColumnType.text,
    this.width,
    this.minWidth = 80.0,
    this.maxWidth,
    this.columnWidth,
    this.resizable = true,
    this.isGroupable = true,
    this.isSortable = true,
    this.isFilterable = true,
    bool? isEditable,
    bool? editable,
    this.enableEditingMode = false,
    this.editorIndex,
    this.editorType,
    this.editorOptions,
    this.validator,
    this.required = false,
    this.onChanged,
    this.editorBuilder,
    this.customEditorBuilder,
    this.aggregateType = FitGridPlusAggregateType.none,
    this.numberFormat,
    this.selectOptions,
    this.cellBuilder,
    this.visual,
    this.cellStyle,
    this.cellColor,
  }) : editable = isEditable ?? editable;

  /// Creates a horizontal data bar visual behind the cell's text.
  static FitGridCellVisual<Map<String, dynamic>> dataBar({
    num? Function(Map<String, dynamic> row)? valueOf,
    num? min,
    num? max,
    Color? color,
    Color? negativeColor,
    bool showText = true,
  }) =>
      FitGridCellVisual.bar(
        valueOf ?? (row) => null,
        min: min,
        max: max,
        color: color,
        negativeColor: negativeColor,
        showText: showText,
      );

  /// Creates a progress track visual filled to a fraction between 0 and 1.
  static FitGridCellVisual<Map<String, dynamic>> progress({
    required double? Function(Map<String, dynamic> row) fractionOf,
    Color? color,
    bool showText = true,
  }) =>
      FitGridCellVisual.progress(fractionOf, color: color, showText: showText);

  /// Creates a sparkline visual through a series of values, scaled to the cell.
  static FitGridCellVisual<Map<String, dynamic>> sparkline({
    required List<num> Function(Map<String, dynamic> row) valuesOf,
    Color? color,
    bool filled = true,
  }) =>
      FitGridCellVisual.sparkline(valuesOf, color: color, filled: filled);

  /// Whether this column can be edited.
  bool get isEditable => editable ?? enableEditingMode;

  /// Runs the [required] check, then [validator]. Returns an error or null.
  String? validate(dynamic value) {
    if (required &&
        (value == null || (value is String && value.trim().isEmpty))) {
      return '$title is required';
    }
    return validator?.call(value);
  }

  /// Converts this [FitGridPlusColumn] into a [FitGridColumn] used by the underlying engine.
  FitGridColumn<Map<String, dynamic>> toFitGridColumn({
    FitGridPlusEditorPreparingEvent Function(
      Map<String, dynamic> row,
      int rowIndex,
      FitGridPlusColumn column,
      dynamic value,
      void Function(dynamic value) setValue,
    )? onPrepareCellEditor,
    void Function(
      Map<String, dynamic> row,
      int rowIndex,
      FitGridPlusColumn column,
    )? onCellEditorPrepared,
    void Function(
      Map<String, dynamic> row,
      int rowIndex,
      FitGridPlusColumn column,
      dynamic typedValue,
    )? onCellCommit,
    void Function(
      Map<String, dynamic> row,
      int rowIndex,
      String field,
      dynamic value,
    )? onSetSiblingField,
    String? Function()? getCellError,
  }) {
    FitGridAlignment alignment = FitGridAlignment.start;
    if (type == FitGridPlusColumnType.number ||
        type == FitGridPlusColumnType.currency) {
      alignment = FitGridAlignment.end;
    } else if (type == FitGridPlusColumnType.boolean) {
      alignment = FitGridAlignment.center;
    }

    FitGridFilterSpec<Map<String, dynamic>>? filterSpec;
    if (isFilterable) {
      switch (type) {
        case FitGridPlusColumnType.number:
        case FitGridPlusColumnType.currency:
          filterSpec = FitGridFilterSpec.number((r) => _extractNum(r[field]));
          break;
        case FitGridPlusColumnType.date:
        case FitGridPlusColumnType.datetime:
          filterSpec = FitGridFilterSpec.date((r) => _extractDate(r[field]));
          break;
        case FitGridPlusColumnType.select:
          filterSpec = FitGridFilterSpec.values(options: selectOptions);
          break;
        case FitGridPlusColumnType.boolean:
          filterSpec = const FitGridFilterSpec.values(
            options: ['true', 'false'],
          );
          break;
        case FitGridPlusColumnType.text:
          filterSpec = const FitGridFilterSpec.text();
          break;
        case FitGridPlusColumnType.sparkline:
          break;
      }
    }

    FitGridAggregate<Map<String, dynamic>>? aggregateFunc;
    String? footLabel;
    if (aggregateType != FitGridPlusAggregateType.none) {
      final isCount = aggregateType == FitGridPlusAggregateType.count;
      final defaultFmt = isCount ? '#,###' : '#,###.##';
      var rawFmt = numberFormat ?? defaultFmt;
      if (isCount && rawFmt.contains('Total:')) {
        rawFmt = rawFmt.replaceAll('Total:', '').trim();
      }
      final nf = NumberFormat(rawFmt);

      footLabel = switch (aggregateType) {
        FitGridPlusAggregateType.sum => 'Total: ',
        FitGridPlusAggregateType.average => 'Avg: ',
        FitGridPlusAggregateType.min => 'Min: ',
        FitGridPlusAggregateType.max => 'Max: ',
        FitGridPlusAggregateType.count => 'Count: ',
        FitGridPlusAggregateType.none => null,
      };

      aggregateFunc = (List<Map<String, dynamic>> rows) {
        if (rows.isEmpty) return '0';
        if (aggregateType == FitGridPlusAggregateType.count) {
          return nf.format(rows.length);
        }
        final nums = <num>[];
        for (final r in rows) {
          final n = _extractNum(r[field]);
          if (n != null) nums.add(n);
        }
        if (nums.isEmpty) return '0';
        num val = 0;
        switch (aggregateType) {
          case FitGridPlusAggregateType.sum:
            val = nums.reduce((a, b) => a + b);
            break;
          case FitGridPlusAggregateType.average:
            val = nums.reduce((a, b) => a + b) / nums.length;
            break;
          case FitGridPlusAggregateType.min:
            val = nums.reduce(math.min);
            break;
          case FitGridPlusAggregateType.max:
            val = nums.reduce(math.max);
            break;
          case FitGridPlusAggregateType.count:
          case FitGridPlusAggregateType.none:
            break;
        }
        if (type == FitGridPlusColumnType.currency) {
          return '\$${nf.format(val)}';
        }
        return nf.format(val);
      };
    }

    FitGridEditor<Map<String, dynamic>>? editor;
    if (isEditable) {
      final cellBox = _CellEditBox();
      final needsHost = customEditorBuilder != null ||
          editorBuilder != null ||
          editorType == FitGridPlusEditorType.boolean ||
          type == FitGridPlusColumnType.boolean ||
          editorType == FitGridPlusEditorType.select ||
          type == FitGridPlusColumnType.select ||
          editorType == FitGridPlusEditorType.date ||
          editorType == FitGridPlusEditorType.dateTime ||
          type == FitGridPlusColumnType.date ||
          type == FitGridPlusColumnType.datetime ||
          onPrepareCellEditor != null ||
          onCellEditorPrepared != null;

      final FitGridEditorBuilder<Map<String, dynamic>>? effectiveBuilder =
          needsHost
              ? (context, session) => _FitGridPlusCellEditorHost(
                    column: this,
                    session: session,
                    box: cellBox,
                    onPrepareCellEditor: onPrepareCellEditor,
                    onCellEditorPrepared: onCellEditorPrepared,
                    onSetSiblingField: onSetSiblingField,
                    getCellError: getCellError,
                  )
              : null;

      editor = FitGridEditor<Map<String, dynamic>>(
        initialText: (row) => row[field]?.toString() ?? '',
        validator: (validator != null || required)
            ? (row, text) {
                final val = cellBox.hasTypedValue
                    ? cellBox.typedValue
                    : _decodeTextValue(text);
                return validate(val);
              }
            : null,
        builder: effectiveBuilder,
        onCommit: (row, index, text) {
          final typedVal = cellBox.hasTypedValue
              ? cellBox.typedValue
              : _decodeTextValue(text);
          cellBox.clear();
          if (onCellCommit != null) {
            onCellCommit(row, index, this, typedVal);
          } else {
            row[field] = typedVal;
            onChanged?.call(row[field], row);
          }
        },
      );
    }

    FitGridCellVisual<Map<String, dynamic>>? effectiveVisual = visual;
    if (effectiveVisual == null && type == FitGridPlusColumnType.sparkline) {
      effectiveVisual = FitGridCellVisual.sparkline((row) {
        final raw = row[field];
        if (raw is List) {
          return raw
              .map((e) => e is num ? e : num.tryParse(e.toString()) ?? 0)
              .toList();
        }
        return const <num>[];
      });
    }

    FitGridCellStyle<Map<String, dynamic>>? effectiveCellStyle;
    if (cellStyle != null || cellColor != null) {
      effectiveCellStyle = (row, index) {
        final val = row[field];
        TextStyle? style = cellStyle?.call(val, row);
        if (cellColor != null) {
          final c = cellColor!(val, row);
          if (c != null) {
            style = (style ?? const TextStyle()).copyWith(color: c);
          }
        }
        return style;
      };
    }

    final effectiveWidth = columnWidth ??
        (!resizable && width != null && width! > 0
            ? FitGridColumnWidth.fixed(width!)
            : FitGridColumnWidth.auto(min: minWidth, max: maxWidth));

    return FitGridColumn<Map<String, dynamic>>(
      id: field,
      label: title,
      value: (row) => _formatDisplayValue(row[field]),
      width: effectiveWidth,
      alignment: alignment,
      sortable: isSortable,
      resizable: resizable,
      sortValue: (row) => _sortValueOf(row[field]),
      filter: filterSpec,
      aggregate: aggregateFunc,
      footerLabel: footLabel,
      editor: editor,
      cellBuilder: cellBuilder,
      visual: effectiveVisual,
      cellStyle: effectiveCellStyle,
    );
  }

  /// Formats a raw field value into human-readable text according to column type and numberFormat.
  String formatDisplayValue(dynamic raw) => _formatDisplayValue(raw);

  String _formatDisplayValue(dynamic raw) {
    if (raw == null) return '';
    if (type == FitGridPlusColumnType.sparkline) {
      if (raw is List) return raw.join(', ');
      return raw.toString();
    }
    if (type == FitGridPlusColumnType.currency) {
      final n = _extractNum(raw);
      if (n != null) {
        final nf = NumberFormat(numberFormat ?? '#,###.##');
        return '\$${nf.format(n)}';
      }
    } else if (type == FitGridPlusColumnType.number && numberFormat != null) {
      final n = _extractNum(raw);
      if (n != null) {
        return NumberFormat(numberFormat).format(n);
      }
    } else if (type == FitGridPlusColumnType.date && raw is DateTime) {
      return DateFormat('yyyy-MM-dd').format(raw);
    } else if (type == FitGridPlusColumnType.datetime && raw is DateTime) {
      return DateFormat('yyyy-MM-dd HH:mm').format(raw);
    }
    return raw.toString();
  }

  Object? _sortValueOf(dynamic raw) {
    if (raw == null) return null;
    if (type == FitGridPlusColumnType.number ||
        type == FitGridPlusColumnType.currency) {
      return _extractNum(raw);
    }
    if (type == FitGridPlusColumnType.date ||
        type == FitGridPlusColumnType.datetime) {
      return _extractDate(raw);
    }
    if (type == FitGridPlusColumnType.boolean) {
      return raw is bool ? raw : (raw.toString().toLowerCase() == 'true');
    }
    return raw.toString();
  }

  num? _extractNum(dynamic raw) {
    if (raw == null) return null;
    if (raw is num) return raw;
    final cleaned = raw.toString().replaceAll(RegExp(r'[^0-9.-]'), '');
    return num.tryParse(cleaned);
  }

  DateTime? _extractDate(dynamic raw) {
    if (raw == null) return null;
    if (raw is DateTime) return raw;
    return DateTime.tryParse(raw.toString());
  }

  FitGridPlusColumn copyWith({
    String? field,
    String? title,
    FitGridPlusColumnType? type,
    double? width,
    double? minWidth,
    double? maxWidth,
    FitGridColumnWidth? columnWidth,
    bool? resizable,
    bool? isGroupable,
    bool? isSortable,
    bool? isFilterable,
    bool? editable,
    bool? isEditable,
    bool? enableEditingMode,
    int? editorIndex,
    FitGridPlusEditorType? editorType,
    Map<String, dynamic>? editorOptions,
    String? Function(dynamic value)? validator,
    bool? required,
    void Function(dynamic value, Map<String, dynamic> draftRow)? onChanged,
    Widget Function(
      BuildContext context,
      dynamic value,
      ValueChanged<dynamic> onChanged,
    )? editorBuilder,
    FitGridPlusCustomEditorBuilder? customEditorBuilder,
    FitGridPlusAggregateType? aggregateType,
    String? numberFormat,
    List<String>? selectOptions,
    FitGridCellBuilder<Map<String, dynamic>>? cellBuilder,
    FitGridCellVisual<Map<String, dynamic>>? visual,
    TextStyle? Function(dynamic value, Map<String, dynamic> row)? cellStyle,
    Color? Function(dynamic value, Map<String, dynamic> row)? cellColor,
  }) {
    return FitGridPlusColumn(
      field: field ?? this.field,
      title: title ?? this.title,
      type: type ?? this.type,
      width: width ?? this.width,
      minWidth: minWidth ?? this.minWidth,
      maxWidth: maxWidth ?? this.maxWidth,
      columnWidth: columnWidth ?? this.columnWidth,
      resizable: resizable ?? this.resizable,
      isGroupable: isGroupable ?? this.isGroupable,
      isSortable: isSortable ?? this.isSortable,
      isFilterable: isFilterable ?? this.isFilterable,
      editable: isEditable ?? editable ?? this.editable,
      enableEditingMode: enableEditingMode ?? (isEditable == false ? false : this.enableEditingMode),
      editorIndex: editorIndex ?? this.editorIndex,
      editorType: editorType ?? this.editorType,
      editorOptions: editorOptions ?? this.editorOptions,
      validator: validator ?? this.validator,
      required: required ?? this.required,
      onChanged: onChanged ?? this.onChanged,
      editorBuilder: editorBuilder ?? this.editorBuilder,
      customEditorBuilder: customEditorBuilder ?? this.customEditorBuilder,
      aggregateType: aggregateType ?? this.aggregateType,
      numberFormat: numberFormat ?? this.numberFormat,
      selectOptions: selectOptions ?? this.selectOptions,
      cellBuilder: cellBuilder ?? this.cellBuilder,
      visual: visual ?? this.visual,
      cellStyle: cellStyle ?? this.cellStyle,
      cellColor: cellColor ?? this.cellColor,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FitGridPlusColumn &&
          runtimeType == other.runtimeType &&
          field == other.field &&
          title == other.title &&
          type == other.type &&
          width == other.width &&
          minWidth == other.minWidth &&
          maxWidth == other.maxWidth &&
          editable == other.editable &&
          required == other.required &&
          editorType == other.editorType &&
          numberFormat == other.numberFormat &&
          isSortable == other.isSortable &&
          isGroupable == other.isGroupable &&
          isFilterable == other.isFilterable &&
          aggregateType == other.aggregateType;

  @override
  int get hashCode => Object.hash(
        field,
        title,
        type,
        width,
        minWidth,
        maxWidth,
        editable,
        required,
        editorType,
        numberFormat,
        isSortable,
        isGroupable,
        isFilterable,
        aggregateType,
      );

  dynamic _decodeTextValue(String text) {
    if (type == FitGridPlusColumnType.number ||
        type == FitGridPlusColumnType.currency) {
      return num.tryParse(text.replaceAll(RegExp(r'[^0-9.-]'), '')) ?? text;
    } else if (type == FitGridPlusColumnType.boolean) {
      return text.toLowerCase() == 'true';
    }
    return text;
  }

  Map<String, dynamic> toJson() => {
        'field': field,
        'title': title,
        'type': type.name,
        'isGroupable': isGroupable,
        'isSortable': isSortable,
        'isFilterable': isFilterable,
        'editable': isEditable,
        'required': required,
        if (maxWidth != null) 'max_width': maxWidth,
        if (editorIndex != null) 'editorIndex': editorIndex,
        'aggregateType': aggregateType.name,
      };
}

class _CellEditBox {
  bool hasTypedValue = false;
  dynamic typedValue;

  void setTyped(dynamic value) {
    hasTypedValue = true;
    typedValue = value;
  }

  void clear() {
    hasTypedValue = false;
    typedValue = null;
  }
}

class _FitGridPlusCellEditorHost extends StatefulWidget {
  final FitGridPlusColumn column;
  final FitGridEditorSession<Map<String, dynamic>> session;
  final _CellEditBox box;
  final FitGridPlusEditorPreparingEvent Function(
    Map<String, dynamic> row,
    int rowIndex,
    FitGridPlusColumn column,
    dynamic value,
    void Function(dynamic value) setValue,
  )? onPrepareCellEditor;
  final void Function(
    Map<String, dynamic> row,
    int rowIndex,
    FitGridPlusColumn column,
  )? onCellEditorPrepared;
  final void Function(
    Map<String, dynamic> row,
    int rowIndex,
    String field,
    dynamic value,
  )? onSetSiblingField;
  final String? Function()? getCellError;

  const _FitGridPlusCellEditorHost({
    required this.column,
    required this.session,
    required this.box,
    this.onPrepareCellEditor,
    this.onCellEditorPrepared,
    this.onSetSiblingField,
    this.getCellError,
  });

  @override
  State<_FitGridPlusCellEditorHost> createState() =>
      _FitGridPlusCellEditorHostState();
}

class _FitGridPlusCellEditorHostState
    extends State<_FitGridPlusCellEditorHost> {
  dynamic _currentValue;
  FitGridPlusEditorPreparingEvent? _prep;
  bool _preparedNotified = false;
  TextEditingController? _textController;
  FocusNode? _textFocusNode;
  bool _textClosing = false;

  @override
  void initState() {
    super.initState();
    _currentValue = widget.session.row[widget.column.field];
    _prep = widget.onPrepareCellEditor?.call(
      widget.session.row,
      widget.session.rowIndex,
      widget.column,
      _currentValue,
      _setTypedValue,
    );

    if (_prep?.cancel == true) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.session.cancel();
      });
      return;
    }

    if (_usesFallbackTextField) {
      final initText =
          _currentValue?.toString() ?? widget.session.initialText;
      _textController = TextEditingController(text: initText);
      _textController!.selection = TextSelection(
        baseOffset: 0,
        extentOffset: initText.length,
      );
      _textFocusNode = FocusNode(debugLabel: 'FitGridPlusCellTextEditor');
      _textFocusNode!.addListener(_onTextFocusChanged);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _textFocusNode?.requestFocus();
      });
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_preparedNotified) {
        _preparedNotified = true;
        widget.onCellEditorPrepared?.call(
          widget.session.row,
          widget.session.rowIndex,
          widget.column,
        );
      }
    });
  }

  bool get _usesFallbackTextField {
    final prep = _prep;
    if (prep != null && (prep.disabled || prep.readOnly || prep.customEditor != null)) {
      return false;
    }
    if (widget.column.customEditorBuilder != null ||
        widget.column.editorBuilder != null) {
      return false;
    }
    final col = widget.column;
    if (col.editorType == FitGridPlusEditorType.boolean ||
        col.type == FitGridPlusColumnType.boolean ||
        col.editorType == FitGridPlusEditorType.select ||
        col.type == FitGridPlusColumnType.select ||
        col.editorType == FitGridPlusEditorType.date ||
        col.editorType == FitGridPlusEditorType.dateTime ||
        col.type == FitGridPlusColumnType.date ||
        col.type == FitGridPlusColumnType.datetime) {
      return false;
    }
    return true;
  }

  void _setTypedValue(dynamic newVal) {
    _currentValue = newVal;
    widget.box.setTyped(newVal);
    if (mounted) {
      setState(() {});
    }
  }

  void _commitTypedValue(dynamic newVal) {
    widget.box.setTyped(newVal);
    widget.session.commit(newVal?.toString() ?? '');
  }

  void _onTextFocusChanged() {
    if (_textFocusNode == null || _textFocusNode!.hasFocus || _textClosing) {
      return;
    }
    _textClosing = true;
    final text = _textController?.text ?? '';
    final ok = widget.session.commit(text);
    if (!ok && mounted) {
      _textClosing = false;
    }
  }

  @override
  void dispose() {
    _textFocusNode
      ?..removeListener(_onTextFocusChanged)
      ..dispose();
    _textController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prep = _prep;
    if (prep != null && prep.cancel) {
      return const SizedBox.shrink();
    }
    if (prep != null && (prep.disabled || prep.readOnly)) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: Alignment.centerLeft,
        child: Opacity(
          opacity: prep.disabled ? 0.55 : 0.8,
          child: Text(
            widget.column.formatDisplayValue(_currentValue),
            style: const TextStyle(fontSize: 12),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      );
    }
    if (prep?.customEditor != null) {
      return prep!.customEditor!;
    }

    final col = widget.column;
    final effectiveOptions = prep?.editorOptions ?? col.editorOptions;

    if (col.customEditorBuilder != null) {
      final editorCtx = FitGridPlusEditorContext(
        column: col,
        value: _currentValue,
        row: Map<String, dynamic>.from(widget.session.row)
          ..[col.field] = _currentValue,
        rowIndex: widget.session.rowIndex,
        mode: FitGridPlusEditMode.cell,
        isNewRow: false,
        readOnly: prep?.readOnly ?? false,
        disabled: prep?.disabled ?? false,
        errorText: widget.getCellError?.call(),
        editorOptions: effectiveOptions,
        onChanged: _setTypedValue,
        setFieldValue: (f, v) {
          if (f == col.field) {
            _setTypedValue(v);
          } else {
            widget.onSetSiblingField?.call(
              widget.session.row,
              widget.session.rowIndex,
              f,
              v,
            );
          }
        },
        onCommit: () => _commitTypedValue(_currentValue),
        onCancel: widget.session.cancel,
      );
      return col.customEditorBuilder!(context, editorCtx);
    }

    if (col.editorBuilder != null) {
      return col.editorBuilder!(
        context,
        _currentValue ?? widget.session.initialText,
        (val) => _commitTypedValue(val),
      );
    }

    if (col.editorType == FitGridPlusEditorType.boolean ||
        col.type == FitGridPlusColumnType.boolean) {
      final boolVal =
          _currentValue == true || _currentValue?.toString().toLowerCase() == 'true';
      return Center(
        child: Checkbox(
          value: boolVal,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          onChanged: (v) => _commitTypedValue(v ?? false),
        ),
      );
    }

    if (col.editorType == FitGridPlusEditorType.select ||
        col.type == FitGridPlusColumnType.select) {
      final options = <String>[];
      if (effectiveOptions?['items'] is List) {
        for (final item in effectiveOptions!['items'] as List) {
          options.add(item.toString());
        }
      } else if (col.selectOptions != null) {
        options.addAll(col.selectOptions!);
      }

      if (options.isNotEmpty) {
        final currentStr = _currentValue?.toString() ?? widget.session.initialText;
        final effectiveVal = options.contains(currentStr) ? currentStr : null;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          alignment: Alignment.centerLeft,
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isDense: true,
              isExpanded: true,
              value: effectiveVal,
              items: options
                  .map(
                    (opt) => DropdownMenuItem(
                      value: opt,
                      child: Text(opt, style: const TextStyle(fontSize: 12)),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) _commitTypedValue(v);
              },
            ),
          ),
        );
      }
    }

    if (col.editorType == FitGridPlusEditorType.date ||
        col.editorType == FitGridPlusEditorType.dateTime ||
        col.type == FitGridPlusColumnType.date ||
        col.type == FitGridPlusColumnType.datetime) {
      final isDateTime = col.editorType == FitGridPlusEditorType.dateTime ||
          col.type == FitGridPlusColumnType.datetime;
      String dateStr = '';
      if (_currentValue is DateTime) {
        dateStr = isDateTime
            ? DateFormat('yyyy-MM-dd HH:mm').format(_currentValue as DateTime)
            : DateFormat('yyyy-MM-dd').format(_currentValue as DateTime);
      } else if (_currentValue != null && _currentValue.toString().isNotEmpty) {
        dateStr = _currentValue.toString();
      } else if (widget.session.initialText.isNotEmpty) {
        dateStr = widget.session.initialText;
      }

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: Alignment.centerLeft,
        child: InkWell(
          onTap: () async {
            DateTime initDate = DateTime.now();
            if (_currentValue is DateTime) {
              initDate = _currentValue as DateTime;
            } else if (_currentValue != null) {
              final p = DateTime.tryParse(_currentValue.toString());
              if (p != null) initDate = p;
            }
            final picked = await showDatePicker(
              context: context,
              initialDate: initDate,
              firstDate: DateTime(1900),
              lastDate: DateTime(2100),
            );
            if (picked != null) {
              if (isDateTime) {
                if (!context.mounted) return;
                final pickedTime = await showTimePicker(
                  context: context,
                  initialTime: TimeOfDay.fromDateTime(initDate),
                );
                final dt = DateTime(
                  picked.year,
                  picked.month,
                  picked.day,
                  pickedTime?.hour ?? 0,
                  pickedTime?.minute ?? 0,
                );
                _commitTypedValue(DateFormat('yyyy-MM-dd HH:mm').format(dt));
              } else {
                _commitTypedValue(DateFormat('yyyy-MM-dd').format(picked));
              }
            }
          },
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isDateTime
                    ? Icons.access_time_outlined
                    : Icons.calendar_today_outlined,
                size: 14,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  dateStr.isNotEmpty ? dateStr : 'Select',
                  style: const TextStyle(fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Center(
        child: TextField(
          controller: _textController,
          focusNode: _textFocusNode,
          style: const TextStyle(fontSize: 12),
          textAlign: (col.type == FitGridPlusColumnType.number ||
                  col.type == FitGridPlusColumnType.currency)
              ? TextAlign.end
              : TextAlign.start,
          keyboardType: (col.type == FitGridPlusColumnType.number ||
                  col.type == FitGridPlusColumnType.currency)
              ? const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                )
              : null,
          decoration: const InputDecoration(
            isDense: true,
            border: InputBorder.none,
            contentPadding: EdgeInsets.zero,
          ),
          onSubmitted: (val) {
            _textClosing = true;
            final ok = widget.session.commit(val);
            if (!ok && mounted) _textClosing = false;
          },
        ),
      ),
    );
  }
}
