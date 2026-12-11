import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/fitgrid_table.dart';
import 'fitgrid_plus_column.dart';
import 'fitgrid_plus_editing_options.dart';

/// Semantic row type for click and interaction events.
enum FitGridPlusRowType {
  data,
  group,
  detail,
}

/// Origin of a filter change on [FitGridPlus].
enum FitGridPlusFilterSource {
  filterRow,
  filterBuilder,
  filterPanel,
  programmatic,
}

/// Type of row mutation in save lifecycle events.
enum FitGridPlusEditChangeType {
  insert,
  update,
  remove,
}

/// Target area of a context menu invocation.
enum FitGridPlusContextMenuTargetType {
  content,
  header,
  footer,
}

/// Operation that produced a data or persistence error.
enum FitGridPlusDataOperation {
  load,
  insert,
  update,
  remove,
  export,
}

/// File format for data export events.
enum FitGridPlusExportFormat {
  xlsx,
  csv,
  tsv,
  json,
}

// -----------------------------------------------------------------------------
// Interaction, Focus, Selection & Context Menu Event Payloads
// -----------------------------------------------------------------------------

/// Event arguments for cell click, double-click, and long-press events.
class FitGridPlusCellClickEvent {
  final Map<String, dynamic> row;
  final int rowIndex;
  final FitGridPlusColumn? column;
  final String field;
  final dynamic value;
  final FitGridPlusRowType rowType;

  /// Set to `true` to indicate the event was handled and suppress downstream
  /// row click or default edit triggers.
  bool handled;

  FitGridPlusCellClickEvent({
    required this.row,
    required this.rowIndex,
    this.column,
    required this.field,
    this.value,
    this.rowType = FitGridPlusRowType.data,
    this.handled = false,
  });
}

/// Event arguments for row click, double-click, and long-press events.
class FitGridPlusRowClickEvent {
  final Map<String, dynamic> row;
  final int rowIndex;
  final FitGridPlusRowType rowType;

  /// Set to `true` to indicate the event was handled and suppress default
  /// row double-tap edit behavior.
  bool handled;

  FitGridPlusRowClickEvent({
    required this.row,
    required this.rowIndex,
    this.rowType = FitGridPlusRowType.data,
    this.handled = false,
  });
}

/// Event arguments when a column header is clicked.
class FitGridPlusHeaderClickEvent {
  final FitGridPlusColumn? column;
  final String field;
  final int columnIndex;

  const FitGridPlusHeaderClickEvent({
    this.column,
    required this.field,
    required this.columnIndex,
  });
}

/// Event arguments when row selection changes.
class FitGridPlusSelectionChangedEvent {
  final Set<int> selectedRowIndices;
  final List<Map<String, dynamic>> selectedRows;
  final Set<int> currentSelectedRowIndices;
  final Set<int> currentDeselectedRowIndices;
  final List<Map<String, dynamic>> currentSelectedRows;
  final List<Map<String, dynamic>> currentDeselectedRows;

  const FitGridPlusSelectionChangedEvent({
    required this.selectedRowIndices,
    required this.selectedRows,
    required this.currentSelectedRowIndices,
    required this.currentDeselectedRowIndices,
    required this.currentSelectedRows,
    required this.currentDeselectedRows,
  });
}

/// Cancelable event arguments before grid cell focus moves.
class FitGridPlusFocusedCellChangingEvent {
  final int? prevRowIndex;
  final String? prevField;
  final int? newRowIndex;
  final String? newField;
  final FitGridPlusColumn? newColumn;
  final Map<String, dynamic>? row;

  /// Set to `true` to cancel moving focus to the new cell.
  bool cancel;

  FitGridPlusFocusedCellChangingEvent({
    this.prevRowIndex,
    this.prevField,
    this.newRowIndex,
    this.newField,
    this.newColumn,
    this.row,
    this.cancel = false,
  });
}

/// Event arguments after grid cell focus has moved.
class FitGridPlusFocusedCellChangedEvent {
  final int? rowIndex;
  final String? field;
  final FitGridPlusColumn? column;
  final Map<String, dynamic>? row;
  final dynamic value;

  const FitGridPlusFocusedCellChangedEvent({
    this.rowIndex,
    this.field,
    this.column,
    this.row,
    this.value,
  });
}

/// Cancelable event arguments before grid focused row changes.
class FitGridPlusFocusedRowChangingEvent {
  final int? prevRowIndex;
  final int? newRowIndex;
  final Map<String, dynamic>? row;

  /// Set to `true` to cancel moving focus to the new row.
  bool cancel;

  FitGridPlusFocusedRowChangingEvent({
    this.prevRowIndex,
    this.newRowIndex,
    this.row,
    this.cancel = false,
  });
}

/// Event arguments after grid focused row has changed.
class FitGridPlusFocusedRowChangedEvent {
  final int? rowIndex;
  final Map<String, dynamic>? row;

  const FitGridPlusFocusedRowChangedEvent({
    this.rowIndex,
    this.row,
  });
}

/// Cancelable event arguments fired before displaying a context menu.
class FitGridPlusContextMenuPreparingEvent {
  final Map<String, dynamic>? row;
  final int? rowIndex;
  final FitGridPlusColumn? column;
  final String? field;
  final FitGridPlusContextMenuTargetType target;

  /// Mutable list of menu entries to display.
  final List<PopupMenuEntry<void>> items;

  /// Set to `true` to suppress opening the context menu.
  bool cancel;

  FitGridPlusContextMenuPreparingEvent({
    this.row,
    this.rowIndex,
    this.column,
    this.field,
    this.target = FitGridPlusContextMenuTargetType.content,
    required this.items,
    this.cancel = false,
  });
}

// -----------------------------------------------------------------------------
// Column, Layout, Sorting, Grouping, Paging & Row Expansion Event Payloads
// -----------------------------------------------------------------------------

/// Event arguments when a column is resized.
class FitGridPlusColumnResizedEvent {
  final FitGridPlusColumn? column;
  final String field;
  final double? width;

  const FitGridPlusColumnResizedEvent({
    this.column,
    required this.field,
    this.width,
  });
}

/// Event arguments when a column is reordered.
class FitGridPlusColumnMovedEvent {
  final FitGridPlusColumn? column;
  final String field;
  final int fromIndex;
  final int toIndex;

  const FitGridPlusColumnMovedEvent({
    this.column,
    required this.field,
    required this.fromIndex,
    required this.toIndex,
  });
}

/// Event arguments when column visibility changes.
class FitGridPlusColumnVisibilityChangedEvent {
  final FitGridPlusColumn? column;
  final String field;
  final bool visible;
  final Set<String> hiddenFields;

  const FitGridPlusColumnVisibilityChangedEvent({
    this.column,
    required this.field,
    required this.visible,
    required this.hiddenFields,
  });
}

/// Event arguments when sorting changes.
class FitGridPlusSortingChangedEvent {
  final List<FitGridSortKey> sortKeys;
  final String? primaryField;
  final bool descending;

  const FitGridPlusSortingChangedEvent({
    required this.sortKeys,
    this.primaryField,
    this.descending = false,
  });
}

/// Event arguments when row grouping changes.
class FitGridPlusGroupingChangedEvent {
  final List<String> groupFields;

  const FitGridPlusGroupingChangedEvent({
    required this.groupFields,
  });
}

/// Event arguments when active page or page size changes.
class FitGridPlusPageChangedEvent {
  /// 1-based page number.
  final int page;

  /// 0-based page index.
  final int pageIndex;

  final int pageSize;
  final int totalRows;

  const FitGridPlusPageChangedEvent({
    required this.page,
    required this.pageIndex,
    required this.pageSize,
    required this.totalRows,
  });
}

/// Event arguments for expanding or collapsing detail/group rows.
class FitGridPlusRowExpansionEvent {
  final Object rowKey;
  final Map<String, dynamic>? row;
  final int? rowIndex;
  final bool isGroup;

  /// Set to `true` inside `onRowExpanding` / `onRowCollapsing` to cancel.
  bool cancel;

  FitGridPlusRowExpansionEvent({
    required this.rowKey,
    this.row,
    this.rowIndex,
    this.isGroup = false,
    this.cancel = false,
  });
}

/// Event arguments when a row is reordered via drag handle or keyboard.
class FitGridPlusRowReorderedEvent {
  final int fromIndex;
  final int toIndex;
  final Map<String, dynamic>? row;

  const FitGridPlusRowReorderedEvent({
    required this.fromIndex,
    required this.toIndex,
    this.row,
  });
}

// -----------------------------------------------------------------------------
// Filter & Search Event Payloads
// -----------------------------------------------------------------------------

/// Cancelable event arguments before a filter change is applied.
class FitGridPlusFilterChangingEvent {
  final List<dynamic>? previousFilter;
  final List<dynamic>? newFilter;
  final FitGridPlusFilterSource source;

  /// Set to `true` to prevent applying the new filter.
  bool cancel;

  FitGridPlusFilterChangingEvent({
    this.previousFilter,
    this.newFilter,
    required this.source,
    this.cancel = false,
  });
}

/// Event arguments after a filter change has been applied.
class FitGridPlusFilterChangedEvent {
  final List<dynamic>? filterValue;
  final List<dynamic>? combinedFilter;
  final Map<String, Map<String, dynamic>> columnFilters;
  final bool filterEnabled;
  final FitGridPlusFilterSource source;
  final int visibleRowCount;

  const FitGridPlusFilterChangedEvent({
    this.filterValue,
    this.combinedFilter,
    required this.columnFilters,
    required this.filterEnabled,
    required this.source,
    required this.visibleRowCount,
  });
}

/// Event arguments when filter enforcement is enabled or paused.
class FitGridPlusFilterEnabledChangedEvent {
  final bool enabled;
  final List<dynamic>? filterValue;

  const FitGridPlusFilterEnabledChangedEvent({
    required this.enabled,
    this.filterValue,
  });
}

/// Event arguments when the global search query changes.
class FitGridPlusSearchChangedEvent {
  final String query;
  final String previousQuery;
  final int visibleRowCount;

  const FitGridPlusSearchChangedEvent({
    required this.query,
    required this.previousQuery,
    required this.visibleRowCount,
  });
}

// -----------------------------------------------------------------------------
// Editing & Validation Lifecycle Event Payloads
// -----------------------------------------------------------------------------

/// Event arguments to populate default field values when starting a new row.
class FitGridPlusInitNewRowEvent {
  /// Mutable map pre-populated into the new row's draft values.
  final Map<String, dynamic> data;

  const FitGridPlusInitNewRowEvent({
    required this.data,
  });
}

/// Cancelable event arguments before entering edit mode on a row or cell.
class FitGridPlusEditingStartEvent {
  final Map<String, dynamic> row;
  final int rowIndex;
  final FitGridPlusColumn? column;
  final String? field;
  final FitGridPlusEditMode mode;

  /// Set to `true` to keep the row/cell read-only and prevent editing.
  bool cancel;

  FitGridPlusEditingStartEvent({
    required this.row,
    required this.rowIndex,
    this.column,
    this.field,
    required this.mode,
    this.cancel = false,
  });
}

/// Event arguments before rendering an individual column editor.
class FitGridPlusEditorPreparingEvent {
  final Map<String, dynamic> row;
  final int? rowIndex;
  final FitGridPlusColumn column;
  final String field;
  final dynamic value;
  final bool isNewRow;
  final FitGridPlusEditMode mode;

  /// Set to `true` to disable user interaction for this editor.
  bool disabled;

  /// Set to `true` to make this editor read-only.
  bool readOnly;

  /// Optional per-instance options override (e.g. dynamic `items` for select).
  Map<String, dynamic>? editorOptions;

  /// Optional custom widget override for this editor instance.
  Widget? customEditor;

  /// Helper to update the edited field's value directly.
  final void Function(dynamic value) setValue;

  /// Set to `true` in cell mode to cancel opening this editor.
  bool cancel;

  FitGridPlusEditorPreparingEvent({
    required this.row,
    this.rowIndex,
    required this.column,
    required this.field,
    this.value,
    required this.isNewRow,
    required this.mode,
    this.disabled = false,
    this.readOnly = false,
    this.editorOptions,
    this.customEditor,
    required this.setValue,
    this.cancel = false,
  });
}

/// Event arguments after an individual column editor has been built and mounted.
class FitGridPlusEditorPreparedEvent {
  final Map<String, dynamic> row;
  final int? rowIndex;
  final FitGridPlusColumn column;
  final String field;
  final FitGridPlusEditMode mode;

  const FitGridPlusEditorPreparedEvent({
    required this.row,
    this.rowIndex,
    required this.column,
    required this.field,
    required this.mode,
  });
}

/// Validation event arguments supporting cross-field and async rules.
class FitGridPlusRowValidatingEvent {
  final int? rowIndex;
  final bool isNewRow;
  final Map<String, dynamic> oldData;
  final Map<String, dynamic> newData;
  final Map<String, dynamic> changes;

  /// Mutable map of field-specific validation error messages (`field -> error`).
  final Map<String, String> brokenRules;

  /// Set to `false` (or populate [brokenRules]) to fail validation and block save.
  bool isValid;

  /// Optional row-level summary error message displayed when invalid.
  String? errorText;

  FitGridPlusRowValidatingEvent({
    this.rowIndex,
    required this.isNewRow,
    required this.oldData,
    required this.newData,
    required this.changes,
    required this.brokenRules,
    this.isValid = true,
    this.errorText,
  });
}

/// Async-capable, cancelable event fired before any insert, update, or remove.
class FitGridPlusSavingEvent {
  final FitGridPlusEditChangeType changeType;
  final int? rowIndex;
  final Map<String, dynamic>? oldData;
  final Map<String, dynamic>? newData;
  final Map<String, dynamic> changes;

  /// Set to `true` to abort the save operation.
  bool cancel;

  FitGridPlusSavingEvent({
    required this.changeType,
    this.rowIndex,
    this.oldData,
    this.newData,
    required this.changes,
    this.cancel = false,
  });
}

/// Async-capable, cancelable event fired right before inserting a new row.
class FitGridPlusRowInsertingEvent {
  /// Mutable row data that will be inserted if not canceled.
  final Map<String, dynamic> data;

  /// Set to `true` to cancel insertion.
  bool cancel;

  FitGridPlusRowInsertingEvent({
    required this.data,
    this.cancel = false,
  });
}

/// Event fired after a new row has been inserted.
class FitGridPlusRowInsertedEvent {
  final Map<String, dynamic> data;
  final int rowIndex;

  const FitGridPlusRowInsertedEvent({
    required this.data,
    required this.rowIndex,
  });
}

/// Async-capable, cancelable event fired right before updating an existing row.
class FitGridPlusRowUpdatingEvent {
  final int rowIndex;
  final Map<String, dynamic> oldData;

  /// Mutable updated row data applied when committed.
  final Map<String, dynamic> newData;
  final Map<String, dynamic> changes;

  /// Set to `true` to cancel updating the row.
  bool cancel;

  FitGridPlusRowUpdatingEvent({
    required this.rowIndex,
    required this.oldData,
    required this.newData,
    required this.changes,
    this.cancel = false,
  });
}

/// Event fired after an existing row has been updated.
class FitGridPlusRowUpdatedEvent {
  final int rowIndex;
  final Map<String, dynamic> data;
  final Map<String, dynamic> oldData;
  final Map<String, dynamic> changes;

  const FitGridPlusRowUpdatedEvent({
    required this.rowIndex,
    required this.data,
    required this.oldData,
    required this.changes,
  });
}

/// Async-capable, cancelable event fired right before deleting a row.
class FitGridPlusRowRemovingEvent {
  final int rowIndex;
  final Map<String, dynamic> row;

  /// Set to `true` to cancel deletion.
  bool cancel;

  FitGridPlusRowRemovingEvent({
    required this.rowIndex,
    required this.row,
    this.cancel = false,
  });
}

/// Event fired after a row has been deleted.
class FitGridPlusRowRemovedEvent {
  final int rowIndex;
  final Map<String, dynamic> row;

  const FitGridPlusRowRemovedEvent({
    required this.rowIndex,
    required this.row,
  });
}

/// Event fired after an insert, update, or remove finishes committing.
class FitGridPlusSavedEvent {
  final FitGridPlusEditChangeType changeType;
  final int? rowIndex;
  final Map<String, dynamic>? row;
  final Map<String, dynamic>? oldRow;
  final Map<String, dynamic> changes;

  const FitGridPlusSavedEvent({
    required this.changeType,
    this.rowIndex,
    this.row,
    this.oldRow,
    required this.changes,
  });
}

/// Async-capable, cancelable event fired before discarding pending edit changes.
class FitGridPlusEditCancelingEvent {
  final int? rowIndex;
  final bool isNewRow;
  final Map<String, dynamic>? draftData;
  final Map<String, dynamic> changes;

  /// Set to `true` to keep the edit session open and abort canceling.
  bool cancel;

  FitGridPlusEditCancelingEvent({
    this.rowIndex,
    required this.isNewRow,
    this.draftData,
    required this.changes,
    this.cancel = false,
  });
}

/// Event fired after pending edit changes have been discarded.
class FitGridPlusEditCanceledEvent {
  final int? rowIndex;
  final bool isNewRow;

  const FitGridPlusEditCanceledEvent({
    this.rowIndex,
    required this.isNewRow,
  });
}

// -----------------------------------------------------------------------------
// Data, Export & Lifecycle Event Payloads
// -----------------------------------------------------------------------------

/// Event arguments when a data operation (load/save/delete/export) fails.
class FitGridPlusDataErrorEvent {
  final Object error;
  final StackTrace? stackTrace;
  final FitGridPlusDataOperation operation;

  const FitGridPlusDataErrorEvent({
    required this.error,
    this.stackTrace,
    required this.operation,
  });
}

/// Event arguments for pre-export and post-export notifications.
class FitGridPlusExportEvent {
  final FitGridPlusExportFormat format;
  String fileName;
  final bool selectedOnly;
  final int rowCount;

  /// Set to `true` inside `onExporting` to cancel the export.
  bool cancel;

  FitGridPlusExportEvent({
    required this.format,
    required this.fileName,
    required this.selectedOnly,
    required this.rowCount,
    this.cancel = false,
  });
}

/// Event arguments when grid content is ready and rendered.
class FitGridPlusContentReadyEvent {
  final int totalRows;
  final int visibleRows;
  final List<FitGridPlusColumn> columns;

  const FitGridPlusContentReadyEvent({
    required this.totalRows,
    required this.visibleRows,
    required this.columns,
  });
}

// -----------------------------------------------------------------------------
// Unified Events Configuration Bundle
// -----------------------------------------------------------------------------

/// Centralized event handlers for [FitGridPlus] covering interaction, focus,
/// selection, filtering, sorting, grouping, paging, editing, validation,
/// and data export lifecycles.
class FitGridPlusEvents {
  // Interaction, Focus, Selection & Context Menu
  final void Function(FitGridPlusCellClickEvent event)? onCellClick;
  final void Function(FitGridPlusCellClickEvent event)? onCellDoubleClick;
  final void Function(FitGridPlusCellClickEvent event)? onCellLongPress;
  final void Function(FitGridPlusRowClickEvent event)? onRowClick;
  final void Function(FitGridPlusRowClickEvent event)? onRowDoubleClick;
  final void Function(FitGridPlusRowClickEvent event)? onRowLongPress;
  final void Function(FitGridPlusHeaderClickEvent event)? onHeaderClick;
  final void Function(FitGridPlusSelectionChangedEvent event)?
      onSelectionChanged;
  final void Function(FitGridPlusFocusedCellChangingEvent event)?
      onFocusedCellChanging;
  final void Function(FitGridPlusFocusedCellChangedEvent event)?
      onFocusedCellChanged;
  final void Function(FitGridPlusFocusedRowChangingEvent event)?
      onFocusedRowChanging;
  final void Function(FitGridPlusFocusedRowChangedEvent event)?
      onFocusedRowChanged;
  final void Function(FitGridPlusContextMenuPreparingEvent event)?
      onContextMenuPreparing;

  // Column, Layout, Sorting, Grouping, Paging & Row Expansion
  final void Function(FitGridPlusColumnResizedEvent event)? onColumnResized;
  final void Function(FitGridPlusColumnMovedEvent event)? onColumnMoved;
  final void Function(FitGridPlusColumnVisibilityChangedEvent event)?
      onColumnVisibilityChanged;
  final void Function(FitGridPlusSortingChangedEvent event)? onSortingChanged;
  final void Function(FitGridPlusGroupingChangedEvent event)? onGroupingChanged;
  final void Function(FitGridPlusPageChangedEvent event)? onPageChanged;
  final void Function(FitGridPlusRowExpansionEvent event)? onRowExpanding;
  final void Function(FitGridPlusRowExpansionEvent event)? onRowExpanded;
  final void Function(FitGridPlusRowExpansionEvent event)? onRowCollapsing;
  final void Function(FitGridPlusRowExpansionEvent event)? onRowCollapsed;
  final void Function(FitGridPlusRowReorderedEvent event)? onRowReordered;

  // Filtering & Search
  final void Function(FitGridPlusFilterChangingEvent event)? onFilterChanging;
  final void Function(FitGridPlusFilterChangedEvent event)? onFilterChanged;
  final void Function(FitGridPlusFilterEnabledChangedEvent event)?
      onFilterEnabledChanged;
  final void Function(FitGridPlusSearchChangedEvent event)? onSearchChanged;

  // Editing & Validation Lifecycle
  final void Function(FitGridPlusInitNewRowEvent event)? onInitNewRow;
  final void Function(FitGridPlusEditingStartEvent event)? onEditingStart;
  final void Function(FitGridPlusEditorPreparingEvent event)? onEditorPreparing;
  final void Function(FitGridPlusEditorPreparedEvent event)? onEditorPrepared;
  final FutureOr<void> Function(FitGridPlusRowValidatingEvent event)?
      onRowValidating;
  final FutureOr<void> Function(FitGridPlusSavingEvent event)? onSaving;
  final FutureOr<void> Function(FitGridPlusRowInsertingEvent event)?
      onRowInserting;
  final void Function(FitGridPlusRowInsertedEvent event)? onRowInserted;
  final FutureOr<void> Function(FitGridPlusRowUpdatingEvent event)?
      onRowUpdating;
  final void Function(FitGridPlusRowUpdatedEvent event)? onRowUpdated;
  final FutureOr<void> Function(FitGridPlusRowRemovingEvent event)?
      onRowRemoving;
  final void Function(FitGridPlusRowRemovedEvent event)? onRowRemoved;
  final void Function(FitGridPlusSavedEvent event)? onSaved;
  final FutureOr<void> Function(FitGridPlusEditCancelingEvent event)?
      onEditCanceling;
  final void Function(FitGridPlusEditCanceledEvent event)? onEditCanceled;

  // Data, Export & Content Lifecycle
  final void Function(FitGridPlusDataErrorEvent event)? onDataErrorOccurred;
  final FutureOr<void> Function(FitGridPlusExportEvent event)? onExporting;
  final void Function(FitGridPlusExportEvent event)? onExported;
  final void Function(FitGridPlusContentReadyEvent event)? onContentReady;

  const FitGridPlusEvents({
    this.onCellClick,
    this.onCellDoubleClick,
    this.onCellLongPress,
    this.onRowClick,
    this.onRowDoubleClick,
    this.onRowLongPress,
    this.onHeaderClick,
    this.onSelectionChanged,
    this.onFocusedCellChanging,
    this.onFocusedCellChanged,
    this.onFocusedRowChanging,
    this.onFocusedRowChanged,
    this.onContextMenuPreparing,
    this.onColumnResized,
    this.onColumnMoved,
    this.onColumnVisibilityChanged,
    this.onSortingChanged,
    this.onGroupingChanged,
    this.onPageChanged,
    this.onRowExpanding,
    this.onRowExpanded,
    this.onRowCollapsing,
    this.onRowCollapsed,
    this.onRowReordered,
    this.onFilterChanging,
    this.onFilterChanged,
    this.onFilterEnabledChanged,
    this.onSearchChanged,
    this.onInitNewRow,
    this.onEditingStart,
    this.onEditorPreparing,
    this.onEditorPrepared,
    this.onRowValidating,
    this.onSaving,
    this.onRowInserting,
    this.onRowInserted,
    this.onRowUpdating,
    this.onRowUpdated,
    this.onRowRemoving,
    this.onRowRemoved,
    this.onSaved,
    this.onEditCanceling,
    this.onEditCanceled,
    this.onDataErrorOccurred,
    this.onExporting,
    this.onExported,
    this.onContentReady,
  });

  FitGridPlusEvents copyWith({
    void Function(FitGridPlusCellClickEvent event)? onCellClick,
    void Function(FitGridPlusCellClickEvent event)? onCellDoubleClick,
    void Function(FitGridPlusCellClickEvent event)? onCellLongPress,
    void Function(FitGridPlusRowClickEvent event)? onRowClick,
    void Function(FitGridPlusRowClickEvent event)? onRowDoubleClick,
    void Function(FitGridPlusRowClickEvent event)? onRowLongPress,
    void Function(FitGridPlusHeaderClickEvent event)? onHeaderClick,
    void Function(FitGridPlusSelectionChangedEvent event)? onSelectionChanged,
    void Function(FitGridPlusFocusedCellChangingEvent event)?
        onFocusedCellChanging,
    void Function(FitGridPlusFocusedCellChangedEvent event)?
        onFocusedCellChanged,
    void Function(FitGridPlusFocusedRowChangingEvent event)?
        onFocusedRowChanging,
    void Function(FitGridPlusFocusedRowChangedEvent event)?
        onFocusedRowChanged,
    void Function(FitGridPlusContextMenuPreparingEvent event)?
        onContextMenuPreparing,
    void Function(FitGridPlusColumnResizedEvent event)? onColumnResized,
    void Function(FitGridPlusColumnMovedEvent event)? onColumnMoved,
    void Function(FitGridPlusColumnVisibilityChangedEvent event)?
        onColumnVisibilityChanged,
    void Function(FitGridPlusSortingChangedEvent event)? onSortingChanged,
    void Function(FitGridPlusGroupingChangedEvent event)? onGroupingChanged,
    void Function(FitGridPlusPageChangedEvent event)? onPageChanged,
    void Function(FitGridPlusRowExpansionEvent event)? onRowExpanding,
    void Function(FitGridPlusRowExpansionEvent event)? onRowExpanded,
    void Function(FitGridPlusRowExpansionEvent event)? onRowCollapsing,
    void Function(FitGridPlusRowExpansionEvent event)? onRowCollapsed,
    void Function(FitGridPlusRowReorderedEvent event)? onRowReordered,
    void Function(FitGridPlusFilterChangingEvent event)? onFilterChanging,
    void Function(FitGridPlusFilterChangedEvent event)? onFilterChanged,
    void Function(FitGridPlusFilterEnabledChangedEvent event)?
        onFilterEnabledChanged,
    void Function(FitGridPlusSearchChangedEvent event)? onSearchChanged,
    void Function(FitGridPlusInitNewRowEvent event)? onInitNewRow,
    void Function(FitGridPlusEditingStartEvent event)? onEditingStart,
    void Function(FitGridPlusEditorPreparingEvent event)? onEditorPreparing,
    void Function(FitGridPlusEditorPreparedEvent event)? onEditorPrepared,
    FutureOr<void> Function(FitGridPlusRowValidatingEvent event)?
        onRowValidating,
    FutureOr<void> Function(FitGridPlusSavingEvent event)? onSaving,
    FutureOr<void> Function(FitGridPlusRowInsertingEvent event)? onRowInserting,
    void Function(FitGridPlusRowInsertedEvent event)? onRowInserted,
    FutureOr<void> Function(FitGridPlusRowUpdatingEvent event)? onRowUpdating,
    void Function(FitGridPlusRowUpdatedEvent event)? onRowUpdated,
    FutureOr<void> Function(FitGridPlusRowRemovingEvent event)? onRowRemoving,
    void Function(FitGridPlusRowRemovedEvent event)? onRowRemoved,
    void Function(FitGridPlusSavedEvent event)? onSaved,
    FutureOr<void> Function(FitGridPlusEditCancelingEvent event)?
        onEditCanceling,
    void Function(FitGridPlusEditCanceledEvent event)? onEditCanceled,
    void Function(FitGridPlusDataErrorEvent event)? onDataErrorOccurred,
    FutureOr<void> Function(FitGridPlusExportEvent event)? onExporting,
    void Function(FitGridPlusExportEvent event)? onExported,
    void Function(FitGridPlusContentReadyEvent event)? onContentReady,
  }) {
    return FitGridPlusEvents(
      onCellClick: onCellClick ?? this.onCellClick,
      onCellDoubleClick: onCellDoubleClick ?? this.onCellDoubleClick,
      onCellLongPress: onCellLongPress ?? this.onCellLongPress,
      onRowClick: onRowClick ?? this.onRowClick,
      onRowDoubleClick: onRowDoubleClick ?? this.onRowDoubleClick,
      onRowLongPress: onRowLongPress ?? this.onRowLongPress,
      onHeaderClick: onHeaderClick ?? this.onHeaderClick,
      onSelectionChanged: onSelectionChanged ?? this.onSelectionChanged,
      onFocusedCellChanging:
          onFocusedCellChanging ?? this.onFocusedCellChanging,
      onFocusedCellChanged: onFocusedCellChanged ?? this.onFocusedCellChanged,
      onFocusedRowChanging: onFocusedRowChanging ?? this.onFocusedRowChanging,
      onFocusedRowChanged: onFocusedRowChanged ?? this.onFocusedRowChanged,
      onContextMenuPreparing:
          onContextMenuPreparing ?? this.onContextMenuPreparing,
      onColumnResized: onColumnResized ?? this.onColumnResized,
      onColumnMoved: onColumnMoved ?? this.onColumnMoved,
      onColumnVisibilityChanged:
          onColumnVisibilityChanged ?? this.onColumnVisibilityChanged,
      onSortingChanged: onSortingChanged ?? this.onSortingChanged,
      onGroupingChanged: onGroupingChanged ?? this.onGroupingChanged,
      onPageChanged: onPageChanged ?? this.onPageChanged,
      onRowExpanding: onRowExpanding ?? this.onRowExpanding,
      onRowExpanded: onRowExpanded ?? this.onRowExpanded,
      onRowCollapsing: onRowCollapsing ?? this.onRowCollapsing,
      onRowCollapsed: onRowCollapsed ?? this.onRowCollapsed,
      onRowReordered: onRowReordered ?? this.onRowReordered,
      onFilterChanging: onFilterChanging ?? this.onFilterChanging,
      onFilterChanged: onFilterChanged ?? this.onFilterChanged,
      onFilterEnabledChanged:
          onFilterEnabledChanged ?? this.onFilterEnabledChanged,
      onSearchChanged: onSearchChanged ?? this.onSearchChanged,
      onInitNewRow: onInitNewRow ?? this.onInitNewRow,
      onEditingStart: onEditingStart ?? this.onEditingStart,
      onEditorPreparing: onEditorPreparing ?? this.onEditorPreparing,
      onEditorPrepared: onEditorPrepared ?? this.onEditorPrepared,
      onRowValidating: onRowValidating ?? this.onRowValidating,
      onSaving: onSaving ?? this.onSaving,
      onRowInserting: onRowInserting ?? this.onRowInserting,
      onRowInserted: onRowInserted ?? this.onRowInserted,
      onRowUpdating: onRowUpdating ?? this.onRowUpdating,
      onRowUpdated: onRowUpdated ?? this.onRowUpdated,
      onRowRemoving: onRowRemoving ?? this.onRowRemoving,
      onRowRemoved: onRowRemoved ?? this.onRowRemoved,
      onSaved: onSaved ?? this.onSaved,
      onEditCanceling: onEditCanceling ?? this.onEditCanceling,
      onEditCanceled: onEditCanceled ?? this.onEditCanceled,
      onDataErrorOccurred: onDataErrorOccurred ?? this.onDataErrorOccurred,
      onExporting: onExporting ?? this.onExporting,
      onExported: onExported ?? this.onExported,
      onContentReady: onContentReady ?? this.onContentReady,
    );
  }
}
