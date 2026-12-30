---
name: fitgrid-plus
description: Comprehensive developer and coding agent guide for the fitgrid_plus Flutter DataGrid package (v1.0.0). Use when integrating, configuring, or extending pure Flutter Web/WASM-ready virtualized canvas tables with DevExtreme-style editing (cell, row, modal form), custom column editors, Events API, Filter Builder & Filter Panel, dynamic Pivot Grids & charts, hierarchical grouping, typed generic data sources, async server paging, undo/redo, Column Chooser & pinning, pure-Dart Excel/CSV I/O, mobile card feed, range selection, data auditing, and localization — with zero AI/LLM/MCP overhead.
version: 1.0.0
author: lschaffer
tags:
  - flutter
  - data-grid
  - data-table
  - fitgrid
  - fitgrid-plus
  - wasm
  - pivot-table
  - filter-builder
  - spreadsheet
  - excel
  - csv
  - undo-redo
  - typed-datasource
  - i18n
---

# FitGrid Plus (`fitgrid_plus`) Skill for Coding Agents

Authoritative integration guide for coding agents (Claude Code, Antigravity, Codex, Cursor, Windsurf, Roo, etc.) consuming or extending **`fitgrid_plus` `^1.0.0`**.

- **Quick Claude Guide**: [`CLAUDE.md`](../../../CLAUDE.md)
- **Universal Overview**: [`AGENTS.md`](../../../AGENTS.md)
- **Live WASM Demo**: https://tealkit.dev/fitgrid_plus/
- **Repository**: https://github.com/lschaffer/fitgrid_plus

---

## 1. Architecture & Compatibility

- **Zero AI/LLM/MCP dependencies** (for AI agent/MCP table control, consume `ai_grid` instead).
- **6/6 platforms + WebAssembly (`is:wasm-ready`)**: Zero unconditional `dart:io` imports under `lib/`. Native Windows/disk clipboard helpers live behind `if (dart.library.io)` conditional imports (`clipboard_platform_stub.dart` / `clipboard_platform_io.dart`).
- **SDK**: Dart `^3.13.0`, Flutter `>=3.47.0`.
- **Material import**: Always import `package:material_ui/material_ui.dart`.

---

## 2. Installation

```bash
flutter pub add fitgrid_plus
```

```yaml
dependencies:
  flutter:
    sdk: flutter
  fitgrid_plus: ^1.0.0
  material_ui: ^1.14.0
```

---

## 3. Quick Start (`LocalFitGridPlusDataSource`)

```dart
import 'package:fitgrid_plus/fitgrid_plus.dart';
import 'package:material_ui/material_ui.dart';

class OrdersGridPage extends StatefulWidget {
  const OrdersGridPage({super.key});

  @override
  State<OrdersGridPage> createState() => _OrdersGridPageState();
}

class _OrdersGridPageState extends State<OrdersGridPage> {
  final FitGridPlusController _controller = FitGridPlusController();
  late final LocalFitGridPlusDataSource _dataSource;

  @override
  void initState() {
    super.initState();
    _dataSource = LocalFitGridPlusDataSource(
      columns: const [
        FitGridPlusColumn(
          field: 'id',
          title: 'Order ID',
          type: FitGridPlusColumnType.number,
          width: 100,
          editable: false,
        ),
        FitGridPlusColumn(
          field: 'customer',
          title: 'Customer',
          type: FitGridPlusColumnType.text,
          width: 200,
          editable: true,
          required: true,
        ),
        FitGridPlusColumn(
          field: 'amount',
          title: 'Amount',
          type: FitGridPlusColumnType.currency,
          width: 140,
          editable: true,
          aggregateType: FitGridPlusAggregateType.sum,
        ),
        FitGridPlusColumn(
          field: 'status',
          title: 'Status',
          type: FitGridPlusColumnType.select,
          selectOptions: ['Pending', 'Processing', 'Delivered'],
          width: 150,
          editable: true,
          isGroupable: true,
        ),
      ],
      initialData: [
        {'id': 1001, 'customer': 'Acme Corp', 'amount': 1250.0, 'status': 'Delivered'},
        {'id': 1002, 'customer': 'Globex Inc', 'amount': 840.5, 'status': 'Processing'},
      ],
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _dataSource.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('FitGrid Plus v1.0')),
      body: FitGridPlus(
        controller: _controller,
        dataSource: _dataSource,
        showToolbar: true,
        showFilterPanel: true,
        showFilterBuilderButton: true,
        showColumnChooserButton: true,
        enableUndoRedo: true,
        cellSelection: true,
        showSelectionStatusBar: true,
        autoSave: true,
        persistenceKey: 'orders_grid_v1',
        editingOptions: const FitGridPlusEditingOptions(
          enabled: true,
          mode: FitGridPlusEditMode.row, // .cell | .row | .form
          allowAdding: true,
          allowUpdating: true,
          allowDeleting: true,
        ),
      ),
    );
  }
}
```

---

## 4. Typed Generic Data Source (`TypedFitGridPlusDataSource<T>`)

Bind domain models directly with two-way sync across edits, inserts, deletes, and undo/redo:

```dart
final dataSource = TypedFitGridPlusDataSource<Order>(
  columns: columns,
  items: orders,
  idOf: (o) => o.id,
  idField: 'id',
  toMap: (o) => {'id': o.id, 'customer': o.customer, 'amount': o.amount},
  fromMap: (map, previous) => Order(
    id: (map['id'] as num?)?.toInt() ?? previous?.id ?? 0,
    customer: map['customer']?.toString() ?? previous?.customer ?? '',
    amount: (map['amount'] as num?)?.toDouble() ?? previous?.amount ?? 0.0,
  ),
  onItemsChanged: (updated) => debugPrint('Synced ${updated.length} models'),
);
// Helpers: dataSource.items, dataSource.itemAt(i), dataSource.setItems(list)
```

---

## 5. Async Server-Side Paging (`AsyncPagedFitGridPlusDataSource`)

```dart
final remoteSource = AsyncPagedFitGridPlusDataSource(
  columns: columns,
  keyField: 'id',
  initialPageSize: 25,
  load: (FitGridPlusLoadOptions options) async {
    final dxParams = options.toDevExtremeParams(searchableFields: ['customer']);
    // or: final restParams = options.toRestQueryParameters();
    final json = await fetchOrdersFromApi(dxParams);
    return FitGridPlusLoadResult.fromJson(json);
  },
  insert: (values) async => apiInsert(values),
  update: (key, values) async => apiUpdate(key, values),
  remove: (key, row) async => apiDelete(key),
);
```

For offline demos or tests, `AsyncPagedFitGridPlusDataSource.executeInMemoryServer(dataset, options, columns: columns)` evaluates search, nested `filterExpression`, sorting, summaries, and `skip`/`take`.

---

## 6. Editing Modes, Events API & Custom Column Editors

### Modes (`FitGridPlusEditMode`)
- `FitGridPlusEditMode.cell` — Inline cell editor (double-click, Enter, or `F2`).
- `FitGridPlusEditMode.row` — Pinned action column with Save/Cancel/Edit/Delete draft state.
- `FitGridPlusEditMode.form` — Modal `FitGridPlusFormDialog` popup (`FitGridPlusFormLayoutMode`: `row`, `wrap`, `grid`, `custom`).

### Lifecycle Events (`FitGridPlusEvents`)
```dart
FitGridPlus(
  controller: _controller,
  dataSource: _dataSource,
  events: FitGridPlusEvents(
    onCellClick: (e) {},
    onRowClick: (e) {},
    onSelectionChanged: (e) {},
    onFilterChanging: (e) {}, // cancelable
    onFilterChanged: (e) {},
    onColumnResized: (e) {},
    onColumnMoved: (e) {},
    onColumnVisibilityChanged: (e) {},
    onSortingChanged: (e) {},
    onGroupingChanged: (e) {},
    onPageChanged: (e) {},
    onEditingStart: (e) {
      if (e.row['status'] == 'Completed') e.cancel = true;
    },
    onEditorPreparing: (e) {
      if (e.field == 'subCategory') {
        e.editorOptions = {'items': subCategoriesFor(e.row['category'])};
      }
    },
    onRowValidating: (e) {
      if (((e.newData['discount'] as num?) ?? 0) > 30) {
        e.isValid = false;
        e.brokenRules['discount'] = 'Discount cannot exceed 30%';
      }
    },
    onSaving: (e) {}, // async cancelable
    onRowUpdated: (e) {},
    onEditCanceling: (e) {}, // async cancelable
    onExporting: (e) {}, // async cancelable
    onContentReady: () {},
  ),
);
```

### Custom Column Editor (`customEditorBuilder` + `FitGridPlusEditorContext`)
Works consistently across Cell, Row, and Form modes. `FitGrid` automatically hides a column's read-only `cellBuilder` while `FitGridCellEditor` is active on that cell and wraps editor content in a transparent `Material` so `InkWell`, `IconButton`, and `Slider` hit-test reliably.

```dart
FitGridPlusColumn(
  field: 'rating',
  title: 'Rating',
  type: FitGridPlusColumnType.number,
  editable: true,
  cellBuilder: (context, row, rowIndex) => Center(
    child: Text('${row['rating']} / 5'),
  ),
  customEditorBuilder: (context, ctx) => Row(
    mainAxisSize: MainAxisSize.min,
    children: List.generate(5, (i) {
      final val = i + 1;
      return InkWell(
        onTap: () {
          ctx.onChanged(val);
          if (ctx.mode == FitGridPlusEditMode.cell) ctx.onCommit?.call();
        },
        child: Icon(
          val <= ((ctx.value as num?)?.toInt() ?? 0)
              ? Icons.star_rounded
              : Icons.star_border_rounded,
          size: 18,
        ),
      );
    }),
  ),
);
```

---

## 7. Filter Builder, Filter Panel & Programmatic Filtering

```dart
FitGridPlus(
  controller: _controller,
  dataSource: _dataSource,
  showFilterPanel: true,
  showFilterBuilderButton: true,
  filterSyncEnabled: true,
  initialFilterValue: [
    ['amount', '>', 500],
    'and',
    ['status', 'anyof', ['Delivered', 'Processing']],
  ],
  filterBuilderOptions: FitGridPlusFilterBuilderOptions(
    customOperations: [
      FitGridPlusCustomFilterOperation(
        name: 'isZero',
        caption: 'Is Zero',
        dataTypes: const {FitGridPlusColumnType.number, FitGridPlusColumnType.currency},
        hasValue: false,
        calculateFilterExpression: (_, col) => [col.field, '=', 0],
      ),
    ],
  ),
);

// Programmatic data-source pre-filter (unaffected by UI Clear):
_controller.filter([
  ['amount', '>', 1000],
  'and',
  ['amount', '<=', 2000],
]);
final combined = _controller.getCombinedFilter();
_controller.clearFilter('dataSource');
```

---

## 8. Column Chooser, Reorder, Pinning & Persistence

```dart
// Interactive modal/fullscreen dialog (search, visibility, drag-reorder, pin left/right)
await _controller.showColumnChooserDialog(context);

// Programmatic API
_controller.pinColumnLeft('customer');
_controller.pinColumnRight('status');
_controller.unpinColumn('status');
_controller.reorderColumn(0, 3); // adjustForRemoval: false for onReorderItem
_controller.setColumnOrder(['id', 'customer', 'amount', 'status']);
_controller.resetColumnLayout();

// Persists columnOrder, columnFreezes, widths, visibility, sort, filter, grouping
final saved = _controller.exportSettings();
_controller.restoreSettings(saved);
```

---

## 9. Undo/Redo & Keyboard Navigation

- Shortcuts enabled automatically when `enableUndoRedo: true` and editing is enabled:
  - `Ctrl+Z` / `Cmd+Z` → `_controller.undo()`
  - `Ctrl+Y` / `Ctrl+Shift+Z` / `Cmd+Shift+Z` → `_controller.redo()`
  - `F2` / `Enter` → Activate editor on focused cell
  - Arrow keys / `Tab` / `Shift+Tab` / `Home` / `End` / `PageUp` / `PageDown` / `Escape`
- Programmatic API: `_controller.canUndo`, `_controller.canRedo`, `_controller.editHistory` (`FitGridPlusEditHistory`), `_controller.clearEditHistory()`.

---

## 10. Dynamic Pivot Grids & Charts

```dart
_controller.applyPivot(
  FitGridPlusPivotConfig(
    rowFields: const [
      FitGridPlusPivotField(field: 'category', caption: 'Category', area: FitGridPlusPivotArea.row),
    ],
    columnFields: const [
      FitGridPlusPivotField(field: 'region', caption: 'Region', area: FitGridPlusPivotArea.column),
    ],
    dataFields: const [
      FitGridPlusPivotField(
        field: 'revenue',
        caption: 'Revenue',
        area: FitGridPlusPivotArea.data,
        aggregation: FitGridPlusPivotAggregation.sum,
      ),
    ],
    showRowTotals: true,
    showChart: true,
    chartType: FitGridPlusPivotChartType.column,
  ),
);
_controller.togglePivotChart();
_controller.clearPivot();
```

---

## 11. Localization (`FitGridPlusStrings` / `FitGridPlusLocalizations`)

```dart
// Per-grid (built-in German translation included):
FitGridPlus(
  controller: _controller,
  dataSource: _dataSource,
  strings: const FitGridPlusStringsDe(),
);

// App-wide delegate:
MaterialApp(
  localizationsDelegates: [
    FitGridPlusStringsDelegate((locale) => switch (locale.languageCode) {
      'de' => const FitGridPlusStringsDe(),
      _ => const FitGridPlusStrings(),
    }),
  ],
);
```

Extend `FitGridPlusStrings` (which extends core `FitGridStrings`) and override only the getters you need.

---

## 12. Pure-Dart Excel / CSV I/O, Grouping, Range Selection, Card Feed & Auditing

- **Excel & CSV Export/Import**:
  ```dart
  await _controller.exportTableWithSaveDialog(fileName: 'orders'); // .xlsx
  final csv = _controller.exportCsv(filteredOnly: true); // RFC-4180 String
  await _controller.exportCsvWithSaveDialog(fileName: 'orders'); // .csv
  final sheet = await _controller.importExcel(context: context);
  final parsed = DelimitedTableParser.parse(csvText);
  final wb = FitGridPlusExcelParser.parseBytes(xlsxBytes);
  final md = MarkdownTableExtractor.extractFirst(markdownText);
  ```
- **Grouping**: `_controller.setGrouping(['region'])`, `_controller.clearGrouping()`, `_controller.toggleGroupPanel()`.
- **Mobile Card Feed**: `_controller.setViewMode(FitGridPlusViewMode.card)` with `FitGridPlusCardViewOptions(primaryField:, subtitleField:, badgeField:, enableSwipeActions:)`.
- **Range Selection**: `cellSelection: true`, `showSelectionStatusBar: true`, `_controller.calculateSelectedRangeSummary()`.
- **Data Quality Auditor & Cleaner**: `FitGridPlusDataCleaner.audit(rows: rows, columns: columns)` and `FitGridPlusDataCleaner.applyRemediation(...)`.

---

## 13. Critical Rules for Coding Agents

1. **Zero AI/MCP imports** inside `fitgrid_plus`.
2. **Always import `package:material_ui/material_ui.dart`**.
3. **WASM safety**: Never introduce unconditional `dart:io` imports under `lib/`.
4. **Always dispose** `FitGridPlusController` and data sources in `State.dispose()`.
5. **Format & verify**: Run `dart format .`, `flutter analyze --no-pub`, and `flutter test --no-pub`.
