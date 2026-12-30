import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/fitgrid_table.dart';
import '../config/fitgrid_plus_dynamic_storage.dart';
import '../data/excel_table_parser.dart';
import '../data/fitgrid_plus_data_cleaner.dart';
import '../models/fitgrid_plus_column.dart';
import '../models/fitgrid_plus_conditional_format.dart';
import '../models/fitgrid_plus_context_action.dart';
import '../models/fitgrid_plus_data_auditor.dart';
import '../models/fitgrid_plus_data_source.dart';
import '../models/fitgrid_plus_dynamic_datasource.dart';
import '../models/fitgrid_plus_edit_history.dart';
import '../models/fitgrid_plus_editing_options.dart';
import '../models/fitgrid_plus_events.dart';
import '../models/fitgrid_plus_filter_builder_options.dart';
import '../models/fitgrid_plus_filter_expression.dart';
import '../models/fitgrid_plus_master_detail.dart';
import '../models/fitgrid_plus_pivot.dart';
import '../models/fitgrid_plus_range_summary.dart';
import '../models/fitgrid_plus_view_mode.dart';
import '../widgets/fitgrid_plus_column_chooser_dialog.dart';
import '../widgets/fitgrid_plus_column_editor_dialog.dart';
import '../widgets/fitgrid_plus_columns_editor_dialog.dart';
import '../widgets/fitgrid_plus_data_auditor_dialog.dart';
import '../widgets/fitgrid_plus_excel_dialogs.dart';
import '../widgets/fitgrid_plus_filter_builder_dialog.dart';
import '../widgets/fitgrid_plus_form_dialog.dart';

/// Controller coordinating grid state, grouping, filtering, sorting,
/// column visibility, pivot aggregation, DevExtreme editing, and data export.
class FitGridPlusController extends ChangeNotifier {
  FitGridController<Map<String, dynamic>>? _fitController;
  FitGridPlusDataSource? _dataSource;
  List<FitGridPlusColumn> _columns = [];

  FitGridPlusDynamicDescriptor? _activeDynamicDatasource;
  FitGridPlusExcelWorkbook? _activeExcelWorkbook;

  /// Active dynamic datasource descriptor if currently bound to a dynamic dataset.
  FitGridPlusDynamicDescriptor? get activeDynamicDatasource =>
      _activeDynamicDatasource;

  /// Active Excel workbook if currently bound to an imported Excel dataset.
  FitGridPlusExcelWorkbook? get activeExcelWorkbook => _activeExcelWorkbook;

  List<String> _activeGrouping = [];
  final Map<String, Map<String, dynamic>> _activeFilters = {};
  String? _activeSortColumn;
  bool _isSortDescending = false;
  final Set<String> _hiddenFields = {};
  String _searchQuery = '';
  bool _showColumnFilterRow = true;
  bool _showGroupPanel = true;
  bool _isApplyingFilters = false;
  FitGridPlusFilterNode? _filterNode;
  bool _filterEnabled = true;
  bool _filterSyncEnabled = true;
  FitGridPlusFilterNode? _dataSourceFilterNode;
  bool _showFilterPanel = true;
  bool _showFilterBuilderButton = true;
  FitGridPlusFilterBuilderOptions _filterBuilderOptions =
      const FitGridPlusFilterBuilderOptions();
  FitGridPlusFilterBuilderPopupOptions _filterBuilderPopupOptions =
      const FitGridPlusFilterBuilderPopupOptions();
  FitGridPlusFilterPanelOptions _filterPanelOptions =
      const FitGridPlusFilterPanelOptions();
  void Function(List<dynamic>? filterExpression)? _onFilterValueChanged;
  FitGridPlusEvents _events = const FitGridPlusEvents();
  final FitGridPlusEditHistory _editHistory = FitGridPlusEditHistory();
  bool _enableUndoRedo = true;
  bool _isReplayingHistory = false;
  final Map<String, FitGridFreeze> _columnFreezes = {};
  bool _showColumnChooserButton = true;
  bool _lastSaveWasCanceled = false;
  List<FitGridSortKey> _lastEmittedSortKeys = const [];
  int _lastEmittedPageIndex = 0;
  int _lastEmittedPageSize = 25;

  /// Enterprise edit history powering undo/redo across Cell, Row, and Form modes.
  FitGridPlusEditHistory get editHistory => _editHistory;

  /// Whether undo/redo tracking is enabled for local edits.
  bool get enableUndoRedo => _enableUndoRedo;
  set enableUndoRedo(bool value) {
    if (_enableUndoRedo == value) return;
    _enableUndoRedo = value;
    notifyListeners();
  }

  /// Whether at least one edit step can be undone.
  bool get canUndo =>
      _editHistory.canUndo || (_fitController?.history.canUndo ?? false);

  /// Whether at least one undone edit step can be redone.
  bool get canRedo =>
      _editHistory.canRedo || (_fitController?.history.canRedo ?? false);

  /// Whether the Column Chooser & Pinning button is shown in the toolbar.
  bool get showColumnChooserButton => _showColumnChooserButton;
  set showColumnChooserButton(bool value) {
    if (_showColumnChooserButton == value) return;
    _showColumnChooserButton = value;
    notifyListeners();
  }

  /// Clears the undo/redo history stack.
  void clearEditHistory() {
    _editHistory.clear();
    _fitController?.history.clear();
    notifyListeners();
  }

  /// Reverts the most recent local edit (cell update, row update, insert, or delete).
  bool undo() {
    if (isReadonly || _fitController == null) return false;
    final entry = _editHistory.takeUndo();
    if (entry == null) {
      return _fitController!.undo();
    }
    _applyHistoryEntry(entry, isUndo: true);
    return true;
  }

  /// Reapplies the most recently undone local edit.
  bool redo() {
    if (isReadonly || _fitController == null) return false;
    final entry = _editHistory.takeRedo();
    if (entry == null) {
      return _fitController!.redo();
    }
    _applyHistoryEntry(entry, isUndo: false);
    return true;
  }

  int _findRowIndexForHistory(
    List<Map<String, dynamic>> allRows,
    Map<String, dynamic>? expectedRow,
    int fallbackIndex,
  ) {
    if (expectedRow != null) {
      for (var i = 0; i < allRows.length; i++) {
        if (mapEquals(allRows[i], expectedRow)) return i;
      }
      for (final keyField in const ['id', 'ID', 'OrderID', 'Order ID']) {
        if (expectedRow.containsKey(keyField) &&
            expectedRow[keyField] != null) {
          final targetId = expectedRow[keyField];
          for (var i = 0; i < allRows.length; i++) {
            if (allRows[i][keyField] == targetId) return i;
          }
        }
      }
    }
    if (allRows.isEmpty) return -1;
    return fallbackIndex.clamp(0, allRows.length - 1);
  }

  void _applyHistoryEntry(
    FitGridPlusHistoryEntry entry, {
    required bool isUndo,
  }) {
    final fc = _fitController;
    if (fc == null) return;
    _isReplayingHistory = true;
    try {
      final allRows = List<Map<String, dynamic>>.from(fc.data.rows);
      switch (entry.type) {
        case FitGridPlusHistoryActionType.rowInsert:
          if (isUndo) {
            final idx = _findRowIndexForHistory(
              allRows,
              entry.afterRow,
              entry.rowIndex,
            );
            if (idx >= 0 && idx < allRows.length) {
              allRows.removeAt(idx);
            }
          } else if (entry.afterRow != null) {
            final insertAt = entry.rowIndex.clamp(0, allRows.length);
            allRows.insert(
              insertAt,
              Map<String, dynamic>.from(entry.afterRow!),
            );
          }
          break;
        case FitGridPlusHistoryActionType.rowDelete:
          if (isUndo && entry.beforeRow != null) {
            final insertAt = entry.rowIndex.clamp(0, allRows.length);
            allRows.insert(
              insertAt,
              Map<String, dynamic>.from(entry.beforeRow!),
            );
          } else {
            final idx = _findRowIndexForHistory(
              allRows,
              entry.beforeRow,
              entry.rowIndex,
            );
            if (idx >= 0 && idx < allRows.length) {
              allRows.removeAt(idx);
            }
          }
          break;
        case FitGridPlusHistoryActionType.cellUpdate:
        case FitGridPlusHistoryActionType.rowUpdate:
          final searchRow = isUndo ? entry.afterRow : entry.beforeRow;
          final targetRow = isUndo ? entry.beforeRow : entry.afterRow;
          if (targetRow != null) {
            final idx = _findRowIndexForHistory(
              allRows,
              searchRow,
              entry.rowIndex,
            );
            if (idx >= 0 && idx < allRows.length) {
              allRows[idx] = Map<String, dynamic>.from(targetRow);
            }
          }
          break;
      }

      fc.data.rows = allRows;
      if (_dataSource is LocalFitGridPlusDataSource) {
        (_dataSource as LocalFitGridPlusDataSource).setData(allRows);
      }
      if (_activeDynamicDatasource != null &&
          !_activeDynamicDatasource!.isReadonly) {
        FitGridPlusDynamicStorage.updateDataRows(
          _activeDynamicDatasource!.name,
          allRows,
        );
      }
      logEditEvent(
        FitGridPlusEditEvent(
          action: isUndo ? 'undo' : 'redo',
          rowIndex: entry.rowIndex,
          field: entry.field,
          message:
              '${isUndo ? 'Undid' : 'Redid'}: ${entry.description.isNotEmpty ? entry.description : entry.type.name}',
          data: isUndo ? entry.beforeRow : entry.afterRow,
        ),
      );
      notifyListeners();
    } finally {
      _isReplayingHistory = false;
    }
  }

  /// Active event callbacks configured on this grid.
  FitGridPlusEvents get events => _events;

  /// Updates the active event callbacks configured on this grid.
  void setEvents(FitGridPlusEvents events) {
    _events = events;
  }

  /// Whether the most recent save attempt was aborted by a cancelable event
  /// ([FitGridPlusEvents.onSaving], [onRowInserting], or [onRowUpdating]).
  bool get lastSaveWasCanceled => _lastSaveWasCanceled;

  /// Looks up a column definition by its field id.
  FitGridPlusColumn? columnByField(String? field) {
    if (field == null) return null;
    for (final c in _columns) {
      if (c.field == field) return c;
    }
    for (final c in originalColumns) {
      if (c.field == field) return c;
    }
    return null;
  }

  Map<String, dynamic> _computeChanges(
    Map<String, dynamic> oldData,
    Map<String, dynamic> newData, {
    required bool isNewRow,
  }) {
    final changes = <String, dynamic>{};
    for (final entry in newData.entries) {
      if (isNewRow) {
        if (entry.value != null) {
          changes[entry.key] = entry.value;
        }
      } else if (entry.value != oldData[entry.key]) {
        changes[entry.key] = entry.value;
      }
    }
    return changes;
  }

  FitGridPlusViewMode _viewMode = FitGridPlusViewMode.grid;

  /// Current layout mode: [FitGridPlusViewMode.grid] (DataGrid) or [FitGridPlusViewMode.card] (card feed).
  FitGridPlusViewMode get viewMode => _viewMode;

  /// Sets the active view mode (grid or card).
  void setViewMode(FitGridPlusViewMode mode, {bool notify = true}) {
    if (_viewMode == mode) return;
    _viewMode = mode;
    if (notify) {
      notifyListeners();
    }
  }

  /// Toggles between grid and card view modes.
  void toggleViewMode() {
    setViewMode(
      _viewMode == FitGridPlusViewMode.grid
          ? FitGridPlusViewMode.card
          : FitGridPlusViewMode.grid,
    );
  }

  FitGridPlusContextMenuConfiguration _contextMenuConfig =
      const FitGridPlusContextMenuConfiguration();

  /// Configuration for right-click and long-press contextual menus.
  FitGridPlusContextMenuConfiguration get contextMenuConfig =>
      _contextMenuConfig;

  /// Sets the contextual menu configuration.
  void setContextMenuConfig(
    FitGridPlusContextMenuConfiguration config, {
    bool notify = true,
  }) {
    _contextMenuConfig = config;
    if (notify) {
      notifyListeners();
    }
  }

  /// Filters the grid to records matching [value] in [field].
  void filterSimilar({required String field, required dynamic value}) {
    setFilter(field, operator: 'equals', value: value);
  }

  FitGridPlusEditingOptions _editingOptions = const FitGridPlusEditingOptions();
  int? _editingRowIndex;
  Map<String, dynamic>? _draftRow;
  bool _isAddingRow = false;
  final Map<String, String> _validationErrors = {};

  /// Empty placeholder row shown in the grid while adding in row mode.
  Map<String, dynamic>? _pendingNewRow;

  /// Removes the row-mode placeholder row (if any) from the grid data.
  int _discardPendingRow() {
    final pending = _pendingNewRow;
    _pendingNewRow = null;
    if (pending == null || _fitController == null) return -1;
    final viewIdx = _fitController!.data.view.indexOf(pending);
    final allRows = List<Map<String, dynamic>>.from(_fitController!.data.rows)
      ..remove(pending);
    _fitController!.data.rows = allRows;
    return viewIdx;
  }

  /// Current editing options configured for this grid.
  FitGridPlusEditingOptions get editingOptions => _editingOptions;
  set editingOptions(FitGridPlusEditingOptions options) =>
      setEditingOptions(options);

  /// Index of the row currently being edited in row/form mode, or null.
  int? get editingRowIndex => _editingRowIndex;

  /// In-progress draft values for the currently edited or added row.
  Map<String, dynamic>? get draftRow => _draftRow;

  /// Whether a brand-new row is currently being added.
  bool get isAddingRow => _isAddingRow;

  /// Whether any row is currently in an active edit or add session.
  bool get isEditingRow => _editingRowIndex != null || _isAddingRow;

  /// Validation error messages keyed by column field name.
  Map<String, String> get validationErrors =>
      Map.unmodifiable(_validationErrors);

  /// Whether the active grid dataset is read-only.
  bool get isReadonly =>
      (_activeDynamicDatasource?.isReadonly ?? false) ||
      (_dataSource?.isReadonly ?? false) ||
      !_editingOptions.enabled;

  /// Updates the editing options and notifies listeners.
  void setEditingOptions(
    FitGridPlusEditingOptions options, {
    bool notify = true,
  }) {
    if (_editingOptions == options) return;
    if (options.mode != _editingOptions.mode && isEditingRow) {
      _discardPendingRow();
      _editingRowIndex = null;
      _isAddingRow = false;
      _draftRow = null;
      _validationErrors.clear();
    }
    _editingOptions = options;
    if (notify) {
      notifyListeners();
    }
  }

  final List<FitGridPlusEditEvent> _editEvents = [];

  /// Historical log of editing events.
  List<FitGridPlusEditEvent> get editEvents => List.unmodifiable(_editEvents);

  /// Records an editing event in the event history.
  void logEditEvent(FitGridPlusEditEvent event) {
    _editEvents.add(event);
    if (_editEvents.length > 500) {
      _editEvents.removeAt(0);
    }
    notifyListeners();
  }

  /// Clears all recorded editing events.
  void clearEditEvents() {
    _editEvents.clear();
    notifyListeners();
  }

  final List<FitGridPlusConditionalFormat> _conditionalFormats = [];

  /// Active conditional formatting rules.
  List<FitGridPlusConditionalFormat> get conditionalFormats =>
      List.unmodifiable(_conditionalFormats);

  /// Adds or updates a conditional formatting rule and updates the grid.
  void addConditionalFormat(
    FitGridPlusConditionalFormat format, {
    bool notify = true,
  }) {
    _conditionalFormats.removeWhere((f) => f.id == format.id);
    _conditionalFormats.add(format);
    _syncEffectiveColumns();
    if (notify) {
      notifyListeners();
    }
  }

  /// Removes a conditional formatting rule by [id].
  void removeConditionalFormat(String id) {
    _conditionalFormats.removeWhere((f) => f.id == id);
    _syncEffectiveColumns();
    notifyListeners();
  }

  /// Clears all conditional formatting rules or rules matching [field].
  void clearConditionalFormats([String? field]) {
    if (field != null) {
      _conditionalFormats.removeWhere((f) => f.field == field);
    } else {
      _conditionalFormats.clear();
    }
    _syncEffectiveColumns();
    notifyListeners();
  }

  /// Resolves row background color for conditional formatting.
  Color? resolveRowColor(Map<String, dynamic> row, int rowIndex) {
    for (final fmt in _conditionalFormats) {
      if (fmt.type == FitGridPlusFormatType.highlight &&
          fmt.applyToRow &&
          fmt.backgroundColor != null) {
        final val = fmt.field == '*' ? row : row[fmt.field];
        if (fmt.matches(val, row)) {
          return fmt.backgroundColor;
        }
      }
    }
    return null;
  }

  /// Builds a [FitGridColumn] from a [FitGridPlusColumn], applying active conditional formats.
  FitGridColumn<Map<String, dynamic>> buildFitGridColumn(
    FitGridPlusColumn col,
  ) {
    var effectiveCol = col;
    if (isReadonly) {
      effectiveCol = effectiveCol.copyWith(isEditable: false);
    }
    final fieldFormats = _conditionalFormats
        .where((f) => f.field == col.field)
        .toList();
    if (fieldFormats.isNotEmpty) {
      final barFormat = fieldFormats
          .where((f) => f.type == FitGridPlusFormatType.dataBar)
          .firstOrNull;
      final highlightFormats = fieldFormats
          .where((f) => f.type == FitGridPlusFormatType.highlight)
          .toList();
      final colorScaleFormat = fieldFormats
          .where((f) => f.type == FitGridPlusFormatType.colorScale)
          .firstOrNull;

      FitGridCellVisual<Map<String, dynamic>>? visual = col.visual;
      if (visual == null && barFormat != null) {
        visual = FitGridCellVisual.bar(
          (row) {
            final v = row[col.field];
            if (v is num) return v;
            if (v != null) return num.tryParse(v.toString());
            return null;
          },
          min: barFormat.min,
          max: barFormat.max,
          color: barFormat.positiveColor,
          negativeColor: barFormat.negativeColor,
          showText: barFormat.showText,
        );
      }

      TextStyle? Function(dynamic value, Map<String, dynamic> row)? cellStyle =
          col.cellStyle;
      if (highlightFormats.isNotEmpty || colorScaleFormat != null) {
        final existingStyle = cellStyle;
        cellStyle = (val, row) {
          TextStyle? base = existingStyle?.call(val, row);
          for (final h in highlightFormats) {
            if (h.matches(val, row)) {
              base = (base ?? const TextStyle()).copyWith(
                color: h.textColor,
                fontWeight: h.fontWeight,
                backgroundColor: h.applyToRow ? null : h.backgroundColor,
              );
            }
          }
          if (colorScaleFormat != null && val is num) {
            final min = colorScaleFormat.min ?? 0;
            final max = colorScaleFormat.max ?? 100;
            final interpolated = colorScaleFormat.interpolateColor(
              val,
              min,
              max,
            );
            if (interpolated != null) {
              base = (base ?? const TextStyle()).copyWith(color: interpolated);
            }
          }
          return base;
        };
      }

      effectiveCol = col.copyWith(visual: visual, cellStyle: cellStyle);
    }

    final enableCellLifecycle =
        !isReadonly &&
        !isPivotActive &&
        _editingOptions.enabled &&
        _editingOptions.mode == FitGridPlusEditMode.cell &&
        effectiveCol.isEditable;

    if (!enableCellLifecycle) {
      final base = effectiveCol.toFitGridColumn();
      final freezeOverride = _columnFreezes[effectiveCol.field];
      return freezeOverride != null
          ? base.copyWith(freeze: freezeOverride)
          : base;
    }

    final builtCol = effectiveCol.toFitGridColumn(
      onPrepareCellEditor: (row, rowIndex, column, value, setValue) {
        final prep = FitGridPlusEditorPreparingEvent(
          row: row,
          rowIndex: rowIndex,
          column: column,
          field: column.field,
          value: value,
          isNewRow: false,
          mode: FitGridPlusEditMode.cell,
          editorOptions: column.editorOptions != null
              ? Map<String, dynamic>.from(column.editorOptions!)
              : null,
          setValue: setValue,
        );
        _events.onEditorPreparing?.call(prep);
        return prep;
      },
      onCellEditorPrepared: (row, rowIndex, column) {
        _events.onEditorPrepared?.call(
          FitGridPlusEditorPreparedEvent(
            row: row,
            rowIndex: rowIndex,
            column: column,
            field: column.field,
            mode: FitGridPlusEditMode.cell,
          ),
        );
      },
      onCellCommit: (row, rowIndex, column, typedValue) {
        commitCellEdit(
          row: row,
          rowIndex: rowIndex,
          column: column,
          newValue: typedValue,
        );
      },
      onSetSiblingField: (row, rowIndex, field, value) {
        row[field] = value;
        columnByField(field)?.onChanged?.call(value, row);
        _editingOptions.commit?.call(field, value);
        notifyListeners();
      },
      getCellError: () => _fitController?.editing.error,
    );
    final freezeOverride = _columnFreezes[effectiveCol.field];
    return freezeOverride != null
        ? builtCol.copyWith(freeze: freezeOverride)
        : builtCol;
  }

  void _syncEffectiveColumns() {
    if (_fitController == null) return;
    final hidden = hiddenColumns.toSet();
    _fitController!.columns.columns = _columns.map((c) {
      final col = buildFitGridColumn(c);
      if (hidden.contains(c.field)) {
        return col.copyWith(visible: false);
      }
      return col;
    }).toList();
  }

  /// Starts adding a new row, initializing draft values with column defaults or [initialValues].
  void startAdd([Map<String, dynamic>? initialValues]) {
    if (isReadonly) return;
    _discardPendingRow();
    _editingRowIndex = null;
    _isAddingRow = true;
    _lastSaveWasCanceled = false;
    _validationErrors.clear();
    final initData = <String, dynamic>{};
    for (final col in _columns) {
      if (initialValues != null && initialValues.containsKey(col.field)) {
        initData[col.field] = initialValues[col.field];
      } else {
        initData[col.field] = null;
      }
    }
    _events.onInitNewRow?.call(FitGridPlusInitNewRowEvent(data: initData));
    _draftRow = Map<String, dynamic>.from(initData);

    // Row mode: show an empty record inline at the configured position.
    if (_editingOptions.mode == FitGridPlusEditMode.row &&
        _fitController != null) {
      final placeholder = Map<String, dynamic>.from(_draftRow!);
      final allRows = List<Map<String, dynamic>>.from(
        _fitController!.data.rows,
      );
      if (_editingOptions.insertRowPosition ==
          FitGridPlusInsertRowPosition.top) {
        allRows.insert(0, placeholder);
      } else {
        allRows.add(placeholder);
      }
      _fitController!.data.rows = allRows;
      _pendingNewRow = placeholder;
      final idx = _fitController!.data.view.indexOf(placeholder);
      _editingRowIndex = idx >= 0 ? idx : null;
    }

    logEditEvent(
      FitGridPlusEditEvent(
        action: 'startAdd',
        message: 'Started adding a new record',
        data: Map<String, dynamic>.from(_draftRow!),
      ),
    );
    notifyListeners();
  }

  /// Starts editing an existing row at [rowIndex] in row or form mode.
  bool startEditingRow(int rowIndex) => startEdit(rowIndex);

  bool startEdit(int rowIndex) {
    if (isReadonly) return false;
    if (_fitController == null) return false;
    final currentRows = _fitController!.data.view;
    final pendingIdx = _pendingNewRow == null
        ? -1
        : currentRows.indexOf(_pendingNewRow!);
    final adjustedPreviewIdx = (pendingIdx >= 0 && pendingIdx < rowIndex)
        ? rowIndex - 1
        : rowIndex;
    if (adjustedPreviewIdx >= 0 && adjustedPreviewIdx < currentRows.length) {
      final previewRow = currentRows[adjustedPreviewIdx];
      if (!identical(previewRow, _pendingNewRow)) {
        final startEvent = FitGridPlusEditingStartEvent(
          row: Map<String, dynamic>.from(previewRow),
          rowIndex: adjustedPreviewIdx,
          mode: _editingOptions.mode,
        );
        _events.onEditingStart?.call(startEvent);
        if (startEvent.cancel) {
          return false;
        }
      }
    }

    final removedAt = _discardPendingRow();
    if (removedAt >= 0 && removedAt < rowIndex) rowIndex--;
    final rows = _fitController!.data.view;
    if (rowIndex < 0 || rowIndex >= rows.length) return false;
    _editingRowIndex = rowIndex;
    _isAddingRow = false;
    _lastSaveWasCanceled = false;
    _validationErrors.clear();
    final row = rows[rowIndex];
    _draftRow = Map<String, dynamic>.from(row);
    final idVal = row['OrderID'] ?? row['id'] ?? row['ID'] ?? '#$rowIndex';
    logEditEvent(
      FitGridPlusEditEvent(
        action: 'startEdit',
        rowIndex: rowIndex,
        message: 'Started editing row #$rowIndex ($idVal)',
        data: row,
      ),
    );
    notifyListeners();
    return true;
  }

  /// Opens modal popup [FitGridPlusFormDialog] to add or edit a row.
  Future<bool?> showEditDialog(
    BuildContext context, {
    int? rowIndex,
    Map<String, dynamic>? initialValues,
    String? title,
  }) {
    if (isReadonly) {
      return Future.value(false);
    }
    if (rowIndex != null) {
      final started = startEdit(rowIndex);
      if (!started) return Future.value(false);
    } else {
      startAdd(initialValues);
    }
    if (!context.mounted) return Future.value(false);
    return FitGridPlusFormDialog.show(context, controller: this, title: title);
  }

  /// Updates a single column's value in the active edit draft.
  void updateDraftValue(String column, dynamic value) {
    if (_draftRow == null) return;
    final oldVal = _draftRow![column];
    _draftRow![column] = value;
    final col = _columns.where((c) => c.field == column).firstOrNull;
    if (col != null) {
      final err = col.validate(value);
      if (err != null) {
        _validationErrors[column] = err;
      } else {
        _validationErrors.remove(column);
      }
      col.onChanged?.call(value, _draftRow!);
    }
    logEditEvent(
      FitGridPlusEditEvent(
        action: 'change',
        rowIndex: _editingRowIndex,
        field: column,
        oldValue: oldVal,
        newValue: value,
        message:
            'Updated field "$column": ${oldVal ?? "null"} → ${value ?? "null"}',
      ),
    );
    notifyListeners();
  }

  /// Cancels active editing or adding session, firing [FitGridPlusEvents.onEditCanceling]
  /// asynchronously first. Returns `true` when canceled or `false` if blocked.
  Future<bool> cancelEditAsync() async {
    if (!isEditingRow && _draftRow == null) return true;
    final prevIdx = _editingRowIndex;
    final wasAdding = _isAddingRow;
    final draft = _draftRow != null
        ? Map<String, dynamic>.from(_draftRow!)
        : null;
    Map<String, dynamic> changes = const {};
    if (draft != null) {
      final oldData = wasAdding || _fitController == null || prevIdx == null
          ? <String, dynamic>{}
          : (prevIdx >= 0 && prevIdx < _fitController!.data.view.length
                ? _fitController!.data.view[prevIdx]
                : <String, dynamic>{});
      changes = _computeChanges(oldData, draft, isNewRow: wasAdding);
    }

    if (_events.onEditCanceling != null) {
      final cancelEvent = FitGridPlusEditCancelingEvent(
        rowIndex: prevIdx,
        isNewRow: wasAdding,
        draftData: draft,
        changes: changes,
      );
      await _events.onEditCanceling!(cancelEvent);
      if (cancelEvent.cancel) {
        return false;
      }
    }

    _finishCancelEdit(prevIdx, wasAdding);
    return true;
  }

  /// Cancels active editing or adding session and discards draft changes.
  void cancelEdit() {
    if (!isEditingRow && _draftRow == null) return;
    final prevIdx = _editingRowIndex;
    final wasAdding = _isAddingRow;
    final draft = _draftRow != null
        ? Map<String, dynamic>.from(_draftRow!)
        : null;
    if (_events.onEditCanceling != null) {
      final oldData =
          wasAdding ||
              _fitController == null ||
              prevIdx == null ||
              prevIdx < 0 ||
              prevIdx >= _fitController!.data.view.length
          ? <String, dynamic>{}
          : _fitController!.data.view[prevIdx];
      final cancelEvent = FitGridPlusEditCancelingEvent(
        rowIndex: prevIdx,
        isNewRow: wasAdding,
        draftData: draft,
        changes: draft != null
            ? _computeChanges(oldData, draft, isNewRow: wasAdding)
            : const {},
      );
      final res = _events.onEditCanceling!(cancelEvent);
      if (res is Future) {
        res.then((_) {
          if (!_disposed && !cancelEvent.cancel) {
            _finishCancelEdit(prevIdx, wasAdding);
          }
        });
        return;
      }
      if (cancelEvent.cancel) {
        return;
      }
    }
    _finishCancelEdit(prevIdx, wasAdding);
  }

  void _finishCancelEdit(int? prevIdx, bool wasAdding) {
    _discardPendingRow();
    _editingRowIndex = null;
    _isAddingRow = false;
    _draftRow = null;
    _lastSaveWasCanceled = false;
    _validationErrors.clear();
    logEditEvent(
      FitGridPlusEditEvent(
        action: 'cancel',
        rowIndex: prevIdx,
        message: wasAdding
            ? 'Cancelled adding new record'
            : 'Cancelled editing row #${prevIdx ?? "unknown"}',
      ),
    );
    _events.onEditCanceled?.call(
      FitGridPlusEditCanceledEvent(rowIndex: prevIdx, isNewRow: wasAdding),
    );
    notifyListeners();
  }

  /// Validates and saves active edit or added row.
  Future<String?> saveEdit() async {
    _lastSaveWasCanceled = false;
    if (_activeDynamicDatasource?.isReadonly == true) {
      return 'Table is read-only';
    }
    if (_draftRow == null || _fitController == null) {
      return null;
    }

    // 1. Column-level validation
    _validationErrors.clear();
    for (final col in _columns) {
      if (col.isEditable) {
        final err = col.validate(_draftRow![col.field]);
        if (err != null) {
          _validationErrors[col.field] = err;
        }
      }
    }

    final originalRow = _isAddingRow
        ? <String, dynamic>{}
        : Map<String, dynamic>.from(
            _fitController!.data.view[_editingRowIndex!],
          );
    final workingDraft = Map<String, dynamic>.from(_draftRow!);
    final changes = _computeChanges(
      originalRow,
      workingDraft,
      isNewRow: _isAddingRow,
    );

    final op = _isAddingRow
        ? FitGridPlusDataOperation.insert
        : FitGridPlusDataOperation.update;

    try {
      // 2. Cross-field & async row validation hook
      if (_events.onRowValidating != null) {
        final broken = Map<String, String>.from(_validationErrors);
        final valEvent = FitGridPlusRowValidatingEvent(
          rowIndex: _editingRowIndex,
          isNewRow: _isAddingRow,
          oldData: originalRow,
          newData: workingDraft,
          changes: changes,
          brokenRules: broken,
          isValid: broken.isEmpty,
        );
        await _events.onRowValidating!(valEvent);
        _validationErrors
          ..clear()
          ..addAll(valEvent.brokenRules);
        if (!valEvent.isValid || _validationErrors.isNotEmpty) {
          final err =
              valEvent.errorText ??
              (_validationErrors.isNotEmpty
                  ? _validationErrors.values.first
                  : 'Row validation failed');
          logEditEvent(
            FitGridPlusEditEvent(
              action: 'error',
              rowIndex: _editingRowIndex,
              message: 'Validation failed: $err',
            ),
          );
          notifyListeners();
          return err;
        }
      } else if (_validationErrors.isNotEmpty) {
        final err = _validationErrors.values.first;
        logEditEvent(
          FitGridPlusEditEvent(
            action: 'error',
            rowIndex: _editingRowIndex,
            message: 'Validation failed: $err',
          ),
        );
        notifyListeners();
        return err;
      }

      // 3. beforeSave legacy hook
      if (_editingOptions.beforeSave != null) {
        final err = await _editingOptions.beforeSave!(
          originalRow,
          workingDraft,
        );
        if (err != null) {
          logEditEvent(
            FitGridPlusEditEvent(
              action: 'error',
              rowIndex: _editingRowIndex,
              message: 'beforeSave rejected: $err',
            ),
          );
          notifyListeners();
          return err;
        }
      }

      final changeType = _isAddingRow
          ? FitGridPlusEditChangeType.insert
          : FitGridPlusEditChangeType.update;

      // 4. Unified onSaving hook
      if (_events.onSaving != null) {
        final savingEvent = FitGridPlusSavingEvent(
          changeType: changeType,
          rowIndex: _editingRowIndex,
          oldData: _isAddingRow ? null : originalRow,
          newData: workingDraft,
          changes: changes,
        );
        await _events.onSaving!(savingEvent);
        if (savingEvent.cancel) {
          _lastSaveWasCanceled = true;
          notifyListeners();
          return null;
        }
      }

      // 5. Specific inserting/updating cancelable hook
      if (_isAddingRow) {
        if (_events.onRowInserting != null) {
          final insEvent = FitGridPlusRowInsertingEvent(data: workingDraft);
          await _events.onRowInserting!(insEvent);
          if (insEvent.cancel) {
            _lastSaveWasCanceled = true;
            notifyListeners();
            return null;
          }
        }
      } else {
        if (_events.onRowUpdating != null) {
          final updEvent = FitGridPlusRowUpdatingEvent(
            rowIndex: _editingRowIndex!,
            oldData: originalRow,
            newData: workingDraft,
            changes: changes,
          );
          await _events.onRowUpdating!(updEvent);
          if (updEvent.cancel) {
            _lastSaveWasCanceled = true;
            notifyListeners();
            return null;
          }
        }
      }

      // 6. Commit modified fields via options.commit
      if (_editingOptions.commit != null) {
        for (final entry in workingDraft.entries) {
          if (_isAddingRow || entry.value != originalRow[entry.key]) {
            _editingOptions.commit!(entry.key, entry.value);
          }
        }
      }

      final isAdding = _isAddingRow;
      final targetIndex = _editingRowIndex;

      // 7. Update data in FitGridController and DataSource
      final allRows = List<Map<String, dynamic>>.from(
        _fitController!.data.rows,
      );
      late Map<String, dynamic> committedRow;
      if (isAdding) {
        var newRow = Map<String, dynamic>.from(workingDraft);
        if (_dataSource is AsyncPagedFitGridPlusDataSource &&
            (_dataSource as AsyncPagedFitGridPlusDataSource).insert != null) {
          final remoteInserted =
              await (_dataSource as AsyncPagedFitGridPlusDataSource).insert!(
                newRow,
              );
          if (remoteInserted != null) {
            newRow = Map<String, dynamic>.from(remoteInserted);
          }
        }
        final pendingIdx = _pendingNewRow == null
            ? -1
            : allRows.indexOf(_pendingNewRow!);
        if (pendingIdx >= 0) {
          allRows[pendingIdx] = newRow;
        } else if (_editingOptions.insertRowPosition ==
            FitGridPlusInsertRowPosition.bottom) {
          allRows.add(newRow);
        } else {
          allRows.insert(0, newRow);
        }
        _pendingNewRow = null;
        committedRow = newRow;
      } else {
        final targetRow = _fitController!.data.view[_editingRowIndex!];
        var updatedRow = Map<String, dynamic>.from(workingDraft);
        if (_dataSource is AsyncPagedFitGridPlusDataSource &&
            (_dataSource as AsyncPagedFitGridPlusDataSource).update != null) {
          final asyncDs = _dataSource as AsyncPagedFitGridPlusDataSource;
          final Object key =
              (targetRow[asyncDs.keyField] ??
                      targetRow['id'] ??
                      targetRow['ID'] ??
                      _editingRowIndex!)
                  as Object;
          final remoteUpdated = await asyncDs.update!(key, updatedRow);
          if (remoteUpdated != null) {
            updatedRow = Map<String, dynamic>.from(remoteUpdated);
          }
        }
        final globalIndex = allRows.indexOf(targetRow);
        if (globalIndex != -1) {
          allRows[globalIndex] = updatedRow;
        }
        committedRow = updatedRow;
      }

      _fitController!.data.rows = allRows;
      if (_dataSource is LocalFitGridPlusDataSource) {
        (_dataSource as LocalFitGridPlusDataSource).setData(allRows);
      } else if (_dataSource is AsyncPagedFitGridPlusDataSource) {
        await reloadRemotePage();
      }
      if (_activeDynamicDatasource != null &&
          !_activeDynamicDatasource!.isReadonly) {
        FitGridPlusDynamicStorage.updateDataRows(
          _activeDynamicDatasource!.name,
          allRows,
        );
      }

      final savedRow = Map<String, dynamic>.from(committedRow);
      final insertedIndex = isAdding
          ? (_fitController?.data.view.indexOf(committedRow) ??
                (_editingOptions.insertRowPosition ==
                        FitGridPlusInsertRowPosition.top
                    ? 0
                    : allRows.length - 1))
          : (targetIndex ?? 0);

      if (_enableUndoRedo && !_isReplayingHistory && !isRemotePaged) {
        _editHistory.record(
          FitGridPlusHistoryEntry(
            type: isAdding
                ? FitGridPlusHistoryActionType.rowInsert
                : FitGridPlusHistoryActionType.rowUpdate,
            rowIndex: isAdding
                ? (insertedIndex < 0 ? 0 : insertedIndex)
                : (targetIndex ?? 0),
            beforeRow: isAdding ? null : Map<String, dynamic>.from(originalRow),
            afterRow: Map<String, dynamic>.from(savedRow),
            timestamp: DateTime.now(),
            description: isAdding
                ? 'Added new record'
                : 'Updated row #${targetIndex ?? 0}',
          ),
        );
      }

      _editingRowIndex = null;
      _isAddingRow = false;
      _draftRow = null;
      _validationErrors.clear();

      logEditEvent(
        FitGridPlusEditEvent(
          action: 'save',
          rowIndex: targetIndex,
          message: isAdding
              ? 'Successfully added new record'
              : 'Successfully saved row #${targetIndex ?? 0}',
          data: savedRow,
        ),
      );

      // 8. Specific post-commit lifecycle hooks
      if (isAdding) {
        _events.onRowInserted?.call(
          FitGridPlusRowInsertedEvent(
            data: savedRow,
            rowIndex: insertedIndex < 0 ? 0 : insertedIndex,
          ),
        );
      } else {
        _events.onRowUpdated?.call(
          FitGridPlusRowUpdatedEvent(
            rowIndex: targetIndex ?? 0,
            data: savedRow,
            oldData: originalRow,
            changes: changes,
          ),
        );
      }

      // 9. Unified onSaved & legacy afterSave hooks
      _events.onSaved?.call(
        FitGridPlusSavedEvent(
          changeType: changeType,
          rowIndex: isAdding
              ? (insertedIndex < 0 ? 0 : insertedIndex)
              : targetIndex,
          row: savedRow,
          oldRow: isAdding ? null : originalRow,
          changes: changes,
        ),
      );
      _editingOptions.afterSave?.call(savedRow);

      notifyListeners();
      return null;
    } catch (e, st) {
      _events.onDataErrorOccurred?.call(
        FitGridPlusDataErrorEvent(error: e, stackTrace: st, operation: op),
      );
      logEditEvent(
        FitGridPlusEditEvent(
          action: 'error',
          rowIndex: _editingRowIndex,
          message: 'Save failed: $e',
        ),
      );
      notifyListeners();
      return e.toString();
    }
  }

  /// Validates, fires lifecycle events for, and commits a single inline cell edit
  /// while preserving the raw typed [newValue].
  Future<String?> commitCellEdit({
    required Map<String, dynamic> row,
    required int rowIndex,
    required FitGridPlusColumn column,
    required dynamic newValue,
  }) async {
    _lastSaveWasCanceled = false;
    if (isReadonly || _fitController == null) {
      return 'Table is read-only';
    }
    if (row[column.field] == newValue) {
      return null;
    }

    final oldData = Map<String, dynamic>.from(row);
    final newData = Map<String, dynamic>.from(row)..[column.field] = newValue;
    final changes = <String, dynamic>{column.field: newValue};

    try {
      final colErr = column.validate(newValue);
      final broken = <String, String>{column.field: ?colErr};

      if (_events.onRowValidating != null) {
        final valEvent = FitGridPlusRowValidatingEvent(
          rowIndex: rowIndex,
          isNewRow: false,
          oldData: oldData,
          newData: newData,
          changes: changes,
          brokenRules: broken,
          isValid: broken.isEmpty,
        );
        await _events.onRowValidating!(valEvent);
        if (!valEvent.isValid || valEvent.brokenRules.isNotEmpty) {
          final err =
              valEvent.errorText ??
              (valEvent.brokenRules.isNotEmpty
                  ? valEvent.brokenRules.values.first
                  : 'Cell validation failed');
          _rejectCellEdit(rowIndex, column.field, err, valEvent.brokenRules);
          return err;
        }
      } else if (colErr != null) {
        _rejectCellEdit(rowIndex, column.field, colErr, broken);
        return colErr;
      }

      if (_editingOptions.beforeSave != null) {
        final err = await _editingOptions.beforeSave!(oldData, newData);
        if (err != null) {
          _rejectCellEdit(rowIndex, column.field, err, {column.field: err});
          return err;
        }
      }

      if (_events.onSaving != null) {
        final savingEvent = FitGridPlusSavingEvent(
          changeType: FitGridPlusEditChangeType.update,
          rowIndex: rowIndex,
          oldData: oldData,
          newData: newData,
          changes: changes,
        );
        await _events.onSaving!(savingEvent);
        if (savingEvent.cancel) {
          _lastSaveWasCanceled = true;
          notifyListeners();
          return null;
        }
      }

      if (_events.onRowUpdating != null) {
        final updEvent = FitGridPlusRowUpdatingEvent(
          rowIndex: rowIndex,
          oldData: oldData,
          newData: newData,
          changes: changes,
        );
        await _events.onRowUpdating!(updEvent);
        if (updEvent.cancel) {
          _lastSaveWasCanceled = true;
          notifyListeners();
          return null;
        }
      }

      var committedRow = newData;
      if (_dataSource is AsyncPagedFitGridPlusDataSource &&
          (_dataSource as AsyncPagedFitGridPlusDataSource).update != null) {
        final asyncDs = _dataSource as AsyncPagedFitGridPlusDataSource;
        final Object key =
            (row[asyncDs.keyField] ?? row['id'] ?? row['ID'] ?? rowIndex)
                as Object;
        final remoteUpdated = await asyncDs.update!(key, committedRow);
        if (remoteUpdated != null) {
          committedRow = Map<String, dynamic>.from(remoteUpdated);
        }
      }

      final allRows = List<Map<String, dynamic>>.from(
        _fitController!.data.rows,
      );
      final globalIdx = allRows.indexOf(row);
      if (globalIdx != -1) {
        row.addAll(committedRow);
        allRows[globalIdx] = row;
      } else {
        row.addAll(committedRow);
      }

      _fitController!.data.rows = allRows;
      if (_dataSource is LocalFitGridPlusDataSource) {
        (_dataSource as LocalFitGridPlusDataSource).setData(allRows);
      } else if (_dataSource is AsyncPagedFitGridPlusDataSource) {
        await reloadRemotePage();
      }
      if (_activeDynamicDatasource != null &&
          !_activeDynamicDatasource!.isReadonly) {
        FitGridPlusDynamicStorage.updateDataRows(
          _activeDynamicDatasource!.name,
          allRows,
        );
      }

      final savedSnapshot = Map<String, dynamic>.from(row);
      if (_enableUndoRedo && !_isReplayingHistory && !isRemotePaged) {
        _editHistory.record(
          FitGridPlusHistoryEntry(
            type: FitGridPlusHistoryActionType.cellUpdate,
            rowIndex: rowIndex,
            field: column.field,
            beforeRow: Map<String, dynamic>.from(oldData),
            afterRow: Map<String, dynamic>.from(savedSnapshot),
            timestamp: DateTime.now(),
            description: 'Updated "${column.field}" on row #$rowIndex',
          ),
        );
      }
      column.onChanged?.call(savedSnapshot[column.field], row);
      _editingOptions.commit?.call(column.field, savedSnapshot[column.field]);

      logEditEvent(
        FitGridPlusEditEvent(
          action: 'save',
          rowIndex: rowIndex,
          field: column.field,
          oldValue: oldData[column.field],
          newValue: savedSnapshot[column.field],
          message:
              'Updated cell "${column.field}" on row #$rowIndex: ${oldData[column.field] ?? "null"} → ${savedSnapshot[column.field] ?? "null"}',
          data: savedSnapshot,
        ),
      );

      _events.onRowUpdated?.call(
        FitGridPlusRowUpdatedEvent(
          rowIndex: rowIndex,
          data: savedSnapshot,
          oldData: oldData,
          changes: changes,
        ),
      );
      _events.onSaved?.call(
        FitGridPlusSavedEvent(
          changeType: FitGridPlusEditChangeType.update,
          rowIndex: rowIndex,
          row: savedSnapshot,
          oldRow: oldData,
          changes: changes,
        ),
      );
      _editingOptions.afterSave?.call(savedSnapshot);

      _validationErrors.remove(column.field);
      notifyListeners();
      return null;
    } catch (e, st) {
      _events.onDataErrorOccurred?.call(
        FitGridPlusDataErrorEvent(
          error: e,
          stackTrace: st,
          operation: FitGridPlusDataOperation.update,
        ),
      );
      logEditEvent(
        FitGridPlusEditEvent(
          action: 'error',
          rowIndex: rowIndex,
          field: column.field,
          message: 'Cell save failed: $e',
        ),
      );
      notifyListeners();
      return e.toString();
    }
  }

  void _rejectCellEdit(
    int rowIndex,
    String field,
    String err,
    Map<String, String> broken,
  ) {
    _validationErrors
      ..clear()
      ..addAll(broken);
    logEditEvent(
      FitGridPlusEditEvent(
        action: 'error',
        rowIndex: rowIndex,
        field: field,
        message: 'Cell validation failed: $err',
      ),
    );
    _fitController?.editing.begin(rowIndex, field);
    _fitController?.editing.reject(err);
    notifyListeners();
  }

  /// Deletes a row at [rowIndex] after running deletion guards and lifecycle events.
  Future<bool> deleteRow(int rowIndex) async {
    if (isReadonly) return false;
    if (_fitController == null) return false;
    final viewRows = _fitController!.data.view;
    if (rowIndex < 0 || rowIndex >= viewRows.length) return false;

    final targetRow = viewRows[rowIndex];
    final rowSnapshot = Map<String, dynamic>.from(targetRow);

    try {
      // 1. beforeDelete legacy hook
      if (_editingOptions.beforeDelete != null) {
        final proceed = await _editingOptions.beforeDelete!(rowSnapshot);
        if (!proceed) return false;
      }

      // 2. Unified onSaving hook
      if (_events.onSaving != null) {
        final savingEvent = FitGridPlusSavingEvent(
          changeType: FitGridPlusEditChangeType.remove,
          rowIndex: rowIndex,
          oldData: rowSnapshot,
          newData: null,
          changes: const {},
        );
        await _events.onSaving!(savingEvent);
        if (savingEvent.cancel) return false;
      }

      // 3. Cancelable onRowRemoving hook
      if (_events.onRowRemoving != null) {
        final remEvent = FitGridPlusRowRemovingEvent(
          rowIndex: rowIndex,
          row: rowSnapshot,
        );
        await _events.onRowRemoving!(remEvent);
        if (remEvent.cancel) return false;
      }

      // 4. Remove row from dataset
      if (_dataSource is AsyncPagedFitGridPlusDataSource &&
          (_dataSource as AsyncPagedFitGridPlusDataSource).remove != null) {
        final asyncDs = _dataSource as AsyncPagedFitGridPlusDataSource;
        final Object key =
            (targetRow[asyncDs.keyField] ??
                    targetRow['id'] ??
                    targetRow['ID'] ??
                    rowIndex)
                as Object;
        final removed = await asyncDs.remove!(key, targetRow);
        if (!removed) return false;
      }
      final allRows = List<Map<String, dynamic>>.from(
        _fitController!.data.rows,
      );
      allRows.remove(targetRow);
      _fitController!.data.rows = allRows;
      if (_dataSource is LocalFitGridPlusDataSource) {
        (_dataSource as LocalFitGridPlusDataSource).setData(allRows);
      } else if (_dataSource is AsyncPagedFitGridPlusDataSource) {
        await reloadRemotePage();
      }
      if (_activeDynamicDatasource != null &&
          !_activeDynamicDatasource!.isReadonly) {
        FitGridPlusDynamicStorage.updateDataRows(
          _activeDynamicDatasource!.name,
          allRows,
        );
      }

      final idVal =
          targetRow['OrderID'] ??
          targetRow['id'] ??
          targetRow['ID'] ??
          '#$rowIndex';
      if (_enableUndoRedo && !_isReplayingHistory && !isRemotePaged) {
        _editHistory.record(
          FitGridPlusHistoryEntry(
            type: FitGridPlusHistoryActionType.rowDelete,
            rowIndex: rowIndex,
            beforeRow: Map<String, dynamic>.from(rowSnapshot),
            afterRow: null,
            timestamp: DateTime.now(),
            description: 'Deleted row #$rowIndex ($idVal)',
          ),
        );
      }
      logEditEvent(
        FitGridPlusEditEvent(
          action: 'delete',
          rowIndex: rowIndex,
          message: 'Deleted row #$rowIndex ($idVal)',
          data: rowSnapshot,
        ),
      );

      // 5. Post-delete lifecycle hooks
      _events.onRowRemoved?.call(
        FitGridPlusRowRemovedEvent(rowIndex: rowIndex, row: rowSnapshot),
      );
      _events.onSaved?.call(
        FitGridPlusSavedEvent(
          changeType: FitGridPlusEditChangeType.remove,
          rowIndex: rowIndex,
          row: rowSnapshot,
          oldRow: rowSnapshot,
          changes: const {},
        ),
      );
      _editingOptions.afterDelete?.call(rowSnapshot);

      notifyListeners();
      return true;
    } catch (e, st) {
      _events.onDataErrorOccurred?.call(
        FitGridPlusDataErrorEvent(
          error: e,
          stackTrace: st,
          operation: FitGridPlusDataOperation.remove,
        ),
      );
      notifyListeners();
      return false;
    }
  }

  /// Underlying FitGridController if attached.
  FitGridController<Map<String, dynamic>>? get fitController => _fitController;

  /// Grid columns defined for this DataGrid.
  List<FitGridPlusColumn> get columns => _columns;

  /// Active dataset rows.
  List<Map<String, dynamic>> get rows {
    if (_fitController != null) {
      return _fitController!.data.rows;
    } else if (_dataSource is LocalFitGridPlusDataSource) {
      return (_dataSource as LocalFitGridPlusDataSource).data;
    }
    return const [];
  }

  /// Active filtered and sorted view rows.
  List<Map<String, dynamic>> get viewRows {
    if (_fitController != null) {
      return _fitController!.data.view;
    } else if (_dataSource is LocalFitGridPlusDataSource) {
      return (_dataSource as LocalFitGridPlusDataSource).data;
    }
    return const [];
  }

  /// Active data source if attached.
  FitGridPlusDataSource? get dataSource => _dataSource;

  /// Currently active grouping fields (hierarchical).
  List<String> get activeGrouping => List.unmodifiable(_activeGrouping);

  /// Active column filters keyed by column field name.
  Map<String, Map<String, dynamic>> get activeFilters =>
      Map.unmodifiable(_activeFilters);

  /// Active sort column field name.
  String? get activeSortColumn => _activeSortColumn;

  /// Whether current sort is descending.
  bool get isSortDescending => _isSortDescending;

  /// Active global search query.
  String get searchQuery => _searchQuery;

  /// Whether inline column filter row is visible.
  bool get showColumnFilterRow => _showColumnFilterRow;
  set showColumnFilterRow(bool value) {
    if (_showColumnFilterRow == value) return;
    _showColumnFilterRow = value;
    notifyListeners();
  }

  /// Whether the top group panel is visible.
  bool get showGroupPanel => _showGroupPanel;
  set showGroupPanel(bool value) {
    if (_showGroupPanel == value) return;
    _showGroupPanel = value;
    notifyListeners();
  }

  /// Whether controller is attached to an active grid controller.
  bool get isAttached => _fitController != null;

  bool _isPaginationEnabled = false;
  int _pageSize = 25;

  /// Current page number (1-based index).
  int get page => (_fitController?.pagination.pageIndex ?? 0) + 1;

  /// Total number of pages available.
  int get totalPage => _fitController?.pagination.pageCount ?? 1;

  /// Number of rows per page.
  int get pageSize => _fitController?.pagination.pageSize ?? _pageSize;

  /// Whether pagination is currently active on the grid.
  bool get isPaginated =>
      _fitController?.pagination.enabled ?? _isPaginationEnabled;

  /// Enables or disables client-side pagination on the grid.
  void setPagination(bool enabled, {int? pageSize, bool notify = true}) {
    _isPaginationEnabled = enabled;
    if (pageSize != null && pageSize > 0) {
      _pageSize = pageSize;
    }
    if (_fitController != null) {
      _fitController!.pagination.enabled = enabled;
      if (pageSize != null && pageSize > 0) {
        _fitController!.pagination.pageSize = pageSize;
      }
    }
    _events.onGroupingChanged?.call(
      FitGridPlusGroupingChangedEvent(
        groupFields: List<String>.unmodifiable(_activeGrouping),
      ),
    );
    if (notify) {
      notifyListeners();
    }
  }

  /// Toggles client-side pagination on or off.
  void togglePagination() {
    setPagination(!isPaginated);
  }

  /// Navigates to a specific page number (1-based).
  void setPage(int page) {
    if (_fitController != null && _fitController!.pagination.enabled) {
      _fitController!.pagination.pageIndex = (page - 1).clamp(0, totalPage - 1);
      notifyListeners();
    }
  }

  /// Sets the number of rows displayed per page.
  void setPageSize(int size) {
    if (size > 0) {
      _pageSize = size;
      if (_fitController != null && _fitController!.pagination.enabled) {
        _fitController!.pagination.pageSize = size;
        notifyListeners();
      }
    }
  }

  /// Scrolls the grid to ensure the specified cell (row and/or column) is visible.
  void scrollToCell(int rowIndex, String? columnId, {double padding = 60.0}) {
    if (_fitController != null && rowIndex >= 0) {
      _fitController!.scrollTo(rowIndex, columnId: columnId, padding: padding);
    }
  }

  /// Scrolls the grid horizontally to ensure the specified column is visible.
  void scrollToColumn(String columnId, {double padding = 60.0}) {
    if (_fitController != null) {
      final currentRow = _editingRowIndex ?? 0;
      _fitController!.scrollTo(
        currentRow,
        columnId: columnId,
        padding: padding,
      );
    }
  }

  /// Whether the active data source performs server-side / async paging, sorting, and filtering.
  bool get isRemotePaged =>
      _dataSource is AsyncPagedFitGridPlusDataSource ||
      _dataSource is LazyFitGridPlusDataSource;

  /// Whether a remote/async page request is currently in flight.
  bool get isRemoteLoading =>
      (_dataSource is AsyncPagedFitGridPlusDataSource &&
          (_dataSource as AsyncPagedFitGridPlusDataSource).isLoading) ||
      _isRemoteFetching;

  bool _isRemoteFetching = false;
  Timer? _remoteDebounceTimer;
  List<FitGridSortKey> _lastRemoteSortKeys = const [];
  int _lastRemotePageIndex = 0;
  int _lastRemotePageSize = 25;

  /// Builds the current [FitGridPlusLoadOptions] reflecting active pagination, sorting, filtering, and search state.
  FitGridPlusLoadOptions buildLoadOptions({
    int? pageOverride,
    int? pageSizeOverride,
  }) {
    final effectivePageSize = pageSizeOverride ?? pageSize;
    final effectivePage = pageOverride ?? page;
    final skip = (effectivePage - 1).clamp(0, 1 << 30) * effectivePageSize;

    final sortDescriptors = <FitGridPlusSortDescriptor>[];
    if (_fitController != null && _fitController!.data.sortKeys.isNotEmpty) {
      for (final k in _fitController!.data.sortKeys) {
        if (k.direction != FitGridSortDirection.none) {
          sortDescriptors.add(
            FitGridPlusSortDescriptor(
              field: k.columnId,
              descending: k.direction == FitGridSortDirection.descending,
            ),
          );
        }
      }
    } else if (_activeSortColumn != null) {
      sortDescriptors.add(
        FitGridPlusSortDescriptor(
          field: _activeSortColumn!,
          descending: _isSortDescending,
        ),
      );
    }

    final filterDescriptors = <String, FitGridPlusFilterDescriptor>{};
    for (final entry in _activeFilters.entries) {
      final field = entry.key;
      final op = (entry.value['operator'] as String?) ?? 'contains';
      final val = entry.value['value'];
      final val2 = entry.value['value2'];
      final vals =
          (entry.value['values'] as List?)?.map((e) => e.toString()).toList() ??
          const <String>[];
      if (op == 'isEmpty' ||
          op == 'isNotEmpty' ||
          (val != null && val.toString().trim().isNotEmpty) ||
          vals.isNotEmpty) {
        filterDescriptors[field] = FitGridPlusFilterDescriptor(
          field: field,
          operator: op,
          value: val,
          value2: val2,
          values: vals,
        );
      }
    }

    return FitGridPlusLoadOptions(
      skip: skip,
      take: effectivePageSize,
      page: effectivePage,
      pageSize: effectivePageSize,
      sort: sortDescriptors,
      filters: filterDescriptors,
      searchQuery: _searchQuery,
      groupFields: List<String>.from(_activeGrouping),
      filterExpression: getCombinedFilter(
        includeDataSourceFilter: true,
        expandCustomOperations: true,
      ),
      requireTotalCount: true,
    );
  }

  /// Triggers an asynchronous server/remote page load when bound to [AsyncPagedFitGridPlusDataSource] or [LazyFitGridPlusDataSource].
  Future<void> reloadRemotePage({
    bool resetToFirstPage = false,
    bool debounced = false,
  }) async {
    if (!isRemotePaged || _disposed) return;

    if (resetToFirstPage && _fitController != null) {
      _lastRemotePageIndex = 0;
      if (_fitController!.pagination.pageIndex != 0) {
        _fitController!.pagination.removeListener(_onFitPaginationChanged);
        _fitController!.pagination.pageIndex = 0;
        _fitController!.pagination.addListener(_onFitPaginationChanged);
      }
    }

    if (debounced) {
      _remoteDebounceTimer?.cancel();
      _remoteDebounceTimer = Timer(const Duration(milliseconds: 220), () {
        if (!_disposed) {
          reloadRemotePage(resetToFirstPage: false, debounced: false);
        }
      });
      return;
    }

    _remoteDebounceTimer?.cancel();
    final options = buildLoadOptions();
    _isRemoteFetching = true;
    notifyListeners();

    try {
      if (_dataSource is AsyncPagedFitGridPlusDataSource) {
        final asyncDs = _dataSource as AsyncPagedFitGridPlusDataSource;
        final result = await asyncDs.loadPage(options);
        if (_disposed) return;
        if (_fitController != null) {
          _fitController!.remoteOperations = true;
          _fitController!.pagination.removeListener(_onFitPaginationChanged);
          _fitController!.pagination.rowCount = result.totalCount;
          _fitController!.pagination.addListener(_onFitPaginationChanged);
          _fitController!.data.rows = result.rows
              .map((r) => Map<String, dynamic>.from(r))
              .toList();
        }
      } else if (_dataSource is LazyFitGridPlusDataSource) {
        final lazyDs = _dataSource as LazyFitGridPlusDataSource;
        final rows = await lazyDs.fetch(
          page: options.page,
          pageSize: options.pageSize,
          sortColumn: options.primarySortField,
          descending: options.isPrimarySortDescending,
          searchQuery: options.searchQuery,
        );
        if (_disposed) return;
        if (_fitController != null) {
          _fitController!.remoteOperations = true;
          final total = lazyDs.totalRowCount > 0
              ? lazyDs.totalRowCount
              : (options.skip +
                    rows.length +
                    (rows.length >= options.pageSize ? options.pageSize : 0));
          _fitController!.pagination.removeListener(_onFitPaginationChanged);
          _fitController!.pagination.rowCount = total;
          _fitController!.pagination.addListener(_onFitPaginationChanged);
          _fitController!.data.rows = rows
              .map((r) => Map<String, dynamic>.from(r))
              .toList();
        }
      }
    } catch (e, st) {
      _events.onDataErrorOccurred?.call(
        FitGridPlusDataErrorEvent(
          error: e,
          stackTrace: st,
          operation: FitGridPlusDataOperation.load,
        ),
      );
      rethrow;
    } finally {
      _isRemoteFetching = false;
      if (!_disposed) {
        notifyListeners();
      }
    }
  }

  void _emitPageChanged() {
    if (_fitController == null) return;
    final p = _fitController!.pagination;
    if (p.pageIndex == _lastEmittedPageIndex &&
        p.pageSize == _lastEmittedPageSize) {
      return;
    }
    _lastEmittedPageIndex = p.pageIndex;
    _lastEmittedPageSize = p.pageSize;
    _events.onPageChanged?.call(
      FitGridPlusPageChangedEvent(
        page: p.pageIndex + 1,
        pageIndex: p.pageIndex,
        pageSize: p.pageSize,
        totalRows: p.rowCount,
      ),
    );
  }

  void _emitSortingChanged() {
    final keys = _fitController != null
        ? List<FitGridSortKey>.of(_fitController!.data.sortKeys)
        : (_activeSortColumn != null
              ? <FitGridSortKey>[
                  FitGridSortKey(
                    _activeSortColumn!,
                    _isSortDescending
                        ? FitGridSortDirection.descending
                        : FitGridSortDirection.ascending,
                  ),
                ]
              : const <FitGridSortKey>[]);
    if (listEquals(keys, _lastEmittedSortKeys)) return;
    _lastEmittedSortKeys = keys;
    _events.onSortingChanged?.call(
      FitGridPlusSortingChangedEvent(
        sortKeys: keys,
        primaryField: keys.isNotEmpty ? keys.first.columnId : null,
        descending:
            keys.isNotEmpty &&
            keys.first.direction == FitGridSortDirection.descending,
      ),
    );
  }

  void _onFitPaginationChanged() {
    if (_disposed || _fitController == null) return;
    final p = _fitController!.pagination;
    _emitPageChanged();
    if (isRemotePaged &&
        (p.pageIndex != _lastRemotePageIndex ||
            p.pageSize != _lastRemotePageSize)) {
      final sizeChanged = p.pageSize != _lastRemotePageSize;
      _lastRemotePageIndex = p.pageIndex;
      _lastRemotePageSize = p.pageSize;
      _pageSize = p.pageSize;
      reloadRemotePage(resetToFirstPage: sizeChanged);
      return;
    }
    _onFitControllerChanged();
  }

  void _onFitControllerChanged() {
    if (_disposed) return;
    if (_fitController != null) {
      _emitSortingChanged();
      if (isRemotePaged) {
        final currentSortKeys = _fitController!.data.sortKeys;
        if (!listEquals(currentSortKeys, _lastRemoteSortKeys)) {
          _lastRemoteSortKeys = List<FitGridSortKey>.of(currentSortKeys);
          _activeSortColumn = currentSortKeys.isNotEmpty
              ? currentSortKeys.first.columnId
              : null;
          _isSortDescending =
              currentSortKeys.isNotEmpty &&
              currentSortKeys.first.direction ==
                  FitGridSortDirection.descending;
          reloadRemotePage(resetToFirstPage: true);
          return;
        }
      }
    }
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.persistentCallbacks ||
        phase == SchedulerPhase.midFrameMicrotasks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_disposed) {
          notifyListeners();
        }
      });
    } else {
      notifyListeners();
    }
  }

  /// Attaches controller to rendered grid controller and data source.
  void attach({
    FitGridController<Map<String, dynamic>>? fitController,
    required List<FitGridPlusColumn> columns,
    required FitGridPlusDataSource dataSource,
    bool notify = false,
  }) {
    if (_fitController != null &&
        _fitController != fitController &&
        fitController != null) {
      _fitController!.data.removeListener(_onFitControllerChanged);
      _fitController!.columns.removeListener(_onFitControllerChanged);
      _fitController!.filter.removeListener(_onFitFilterChanged);
      _fitController!.range.removeListener(_onFitRangeChanged);
      _fitController!.details.removeListener(_onFitDetailsChanged);
      _fitController!.pagination.removeListener(_onFitPaginationChanged);
    }
    _fitController =
        fitController ??
        _fitController ??
        FitGridController<Map<String, dynamic>>(
          columns: columns.map((c) => c.toFitGridColumn()).toList(),
          rows: dataSource is LocalFitGridPlusDataSource
              ? dataSource.data
              : const [],
        );
    _columns = columns;
    _dataSource = dataSource;

    final isRemote =
        dataSource is AsyncPagedFitGridPlusDataSource ||
        dataSource is LazyFitGridPlusDataSource;
    _fitController!.remoteOperations = isRemote;

    if (dataSource is AsyncPagedFitGridPlusDataSource) {
      _isPaginationEnabled = true;
      _pageSize = dataSource.initialPageSize;
      _fitController!.pagination.enabled = true;
      _fitController!.pagination.pageSize = _pageSize;
      _fitController!.pagination.rowCount = dataSource.totalRowCount;
    } else if (dataSource is LazyFitGridPlusDataSource) {
      _isPaginationEnabled = true;
      _fitController!.pagination.enabled = true;
      _fitController!.pagination.pageSize = _pageSize;
      _fitController!.pagination.rowCount = dataSource.totalRowCount;
    }

    _lastRemotePageIndex = _fitController!.pagination.pageIndex;
    _lastRemotePageSize = _fitController!.pagination.pageSize;
    _lastRemoteSortKeys = List<FitGridSortKey>.of(
      _fitController!.data.sortKeys,
    );
    _lastEmittedPageIndex = _fitController!.pagination.pageIndex;
    _lastEmittedPageSize = _fitController!.pagination.pageSize;
    _lastEmittedSortKeys = List<FitGridSortKey>.of(
      _fitController!.data.sortKeys,
    );

    // Column width overrides
    for (final col in _columns) {
      if (col.width != null &&
          col.width! > 0 &&
          !_fitController!.columns.isResized(col.field)) {
        _fitController!.columns.setWidth(col.field, col.width!);
      }
    }

    _fitController!.data.removeListener(_onFitControllerChanged);
    _fitController!.columns.removeListener(_onFitControllerChanged);
    _fitController!.filter.removeListener(_onFitFilterChanged);
    _fitController!.range.removeListener(_onFitRangeChanged);
    _fitController!.details.removeListener(_onFitDetailsChanged);
    _fitController!.pagination.removeListener(_onFitPaginationChanged);
    _fitController!.data.addListener(_onFitControllerChanged);
    _fitController!.columns.addListener(_onFitControllerChanged);
    _fitController!.filter.addListener(_onFitFilterChanged);
    _fitController!.range.addListener(_onFitRangeChanged);
    _fitController!.details.addListener(_onFitDetailsChanged);
    _fitController!.pagination.addListener(_onFitPaginationChanged);

    if (_masterDetailOptions?.initiallyExpandedKeys != null) {
      for (final key in _masterDetailOptions!.initiallyExpandedKeys!) {
        _fitController!.details.setExpanded(key, true);
      }
      _previousExpandedKeys = Set<Object>.of(_fitController!.details.expanded);
    }

    if (_activeGrouping.isNotEmpty) {
      setGrouping(_activeGrouping, notify: false);
    }
    if (_activeSortColumn != null) {
      sort(_activeSortColumn!, descending: _isSortDescending, notify: false);
    }
    if (_searchQuery.isNotEmpty) {
      search(_searchQuery, notify: false);
    }
    if (_hiddenFields.isNotEmpty) {
      for (final col in _columns) {
        if (_hiddenFields.contains(col.field)) {
          _fitController!.columns.setVisible(col.field, false);
        }
      }
    }

    if (_isPaginationEnabled) {
      _fitController!.pagination.enabled = true;
      _fitController!.pagination.pageSize = _pageSize;
    }

    if (_filterNode != null && _filterSyncEnabled) {
      _syncFilterNodeToFilterRow();
    } else if (_activeFilters.isNotEmpty) {
      _applyActiveFilters();
    }
    _applyAllFilterPredicates();

    if (notify) {
      notifyListeners();
    }
  }

  /// Loads dynamic datasource into the grid.
  void loadDynamicDatasource(
    FitGridPlusDynamicDescriptor descriptor,
    List<FitGridPlusColumn> columns,
    List<Map<String, dynamic>> rows,
  ) {
    _activeDynamicDatasource = descriptor;
    final effectiveColumns = descriptor.isReadonly
        ? columns
              .map((c) => c.copyWith(editable: false, enableEditingMode: false))
              .toList()
        : columns
              .map((c) => c.editable != null ? c : c.copyWith(editable: true))
              .toList();
    _columns = effectiveColumns;
    _dataSource = LocalFitGridPlusDataSource(
      columns: effectiveColumns,
      initialData: rows,
    );

    if (_fitController != null) {
      _fitController!.columns.columns = effectiveColumns
          .map((c) => c.toFitGridColumn())
          .toList();
      _fitController!.data.rows = rows;
    } else {
      _fitController = FitGridController<Map<String, dynamic>>(
        columns: effectiveColumns.map((c) => c.toFitGridColumn()).toList(),
        rows: rows,
      );
    }

    for (final col in _columns) {
      if (col.width != null && col.width! > 0) {
        _fitController!.columns.setWidth(col.field, col.width!);
      }
    }

    _discardPendingRow();
    _editingRowIndex = null;
    _isAddingRow = false;
    _draftRow = null;
    _validationErrors.clear();

    _activeGrouping.clear();
    _activeFilters.clear();
    _filterNode = null;
    _dataSourceFilterNode = null;
    _activeSortColumn = null;
    _searchQuery = '';
    _hiddenFields.clear();
    _applyAllFilterPredicates();

    FitGridPlusDynamicStorage.setActiveDatasourceName(descriptor.name);
    notifyListeners();
  }

  /// Resets grid to empty dynamic state.
  void clearDynamicDatasource() {
    _discardPendingRow();
    _editingRowIndex = null;
    _isAddingRow = false;
    _draftRow = null;
    _validationErrors.clear();

    _activeDynamicDatasource = null;
    _columns = [];
    _dataSource = LocalFitGridPlusDataSource(
      columns: const [],
      initialData: const [],
    );

    if (_fitController != null) {
      _fitController!.columns.columns = [];
      _fitController!.data.rows = [];
    }

    _activeGrouping.clear();
    _activeFilters.clear();
    _filterNode = null;
    _dataSourceFilterNode = null;
    _activeSortColumn = null;
    _searchQuery = '';
    _hiddenFields.clear();
    _activeExcelWorkbook = null;
    _applyAllFilterPredicates();

    FitGridPlusDynamicStorage.setActiveDatasourceName(null);
    notifyListeners();
  }

  /// Parses an Excel (.xlsx) file into a [FitGridPlusExcelWorkbook].
  FitGridPlusExcelWorkbook parseExcel(
    Uint8List bytes, {
    String fileName = 'workbook.xlsx',
  }) {
    return FitGridPlusExcelParser.parseBytes(bytes, fileName: fileName);
  }

  /// Imports an Excel (.xlsx) workbook directly into the grid.
  Future<FitGridPlusExcelSheet?> importExcel({
    Uint8List? bytes,
    String? fileName,
    String? sheetName,
    BuildContext? context,
  }) async {
    Uint8List? fileBytes = bytes;
    String name = fileName ?? 'workbook.xlsx';

    if (fileBytes == null) {
      final picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
      );
      if (picked == null) return null;
      fileBytes = await picked.xFile.readAsBytes();
      name = picked.name;
    }

    final workbook = FitGridPlusExcelParser.parseBytes(
      fileBytes,
      fileName: name,
    );
    if (workbook.sheets.isEmpty) return null;
    _activeExcelWorkbook = workbook;

    FitGridPlusExcelSheet? selectedSheet;
    if (sheetName != null) {
      selectedSheet = workbook.getSheet(sheetName);
    }

    if (selectedSheet == null) {
      if (workbook.isMultiSheet && context != null && context.mounted) {
        selectedSheet = await FitGridPlusExcelSheetPickerDialog.show(
          context,
          workbook: workbook,
        );
        if (selectedSheet == null) return null;
      } else {
        selectedSheet = workbook.primarySheet;
      }
    }

    if (selectedSheet == null) return null;

    await loadExcelSheet(selectedSheet, fileName: name);

    return selectedSheet;
  }

  /// Loads a specific [FitGridPlusExcelSheet] into the grid.
  Future<void> loadExcelSheet(
    FitGridPlusExcelSheet sheet, {
    String? fileName,
  }) async {
    final name = fileName ?? _activeExcelWorkbook?.fileName ?? 'workbook.xlsx';
    final rawName = name
        .replaceAll(RegExp(r'\.[a-zA-Z0-9]+$'), '')
        .replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_')
        .toLowerCase();
    final cleanSheet = sheet.name
        .replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_')
        .toLowerCase();
    final dsName = rawName.isEmpty ? 'excel_dataset' : '${rawName}_$cleanSheet';
    final modelName = '${dsName}_mdl.yaml';
    final datasourceName = '$dsName.json';
    final now = DateTime.now();

    final dynamicModel = FitGridPlusDynamicModel(
      modelName: modelName,
      datasourceName: datasourceName,
      title: '${sheet.name} ($name)',
      sourceType: 'file',
      sourceOrigin: name,
      createdAt: now,
      columns: sheet.columns,
    );

    final descriptor = FitGridPlusDynamicDescriptor(
      name: dsName,
      modelName: modelName,
      datasourceName: datasourceName,
      title: dynamicModel.title,
      sourceType: 'file',
      sourceOrigin: name,
      rowCount: sheet.rows.length,
      createdAt: now,
      updatedAt: now,
      isReadonly: false,
    );

    await FitGridPlusDynamicStorage.saveDatasource(
      descriptor: descriptor,
      model: dynamicModel,
      rows: sheet.rows,
    );

    loadDynamicDatasource(
      descriptor,
      sheet.columns.map((c) => c.toFitGridPlusColumn()).toList(),
      sheet.rows,
    );
  }

  /// Opens the modal popup [FitGridPlusColumnEditorDialog] to edit a column's schema definition.
  Future<bool?> showColumnEditorDialog(
    BuildContext context, {
    required String field,
  }) {
    return FitGridPlusColumnEditorDialog.show(
      context,
      controller: this,
      field: field,
    );
  }

  /// Opens the modal popup [FitGridPlusColumnsEditorDialog] to edit and reorder all grid columns.
  Future<bool?> showColumnsEditorDialog(BuildContext context) {
    return FitGridPlusColumnsEditorDialog.show(context, controller: this);
  }

  void _updateGridRows(List<Map<String, dynamic>> newRows) {
    if (_fitController != null) {
      _fitController!.data.rows = List<Map<String, dynamic>>.from(newRows);
    }
    if (_dataSource is LocalFitGridPlusDataSource) {
      (_dataSource as LocalFitGridPlusDataSource).setData(newRows);
    }
    if (_activeDynamicDatasource != null &&
        !_activeDynamicDatasource!.isReadonly) {
      FitGridPlusDynamicStorage.updateDataRows(
        _activeDynamicDatasource!.name,
        newRows,
      );
    }
    notifyListeners();
  }

  /// Audits active grid data for anomalies and inconsistencies.
  FitGridPlusAuditReport auditData() {
    return FitGridPlusDataCleaner.audit(rows: rows, columns: _columns);
  }

  /// Applies targeted data cleaning [remediation] to active grid data.
  FitGridPlusCleanResult cleanData(FitGridPlusAuditRemediation remediation) {
    if (_activeDynamicDatasource?.isReadonly == true) {
      return FitGridPlusCleanResult(
        modifiedCount: 0,
        remainingRows: rows.length,
        message: 'Cannot clean read-only datasource',
        success: false,
      );
    }

    final initialRows = rows;
    final cleaned = FitGridPlusDataCleaner.applyRemediation(
      rows: initialRows,
      remediation: remediation,
      columns: _columns,
    );

    _updateGridRows(cleaned);

    final modified = initialRows.length != cleaned.length
        ? (initialRows.length - cleaned.length).abs()
        : initialRows.length;

    final result = FitGridPlusCleanResult(
      modifiedCount: modified,
      remainingRows: cleaned.length,
      message: 'Applied: ${remediation.description}',
    );

    logEditEvent(
      FitGridPlusEditEvent(
        action: 'cleanData',
        message: result.message,
        data: remediation.toJson(),
      ),
    );

    return result;
  }

  /// Automatically executes all remediation strategies across all fields.
  FitGridPlusCleanResult cleanAllData() {
    if (_activeDynamicDatasource?.isReadonly == true) {
      return FitGridPlusCleanResult(
        modifiedCount: 0,
        remainingRows: rows.length,
        message: 'Cannot clean read-only datasource',
        success: false,
      );
    }

    final initialRows = rows;
    final cleaned = FitGridPlusDataCleaner.cleanAll(
      initialRows,
      columns: _columns,
    );

    _updateGridRows(cleaned);

    final removed = initialRows.length - cleaned.length;
    final msg = removed > 0
        ? 'Cleaned all anomalies (removed $removed duplicate rows, normalized formats & numbers)'
        : 'Cleaned all anomalies across all columns';

    final result = FitGridPlusCleanResult(
      modifiedCount: cleaned.length,
      remainingRows: cleaned.length,
      message: msg,
    );

    logEditEvent(FitGridPlusEditEvent(action: 'cleanAllData', message: msg));

    return result;
  }

  /// Opens the modal popup [FitGridPlusDataAuditorDialog] to inspect data quality.
  Future<FitGridPlusCleanResult?> showDataAuditorDialog(BuildContext context) {
    return FitGridPlusDataAuditorDialog.show(context, controller: this);
  }

  /// Updates grid column definitions.
  void updateColumns(List<FitGridPlusColumn> newColumns, {bool notify = true}) {
    _columns = List<FitGridPlusColumn>.from(newColumns);
    if (_prePivotColumns != null) {
      _prePivotColumns = List<FitGridPlusColumn>.from(_columns);
    }
    if (_dataSource is LocalFitGridPlusDataSource) {
      _dataSource = LocalFitGridPlusDataSource(
        columns: _columns,
        initialData: (_dataSource as LocalFitGridPlusDataSource).data,
      );
    }
    _syncEffectiveColumns();
    if (notify) {
      notifyListeners();
    }
  }

  /// Updates all column definitions for this grid and persists to storage if dynamic.
  Future<bool> updateAllColumns(List<FitGridPlusColumn> newColumns) async {
    _columns = List<FitGridPlusColumn>.from(newColumns);
    if (_prePivotColumns != null) {
      _prePivotColumns = List<FitGridPlusColumn>.from(_columns);
    }

    if (_dataSource is LocalFitGridPlusDataSource) {
      _dataSource = LocalFitGridPlusDataSource(
        columns: _columns,
        initialData: (_dataSource as LocalFitGridPlusDataSource).data,
      );
    }

    _syncEffectiveColumns();
    if (_fitController != null) {
      for (final col in _columns) {
        if (col.width != null && col.width! > 0) {
          _fitController!.columns.setWidth(col.field, col.width!);
        }
      }
    }

    if (_activeDynamicDatasource != null &&
        !_activeDynamicDatasource!.isReadonly) {
      final existingModel = await FitGridPlusDynamicStorage.getModel(
        _activeDynamicDatasource!.name,
      );
      if (existingModel != null) {
        final updatedDynamicCols = _columns
            .map((c) => FitGridPlusDynamicColumnModel.fromFitGridPlusColumn(c))
            .toList();
        final updatedModel = existingModel.copyWith(
          columns: updatedDynamicCols,
        );
        await FitGridPlusDynamicStorage.updateModel(
          _activeDynamicDatasource!.name,
          updatedModel,
        );
      }
    }

    notifyListeners();
    return true;
  }

  /// Updates the schema definition of column [field].
  Future<bool> updateColumnDefinition({
    required String field,
    required String title,
    required FitGridPlusColumnType type,
    required bool editable,
    required bool required,
    double? width,
    double? maxWidth,
    FitGridPlusEditorType? editorType,
  }) async {
    final colIndex = _columns.indexWhere((c) => c.field == field);
    if (colIndex == -1) return false;
    final oldCol = _columns[colIndex];

    final updatedCol = FitGridPlusColumn(
      field: oldCol.field,
      title: title,
      type: type,
      width: width,
      minWidth: oldCol.minWidth,
      maxWidth: maxWidth,
      resizable: oldCol.resizable,
      isGroupable: oldCol.isGroupable,
      isSortable: oldCol.isSortable,
      isFilterable: oldCol.isFilterable,
      editable: editable,
      enableEditingMode: editable,
      editorIndex: oldCol.editorIndex,
      editorType: editorType,
      editorOptions: oldCol.editorOptions,
      validator: oldCol.validator,
      required: required,
      onChanged: oldCol.onChanged,
      editorBuilder: oldCol.editorBuilder,
      aggregateType: oldCol.aggregateType,
      numberFormat: oldCol.numberFormat,
      selectOptions: oldCol.selectOptions,
      cellBuilder: oldCol.cellBuilder,
    );

    final updatedColumns = List<FitGridPlusColumn>.from(_columns);
    updatedColumns[colIndex] = updatedCol;
    _columns = updatedColumns;

    if (_dataSource is LocalFitGridPlusDataSource) {
      _dataSource = LocalFitGridPlusDataSource(
        columns: updatedColumns,
        initialData: (_dataSource as LocalFitGridPlusDataSource).data,
      );
    }

    if (_fitController != null) {
      _fitController!.columns.columns = updatedColumns
          .map((c) => c.toFitGridColumn())
          .toList();
      if (width != null && width > 0) {
        _fitController!.columns.setWidth(field, width);
      }
    }

    if (_activeDynamicDatasource != null &&
        !_activeDynamicDatasource!.isReadonly) {
      final existingModel = await FitGridPlusDynamicStorage.getModel(
        _activeDynamicDatasource!.name,
      );
      if (existingModel != null) {
        final updatedDynamicCols = updatedColumns
            .map((c) => FitGridPlusDynamicColumnModel.fromFitGridPlusColumn(c))
            .toList();
        final updatedModel = existingModel.copyWith(
          columns: updatedDynamicCols,
        );
        await FitGridPlusDynamicStorage.updateModel(
          _activeDynamicDatasource!.name,
          updatedModel,
        );
      }
    }

    notifyListeners();
    return true;
  }

  /// The underlying cell range state, or null when not attached.
  FitGridCellRangeState? get cellRangeState => _fitController?.range;

  /// The active cell range selection rectangle.
  FitGridCellRange? get selectedCellRange => _fitController?.range.range;

  /// Whether a rectangular cell range is currently selected.
  bool get hasCellRangeSelection => _fitController?.range.isActive ?? false;

  /// Whether more than one cell is currently selected in the active range.
  bool get isMultiCellRangeSelected =>
      _fitController?.range.isMultiCell ?? false;

  /// Selects a rectangular range of cells.
  void selectCellRange({
    required int anchorRow,
    required String anchorColumn,
    required int extentRow,
    required String extentColumn,
    bool notify = true,
  }) {
    if (_fitController == null) return;
    _fitController!.range.range = FitGridCellRange(
      anchorRow: anchorRow,
      anchorColumnId: anchorColumn,
      extentRow: extentRow,
      extentColumnId: extentColumn,
    );
    if (notify) {
      notifyListeners();
    }
  }

  /// Selects a single cell as active range anchor.
  void selectCell(int row, String columnField, {bool notify = true}) {
    if (_fitController == null) return;
    _fitController!.range.select(row, columnField);
    if (notify) {
      notifyListeners();
    }
  }

  /// Clears active cell range selection.
  void clearCellRangeSelection({bool notify = true}) {
    if (_fitController == null) return;
    _fitController!.range.clear();
    if (notify) {
      notifyListeners();
    }
  }

  /// Computes summary metrics for selected cell range.
  FitGridPlusRangeSummary? calculateSelectedRangeSummary() {
    final range = _fitController?.range.range;
    if (range == null || _fitController == null) return null;

    final displayedCols = _fitController!.columns.columns
        .where((c) => c.visible)
        .map((c) => c.id)
        .toList();
    final colFields = range.columnIdsIn(displayedCols);
    if (colFields.isEmpty) return null;

    final rows = _fitController!.data.view;
    final selectedRows = <Map<String, dynamic>>[];
    for (var r = range.firstRow; r <= range.lastRow && r < rows.length; r++) {
      selectedRows.add(rows[r]);
    }

    return FitGridPlusRangeSummary.fromValues(
      rows: selectedRows,
      columnFields: colFields,
    );
  }

  /// Copies currently selected cell range to clipboard as TSV.
  Future<bool> copySelectedRangeToClipboard({
    bool includeHeaders = false,
  }) async {
    final range = _fitController?.range.range;
    if (range == null || _fitController == null) return false;

    final displayed = _fitController!.columns.columns
        .where((c) => c.visible)
        .toList();
    final colIds = range.columnIdsIn(displayed.map((c) => c.id).toList());
    if (colIds.isEmpty) return false;

    final buffer = StringBuffer();
    if (includeHeaders) {
      final headerTitles = colIds
          .map((id) {
            final col = displayed.firstWhere(
              (c) => c.id == id,
              orElse: () => displayed.first,
            );
            return col.label;
          })
          .join('\t');
      buffer.writeln(headerTitles);
    }

    final rows = _fitController!.data.view;
    for (var r = range.firstRow; r <= range.lastRow && r < rows.length; r++) {
      final row = rows[r];
      final line = colIds.map((id) => row[id]?.toString() ?? '').join('\t');
      buffer.writeln(line);
    }

    final text = buffer.toString().trimRight();
    if (text.isEmpty) return false;
    await Clipboard.setData(ClipboardData(text: text));
    return true;
  }

  // ---------------------------------------------------------------------------
  // Master-Detail & Expandable Child Row Operations
  // ---------------------------------------------------------------------------

  FitGridPlusMasterDetailOptions? _masterDetailOptions;
  Set<Object> _previousExpandedKeys = const <Object>{};

  /// Current master-detail options configured on this controller.
  FitGridPlusMasterDetailOptions? get masterDetailOptions =>
      _masterDetailOptions;

  /// Sets master-detail options and synchronizes initial expansion state.
  void setMasterDetailOptions(
    FitGridPlusMasterDetailOptions? options, {
    bool notify = true,
  }) {
    if (_masterDetailOptions == options) return;
    _masterDetailOptions = options;
    if (options != null &&
        options.initiallyExpandedKeys != null &&
        _fitController != null) {
      for (final key in options.initiallyExpandedKeys!) {
        _fitController!.details.setExpanded(key, true);
      }
      _previousExpandedKeys = Set<Object>.of(_fitController!.details.expanded);
    }
    if (notify) {
      notifyListeners();
    }
  }

  /// Whether master-detail child row expansion is active and enabled.
  bool get isMasterDetailEnabled => _masterDetailOptions?.enabled == true;

  /// Set of keys for currently expanded detail rows.
  Set<Object> get expandedDetailKeys =>
      _fitController?.details.expanded ?? const <Object>{};

  /// Whether any row detail panel is currently expanded.
  bool get hasExpandedDetails => expandedDetailKeys.isNotEmpty;

  /// Number of currently expanded detail panels.
  int get expandedDetailCount => expandedDetailKeys.length;

  /// Resolves the stable key for a given row map.
  Object resolveRowKey(Map<String, dynamic> row) {
    if (_masterDetailOptions?.rowKey != null) {
      return _masterDetailOptions!.rowKey!(row);
    }
    return (row['id'] ?? row['order_id'] ?? row['key'] ?? row) as Object;
  }

  /// Checks if a row with [rowKey] is currently expanded.
  bool isRowExpanded(Object rowKey) =>
      _fitController?.details.isExpanded(rowKey) ?? false;

  /// Checks if row at [rowIndex] in active view is currently expanded.
  bool isRowExpandedAt(int rowIndex) {
    if (_fitController == null) return false;
    final view = _fitController!.data.view;
    if (rowIndex < 0 || rowIndex >= view.length) return false;
    return isRowExpanded(resolveRowKey(view[rowIndex]));
  }

  /// Expands detail panel for the given [rowKey].
  void expandRow(Object rowKey) {
    if (_fitController == null) return;
    if (_masterDetailOptions?.autoCollapseOthers == true) {
      _fitController!.details.collapseAll();
    }
    _fitController!.details.setExpanded(rowKey, true);
  }

  /// Expands detail panel for row at [rowIndex].
  void expandRowAt(int rowIndex) {
    if (_fitController == null) return;
    final view = _fitController!.data.view;
    if (rowIndex < 0 || rowIndex >= view.length) return;
    expandRow(resolveRowKey(view[rowIndex]));
  }

  /// Collapses detail panel for the given [rowKey].
  void collapseRow(Object rowKey) {
    _fitController?.details.setExpanded(rowKey, false);
  }

  /// Collapses detail panel for row at [rowIndex].
  void collapseRowAt(int rowIndex) {
    if (_fitController == null) return;
    final view = _fitController!.data.view;
    if (rowIndex < 0 || rowIndex >= view.length) return;
    collapseRow(resolveRowKey(view[rowIndex]));
  }

  /// Toggles expansion for given [rowKey].
  void toggleRowDetail(Object rowKey) {
    if (_fitController == null) return;
    final willExpand = !isRowExpanded(rowKey);
    if (willExpand && _masterDetailOptions?.autoCollapseOthers == true) {
      _fitController!.details.collapseAll();
    }
    _fitController!.details.toggle(rowKey);
  }

  /// Toggles expansion for row at [rowIndex].
  void toggleRowDetailAt(int rowIndex) {
    if (_fitController == null) return;
    final view = _fitController!.data.view;
    if (rowIndex < 0 || rowIndex >= view.length) {
      return;
    }
    toggleRowDetail(resolveRowKey(view[rowIndex]));
  }

  /// Expands all rows in active view.
  void expandAllDetails() {
    if (_fitController == null ||
        _masterDetailOptions?.autoCollapseOthers == true) {
      return;
    }
    for (final row in _fitController!.data.view) {
      _fitController!.details.setExpanded(resolveRowKey(row), true);
    }
  }

  /// Collapses all currently expanded row details.
  void collapseAllDetails() {
    _fitController?.details.collapseAll();
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    _remoteDebounceTimer?.cancel();
    _editHistory.dispose();
    _fitController?.data.removeListener(_onFitControllerChanged);
    _fitController?.columns.removeListener(_onFitControllerChanged);
    _fitController?.filter.removeListener(_onFitFilterChanged);
    _fitController?.range.removeListener(_onFitRangeChanged);
    _fitController?.details.removeListener(_onFitDetailsChanged);
    _fitController?.pagination.removeListener(_onFitPaginationChanged);
    super.dispose();
  }

  void _onFitRangeChanged() {
    if (_disposed) return;
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.persistentCallbacks ||
        phase == SchedulerPhase.midFrameMicrotasks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_disposed) notifyListeners();
      });
    } else {
      notifyListeners();
    }
  }

  void _onFitDetailsChanged() {
    if (_disposed) return;
    final current = _fitController?.details.expanded ?? const <Object>{};

    if (_masterDetailOptions?.autoCollapseOthers == true &&
        current.length > 1) {
      final newlyAdded = current.difference(_previousExpandedKeys);
      if (newlyAdded.isNotEmpty) {
        final keepKey = newlyAdded.last;
        for (final k in List<Object>.from(current)) {
          if (k != keepKey) {
            _fitController?.details.setExpanded(k, false);
          }
        }
      }
    }

    final updated = _fitController?.details.expanded ?? const <Object>{};
    final added = updated.difference(_previousExpandedKeys);
    final removed = _previousExpandedKeys.difference(updated);
    _previousExpandedKeys = Set<Object>.of(updated);

    if (_masterDetailOptions?.onExpansionChanged != null ||
        _events.onRowExpanded != null ||
        _events.onRowCollapsed != null) {
      final view = _fitController?.data.view ?? const <Map<String, dynamic>>[];
      Map<String, dynamic>? findRowByKey(Object key) {
        for (final r in view) {
          if (resolveRowKey(r) == key) return r;
        }
        return null;
      }

      for (final k in added) {
        _masterDetailOptions?.onExpansionChanged?.call(k, true);
        if (_events.onRowExpanded != null) {
          final r = findRowByKey(k);
          _events.onRowExpanded!(
            FitGridPlusRowExpansionEvent(
              rowKey: k,
              row: r,
              rowIndex: r == null ? null : view.indexOf(r),
            ),
          );
        }
      }
      for (final k in removed) {
        _masterDetailOptions?.onExpansionChanged?.call(k, false);
        if (_events.onRowCollapsed != null) {
          final r = findRowByKey(k);
          _events.onRowCollapsed!(
            FitGridPlusRowExpansionEvent(
              rowKey: k,
              row: r,
              rowIndex: r == null ? null : view.indexOf(r),
            ),
          );
        }
      }
    }

    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.persistentCallbacks ||
        phase == SchedulerPhase.midFrameMicrotasks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_disposed) notifyListeners();
      });
    } else {
      notifyListeners();
    }
  }

  void _onFitFilterChanged() {
    if (_isApplyingFilters || _fitController == null) return;
    final currentFilters = _fitController!.filter.filters;
    _activeFilters.clear();
    for (final entry in currentFilters.entries) {
      _activeFilters[entry.key] = {
        'operator': entry.value.operator.name,
        'value':
            entry.value.value ??
            (entry.value.values.isNotEmpty
                ? entry.value.values.join(', ')
                : null),
        if (entry.value.value2 != null) 'value2': entry.value.value2,
        if (entry.value.values.isNotEmpty)
          'values': entry.value.values.toList(),
      };
    }
    if (_filterSyncEnabled) {
      _mergeFilterRowIntoFilterNode(currentFilters);
      if (currentFilters.isNotEmpty) {
        _filterEnabled = true;
      }
      _applyAllFilterPredicates();
      _onFilterValueChanged?.call(filterValue);
    }
    _emitFilterChanged(FitGridPlusFilterSource.filterRow);
    if (isRemotePaged) {
      reloadRemotePage(resetToFirstPage: true, debounced: true);
    }
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.persistentCallbacks ||
        phase == SchedulerPhase.midFrameMicrotasks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_disposed) {
          notifyListeners();
        }
      });
    } else {
      notifyListeners();
    }
  }

  String? _resolveField(String name) {
    final clean = name.toLowerCase().replaceAll(' ', '').replaceAll('_', '');
    for (final col in _columns) {
      if (col.field.toLowerCase() == clean ||
          col.field.toLowerCase() == name.toLowerCase() ||
          col.title.toLowerCase().replaceAll(' ', '') == clean ||
          col.title.toLowerCase() == name.toLowerCase()) {
        return col.field;
      }
    }
    return name;
  }

  /// Sets multi-level hierarchical grouping by column fields.
  void setGrouping(List<String> fields, {bool notify = true}) {
    _activeGrouping = List.from(fields);
    if (_fitController != null) {
      if (fields.isEmpty) {
        _fitController!.grouping.groups = const [];
      } else {
        _fitController!.grouping.groups = fields.map((f) {
          final actual = _resolveField(f) ?? f;
          final col = _columns.where((c) => c.field == actual).firstOrNull;
          final title = col?.title ?? actual;
          return FitGridGroup<Map<String, dynamic>>(
            keyOf: (row) => row[actual]?.toString() ?? '',
            label: (key, rows) => '$title: $key (${rows.length})',
          );
        }).toList();
        _fitController!.grouping.expandAll();
      }
    }
    _events.onGroupingChanged?.call(
      FitGridPlusGroupingChangedEvent(
        groupFields: List<String>.unmodifiable(_activeGrouping),
      ),
    );
    if (notify) {
      notifyListeners();
    }
  }

  /// Adds a column to active grouping.
  void addGroup(String field) {
    final actual = _resolveField(field) ?? field;
    if (!_activeGrouping.contains(actual)) {
      final updated = List<String>.from(_activeGrouping)..add(actual);
      setGrouping(updated);
    }
  }

  /// Removes a column from active grouping.
  void removeGroup(String field) {
    final actual = _resolveField(field) ?? field;
    final updated = List<String>.from(_activeGrouping);
    updated.removeWhere(
      (f) =>
          f == field ||
          f == actual ||
          f.toLowerCase() == field.toLowerCase() ||
          f.toLowerCase() == actual.toLowerCase(),
    );
    setGrouping(updated);
  }

  /// Clears all active grouping.
  void clearGrouping() {
    setGrouping([]);
  }

  FitGridFilterOperator _resolveFilterOperator(String operator) {
    final clean = operator
        .toLowerCase()
        .replaceAll(' ', '')
        .replaceAll('_', '');
    return switch (clean) {
      'notequals' ||
      'neq' ||
      'ne' ||
      '!=' ||
      '<>' ||
      'not' => FitGridFilterOperator.notEquals,
      'notcontains' ||
      'doesnotcontain' ||
      '!contains' ||
      'exclude' ||
      'excludes' => FitGridFilterOperator.notContains,
      'equals' || 'eq' || '=' || '==' => FitGridFilterOperator.equals,
      'startswith' => FitGridFilterOperator.startsWith,
      'endswith' => FitGridFilterOperator.endsWith,
      'greaterthan' || 'gt' || '>' => FitGridFilterOperator.greaterThan,
      'greaterthanorequalto' ||
      'greaterorequal' ||
      'gte' ||
      '>=' => FitGridFilterOperator.greaterOrEqual,
      'lessthan' || 'lt' || '<' => FitGridFilterOperator.lessThan,
      'lessthanorequalto' ||
      'lessorequal' ||
      'lte' ||
      '<=' => FitGridFilterOperator.lessOrEqual,
      'between' => FitGridFilterOperator.between,
      'isempty' => FitGridFilterOperator.isEmpty,
      'isnotempty' => FitGridFilterOperator.isNotEmpty,
      'inlist' ||
      'oneof' ||
      'in' ||
      'or' ||
      'anyof' ||
      'either' => FitGridFilterOperator.inList,
      _ => FitGridFilterOperator.contains,
    };
  }

  void _applyActiveFilters() {
    if (_fitController == null) return;
    _isApplyingFilters = true;
    try {
      final activeFields = _activeFilters.keys.toSet();
      for (final existingField
          in _fitController!.filter.filters.keys.toList()) {
        if (!activeFields.contains(existingField)) {
          _fitController!.filter.setFilter(existingField, null);
        }
      }

      for (final entry in _activeFilters.entries) {
        final field = entry.key;
        final opName = (entry.value['operator'] as String?) ?? 'contains';
        final val = entry.value['value'];
        var op = _resolveFilterOperator(opName);

        if (val is Iterable) {
          op = FitGridFilterOperator.inList;
        } else if (val is String &&
            (op == FitGridFilterOperator.contains ||
                op == FitGridFilterOperator.equals)) {
          final trimmed = val.trim();
          if (trimmed.toLowerCase().startsWith('in:') ||
              trimmed.toLowerCase().contains(RegExp(r'\s+or\s+'))) {
            op = FitGridFilterOperator.inList;
          }
        }

        final col = _columns.where((c) => c.field == field).firstOrNull;
        Object? operand = val;
        Set<String> setValues = const <String>{};

        if (op == FitGridFilterOperator.inList) {
          if (val is Iterable) {
            setValues = val
                .map((e) => e.toString().trim())
                .where((s) => s.isNotEmpty)
                .toSet();
          } else if (val is String) {
            var raw = val.trim();
            if (raw.toLowerCase().startsWith('in:')) {
              raw = raw.substring(3).trim();
            } else if (raw.toLowerCase().startsWith('in(') &&
                raw.endsWith(')')) {
              raw = raw.substring(3, raw.length - 1).trim();
            }
            setValues = raw
                .split(RegExp(r'\s*,\s*|\s+or\s+|\|', caseSensitive: false))
                .map((e) => e.trim())
                .where((s) => s.isNotEmpty)
                .toSet();
          } else if (val != null) {
            setValues = {val.toString().trim()};
          }
          operand = setValues.join(', ');
        } else if (col != null) {
          if (col.type == FitGridPlusColumnType.number ||
              col.type == FitGridPlusColumnType.currency) {
            if (val is! num && val != null) {
              operand = num.tryParse(
                val.toString().replaceAll(RegExp(r'[^0-9.-]'), ''),
              );
            }
          } else if (col.type == FitGridPlusColumnType.date) {
            if (val is! DateTime && val != null) {
              operand = DateTime.tryParse(val.toString());
            }
          }
        }

        _fitController!.filter.setFilter(
          field,
          FitGridColumnFilter(
            operator: op,
            value: operand,
            value2: entry.value['value2'],
            values: setValues,
          ),
        );
      }
    } finally {
      _isApplyingFilters = false;
    }
  }

  // ---------------------------------------------------------------------------
  // Filter Builder, Bottom Filter Panel & Programmatic Filter Expression API
  // ---------------------------------------------------------------------------

  /// Current structured filter expression array built by the Filter Builder
  /// or synchronized from column filters, or null when empty.
  List<dynamic>? get filterValue => _filterNode?.toExpression();

  /// Current parsed filter expression AST node, or null when empty.
  FitGridPlusFilterNode? get filterNode => _filterNode;

  /// Whether a Filter Builder expression is currently defined (even if paused).
  bool get hasFilterBuilderExpression => _filterNode != null;

  /// Whether any filter (column filters, Filter Builder, search, or data-source
  /// pre-filter) is currently active on the grid.
  bool get hasActiveFilter =>
      _activeFilters.isNotEmpty ||
      (_filterNode != null && _filterEnabled) ||
      _dataSourceFilterNode != null ||
      _searchQuery.trim().isNotEmpty;

  /// Whether the Filter Panel's active expression is currently enforced.
  bool get filterEnabled => _filterEnabled;
  set filterEnabled(bool value) => setFilterEnabled(value);

  void _emitFilterChanged(FitGridPlusFilterSource source) {
    _events.onFilterChanged?.call(
      FitGridPlusFilterChangedEvent(
        filterValue: filterValue,
        combinedFilter: getCombinedFilter(
          includeDataSourceFilter: true,
          expandCustomOperations: true,
        ),
        columnFilters: Map<String, Map<String, dynamic>>.unmodifiable({
          for (final e in _activeFilters.entries)
            e.key: Map<String, dynamic>.unmodifiable(e.value),
        }),
        filterEnabled: _filterEnabled,
        source: source,
        visibleRowCount: viewRows.length,
      ),
    );
  }

  bool _canChangeFilter(
    List<dynamic>? previousFilter,
    List<dynamic>? nextFilter,
    FitGridPlusFilterSource source,
  ) {
    if (_events.onFilterChanging == null) return true;
    final ev = FitGridPlusFilterChangingEvent(
      previousFilter: previousFilter,
      newFilter: nextFilter,
      source: source,
    );
    _events.onFilterChanging!(ev);
    return !ev.cancel;
  }

  /// Enables or disables enforcement of the UI filter expression without clearing it.
  void setFilterEnabled(
    bool enabled, {
    bool notify = true,
    FitGridPlusFilterSource source = FitGridPlusFilterSource.filterPanel,
  }) {
    if (_filterEnabled == enabled) return;
    _filterEnabled = enabled;
    _applyAllFilterPredicates();
    _events.onFilterEnabledChanged?.call(
      FitGridPlusFilterEnabledChangedEvent(
        enabled: enabled,
        filterValue: filterValue,
      ),
    );
    _emitFilterChanged(source);
    if (isRemotePaged) {
      reloadRemotePage(resetToFirstPage: true);
    }
    if (notify) {
      notifyListeners();
    }
  }

  /// Whether the Filter Row stays synchronized with the Filter Builder & Filter Panel.
  bool get filterSyncEnabled => _filterSyncEnabled;
  set filterSyncEnabled(bool value) => setFilterSyncEnabled(value);

  /// Sets whether Filter Row and Filter Builder stay synchronized.
  void setFilterSyncEnabled(bool enabled, {bool notify = true}) {
    if (_filterSyncEnabled == enabled) return;
    _filterSyncEnabled = enabled;
    if (enabled) {
      if (_filterNode != null) {
        _syncFilterNodeToFilterRow();
      } else if (_fitController != null &&
          _fitController!.filter.filters.isNotEmpty) {
        _mergeFilterRowIntoFilterNode(_fitController!.filter.filters);
      }
    }
    _applyAllFilterPredicates();
    if (notify) {
      notifyListeners();
    }
  }

  /// Whether the bottom Filter Panel bar is visible.
  bool get showFilterPanel => _showFilterPanel;
  set showFilterPanel(bool value) {
    if (_showFilterPanel == value) return;
    _showFilterPanel = value;
    notifyListeners();
  }

  /// Toggles visibility of the bottom Filter Panel.
  void toggleFilterPanel() {
    _showFilterPanel = !_showFilterPanel;
    notifyListeners();
  }

  /// Whether the Filter Builder action icon is visible in the toolbar.
  bool get showFilterBuilderButton => _showFilterBuilderButton;
  set showFilterBuilderButton(bool value) {
    if (_showFilterBuilderButton == value) return;
    _showFilterBuilderButton = value;
    notifyListeners();
  }

  /// Sets visibility of the Filter Builder toolbar icon without notifying if [notify] is false.
  void setShowFilterBuilderButton(bool value, {bool notify = true}) {
    if (_showFilterBuilderButton == value) return;
    _showFilterBuilderButton = value;
    if (notify) {
      notifyListeners();
    }
  }

  /// Sets visibility of the bottom Filter Panel without notifying if [notify] is false.
  void setShowFilterPanel(bool value, {bool notify = true}) {
    if (_showFilterPanel == value) return;
    _showFilterPanel = value;
    if (notify) {
      notifyListeners();
    }
  }

  /// Configuration options for the integrated Filter Builder.
  FitGridPlusFilterBuilderOptions get filterBuilderOptions =>
      _filterBuilderOptions;

  /// Updates Filter Builder configuration options.
  void setFilterBuilderOptions(
    FitGridPlusFilterBuilderOptions options, {
    bool notify = true,
  }) {
    _filterBuilderOptions = options;
    _applyAllFilterPredicates();
    if (notify) {
      notifyListeners();
    }
  }

  /// Configuration options for the Filter Builder popup dialog.
  FitGridPlusFilterBuilderPopupOptions get filterBuilderPopupOptions =>
      _filterBuilderPopupOptions;

  /// Updates Filter Builder popup dialog options.
  void setFilterBuilderPopupOptions(
    FitGridPlusFilterBuilderPopupOptions options, {
    bool notify = true,
  }) {
    _filterBuilderPopupOptions = options;
    if (notify) {
      notifyListeners();
    }
  }

  /// Configuration options for the bottom Filter Panel.
  FitGridPlusFilterPanelOptions get filterPanelOptions => _filterPanelOptions;

  /// Updates bottom Filter Panel options.
  void setFilterPanelOptions(
    FitGridPlusFilterPanelOptions options, {
    bool notify = true,
  }) {
    _filterPanelOptions = options;
    if (notify) {
      notifyListeners();
    }
  }

  /// Sets the callback invoked whenever [filterValue] changes.
  void setOnFilterValueChanged(
    void Function(List<dynamic>? filterExpression)? callback,
  ) {
    _onFilterValueChanged = callback;
  }

  /// Sets or clears the UI filter expression ([expression] may be a nested
  /// expression array, a [FitGridPlusFilterNode], or null).
  void setFilterValue(
    dynamic expression, {
    bool notify = true,
    bool enableFilter = true,
    FitGridPlusFilterSource source = FitGridPlusFilterSource.programmatic,
  }) {
    final parsed = FitGridPlusFilterNode.fromExpression(
      expression,
      customOperations: _filterBuilderOptions.customOperations,
    )?.normalize(customOperations: _filterBuilderOptions.customOperations);

    final prevExpr = filterValue;
    final nextExpr = parsed?.toExpression();
    if (!_canChangeFilter(prevExpr, nextExpr, source)) {
      return;
    }

    _filterNode = parsed;
    if (parsed != null && enableFilter) {
      _filterEnabled = true;
    }

    if (_filterSyncEnabled) {
      _syncFilterNodeToFilterRow();
    }
    _applyAllFilterPredicates();
    _onFilterValueChanged?.call(filterValue);
    _emitFilterChanged(source);

    if (isRemotePaged) {
      reloadRemotePage(resetToFirstPage: true);
    }
    if (notify) {
      notifyListeners();
    }
  }

  /// Opens the interactive Filter Builder popup dialog.
  Future<List<dynamic>?> showFilterBuilderDialog(
    BuildContext context, {
    FitGridPlusFilterBuilderOptions? builderOptions,
    FitGridPlusFilterBuilderPopupOptions? popupOptions,
  }) {
    return FitGridPlusFilterBuilderDialog.show(
      context,
      controller: this,
      builderOptions: builderOptions,
      popupOptions: popupOptions,
    );
  }

  /// Formats the active Filter Builder expression for display in the Filter Panel.
  String formatFilterDisplayText() {
    final node = _filterNode;
    if (node == null) return '';
    final cols = originalColumns.isNotEmpty ? originalColumns : _columns;
    final defaultText = node.formatDisplayText(
      columns: cols,
      customOperations: _filterBuilderOptions.customOperations,
    );
    if (_filterPanelOptions.customizeText != null) {
      return _filterPanelOptions.customizeText!(defaultText, filterValue);
    }
    return defaultText;
  }

  /// Programmatic data-source pre-filter expression currently applied via [filter].
  List<dynamic>? get dataSourceFilter => _dataSourceFilterNode?.toExpression();

  /// Parsed AST of the programmatic data-source pre-filter.
  FitGridPlusFilterNode? get dataSourceFilterNode => _dataSourceFilterNode;

  /// Applies or clears a programmatic pre-filter expression directly at the
  /// data-source layer (e.g. `controller.filter([['Cost', '>', 1000], 'and', ['Cost', '<=', 2000]])`).
  ///
  /// Unlike UI filters, this pre-filter is not cleared by the Filter Panel
  /// `Clear` button or [clearAllFilters]; clear it explicitly by calling
  /// `filter(null)` or `clearFilter('dataSource')` / `clearFilter()`.
  void filter(dynamic filterExpr, {bool notify = true}) {
    final parsed = FitGridPlusFilterNode.fromExpression(
      filterExpr,
      customOperations: _filterBuilderOptions.customOperations,
    )?.normalize(customOperations: _filterBuilderOptions.customOperations);

    if (!_canChangeFilter(
      dataSourceFilter,
      parsed?.toExpression(),
      FitGridPlusFilterSource.programmatic,
    )) {
      return;
    }

    _dataSourceFilterNode = parsed;
    _applyAllFilterPredicates();
    _emitFilterChanged(FitGridPlusFilterSource.programmatic);

    if (isRemotePaged) {
      reloadRemotePage(resetToFirstPage: true);
    }
    if (notify) {
      notifyListeners();
    }
  }

  /// Returns the combined filter expression currently active on the grid,
  /// merging enabled UI filters and programmatic [dataSourceFilter].
  List<dynamic>? getCombinedFilter({
    bool includeDataSourceFilter = true,
    bool expandCustomOperations = true,
  }) {
    final cols = originalColumns.isNotEmpty ? originalColumns : _columns;
    final clauses = <List<dynamic>>[];

    if (_filterEnabled && _filterNode != null) {
      final node = expandCustomOperations
          ? (FitGridPlusFilterEvaluator.expandCustomOperations(
                  _filterNode!,
                  columns: cols,
                  customOperations: _filterBuilderOptions.customOperations,
                ) ??
                _filterNode!)
          : _filterNode!;
      final expr = node.toExpression();
      if (expr != null && expr.isNotEmpty) {
        clauses.add(expr);
      }
    }

    if (!_filterSyncEnabled && _activeFilters.isNotEmpty) {
      for (final entry in _activeFilters.entries) {
        final opName = (entry.value['operator'] as String?) ?? 'contains';
        final val = entry.value['value'];
        final val2 = entry.value['value2'];
        final vals = entry.value['values'] as List?;
        final desc = FitGridPlusFilterDescriptor(
          field: entry.key,
          operator: opName,
          value: val,
          value2: val2,
          values: vals?.map((e) => e.toString()).toList() ?? const [],
        );
        clauses.add(desc.toDevExtremeFilter());
      }
    }

    if (includeDataSourceFilter && _dataSourceFilterNode != null) {
      final node = expandCustomOperations
          ? (FitGridPlusFilterEvaluator.expandCustomOperations(
                  _dataSourceFilterNode!,
                  columns: cols,
                  customOperations: _filterBuilderOptions.customOperations,
                ) ??
                _dataSourceFilterNode!)
          : _dataSourceFilterNode!;
      final expr = node.toExpression();
      if (expr != null && expr.isNotEmpty) {
        clauses.add(expr);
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

  /// Clears all filters (when [filterName] is null or `'all'`), or selectively
  /// clears `'row'`, `'builder'`, `'search'`, or `'dataSource'`.
  void clearFilter([
    String? filterName,
    FitGridPlusFilterSource source = FitGridPlusFilterSource.programmatic,
  ]) {
    final target = filterName?.trim().toLowerCase();
    if (target == null || target.isEmpty || target == 'all') {
      if (!_canChangeFilter(getCombinedFilter(), null, source)) {
        return;
      }
      _activeFilters.clear();
      _filterNode = null;
      _dataSourceFilterNode = null;
      final prevSearch = _searchQuery;
      _searchQuery = '';
      _isApplyingFilters = true;
      try {
        _fitController?.filter.clear(includeDataSource: true);
      } finally {
        _isApplyingFilters = false;
      }
      _applyAllFilterPredicates();
      _onFilterValueChanged?.call(null);
      _emitFilterChanged(source);
      if (prevSearch.isNotEmpty) {
        _events.onSearchChanged?.call(
          FitGridPlusSearchChangedEvent(
            query: '',
            previousQuery: prevSearch,
            visibleRowCount: viewRows.length,
          ),
        );
      }
      if (isRemotePaged) {
        reloadRemotePage(resetToFirstPage: true);
      }
      notifyListeners();
      return;
    }

    switch (target) {
      case 'row':
      case 'filterrow':
        clearAllFilters(source: source);
        break;
      case 'builder':
      case 'filtervalue':
      case 'filterpanel':
        setFilterValue(null, source: source);
        break;
      case 'search':
        clearSearch();
        break;
      case 'datasource':
        filter(null);
        break;
    }
  }

  void _applyAllFilterPredicates() {
    if (_fitController == null) return;
    final cols = originalColumns.isNotEmpty ? originalColumns : _columns;
    final customOps = _filterBuilderOptions.customOperations;

    _isApplyingFilters = true;
    try {
      // 1. Data-source programmatic pre-filter (always enforced)
      final dsNode = _dataSourceFilterNode;
      _fitController!.filter.dataSourcePredicate = dsNode == null
          ? null
          : (row) => FitGridPlusFilterEvaluator.matches(
              row,
              dsNode,
              columns: cols,
              customOperations: customOps,
            );

      // 2. UI Filter Builder & Filter Row predicates
      final uiNode = _filterNode;
      if (_filterSyncEnabled) {
        if (uiNode != null && _filterEnabled) {
          _fitController!.filter.columnFiltersEnabled = false;
          _fitController!.filter.expressionPredicate = (row) =>
              FitGridPlusFilterEvaluator.matches(
                row,
                uiNode,
                columns: cols,
                customOperations: customOps,
              );
        } else if (uiNode != null && !_filterEnabled) {
          _fitController!.filter.columnFiltersEnabled = false;
          _fitController!.filter.expressionPredicate = null;
        } else {
          _fitController!.filter.columnFiltersEnabled = true;
          _fitController!.filter.expressionPredicate = null;
        }
      } else {
        _fitController!.filter.columnFiltersEnabled = true;
        _fitController!.filter.expressionPredicate =
            (uiNode != null && _filterEnabled)
            ? (row) => FitGridPlusFilterEvaluator.matches(
                row,
                uiNode,
                columns: cols,
                customOperations: customOps,
              )
            : null;
      }
    } finally {
      _isApplyingFilters = false;
    }
  }

  void _syncFilterNodeToFilterRow() {
    final projected = _extractRepresentableRowFilters(_filterNode);
    _activeFilters.clear();

    if (_fitController != null) {
      _isApplyingFilters = true;
      try {
        for (final existing in _fitController!.filter.filters.keys.toList()) {
          if (!projected.containsKey(existing)) {
            _fitController!.filter.setFilter(existing, null);
          }
        }
        for (final entry in projected.entries) {
          _fitController!.filter.setFilter(entry.key, entry.value);
        }
      } finally {
        _isApplyingFilters = false;
      }
    }

    for (final entry in projected.entries) {
      final f = entry.value;
      _activeFilters[entry.key] = {
        'operator': f.operator.name,
        'value': f.value ?? (f.values.isNotEmpty ? f.values.join(', ') : null),
        if (f.value2 != null) 'value2': f.value2,
        if (f.values.isNotEmpty) 'values': f.values.toList(),
      };
    }
  }

  Map<String, FitGridColumnFilter> _extractRepresentableRowFilters(
    FitGridPlusFilterNode? node,
  ) {
    if (node == null) return const {};
    final candidates = <FitGridPlusFilterCondition>[];
    if (node is FitGridPlusFilterCondition) {
      candidates.add(node);
    } else if (node is FitGridPlusFilterGroup &&
        node.groupOperation == FitGridPlusFilterGroupOperation.and) {
      for (final child in node.children) {
        if (child is FitGridPlusFilterCondition) {
          candidates.add(child);
        }
      }
    } else {
      return const {};
    }

    // Count occurrences per field; only project fields that appear once in top-level AND
    final fieldCounts = <String, int>{};
    for (final cond in candidates) {
      final actual = _resolveField(cond.field) ?? cond.field;
      fieldCounts[actual] = (fieldCounts[actual] ?? 0) + 1;
    }

    final result = <String, FitGridColumnFilter>{};
    for (final cond in candidates) {
      final actual = _resolveField(cond.field) ?? cond.field;
      if ((fieldCounts[actual] ?? 0) > 1) continue;
      final col = _columns.where((c) => c.field == actual).firstOrNull;
      if (col == null || !col.isFilterable) continue;
      final coreOp = FitGridPlusFilterOperations.toCoreOperator(cond.operation);
      if (coreOp == null) continue;

      final converted = _toCoreColumnFilter(col, coreOp, cond);
      if (converted != null) {
        result[actual] = converted;
      }
    }
    return result;
  }

  FitGridColumnFilter? _toCoreColumnFilter(
    FitGridPlusColumn col,
    FitGridFilterOperator coreOp,
    FitGridPlusFilterCondition cond,
  ) {
    if (coreOp.isUnary) {
      return FitGridColumnFilter(operator: coreOp);
    }
    if (coreOp == FitGridFilterOperator.inList) {
      final vals = <String>{};
      if (cond.value is Iterable) {
        for (final item in cond.value as Iterable) {
          if (item != null && item.toString().trim().isNotEmpty) {
            vals.add(item.toString().trim());
          }
        }
      } else if (cond.value != null) {
        vals.add(cond.value.toString().trim());
      }
      if (vals.isEmpty) return null;
      return FitGridColumnFilter(
        operator: coreOp,
        value: vals.join(', '),
        values: vals,
      );
    }

    dynamic convertTyped(dynamic raw) {
      if (raw == null) return null;
      if (col.type == FitGridPlusColumnType.number ||
          col.type == FitGridPlusColumnType.currency) {
        if (raw is num) return raw;
        return num.tryParse(raw.toString().replaceAll(RegExp(r'[^0-9.-]'), ''));
      }
      if (col.type == FitGridPlusColumnType.date ||
          col.type == FitGridPlusColumnType.datetime) {
        if (raw is DateTime) return raw;
        return DateTime.tryParse(raw.toString().trim());
      }
      return raw.toString();
    }

    final v1 = convertTyped(cond.value);
    if (v1 == null) return null;
    final v2 = coreOp == FitGridFilterOperator.between
        ? convertTyped(cond.value2)
        : null;
    if (coreOp == FitGridFilterOperator.between && v2 == null) return null;

    return FitGridColumnFilter(operator: coreOp, value: v1, value2: v2);
  }

  FitGridPlusFilterCondition _fromCoreColumnFilter(
    String field,
    FitGridColumnFilter filter,
  ) {
    final op = FitGridPlusFilterOperations.fromCoreOperator(filter.operator);
    if (filter.operator == FitGridFilterOperator.inList) {
      return FitGridPlusFilterCondition(
        field: field,
        operation: op,
        value: filter.values.toList(),
      );
    }
    return FitGridPlusFilterCondition(
      field: field,
      operation: op,
      value: filter.value,
      value2: filter.value2,
    );
  }

  void _mergeFilterRowIntoFilterNode(
    Map<String, FitGridColumnFilter> rowFilters,
  ) {
    final existing = _filterNode;
    if (existing == null) {
      if (rowFilters.isEmpty) {
        _filterNode = null;
        return;
      }
      final conds = [
        for (final entry in rowFilters.entries)
          _fromCoreColumnFilter(entry.key, entry.value),
      ];
      _filterNode = conds.length == 1
          ? conds.first
          : FitGridPlusFilterGroup(
              groupOperation: FitGridPlusFilterGroupOperation.and,
              children: conds,
            );
      return;
    }

    if (existing is FitGridPlusFilterCondition) {
      final actual = _resolveField(existing.field) ?? existing.field;
      final isRepresentable =
          FitGridPlusFilterOperations.toCoreOperator(existing.operation) !=
          null;
      final kept = <FitGridPlusFilterNode>[];
      if (rowFilters.containsKey(actual)) {
        kept.add(_fromCoreColumnFilter(actual, rowFilters[actual]!));
      } else if (!isRepresentable) {
        kept.add(existing);
      }
      for (final entry in rowFilters.entries) {
        if (entry.key != actual) {
          kept.add(_fromCoreColumnFilter(entry.key, entry.value));
        }
      }
      _filterNode = kept.isEmpty
          ? null
          : (kept.length == 1
                ? kept.first
                : FitGridPlusFilterGroup(
                    groupOperation: FitGridPlusFilterGroupOperation.and,
                    children: kept,
                  ));
      return;
    }

    if (existing is FitGridPlusFilterGroup &&
        existing.groupOperation == FitGridPlusFilterGroupOperation.and) {
      final fieldCounts = <String, int>{};
      for (final child in existing.children) {
        if (child is FitGridPlusFilterCondition) {
          final actual = _resolveField(child.field) ?? child.field;
          fieldCounts[actual] = (fieldCounts[actual] ?? 0) + 1;
        }
      }

      final nextChildren = <FitGridPlusFilterNode>[];
      final handledFields = <String>{};

      for (final child in existing.children) {
        if (child is FitGridPlusFilterCondition) {
          final actual = _resolveField(child.field) ?? child.field;
          final isMulti = (fieldCounts[actual] ?? 0) > 1;
          final isRepresentable =
              FitGridPlusFilterOperations.toCoreOperator(child.operation) !=
              null;
          if (isMulti || !isRepresentable) {
            nextChildren.add(child);
            continue;
          }
          if (rowFilters.containsKey(actual)) {
            if (handledFields.add(actual)) {
              nextChildren.add(
                _fromCoreColumnFilter(actual, rowFilters[actual]!),
              );
            }
          }
          // If removed from rowFilters, omit it from nextChildren.
        } else {
          nextChildren.add(child);
        }
      }

      for (final entry in rowFilters.entries) {
        if (!handledFields.contains(entry.key)) {
          nextChildren.add(_fromCoreColumnFilter(entry.key, entry.value));
        }
      }

      _filterNode = nextChildren.isEmpty
          ? null
          : (nextChildren.length == 1
                ? nextChildren.first
                : FitGridPlusFilterGroup(
                    groupOperation: FitGridPlusFilterGroupOperation.and,
                    children: nextChildren,
                  ));
      return;
    }

    // Complex group (OR / Not And / Not Or): preserve it and AND with row filters
    if (rowFilters.isEmpty) return;
    final rowNodes = [
      for (final entry in rowFilters.entries)
        _fromCoreColumnFilter(entry.key, entry.value),
    ];
    _filterNode = FitGridPlusFilterGroup(
      groupOperation: FitGridPlusFilterGroupOperation.and,
      children: [existing, ...rowNodes],
    );
  }

  Map<String, FitGridColumnFilter> _currentRowFiltersForSync() {
    if (_fitController != null) {
      return _fitController!.filter.filters;
    }
    return {
      for (final e in _activeFilters.entries)
        e.key: FitGridColumnFilter(
          operator: _resolveFilterOperator(
            (e.value['operator'] as String?) ?? 'contains',
          ),
          value: e.value['value'],
          value2: e.value['value2'],
          values:
              (e.value['values'] as List?)?.map((v) => v.toString()).toSet() ??
              const <String>{},
        ),
    };
  }

  /// Applies a column filter.
  void setFilter(
    String field, {
    required String operator,
    required dynamic value,
    FitGridPlusFilterSource source = FitGridPlusFilterSource.programmatic,
  }) {
    final actualField = _resolveField(field) ?? field;
    final candidateExpr = <dynamic>[actualField, operator, value];
    if (!_canChangeFilter(filterValue, candidateExpr, source)) {
      return;
    }
    _activeFilters[actualField] = {'operator': operator, 'value': value};
    _applyActiveFilters();
    if (_filterSyncEnabled) {
      _mergeFilterRowIntoFilterNode(_currentRowFiltersForSync());
      _filterEnabled = true;
      _applyAllFilterPredicates();
      _onFilterValueChanged?.call(filterValue);
    }
    _emitFilterChanged(source);
    if (isRemotePaged) {
      reloadRemotePage(resetToFirstPage: true);
    }
    notifyListeners();
  }

  /// Applies multiple column filters at once joined by AND.
  void setFilters(
    List<Map<String, dynamic>> filters, {
    bool replace = false,
    FitGridPlusFilterSource source = FitGridPlusFilterSource.programmatic,
  }) {
    if (!_canChangeFilter(filterValue, null, source)) {
      return;
    }
    if (replace) {
      _activeFilters.clear();
    }
    for (final f in filters) {
      final field = (f['column'] ?? f['field']) as String?;
      if (field == null) continue;
      final actualField = _resolveField(field) ?? field;
      final op = (f['operator'] as String?) ?? 'contains';
      final val = f['value'];
      _activeFilters[actualField] = {'operator': op, 'value': val};
    }
    _applyActiveFilters();
    if (_filterSyncEnabled) {
      _mergeFilterRowIntoFilterNode(_currentRowFiltersForSync());
      if (_activeFilters.isNotEmpty) {
        _filterEnabled = true;
      }
      _applyAllFilterPredicates();
      _onFilterValueChanged?.call(filterValue);
    }
    _emitFilterChanged(source);
    if (isRemotePaged) {
      reloadRemotePage(resetToFirstPage: true);
    }
    notifyListeners();
  }

  /// Removes filter from a specific column.
  void removeFilter(
    String field, {
    FitGridPlusFilterSource source = FitGridPlusFilterSource.programmatic,
  }) {
    if (!_canChangeFilter(filterValue, null, source)) {
      return;
    }
    final actualField = _resolveField(field) ?? field;
    _activeFilters.remove(field);
    _activeFilters.remove(actualField);
    _isApplyingFilters = true;
    try {
      _fitController?.filter.setFilter(actualField, null);
      if (actualField != field) {
        _fitController?.filter.setFilter(field, null);
      }
    } finally {
      _isApplyingFilters = false;
    }
    if (_filterSyncEnabled) {
      _mergeFilterRowIntoFilterNode(_currentRowFiltersForSync());
      _applyAllFilterPredicates();
      _onFilterValueChanged?.call(filterValue);
    }
    _emitFilterChanged(source);
    if (isRemotePaged) {
      reloadRemotePage(resetToFirstPage: true);
    }
    notifyListeners();
  }

  /// Clears all UI column filters and Filter Builder expression, preserving
  /// any programmatic [dataSourceFilter].
  void clearAllFilters({
    FitGridPlusFilterSource source = FitGridPlusFilterSource.programmatic,
  }) {
    if (!_canChangeFilter(filterValue, null, source)) {
      return;
    }
    _activeFilters.clear();
    _filterNode = null;
    _isApplyingFilters = true;
    try {
      _fitController?.filter.clearColumnFilters();
    } finally {
      _isApplyingFilters = false;
    }
    _applyAllFilterPredicates();
    _onFilterValueChanged?.call(null);
    _emitFilterChanged(source);
    if (isRemotePaged) {
      reloadRemotePage(resetToFirstPage: true);
    }
    notifyListeners();
  }

  /// Performs an in-built mathematical calculation over grid rows.
  Map<String, dynamic> calculate({
    required String field,
    required String operation,
    bool filteredOnly = true,
    String? groupBy,
  }) {
    if (_fitController == null && _dataSource == null) {
      return {'error': 'Grid is not initialized'};
    }

    final actualField = _resolveField(field) ?? field;
    final String columnTitle =
        _columns.where((c) => c.field == actualField).firstOrNull?.title ??
        actualField;

    final targetColumn = _columns
        .where((c) => c.field == actualField)
        .firstOrNull;

    List<Map<String, dynamic>> rows = [];
    if (_fitController != null) {
      rows = filteredOnly
          ? _fitController!.data.view
          : _fitController!.data.rows;
    } else if (_dataSource is LocalFitGridPlusDataSource) {
      rows = (_dataSource as LocalFitGridPlusDataSource).data;
    }

    if (groupBy != null && groupBy.isNotEmpty) {
      final actualGroupField = _resolveField(groupBy) ?? groupBy;
      final String groupTitle =
          _columns
              .where((c) => c.field == actualGroupField)
              .firstOrNull
              ?.title ??
          actualGroupField;

      final groups = <dynamic, List<num>>{};
      for (final row in rows) {
        final gVal = row[actualGroupField]?.toString() ?? 'Unknown';
        final val = row[actualField];
        if (val is num) {
          groups.putIfAbsent(gVal, () => []).add(val);
        } else if (val != null) {
          final parsed = num.tryParse(
            val.toString().replaceAll(RegExp(r'[^0-9.-]'), ''),
          );
          if (parsed != null) {
            groups.putIfAbsent(gVal, () => []).add(parsed);
          }
        }
      }

      final results = <String, dynamic>{};
      for (final entry in groups.entries) {
        results[entry.key.toString()] = _computeStats(
          entry.value,
          operation,
          targetColumn,
        );
      }

      return {
        'field': actualField,
        'columnTitle': columnTitle,
        'operation': operation,
        'groupedBy': groupTitle,
        'filteredOnly': filteredOnly,
        'results': results,
        'groups': results,
      };
    }

    final numbers = <num>[];
    for (final row in rows) {
      final val = row[actualField];
      if (val is num) {
        numbers.add(val);
      } else if (val != null) {
        final parsed = num.tryParse(
          val.toString().replaceAll(RegExp(r'[^0-9.-]'), ''),
        );
        if (parsed != null) numbers.add(parsed);
      }
    }

    final stats = _computeStats(numbers, operation, targetColumn);
    return {
      'field': actualField,
      'columnTitle': columnTitle,
      'operation': operation,
      'filteredOnly': filteredOnly,
      'rowCount': numbers.length,
      ...stats,
    };
  }

  Map<String, dynamic> _computeStats(
    List<num> numbers,
    String operation,
    FitGridPlusColumn? column,
  ) {
    if (numbers.isEmpty) {
      return {'result': 0.0, 'formatted': '0', 'count': 0};
    }

    final op = operation.toLowerCase();
    num result;
    if (op.contains('avg') || op.contains('mean') || op.contains('average')) {
      final sum = numbers.reduce((a, b) => a + b);
      result = sum / numbers.length;
    } else if (op.contains('sum') || op.contains('total')) {
      result = numbers.reduce((a, b) => a + b);
    } else if (op.contains('min')) {
      result = numbers.reduce(math.min);
    } else if (op.contains('max')) {
      result = numbers.reduce(math.max);
    } else if (op.contains('count')) {
      result = numbers.length;
    } else if (op.contains('median')) {
      final sorted = List<num>.from(numbers)..sort();
      final middle = sorted.length ~/ 2;
      result = sorted.length.isOdd
          ? sorted[middle]
          : (sorted[middle - 1] + sorted[middle]) / 2;
    } else {
      final sum = numbers.reduce((a, b) => a + b);
      result = sum / numbers.length;
    }

    String formatted = result.toStringAsFixed(2);
    if (column != null && column.type == FitGridPlusColumnType.currency) {
      formatted = '\$${result.toStringAsFixed(2)}';
    }

    return {
      'result': double.parse(result.toStringAsFixed(2)),
      'formatted': formatted,
      'count': numbers.length,
    };
  }

  // ===========================================================================
  // Pivot Table Support
  // ===========================================================================

  FitGridPlusPivotConfig? _pivotConfig;
  List<Map<String, dynamic>>? _prePivotRows;
  List<FitGridPlusColumn>? _prePivotColumns;
  List<String>? _prePivotGrouping;
  FitGridPlusPivotChartData? _pivotChartData;
  List<FitGridColumnGroup> _pivotColumnGroups = const [];

  /// Whether grid is currently displaying in aggregated Pivot Mode.
  bool get isPivotActive => _pivotConfig != null;

  /// Active pivot configuration.
  FitGridPlusPivotConfig? get pivotConfig => _pivotConfig;

  /// Active banded column groups generated for pivot mode.
  List<FitGridColumnGroup> get pivotColumnGroups =>
      List.unmodifiable(_pivotColumnGroups);

  /// Computed chart series data derived from active pivot.
  FitGridPlusPivotChartData? get pivotChartData => _pivotChartData;

  /// Original column definitions before pivot mode was activated.
  List<FitGridPlusColumn> get originalColumns => _prePivotColumns ?? _columns;

  /// Alias for [setPivot].
  void applyPivot(FitGridPlusPivotConfig config) => setPivot(config);

  /// Transforms the grid on-the-fly into an aggregated Pivot Table.
  void setPivot(FitGridPlusPivotConfig config) {
    if (config.rowFieldIds.isEmpty && config.columnFieldIds.isEmpty) {
      throw ArgumentError(
        'Pivot requires at least one row field or column field.',
      );
    }
    if (config.values.isEmpty) {
      throw ArgumentError('Pivot requires at least one value field.');
    }

    final sourceRows =
        _prePivotRows ??
        List<Map<String, dynamic>>.from(
          _fitController?.data.rows ??
              (_dataSource is LocalFitGridPlusDataSource
                  ? (_dataSource as LocalFitGridPlusDataSource).data
                  : const <Map<String, dynamic>>[]),
        );
    if (sourceRows.isEmpty) return;

    _prePivotRows ??= sourceRows;
    _prePivotColumns ??= List<FitGridPlusColumn>.from(_columns);
    _prePivotGrouping ??= List<String>.from(_activeGrouping);

    final pivotResult = FitGridPlusPivotEngine.execute(
      rows: sourceRows,
      columns: _prePivotColumns!,
      config: config,
    );

    _pivotColumnGroups = pivotResult.columnGroups;
    _pivotChartData = pivotResult.chartData;
    _pivotConfig = config;
    _columns = pivotResult.columns;

    if (_fitController != null) {
      _fitController!.columns.columns = pivotResult.columns
          .map((c) => c.toFitGridColumn())
          .toList();
      _fitController!.data.rows = pivotResult.rows;

      if (config.groupByRows && config.rowFieldIds.length > 1) {
        final groupFields = config.rowFieldIds
            .take(config.rowFieldIds.length - 1)
            .toList();
        setGrouping(groupFields);
      } else {
        setGrouping([]);
      }
    }

    notifyListeners();
  }

  /// Restores the grid to the original standard editable table.
  void clearPivot() {
    if (!isPivotActive) return;

    final origRows = _prePivotRows;
    final origCols = _prePivotColumns;
    final origGrouping = _prePivotGrouping;

    _pivotConfig = null;
    _pivotColumnGroups = const [];
    _pivotChartData = null;
    _prePivotRows = null;
    _prePivotColumns = null;
    _prePivotGrouping = null;

    if (origCols != null) {
      _columns = origCols;
    }

    if (_fitController != null) {
      if (origCols != null) {
        _fitController!.columns.columns = origCols
            .map((c) => c.toFitGridColumn())
            .toList();
      }
      if (origRows != null) {
        _fitController!.data.rows = origRows;
      }
      if (origGrouping != null && origGrouping.isNotEmpty) {
        setGrouping(origGrouping);
      } else {
        clearGrouping();
      }
    }

    notifyListeners();
  }

  /// Toggles visibility of side-by-side pivot chart.
  void togglePivotChart([bool? show]) {
    if (_pivotConfig == null) return;
    _pivotConfig = _pivotConfig!.copyWith(
      showChart: show ?? !_pivotConfig!.showChart,
    );
    notifyListeners();
  }

  /// Updates active pivot chart visualization type.
  void setPivotChartType(FitGridPlusPivotChartType type) {
    if (_pivotConfig == null) return;
    _pivotConfig = _pivotConfig!.copyWith(chartType: type);
    notifyListeners();
  }

  /// Applies global text search across all columns.
  void search(String query, {bool notify = true}) {
    final prev = _searchQuery;
    final changed = prev != query;
    _searchQuery = query;
    _fitController?.filter.query = query.trim();
    if (changed) {
      _events.onSearchChanged?.call(
        FitGridPlusSearchChangedEvent(
          query: query,
          previousQuery: prev,
          visibleRowCount: viewRows.length,
        ),
      );
    }
    if (isRemotePaged && changed) {
      reloadRemotePage(resetToFirstPage: true, debounced: notify);
    }
    if (notify) {
      notifyListeners();
    }
  }

  /// Alias for [search].
  void setSearchQuery(String query) => search(query);

  /// Clears global search.
  void clearSearch() {
    search('');
  }

  /// Applies column sorting.
  void sort(
    String field, {
    bool descending = false,
    bool append = false,
    bool notify = true,
  }) {
    final actual = _resolveField(field) ?? field;
    final dir = descending
        ? FitGridSortDirection.descending
        : FitGridSortDirection.ascending;

    if (_fitController != null) {
      if (!append) {
        _fitController!.setSort([FitGridSortKey(actual, dir)]);
      } else {
        final existing = _fitController!.data.sortKeys
            .where((k) => k.columnId != actual)
            .toList();
        existing.add(FitGridSortKey(actual, dir));
        _fitController!.setSort(existing);
      }
    }

    _activeSortColumn = field;
    _isSortDescending = descending;
    _emitSortingChanged();
    if (notify) {
      notifyListeners();
    }
  }

  /// Sets column sorting.
  void setSorting(
    String field, {
    bool descending = false,
    bool append = false,
  }) => sort(field, descending: descending, append: append);

  /// Applies multi-column sorting.
  void multiSort(List<Map<String, dynamic>> sortConfigs) {
    if (sortConfigs.isEmpty) return;

    final keys = <FitGridSortKey>[];
    for (final config in sortConfigs) {
      final field = (config['field'] ?? config['column']) as String?;
      if (field == null) continue;
      final actual = _resolveField(field) ?? field;
      final descending = (config['descending'] as bool?) ?? false;
      keys.add(
        FitGridSortKey(
          actual,
          descending
              ? FitGridSortDirection.descending
              : FitGridSortDirection.ascending,
        ),
      );
    }

    _fitController?.setSort(keys);

    if (sortConfigs.isNotEmpty) {
      _activeSortColumn =
          (sortConfigs.first['field'] ?? sortConfigs.first['column'])
              as String?;
      _isSortDescending = (sortConfigs.first['descending'] as bool?) ?? false;
    }
    _emitSortingChanged();
    notifyListeners();
  }

  /// Returns current sorted keys.
  List<FitGridSortKey> get sortedColumns => _fitController?.data.sortKeys ?? [];

  /// Clears column sorting.
  void clearSorting() {
    _fitController?.clearSort();
    _activeSortColumn = null;
    _isSortDescending = false;
    _emitSortingChanged();
    if (isRemotePaged) {
      _lastRemoteSortKeys = const [];
      reloadRemotePage(resetToFirstPage: true);
    }
    notifyListeners();
  }

  /// Sets visibility of a specific column.
  void setColumnVisibility(String field, bool visible) {
    final actual = _resolveField(field) ?? field;
    if (visible) {
      _hiddenFields.remove(actual);
    } else {
      _hiddenFields.add(actual);
    }
    _fitController?.columns.setVisible(actual, visible);
    _events.onColumnVisibilityChanged?.call(
      FitGridPlusColumnVisibilityChangedEvent(
        column: columnByField(actual),
        field: actual,
        visible: visible,
        hiddenFields: Set<String>.unmodifiable(_hiddenFields),
      ),
    );
    notifyListeners();
  }

  /// Shows ONLY the specified columns and hides all other columns.
  void showOnlyColumns(List<String> fields) {
    final targetFields = fields.map((f) => _resolveField(f) ?? f).toSet();
    final prevHidden = Set<String>.of(_hiddenFields);
    _hiddenFields.clear();
    _hiddenFields.addAll(
      _columns.map((c) => c.field).where((f) => !targetFields.contains(f)),
    );

    if (_fitController != null) {
      for (final col in _columns) {
        _fitController!.columns.setVisible(
          col.field,
          targetFields.contains(col.field),
        );
      }
    }
    for (final col in _columns) {
      final nowVisible = targetFields.contains(col.field);
      final wasVisible = !prevHidden.contains(col.field);
      if (nowVisible != wasVisible) {
        _events.onColumnVisibilityChanged?.call(
          FitGridPlusColumnVisibilityChangedEvent(
            column: col,
            field: col.field,
            visible: nowVisible,
            hiddenFields: Set<String>.unmodifiable(_hiddenFields),
          ),
        );
      }
    }
    notifyListeners();
  }

  /// Sets visibility for multiple columns at once.
  void setColumnsVisibility(Map<String, bool> visibilityMap) {
    for (final entry in visibilityMap.entries) {
      final actual = _resolveField(entry.key) ?? entry.key;
      final wasVisible = !_hiddenFields.contains(actual);
      if (entry.value) {
        _hiddenFields.remove(actual);
      } else {
        _hiddenFields.add(actual);
      }
      _fitController?.columns.setVisible(actual, entry.value);
      if (wasVisible != entry.value) {
        _events.onColumnVisibilityChanged?.call(
          FitGridPlusColumnVisibilityChangedEvent(
            column: columnByField(actual),
            field: actual,
            visible: entry.value,
            hiddenFields: Set<String>.unmodifiable(_hiddenFields),
          ),
        );
      }
    }
    notifyListeners();
  }

  /// Restores visibility of all columns.
  void showAllColumns() {
    final previouslyHidden = List<String>.of(_hiddenFields);
    _hiddenFields.clear();
    _fitController?.columns.showAll();
    for (final field in previouslyHidden) {
      _events.onColumnVisibilityChanged?.call(
        FitGridPlusColumnVisibilityChangedEvent(
          column: columnByField(field),
          field: field,
          visible: true,
          hiddenFields: const <String>{},
        ),
      );
    }
    notifyListeners();
  }

  /// Returns list of currently visible column fields.
  List<String> get visibleColumns {
    if (_fitController != null) {
      return _fitController!.columns.visible.map((c) => c.id).toList();
    }
    return _columns
        .map((c) => c.field)
        .where((f) => !_hiddenFields.contains(f))
        .toList();
  }

  /// Returns list of currently hidden column fields.
  List<String> get hiddenColumns {
    if (_fitController != null) {
      return _fitController!.columns.columns
          .where((c) => !c.visible)
          .map((c) => c.id)
          .toList();
    }
    return _hiddenFields.toList();
  }

  /// Sets explicit width in pixels for a column.
  void setColumnWidth(String field, double width) {
    final actual = _resolveField(field) ?? field;
    _fitController?.columns.setWidth(actual, width);
    notifyListeners();
  }

  /// Restores column to auto-fitting width policy.
  void autoSizeColumn(String field) {
    final actual = _resolveField(field) ?? field;
    _fitController?.columns.autoSize(actual);
    notifyListeners();
  }

  /// Restores all columns to declared width policies.
  void autoSizeAllColumns() {
    _fitController?.columns.autoSizeAll();
    notifyListeners();
  }

  /// Map of column fields to explicit width overrides.
  Map<String, double> get columnWidths =>
      _fitController?.columns.widthOverrides ?? const {};

  /// Whether a column currently has a width override.
  bool isColumnResized(String field) {
    final actual = _resolveField(field) ?? field;
    return _fitController?.columns.isResized(actual) ?? false;
  }

  /// Returns the active [FitGridFreeze] pinning state for [field].
  FitGridFreeze columnFreeze(String field) {
    final actual = _resolveField(field) ?? field;
    if (_columnFreezes.containsKey(actual)) {
      return _columnFreezes[actual]!;
    }
    final fc = _fitController;
    if (fc != null) {
      for (final col in fc.columns.columns) {
        if (col.id == actual) return col.freeze;
      }
    }
    return FitGridFreeze.none;
  }

  /// Updates the pinning state ([FitGridFreeze.none], `start`, or `end`) for [field].
  void setColumnFreeze(String field, FitGridFreeze freeze) {
    final actual = _resolveField(field) ?? field;
    _columnFreezes[actual] = freeze;
    _fitController?.columns.setFreeze(actual, freeze);
    notifyListeners();
  }

  /// Pins [field] to the start/left edge of the grid.
  void pinColumnLeft(String field) =>
      setColumnFreeze(field, FitGridFreeze.start);

  /// Pins [field] to the end/right edge of the grid.
  void pinColumnRight(String field) =>
      setColumnFreeze(field, FitGridFreeze.end);

  /// Removes any left/right pin from [field].
  void unpinColumn(String field) => setColumnFreeze(field, FitGridFreeze.none);

  /// Reorders a column from [oldIndex] to [newIndex].
  ///
  /// When [adjustForRemoval] is `true` (default, matching `ReorderableListView.onReorder`),
  /// decrements [newIndex] when moving downward. Set to `false` when using
  /// `ReorderableListView.onReorderItem`.
  void reorderColumn(
    int oldIndex,
    int newIndex, {
    bool adjustForRemoval = true,
  }) {
    if (oldIndex < 0 || oldIndex >= _columns.length) return;
    var targetIndex = newIndex;
    if (adjustForRemoval && oldIndex < targetIndex) targetIndex -= 1;
    targetIndex = targetIndex.clamp(0, _columns.length - 1);
    if (oldIndex == targetIndex) return;
    final mutable = List<FitGridPlusColumn>.from(_columns);
    final moved = mutable.removeAt(oldIndex);
    mutable.insert(targetIndex, moved);
    _columns = mutable;
    _syncEffectiveColumns();
    _events.onColumnMoved?.call(
      FitGridPlusColumnMovedEvent(
        column: moved,
        field: moved.field,
        fromIndex: oldIndex,
        toIndex: targetIndex,
      ),
    );
    notifyListeners();
  }

  /// Applies an explicit column ordering matching [orderedFields].
  void setColumnOrder(List<String> orderedFields) {
    if (_columns.isEmpty || orderedFields.isEmpty) return;
    final byField = {for (final c in _columns) c.field: c};
    final reordered = <FitGridPlusColumn>[];
    final seen = <String>{};
    for (final raw in orderedFields) {
      final resolved = _resolveField(raw) ?? raw;
      final col = byField[resolved];
      if (col != null && seen.add(col.field)) {
        reordered.add(col);
      }
    }
    for (final col in _columns) {
      if (seen.add(col.field)) {
        reordered.add(col);
      }
    }
    _columns = reordered;
    _syncEffectiveColumns();
    notifyListeners();
  }

  /// Resets column visibility, left/right pinning, and width overrides.
  void resetColumnLayout() {
    _columnFreezes.clear();
    _hiddenFields.clear();
    final fc = _fitController;
    if (fc != null) {
      fc.columns.showAll();
      for (final col in fc.columns.columns) {
        fc.columns.setFreeze(col.id, FitGridFreeze.none);
      }
      fc.columns.autoSizeAll();
    }
    _syncEffectiveColumns();
    notifyListeners();
  }

  /// Opens the interactive [FitGridPlusColumnChooserDialog] for visibility, reorder, and pinning.
  Future<void> showColumnChooserDialog(BuildContext context) {
    return FitGridPlusColumnChooserDialog.show(context, this);
  }

  /// Generates RFC-4180 compliant CSV text for visible columns.
  ///
  /// When [filteredOnly] is `true`, only currently filtered/visible view rows are exported.
  String exportCsv({
    bool filteredOnly = true,
    String delimiter = ',',
    bool includeHeaders = true,
  }) {
    final visibleFields = visibleColumns.toSet();
    final cols = _columns
        .where((c) => visibleFields.contains(c.field) || visibleFields.isEmpty)
        .toList();
    final sourceRows = filteredOnly
        ? (_fitController?.data.view ?? rows)
        : (_fitController?.data.rows ?? rows);

    String escapeCell(String raw) {
      if (raw.contains(delimiter) ||
          raw.contains('"') ||
          raw.contains('\n') ||
          raw.contains('\r')) {
        return '"${raw.replaceAll('"', '""')}"';
      }
      return raw;
    }

    final buffer = StringBuffer();
    if (includeHeaders && cols.isNotEmpty) {
      buffer.writeln(cols.map((c) => escapeCell(c.title)).join(delimiter));
    }
    for (final row in sourceRows) {
      buffer.writeln(
        cols
            .map((c) => escapeCell(row[c.field]?.toString() ?? ''))
            .join(delimiter),
      );
    }
    return buffer.toString();
  }

  /// Exports visible grid rows to a UTF-8 `.csv` file via the platform save dialog.
  Future<String?> exportCsvWithSaveDialog({
    String? fileName,
    bool filteredOnly = true,
    String delimiter = ',',
    bool includeHeaders = true,
  }) async {
    final rawName = (fileName != null && fileName.trim().isNotEmpty)
        ? fileName.trim()
        : 'grid_export_${DateTime.now().millisecondsSinceEpoch}';
    final sourceRows = filteredOnly
        ? (_fitController?.data.view ?? rows)
        : (_fitController?.data.rows ?? rows);
    final exportEvent = FitGridPlusExportEvent(
      format: FitGridPlusExportFormat.csv,
      fileName: rawName,
      selectedOnly: false,
      rowCount: sourceRows.length,
    );
    if (_events.onExporting != null) {
      await _events.onExporting!(exportEvent);
      if (exportEvent.cancel) return null;
    }
    try {
      final csvText = exportCsv(
        filteredOnly: filteredOnly,
        delimiter: delimiter,
        includeHeaders: includeHeaders,
      );
      final bytes = Uint8List.fromList(utf8.encode(csvText));
      final cleanName = exportEvent.fileName.replaceAll(
        RegExp(r'\.csv$', caseSensitive: false),
        '',
      );
      String? savedPath;
      try {
        savedPath = await FileSaver.instance.saveAs(
          name: cleanName,
          bytes: bytes,
          fileExtension: 'csv',
          mimeType: MimeType.csv,
          dialogTitle: 'Export Grid Data to CSV',
        );
      } catch (_) {
        savedPath = await FileSaver.instance.saveFile(
          name: cleanName,
          bytes: bytes,
          fileExtension: 'csv',
          mimeType: MimeType.csv,
        );
      }
      _events.onExported?.call(exportEvent);
      return savedPath;
    } catch (e, st) {
      _events.onDataErrorOccurred?.call(
        FitGridPlusDataErrorEvent(
          error: e,
          stackTrace: st,
          operation: FitGridPlusDataOperation.export,
        ),
      );
      rethrow;
    }
  }

  /// Toggles visibility of inline filter row.
  void toggleFilterRow() {
    _showColumnFilterRow = !_showColumnFilterRow;
    notifyListeners();
  }

  /// Alias for [toggleFilterRow].
  void toggleColumnFilterRow() => toggleFilterRow();

  /// Toggles visibility of top group panel.
  void toggleGroupPanel() {
    _showGroupPanel = !_showGroupPanel;
    notifyListeners();
  }

  /// Resets grid to default state.
  void reset() {
    clearGrouping();
    if (isRemotePaged) {
      _activeFilters.clear();
      _filterNode = null;
      _isApplyingFilters = true;
      try {
        _fitController?.filter.clear();
      } finally {
        _isApplyingFilters = false;
      }
      _applyAllFilterPredicates();
      _onFilterValueChanged?.call(null);
      _searchQuery = '';
      _fitController?.clearSort();
      _activeSortColumn = null;
      _isSortDescending = false;
      _lastRemoteSortKeys = const [];
      showAllColumns();
      reloadRemotePage(resetToFirstPage: true);
      notifyListeners();
      return;
    }
    clearAllFilters();
    clearSearch();
    clearSorting();
    showAllColumns();
  }

  /// Exports native [FitGridSavedState] snapshot directly.
  FitGridSavedState? saveLayoutState() => _fitController?.saveState();

  /// Restores native [FitGridSavedState] snapshot directly.
  void restoreLayoutState(FitGridSavedState state) {
    if (_fitController != null) {
      _fitController!.restoreState(state);
      _activeSortColumn = state.sort.isNotEmpty
          ? state.sort.first.columnId
          : null;
      _isSortDescending =
          state.sort.isNotEmpty &&
          state.sort.first.direction == FitGridSortDirection.descending;
      _searchQuery = state.query;
      _hiddenFields.clear();
      _hiddenFields.addAll(state.hiddenColumns);
      notifyListeners();
    }
  }

  /// Exports all current interactive grid settings to a Map.
  Map<String, dynamic> exportSettings() {
    final fitState =
        _fitController?.saveState().toJson() ?? <String, dynamic>{};

    return {
      ...fitState,
      'viewMode': _viewMode.name,
      'groupColumns': List<String>.from(activeGrouping),
      'showColumnFilterRow': _showColumnFilterRow,
      'showGroupPanel': _showGroupPanel,
      'showFilterPanel': _showFilterPanel,
      'filterEnabled': _filterEnabled,
      'filterSyncEnabled': _filterSyncEnabled,
      if (_filterNode != null) 'filterValue': _filterNode!.toExpression(),
      'visibleColumns': visibleColumns,
      'hiddenColumns': hiddenColumns,
      'columnOrder': _columns.map((c) => c.field).toList(),
      'columnFreezes': {
        for (final entry in _columnFreezes.entries) entry.key: entry.value.name,
      },
      'sorts':
          _fitController != null && _fitController!.data.sortKeys.isNotEmpty
          ? _fitController!.data.sortKeys
                .map(
                  (k) => {
                    'field': k.columnId,
                    'descending':
                        k.direction == FitGridSortDirection.descending,
                  },
                )
                .toList()
          : (_activeSortColumn != null
                ? [
                    {
                      'field': _activeSortColumn,
                      'descending': _isSortDescending,
                    },
                  ]
                : <Map<String, dynamic>>[]),
      'filters': Map<String, dynamic>.from(activeFilters),
      'conditionalFormats': _conditionalFormats.map((f) => f.toJson()).toList(),
      'timestamp': DateTime.now().toIso8601String(),
    };
  }

  /// Exports all current settings serialized as JSON string.
  String exportSettingsJson({bool pretty = true}) {
    final encoder = pretty
        ? const JsonEncoder.withIndent('  ')
        : const JsonEncoder();
    return encoder.convert(exportSettings());
  }

  /// Restores grid state from a saved settings Map.
  void restoreSettings(Map<String, dynamic> settings) {
    if (_fitController != null) {
      try {
        final fitState = FitGridSavedState.fromJson(settings);
        _fitController!.restoreState(fitState);

        if (fitState.sort.isNotEmpty) {
          _activeSortColumn = fitState.sort.first.columnId;
          _isSortDescending =
              fitState.sort.first.direction == FitGridSortDirection.descending;
        } else if (!settings.containsKey('sorts')) {
          _activeSortColumn = null;
          _isSortDescending = false;
        }

        if (fitState.query.isNotEmpty) {
          _searchQuery = fitState.query;
        }

        if (fitState.hiddenColumns.isNotEmpty) {
          _hiddenFields.clear();
          _hiddenFields.addAll(fitState.hiddenColumns);
        }
      } catch (e) {
        debugPrint('Error restoring FitGridSavedState: $e');
      }
    }

    if (settings['columnOrder'] is List) {
      final order = (settings['columnOrder'] as List)
          .map((e) => e.toString())
          .toList();
      if (order.isNotEmpty) {
        setColumnOrder(order);
      }
    }
    if (settings['columnFreezes'] is Map) {
      _columnFreezes.clear();
      final freezesMap = settings['columnFreezes'] as Map;
      for (final entry in freezesMap.entries) {
        final name = entry.value?.toString() ?? 'none';
        final freeze = FitGridFreeze.values.firstWhere(
          (f) => f.name == name,
          orElse: () => FitGridFreeze.none,
        );
        final actual =
            _resolveField(entry.key.toString()) ?? entry.key.toString();
        _columnFreezes[actual] = freeze;
        _fitController?.columns.setFreeze(actual, freeze);
      }
    }

    if (!settings.containsKey('columnOrder')) {
      if (settings.containsKey('visibleColumns')) {
        final list = (settings['visibleColumns'] as List?)
            ?.map((e) => e.toString())
            .toList();
        if (list != null && list.isNotEmpty) {
          showOnlyColumns(list);
        }
      } else if (settings.containsKey('hiddenColumns')) {
        final hidden =
            (settings['hiddenColumns'] as List?)
                ?.map((e) => e.toString())
                .toSet() ??
            {};
        final map = <String, bool>{};
        for (final col in _columns) {
          map[col.field] = !hidden.contains(col.field);
        }
        setColumnsVisibility(map);
      }
    }

    if (settings.containsKey('filters')) {
      final filters = settings['filters'] as Map<String, dynamic>? ?? {};
      clearAllFilters();
      for (final entry in filters.entries) {
        final valMap = entry.value as Map<String, dynamic>?;
        if (valMap != null) {
          final op =
              (valMap['operator'] ?? valMap['op'])?.toString() ?? 'contains';
          final val = valMap['value'];
          setFilter(entry.key, operator: op, value: val);
        }
      }
    }

    if (settings.containsKey('sorts')) {
      final sorts =
          (settings['sorts'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      if (sorts.isNotEmpty) {
        multiSort(sorts);
      } else {
        clearSorting();
      }
    } else if (settings.containsKey('sort')) {
      final sorts =
          (settings['sort'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      if (sorts.isNotEmpty) {
        multiSort(
          sorts
              .map(
                (s) => {
                  'field': s['column'],
                  'descending': s['dir'] == 'descending',
                },
              )
              .toList(),
        );
      }
    }

    if (settings.containsKey('groupColumns')) {
      final groups =
          (settings['groupColumns'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          [];
      if (groups.isNotEmpty || _activeGrouping.isNotEmpty) {
        setGrouping(groups);
      }
    }

    if (settings.containsKey('viewMode')) {
      final modeStr = settings['viewMode']?.toString();
      _viewMode = FitGridPlusViewMode.values.firstWhere(
        (m) => m.name == modeStr,
        orElse: () => FitGridPlusViewMode.grid,
      );
    }
    if (settings.containsKey('showColumnFilterRow')) {
      _showColumnFilterRow = settings['showColumnFilterRow'] == true;
    }
    if (settings.containsKey('showGroupPanel')) {
      _showGroupPanel = settings['showGroupPanel'] == true;
    }
    if (settings.containsKey('showFilterPanel')) {
      _showFilterPanel = settings['showFilterPanel'] == true;
    }
    if (settings.containsKey('filterSyncEnabled')) {
      _filterSyncEnabled = settings['filterSyncEnabled'] != false;
    }
    if (settings.containsKey('filterValue')) {
      setFilterValue(
        settings['filterValue'],
        notify: false,
        enableFilter: settings['filterEnabled'] != false,
      );
    }
    if (settings.containsKey('filterEnabled')) {
      setFilterEnabled(settings['filterEnabled'] == true, notify: false);
    }

    if (settings['conditionalFormats'] is List) {
      _conditionalFormats.clear();
      for (final item in settings['conditionalFormats'] as List) {
        if (item is Map<String, dynamic>) {
          _conditionalFormats.add(FitGridPlusConditionalFormat.fromJson(item));
        }
      }
      _syncEffectiveColumns();
    }

    notifyListeners();
  }

  /// Restores grid state from a JSON string.
  void restoreSettingsJson(String jsonStr) {
    try {
      final decoded = jsonDecode(jsonStr);
      if (decoded is Map<String, dynamic>) {
        restoreSettings(decoded);
      }
    } catch (e) {
      debugPrint('Error restoring grid settings from JSON: $e');
    }
  }

  /// Exports current grid data to Excel (.xlsx) using FitGrid's native XLSX encoder.
  Future<String?> export({
    String? fileName,
    bool includeHeaders = true,
    bool selectedOnly = false,
  }) => exportTableWithSaveDialog(
    fileName: fileName,
    includeHeaders: includeHeaders,
    selectedOnly: selectedOnly,
  );

  /// Exports current grid data to Excel (.xlsx) with platform Save As dialog.
  Future<String?> exportTableWithSaveDialog({
    String? fileName,
    bool includeHeaders = true,
    bool selectedOnly = false,
  }) async {
    final fc = _fitController;
    if (fc == null) throw Exception('Grid is not attached yet');

    final exportData = fc.export(
      includeHeaders: includeHeaders,
      selectedOnly: selectedOnly,
    );

    final rawName = (fileName != null && fileName.trim().isNotEmpty)
        ? fileName.trim()
        : 'grid_export_${DateTime.now().millisecondsSinceEpoch}';
    final exportEvent = FitGridPlusExportEvent(
      format: FitGridPlusExportFormat.xlsx,
      fileName: rawName,
      selectedOnly: selectedOnly,
      rowCount: exportData.rows.length,
    );
    if (_events.onExporting != null) {
      await _events.onExporting!(exportEvent);
      if (exportEvent.cancel) return null;
    }

    try {
      final bytes = fitGridToXlsx(exportData);
      final cleanName = exportEvent.fileName.replaceAll(
        RegExp(r'\.xlsx$', caseSensitive: false),
        '',
      );

      String? savedPath;
      try {
        savedPath = await FileSaver.instance.saveAs(
          name: cleanName,
          bytes: bytes,
          fileExtension: 'xlsx',
          mimeType: MimeType.microsoftExcel,
          dialogTitle: 'Export Grid Data to Excel',
        );
      } on UnsupportedError catch (e) {
        debugPrint(
          'saveAs unsupported on platform ($e), falling back to saveFile',
        );
        savedPath = await FileSaver.instance.saveFile(
          name: cleanName,
          bytes: bytes,
          fileExtension: 'xlsx',
          mimeType: MimeType.microsoftExcel,
        );
      } catch (e) {
        debugPrint('saveAs error ($e), falling back to saveFile');
        savedPath = await FileSaver.instance.saveFile(
          name: cleanName,
          bytes: bytes,
          fileExtension: 'xlsx',
          mimeType: MimeType.microsoftExcel,
        );
      }
      _events.onExported?.call(exportEvent);
      return savedPath;
    } catch (e, st) {
      _events.onDataErrorOccurred?.call(
        FitGridPlusDataErrorEvent(
          error: e,
          stackTrace: st,
          operation: FitGridPlusDataOperation.export,
        ),
      );
      rethrow;
    }
  }

  /// Exports current grid data to CSV, TSV, XLSX, or JSON.
  Future<String> exportGrid({
    String format = 'xlsx',
    List<String>? columns,
    bool includeHeaders = true,
    bool ignoreFixedRows = false,
    String separator = ',',
    bool useSaveAs = true,
    String? fileName,
    bool selectedOnly = false,
  }) async {
    final fc = _fitController;
    if (fc == null) throw Exception('Grid is not attached yet');

    final rawName = (fileName != null && fileName.trim().isNotEmpty)
        ? fileName.trim()
        : 'grid_export_${DateTime.now().millisecondsSinceEpoch}';
    final fmt = format.toLowerCase().trim();
    final exportFormat = switch (fmt) {
      'csv' => FitGridPlusExportFormat.csv,
      'tsv' => FitGridPlusExportFormat.tsv,
      'json' => FitGridPlusExportFormat.json,
      _ => FitGridPlusExportFormat.xlsx,
    };

    final exportData = fc.export(
      includeHeaders: includeHeaders,
      selectedOnly: selectedOnly,
    );

    final exportEvent = FitGridPlusExportEvent(
      format: exportFormat,
      fileName: rawName,
      selectedOnly: selectedOnly,
      rowCount: exportData.rows.length,
    );
    if (_events.onExporting != null) {
      await _events.onExporting!(exportEvent);
      if (exportEvent.cancel) return '';
    }

    try {
      Uint8List bytes;
      String extension;
      MimeType mimeType;

      if (fmt == 'xlsx') {
        bytes = fitGridToXlsx(exportData);
        extension = 'xlsx';
        mimeType = MimeType.microsoftExcel;
      } else if (fmt == 'csv') {
        final content = fitGridToCsv(exportData);
        bytes = Uint8List.fromList(utf8.encode(content));
        extension = 'csv';
        mimeType = MimeType.csv;
      } else if (fmt == 'tsv') {
        final content = fitGridToTsv(exportData);
        bytes = Uint8List.fromList(utf8.encode(content));
        extension = 'tsv';
        mimeType = MimeType.text;
      } else if (fmt == 'json') {
        final rows = fc.data.view;
        final jsonStr = const JsonEncoder.withIndent('  ').convert(rows);
        bytes = Uint8List.fromList(utf8.encode(jsonStr));
        extension = 'json';
        mimeType = MimeType.json;
      } else {
        throw Exception('Unsupported export format: $format');
      }

      final cleanName = exportEvent.fileName.replaceAll(
        RegExp('\\.$extension\$', caseSensitive: false),
        '',
      );

      String savedPath = '';
      if (useSaveAs) {
        try {
          final path = await FileSaver.instance.saveAs(
            name: cleanName,
            bytes: bytes,
            fileExtension: extension,
            mimeType: mimeType,
            dialogTitle: 'Export Grid Data',
          );
          if (path != null && path.isNotEmpty) {
            savedPath = path;
          }
        } catch (e) {
          debugPrint('FileSaver.saveAs failed ($e), falling back to saveFile');
        }
      }

      if (savedPath.isEmpty) {
        savedPath = await FileSaver.instance.saveFile(
          name: cleanName,
          bytes: bytes,
          fileExtension: extension,
          mimeType: mimeType,
        );
      }
      _events.onExported?.call(exportEvent);
      return savedPath;
    } catch (e, st) {
      _events.onDataErrorOccurred?.call(
        FitGridPlusDataErrorEvent(
          error: e,
          stackTrace: st,
          operation: FitGridPlusDataOperation.export,
        ),
      );
      rethrow;
    }
  }
}
