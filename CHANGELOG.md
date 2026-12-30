# Changelog

## 1.0.1

- **Custom Editor Overlap Fix**:
  - Fixed `cellBuilder` + `customEditorBuilder` overlap in Cell edit mode (`FitGrid` now hides the read-only `cellBuilder` widget while `FitGridCellEditor` is open on that cell, and wraps editor content in a transparent `Material` for reliable pointer hit-testing and ripples).
- **Coding Agent Skills & Claude Code Discovery**:
  - Updated `SKILL.md` to `v1.0.0` with verified APIs across `skills/fitgrid-plus/SKILL.md` (included in the `pub.dev` archive), `.agents/skills/fitgrid-plus/SKILL.md`, and `.claude/skills/fitgrid-plus/SKILL.md`, and added root `AGENTS.md` and `CLAUDE.md`.

## 1.0.0

- **Full Web & WebAssembly (`--wasm`) Compatibility (`platform:web`, `is:wasm-ready`)**:
  - Removed the last unconditional `dart:io` import from `ClipboardContentService` by splitting native Windows PowerShell / filesystem helpers into conditional `clipboard_platform_stub.dart` / `clipboard_platform_io.dart` libraries and shared `clipboard_payload.dart`.
- **Strongly Typed Data Source (`TypedFitGridPlusDataSource<T>`)**:
  - Added `TypedFitGridPlusDataSource<T>` wrapping `LocalFitGridPlusDataSource` with `toMap`, `fromMap`, `idOf`, `idField`, `items`, `itemAt`, `setItems`, and `onItemsChanged` for full two-way synchronization on inline edits, inserts, deletes, and undo/redo.
- **Enterprise Localization (`FitGridPlusStrings`, `FitGridPlusLocalizations`, `FitGridPlusStringsDelegate`)**:
  - Extended core `FitGridStrings` with toolbar, column chooser, filter panel, undo/redo, and export labels, plus a complete built-in German translation (`FitGridPlusStringsDe`).
  - Wired `FitGridPlus(strings: ...)` into both the enterprise toolbar/filter panel/column chooser and the inner canvas `FitGrid`.
- **Edit Undo/Redo & `F2` Keyboard Activation**:
  - Added `FitGridPlusEditHistory` tracking cell edits, row updates, inserts, and deletes with `controller.undo()`, `controller.redo()`, `canUndo`, `canRedo`, `clearEditHistory()`, toolbar Undo/Redo buttons, and `Ctrl+Z` / `Cmd+Z` / `Ctrl+Y` / `Ctrl+Shift+Z` shortcuts.
  - Added `F2` shortcut in `kFitGridShortcuts` to activate editing on the focused cell.
- **Interactive Column Chooser, Reorder & Pinning (`FitGridPlusColumnChooserDialog`)**:
  - Added responsive modal/fullscreen Column Chooser dialog with search, visibility toggles, drag-to-reorder sequencing, `Pin Left` / `Pin Right` / `Unpin` actions, `Show All`, and `Reset Layout`.
  - Added controller helpers (`columnFreeze`, `setColumnFreeze`, `pinColumnLeft`, `pinColumnRight`, `unpinColumn`, `reorderColumn`, `setColumnOrder`, `resetColumnLayout`, `showColumnChooserDialog`) and persisted `columnOrder` and `columnFreezes` in `exportSettings()` / `restoreSettings()`.
- **Pure-Dart CSV Export**:
  - Added RFC-4180 compliant `controller.exportCsv()` and `controller.exportCsvWithSaveDialog()`, plus an Excel/CSV export format menu in the toolbar.
- **`pub.dev` Discoverability, Example & Formatting**:
  - Updated `topics:` to canonical `data-grid`, `data-table`, `pivot-table`, `spreadsheet`, `excel` and added `screenshots:` in `pubspec.yaml`.
  - Upgraded dependencies (`material_ui: ^1.14.0`, `intl: ^0.20.3`, `file_saver: ^0.9.1`, `file_picker: ^13.6.3`, `archive: ^4.8.3`, `xml: ^7.4.0`).
  - Added concise `example/example.md`, Feature 11 (`TypedModelProductivityExamplePage`), URL query `?demo=` deep-linking and `pub.dev` link in the showcase gallery, and a feature/license comparison table in `README.md`.
  - Formatted entire repository with `dart format .`.

## 0.1.6

- **DevExtreme-Style Events API (`FitGridPlusEvents`)**:
  - Added typed event payloads and the unified `FitGridPlusEvents` bundle (`lib/src/enterprise/models/fitgrid_plus_events.dart`) with `FitGridPlus(events: ...)` and top-level convenience shorthands (`onRowClick`, `onCellClick`, `onSelectionChanged`, `onFilterChanged`), plus `controller.setEvents(...)`:
    - **Interaction, Focus, Selection & Context Menu**: `onCellClick`, `onCellDoubleClick`, `onCellLongPress`, `onRowClick`, `onRowDoubleClick`, `onRowLongPress`, `onHeaderClick`, `onSelectionChanged` (with added/removed diff), cancelable `onFocusedCellChanging` / `onFocusedRowChanging`, `onFocusedCellChanged` / `onFocusedRowChanged`, and cancelable/mutable `onContextMenuPreparing`.
    - **Columns, Layout, Query, Paging & Expansion**: `onColumnResized`, `onColumnMoved`, `onColumnVisibilityChanged`, `onSortingChanged`, `onGroupingChanged`, `onPageChanged`, cancelable `onRowExpanding` / `onRowCollapsing`, `onRowExpanded` / `onRowCollapsed`, and `onRowReordered`.
    - **Filtering & Search**: cancelable `onFilterChanging`, rich `onFilterChanged` (reporting `source`, `filterValue`, `combinedFilter`, `columnFilters`, `filterEnabled`, `visibleRowCount`), `onFilterEnabledChanged`, and `onSearchChanged`.
    - **Unified Editing & Validation Lifecycle (Cell, Row & Form Modes)**: `onInitNewRow`, cancelable `onEditingStart`, `onEditorPreparing`, `onEditorPrepared`, async/cross-field `onRowValidating`, async cancelable `onSaving`, `onRowInserting` / `onRowInserted`, `onRowUpdating` / `onRowUpdated`, `onRowRemoving` / `onRowRemoved`, `onSaved`, async cancelable `onEditCanceling` / `onEditCanceled`, while preserving 100% backward compatibility with `beforeSave`, `commit`, `afterSave`, `beforeDelete`, `afterDelete`, and `onRowDoubleTap`.
    - **Data, Export & Content Lifecycle**: `onDataErrorOccurred`, cancelable `onExporting` / `onExported`, and `onContentReady`.
- **Enhanced Custom Column Editors**:
  - Added `FitGridPlusEditorContext` and `FitGridPlusColumn.customEditorBuilder` across Cell, Row, and Form editing modes with live draft row access, sibling field updates (`setFieldValue`), validation `errorText`, `readOnly` / `disabled`, dynamic per-row `editorOptions` via `onEditorPreparing`, and raw typed value preservation in Cell Mode (`commitCellEdit`).
- **Interactive Showcase Example**:
  - Added Feature 10 (`EventsAndCustomEditorsExamplePage`) with Cell/Row/Form mode switching, live cancelable-event toggles, custom Star Rating & Discount Slider column editors, cascading Sub-Category dropdown via `onEditorPreparing`, and a live Event Log panel.
- **Bug Fixes**:
  - Fixed Pivot Grid **Grand Totals** toggle so disabling Grand Totals hides both Grand Total columns and the bottom `Total:` footer row (`showRowTotals` / `rowTotals` + `showFooter` gating + keyed layout stability when toggling Pivot Mode).
  - Fixed `FitGridPager` `DropdownButton` assertion when custom `pageSize` values (not in the default `[10, 25, 50, 100]` list) are configured.

## 0.1.5

- **DevExtreme-Style Filter Builder, Bottom Filter Panel & Programmatic Filter API**:
  - Added interactive modal **Filter Builder** (`FitGridPlusFilterBuilder`, `FitGridPlusFilterBuilderDialog`) supporting nested logical groups (`And`, `Or`, `Not And`, `Not Or`), type-aware operators, multi-value checklists (`anyof` / `noneof`), range bounds (`between`), date/datetime pickers, and extensible `customOperations` (`FitGridPlusCustomFilterOperation`).
  - Added bottom **Filter Panel** (`FitGridPlusFilterPanel`) showing the active filter expression, an enable/disable checkbox (`filterEnabled`), click-to-edit dialog trigger, `Create Filter` prompt when empty, and `Clear` button.
  - Added `showFilterPanel` (default `true`), `showFilterBuilderButton` (default `true`), `initialFilterValue`, `initialDataSourceFilter`, `filterSyncEnabled` (default `true`), `filterPanelOptions`, `filterBuilderOptions`, `filterBuilderPopupOptions`, and `onFilterValueChanged` on `FitGridPlus`.
  - Added programmatic pre-filtering API on `FitGridPlusController`: `filter(filterExpr)` (persists across UI `Clear` / `clearAllFilters()` and clears only via `filter(null)` or `clearFilter('dataSource')`), `getCombinedFilter()`, `clearFilter([filterName])`, `setFilterValue(expr)`, and `showFilterBuilderDialog(context)`.
  - Added `filterExpression` serialization and in-memory server evaluation support on `FitGridPlusLoadOptions` and `AsyncPagedFitGridPlusDataSource`.
  - Persisted `filterValue`, `filterEnabled`, and `showFilterPanel` in `exportSettings()` / `restoreSettings()`.
  - Added Feature 9 showcase example (`FilterBuilderExamplePage`).

## 0.1.4

- **Mobile Full-Screen Dialogs & Responsive Layouts**:
  - Updated `FitGridPlusPivotChooserDialog`, `FitGridPlusColumnEditorDialog`, `FitGridPlusColumnsEditorDialog`, and `FitGridPlusDataAuditorDialog` to render full-screen (`Dialog.fullscreen`) on mobile viewports (`< 600px`).
  - Fixed header row overflow and squished horizontal split layout in `FitGridPlusPivotChooserDialog` on mobile by switching to a clean vertical scrollable layout with accessible field search, row/column/data measure zones, and chart options.
  - Cleaned up UI labels across dialogs.

## 0.1.3

- **DevExtreme-Style Async Paged Data Loader (`AsyncPagedFitGridPlusDataSource`)**:
  - Added `AsyncPagedFitGridPlusDataSource` for asynchronous server-side pagination (`skip` / `take` / `page` / `pageSize`), multi-column sorting, structured column filtering, global search, and remote CRUD hooks (`insert`, `update`, `remove`).
  - Added `FitGridPlusLoadOptions`, `FitGridPlusLoadResult`, `FitGridPlusSortDescriptor`, and `FitGridPlusFilterDescriptor` with built-in serialization to DevExtreme `LoadOptions` (`toDevExtremeParams()`, `toDevExtremeFilterExpression()`) and flat REST query parameters (`toRestQueryParameters()`).
  - Added `remoteOperations` mode on `FitGridController` / `FitGridDataState` so server-sorted and server-filtered pages render directly while preserving header sort priority indicators, filter row state, and full `totalCount` pagination controls.
  - Added Feature 8 interactive showcase example (`AsyncPagedDataExamplePage`) with live `LoadOptions` JSON payload inspector and simulated server latency slider.

## 0.1.2
   - update all depencies to latest stable version

## 0.1.1

- **Live Demo**: Launched interactive web showcase at [https://tealkit.dev/fitgrid_plus/](https://tealkit.dev/fitgrid_plus/).
- **Example Source Navigation**: Added direct 1-click GitHub source code links to all showcase examples and top app bar.
- **Dynamic Table Ingestion**: Added dynamic column editor and sample dataset loaders (CSV, TSV, Markdown tables, YAML).
- **Pagination Bug Fix**: Fixed pagination toggle so paging can be dynamically disabled/enabled without `pageSize` permanently forcing pagination active.
- **Editing Enhancements**:
  - Fixed horizontal scrollbar visibility and grid tab navigation in row edit mode.
  - Fixed dropdown picker stability and overlay cleanup on Flutter Web.
- **Responsive Layout**: Improved top bar and filter row wrapping on small screens and mobile viewports.

## 0.1.0

- Initial standalone release of `fitgrid_plus`.
- Integrated low-level high-performance canvas table virtualization engine (`fitgrid_table`).
- Added DevExtreme-style editing suite: inline cell editing, inline row editing, and modal form popup dialogs with validation and lifecycle hooks.
- Added Dynamic Pivot Grids with banded column headers, tree grouping, and moveable canvas split charts (grouped bar, column, line trend, donut).
- Added multi-level hierarchical grouping with draggable chip panel.
- Added pure Dart Excel (.xlsx), CSV, TSV, and JSON import and export.
- Added responsive Mobile Card / Feed view with swipe actions.
- Added rectangular cell range selection with instant statistical summaries (Count, Sum, Avg, Min, Max) and clipboard TSV copy.
- Added conditional formatting (data bars, color scale heatmaps, cell highlight badges, row colors).
- Added deterministic data quality auditor and 1-click anomaly cleaner.
- Added SharedPreferences layout and settings persistence.
- Zero AI/LLM/MCP overhead.
