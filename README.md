# FitGrid Plus ⚡

A high-performance, enterprise-grade virtualized canvas **DataGrid** for Flutter with **zero AI/LLM/MCP overhead**.

[![Live Demo](https://img.shields.io/badge/Live_Demo-tealkit.dev%2Ffitgrid__plus-007acc?style=for-the-badge&logo=flutter&logoColor=white)](https://tealkit.dev/fitgrid_plus/)
[![pub package](https://img.shields.io/pub/v/fitgrid_plus.svg)](https://pub.dev/packages/fitgrid_plus)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![WASM Ready](https://img.shields.io/badge/WebAssembly-WASM%20Ready-success.svg)](https://flutter.dev/to/wasm)

🌐 **Try the Live Online Demo**: [https://tealkit.dev/fitgrid_plus/](https://tealkit.dev/fitgrid_plus/) — jump straight to:
[Pivot Grid](https://tealkit.dev/fitgrid_plus/?demo=pivot) · [Filter Builder](https://tealkit.dev/fitgrid_plus/?demo=filter_builder) · [Events & Custom Editors](https://tealkit.dev/fitgrid_plus/?demo=events) · [v1.0 Typed Models / Undo / i18n](https://tealkit.dev/fitgrid_plus/?demo=v1_productivity) · [Async Remote Store](https://tealkit.dev/fitgrid_plus/?demo=async) · [Excel Import](https://tealkit.dev/fitgrid_plus/?demo=excel) · [Mobile Cards](https://tealkit.dev/fitgrid_plus/?demo=cards)

<p align="center">
  <img src="https://raw.githubusercontent.com/lschaffer/fitgrid_plus/main/fitgrid_plus_example.gif" alt="FitGrid Plus Enterprise DataGrid Demo" width="100%" />
</p>

`fitgrid_plus` couples a high-speed custom canvas rendering engine (`fitgrid_table`) with a comprehensive enterprise productivity suite: DevExtreme-style editing (cell, row, modal form), dynamic Pivot Grids with banded column headers and split canvas charts, multi-level hierarchical grouping, pure Dart Excel (.xlsx) import & export, responsive mobile card feed with swipe actions, rectangular range selection with instant statistical summaries, and deterministic data quality auditing.

---

## ✨ Features

- **🚀 Ultra-Fast Canvas Virtualization**: Measures text and paints cells on canvas instead of inflating heavy widget trees. Smooth 60/120 FPS scrolling across 100,000+ rows.
- **✏️ DevExtreme-Style Multi-Mode Editing**:
  - **Inline Cell Editing**: Click/tap to edit directly inside cells with built-in or custom editors.
  - **Inline Row Editing**: Row-level draft staging with Save (`✓`) and Cancel (`✕`) action buttons.
  - **Modal Form Popup Dialog**: Auto-generated responsive form dialog with validation indicators and column-grouped layouts.
  - **Lifecycle Hooks**: Full `beforeSave`, `afterSave`, `beforeDelete`, `afterDelete` async validation pipelines.
- **📊 Dynamic Pivot Grid & Canvas Split Charts**:
  - Drag-and-drop Pivot Field Chooser (Row, Column, Filter, and Data dimensions).
  - Built-in aggregations: Sum, Average, Count, Min, Max.
  - Auto-generated banded column headers.
  - Moveable split panel canvas charts: Grouped Bar, Column, Line Trend, and Pie/Donut.
- **🗂️ Multi-Level Hierarchical Grouping**:
  - Interactive top group panel with draggable chip tags.
  - Expand/collapse all groups with subtotal record counters.
- **📑 Excel (.xlsx), CSV, TSV & JSON I/O**:
  - Pure Dart OpenXML `.xlsx` parser and builder — zero native C++ or external platform dependencies.
  - Export visible or selected rows with styling and formatting.
  - Multi-sheet workbook picker dialog.
- **📱 Responsive Mobile Card View**:
  - Seamless toggle between virtualized canvas grid and mobile card feed.
  - Swipe-to-edit and swipe-to-delete contextual card actions.
- **📐 Rectangular Range Selection & Summary Metrics**:
  - Excel-style multi-cell drag selection.
  - Instant live status bar reporting Count, Sum, Average, Min, and Max.
  - Single-click Copy Range to Clipboard as TSV.
- **🎨 Conditional Formatting**:
  - Data bars, color scale heatmaps, cell highlight badges, and row coloring rules.
- **🧹 Deterministic Data Quality Auditor & Cleaner**:
  - Detects duplicate records, trailing whitespace, invalid emails, date anomalies, and numerical inconsistencies.
  - 1-click anomaly cleaner with detailed audit reports.
- **🔎 DevExtreme-Style Filter Builder & Bottom Filter Panel**:
  - Visual nested condition tree (`And`, `Or`, `Not And`, `Not Or`) with type-aware editors, multi-value checklists, date pickers, and custom operations.
  - Bottom Filter Panel displaying active expressions with enable/disable checkbox, click-to-edit launcher, and `Clear` button.
  - Programmatic `controller.filter(filterExpr)` pre-filter API that stays isolated from UI clear actions alongside `getCombinedFilter()` and `clearFilter()`.
- **⚡ Events API, Cross-Field Validation & Custom Column Editors**:
  - Unified `FitGridPlusEvents` callbacks for clicks, selection, focus, sorting, grouping, filtering, paging, export, and full cancelable editing/validation lifecycles across Cell, Row, and Form modes.
  - `FitGridPlusColumn.customEditorBuilder` with `FitGridPlusEditorContext` and `onEditorPreparing` for dynamic cascading options and typed cell commits.
- **💾 Layout & State Persistence**:
  - Automatically saves and restores column order, column widths, visibility, pinning, grouping, filters, and sort orders via `SharedPreferences`.
- **🧩 Typed Models, Undo/Redo, Column Chooser, CSV & i18n (`v1.0.0`)**:
  - Two-way `TypedFitGridPlusDataSource<T>` binding domain classes directly to the grid.
  - Interactive **Column Chooser & Pinning** dialog (`showColumnChooserDialog`) with drag-to-reorder and left/right pin toggles.
  - Full edit **Undo / Redo** (`Ctrl+Z` / `Ctrl+Y`) across cell edits, row updates, inserts, and deletes, plus **`F2`** keyboard edit activation.
  - Pluggable localization via `FitGridPlusStrings`, `FitGridPlusLocalizations`, `FitGridPlusStringsDelegate`, and built-in German (`FitGridPlusStringsDe`).
  - RFC-4180 pure-Dart **CSV export** alongside `.xlsx` Excel export.

---

## 📊 Why `fitgrid_plus`?

| Capability | `fitgrid_plus` | `syncfusion_flutter_datagrid` | `pluto_grid` / `trina_grid` | `data_table_2` |
|---|:---:|:---:|:---:|:---:|
| **License** | **MIT (Free commercial)** | Commercial / Community | MIT | BSD-3 |
| **Rendering Engine** | **Direct Canvas (~3ms)** | Widget / Virtualized | Widget Tree | Widget Tree |
| **Web & WASM Ready** | ✅ | ✅ | ✅ | ✅ |
| **Dynamic Pivot Grid + Charts** | ✅ Built-in | ❌ Separate | ❌ | ❌ |
| **Visual Filter Builder & Panel** | ✅ Built-in | ❌ | ❌ | ❌ |
| **Editing Modes (Cell / Row / Form)** | ✅ All 3 | Cell only | Cell / Row | Custom |
| **Typed DataSource + Undo/Redo** | ✅ Built-in | Partial | Partial | Manual |
| **Pure-Dart Excel (.xlsx) & CSV I/O** | ✅ Built-in | Separate pkg | CSV only | ❌ |
| **Mobile Card Feed View** | ✅ Built-in | ❌ | ❌ | ❌ |

---

## 📦 Installation

Add `fitgrid_plus` from pub.dev:

```bash
flutter pub add fitgrid_plus
```

Or add it to your `pubspec.yaml`:

```yaml
dependencies:
  flutter:
    sdk: flutter
  fitgrid_plus: ^1.0.1
  material_ui: ^1.14.0
```

---

## 🚀 Quick Start

```dart
import 'package:fitgrid_plus/fitgrid_plus.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: MyDataGridScreen(),
    );
  }
}

class MyDataGridScreen extends StatefulWidget {
  const MyDataGridScreen({super.key});

  @override
  State<MyDataGridScreen> createState() => _MyDataGridScreenState();
}

class _MyDataGridScreenState extends State<MyDataGridScreen> {
  late final FitGridPlusController _controller;
  late final LocalFitGridPlusDataSource _dataSource;

  @override
  void initState() {
    super.initState();
    _controller = FitGridPlusController();

    _dataSource = LocalFitGridPlusDataSource(
      columns: [
        const FitGridPlusColumn(
          field: 'id',
          title: 'Order ID',
          type: FitGridPlusColumnType.number,
          width: 90,
          editable: false,
        ),
        const FitGridPlusColumn(
          field: 'customer',
          title: 'Customer Name',
          type: FitGridPlusColumnType.text,
          width: 180,
          editable: true,
          required: true,
        ),
        const FitGridPlusColumn(
          field: 'amount',
          title: 'Total Amount',
          type: FitGridPlusColumnType.currency,
          width: 130,
          editable: true,
        ),
        const FitGridPlusColumn(
          field: 'status',
          title: 'Status',
          type: FitGridPlusColumnType.select,
          selectOptions: ['Pending', 'Processing', 'Delivered', 'Cancelled'],
          width: 140,
          editable: true,
          isGroupable: true,
        ),
      ],
      initialData: [
        {'id': 1001, 'customer': 'Acme Corp', 'amount': 1250.00, 'status': 'Delivered'},
        {'id': 1002, 'customer': 'Globex Inc', 'amount': 840.50, 'status': 'Processing'},
        {'id': 1003, 'customer': 'Soylent Corp', 'amount': 2300.00, 'status': 'Pending'},
      ],
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('FitGrid Plus')),
      body: FitGridPlus(
        controller: _controller,
        dataSource: _dataSource,
        showToolbar: true,
        cellSelection: true,
        showSelectionStatusBar: true,
        editingOptions: const FitGridPlusEditingOptions(
          enabled: true,
          mode: FitGridPlusEditMode.row,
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

## 🛠️ Editing Modes

Configure editing in `FitGridPlusEditingOptions`:

### 1. Inline Row Editing
```dart
FitGridPlusEditingOptions(
  enabled: true,
  mode: FitGridPlusEditMode.row,
  allowUpdating: true,
  allowDeleting: true,
  actionColumnPosition: FitGridPlusActionColumnPosition.right,
)
```

### 2. Modal Form Popup Editing
```dart
FitGridPlusEditingOptions(
  enabled: true,
  mode: FitGridPlusEditMode.form,
  allowAdding: true,
  allowUpdating: true,
  allowDeleting: true,
  formDialogTitle: 'Edit Order',
)
```

### 3. Inline Cell Editing
```dart
FitGridPlusEditingOptions(
  enabled: true,
  mode: FitGridPlusEditMode.cell,
  allowUpdating: true,
)
```

---

## 📊 Dynamic Pivot Grids

Activate the dynamic pivot grid engine programmatically or via the toolbar:

```dart
final pivotConfig = FitGridPlusPivotConfig(
  rowFields: [
    const FitGridPlusPivotField(field: 'category', caption: 'Category', area: FitGridPlusPivotArea.row),
  ],
  columnFields: [
    const FitGridPlusPivotField(field: 'region', caption: 'Region', area: FitGridPlusPivotArea.column),
  ],
  dataFields: [
    const FitGridPlusPivotField(
      field: 'revenue',
      caption: 'Total Revenue',
      area: FitGridPlusPivotArea.data,
      aggregation: FitGridPlusPivotAggregation.sum,
    ),
  ],
  showChart: true,
  chartType: FitGridPlusPivotChartType.column,
);

_controller.applyPivot(pivotConfig);
```

---

## 📥 Excel Import & Export

Export and import workbooks using pure Dart OpenXML parsers:

```dart
// Export to .xlsx with save dialog
final savedPath = await _controller.exportTableWithSaveDialog(fileName: 'orders_export');

// Import from file bytes or picker
final sheet = await _controller.importExcel(context: context);
```

---

## 🔎 Filter Builder, Bottom Filter Panel & Programmatic Filtering

<p align="center">
  <img src="https://raw.githubusercontent.com/lschaffer/fitgrid_plus/main/example_filter_builder.png" alt="FitGrid Plus Filter Builder Dialog" width="100%" />
</p>

Configure default filters, toggle the bottom Filter Panel or toolbar Filter Builder icon, and define custom operations:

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

// Apply a programmatic data-source pre-filter (unaffected by UI Clear)
_controller.filter([
  ['amount', '>', 1000],
  'and',
  ['amount', '<=', 2000],
]);

// Clear programmatically when needed
_controller.clearFilter('dataSource');
```

---

## ⚡ Events API, Validation & Custom Column Editors

<p align="center">
  <img src="https://raw.githubusercontent.com/lschaffer/fitgrid_plus/main/example_custom_editor_vld_events.png" alt="FitGrid Plus Events API, Validation and Custom Column Editors" width="100%" />
</p>

Subscribe to grid interaction, query, validation, and save lifecycle events via `FitGridPlusEvents` and build rich column editors across Cell, Row, and Form modes:

```dart
FitGridPlus(
  controller: _controller,
  dataSource: _dataSource,
  events: FitGridPlusEvents(
    onCellClick: (e) => debugPrint('Cell ${e.field}=${e.value}'),
    onEditingStart: (e) {
      if (e.row['status'] == 'Completed') e.cancel = true;
    },
    onEditorPreparing: (e) {
      if (e.field == 'subCategory') {
        e.editorOptions = {'items': subCategoriesFor(e.row['category'])};
      }
    },
    onRowValidating: (e) {
      final discount = (e.newData['discount'] as num?) ?? 0;
      if (discount > 30) {
        e.isValid = false;
        e.brokenRules['discount'] = 'Discount cannot exceed 30%';
      }
    },
    onRowUpdated: (e) => debugPrint('Updated row #${e.rowIndex}'),
  ),
);
```

---

## 🧩 Typed DataSource, Column Chooser, Undo/Redo & Localization (`v1.0.0`)

```dart
// 1. Bind strongly typed models directly with two-way sync
final dataSource = TypedFitGridPlusDataSource<Order>(
  columns: columns,
  items: orders,
  idOf: (o) => o.id,
  toMap: (o) => {'id': o.id, 'customer': o.customer, 'amount': o.amount},
  fromMap: (map, prev) => Order(
    id: (map['id'] as num).toInt(),
    customer: map['customer'].toString(),
    amount: (map['amount'] as num).toDouble(),
  ),
  onItemsChanged: (updated) => debugPrint('Synced ${updated.length} models'),
);

// 2. Column Chooser & Pinning, Undo/Redo, and i18n strings
FitGridPlus(
  controller: _controller,
  dataSource: dataSource,
  showColumnChooserButton: true,
  enableUndoRedo: true,
  strings: const FitGridPlusStringsDe(), // or custom FitGridPlusStrings
);

// 3. Programmatic helpers
_controller.pinColumnLeft('customer');
_controller.undo(); // Ctrl+Z / Cmd+Z
_controller.redo(); // Ctrl+Y / Ctrl+Shift+Z
final csv = _controller.exportCsv(filteredOnly: true);
```

---

## 🤖 Agent Skills / AI Coding Assistants

`fitgrid_plus` ships up-to-date `v1.0.0` coding agent guides and skills for instant, zero-hallucination API discovery:

- **Published Package Skill (`pub.dev`)**: [`skills/fitgrid-plus/SKILL.md`](skills/fitgrid-plus/SKILL.md)
- **Antigravity / Codex / Cursor / Windsurf / Roo**: [`.agents/skills/fitgrid-plus/SKILL.md`](.agents/skills/fitgrid-plus/SKILL.md)
- **Claude Code**: [`CLAUDE.md`](CLAUDE.md) and [`.claude/skills/fitgrid-plus/SKILL.md`](.claude/skills/fitgrid-plus/SKILL.md)
- **Universal Repo Overview**: [`AGENTS.md`](AGENTS.md)

---

## 📄 License

MIT License. Designed and built with ❤️ for Flutter developers needing high performance enterprise tables.

