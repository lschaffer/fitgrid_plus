# CLAUDE.md — `fitgrid_plus`

Quick reference for Claude Code working in or integrating `fitgrid_plus` (`^1.0.0`).

- Full agent overview: [AGENTS.md](AGENTS.md)
- Detailed Agent Skill: [skills/fitgrid-plus/SKILL.md](skills/fitgrid-plus/SKILL.md) (also mirrored at `.claude/skills/fitgrid-plus/SKILL.md` and `.agents/skills/fitgrid-plus/SKILL.md`)

## Quick Integration

```dart
import 'package:fitgrid_plus/fitgrid_plus.dart';
import 'package:material_ui/material_ui.dart';

final controller = FitGridPlusController();
final dataSource = LocalFitGridPlusDataSource(
  columns: const [
    FitGridPlusColumn(field: 'id', title: 'ID', type: FitGridPlusColumnType.number, editable: false),
    FitGridPlusColumn(field: 'customer', title: 'Customer', editable: true, required: true),
    FitGridPlusColumn(field: 'amount', title: 'Amount', type: FitGridPlusColumnType.currency, editable: true),
  ],
  initialData: const [
    {'id': 1, 'customer': 'Acme Corp', 'amount': 1250.0},
  ],
);

FitGridPlus(
  controller: controller,
  dataSource: dataSource,
  showToolbar: true,
  showColumnChooserButton: true,
  enableUndoRedo: true,
  strings: const FitGridPlusStrings(), // or FitGridPlusStringsDe()
  editingOptions: const FitGridPlusEditingOptions(
    enabled: true,
    mode: FitGridPlusEditMode.row, // .cell | .row | .form
    allowAdding: true,
    allowUpdating: true,
    allowDeleting: true,
  ),
);
```

## Critical Pitfalls

- **Pure Flutter / zero AI overhead**: Never import `dart_mcp_core`, LLM SDKs, or MCP tools into `fitgrid_plus`. Use `ai_grid` when AI features are required.
- **Material UI import**: Always use `import 'package:material_ui/material_ui.dart';` inside `lib/`, `example/`, and `test/`.
- **Web & WASM compatibility (`platform:web`, `is:wasm-ready`)**: Never add unconditional `dart:io` imports under `lib/`. Isolate native I/O behind `if (dart.library.io)` conditional imports (see `lib/src/enterprise/data/clipboard_platform_stub.dart` / `clipboard_platform_io.dart`).
- **Exact API names**:
  - `LocalFitGridPlusDataSource(columns: ..., initialData: ...)` (not `rows:`)
  - `FitGridPlusEditMode` (not `FitGridPlusEditingMode`)
  - `persistenceKey:` (not `storageKey:`)
  - `controller.applyPivot(FitGridPlusPivotConfig(rowFields: ..., columnFields: ..., dataFields: ...))`
  - `DelimitedTableParser`, `FitGridPlusExcelParser`, `MarkdownTableExtractor`, `FitGridPlusDataCleaner.audit(...)`
- **Custom cell editors + `cellBuilder`**: `FitGrid` hides the read-only `cellBuilder` widget while `FitGridCellEditor` is active on that cell and wraps editor content in a transparent `Material` so `InkWell` / `IconButton` / `Slider` hit-test reliably.
- **Mutable column reorder**: Always copy `_columns` before mutating (e.g. `List<FitGridPlusColumn>.from(_columns)`), because hosts frequently pass `const` lists.

## Verify

```powershell
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-pub
flutter test --no-pub
```
