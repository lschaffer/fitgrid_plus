# AGENTS.md — `fitgrid_plus`

Pure-Flutter, zero-AI/MCP, 6/6 platform & WebAssembly (`wasm-ready`) virtualized canvas DataGrid package combining sub-3ms canvas rendering with enterprise editing, pivot analytics, filtering, typed data sources, undo/redo, Excel/CSV I/O, mobile card feed, and i18n.

- **Package**: `fitgrid_plus: ^1.0.0` (MIT License)
- **SDK**: Dart `^3.13.0`, Flutter `>=3.47.0`
- **Import**: `import 'package:fitgrid_plus/fitgrid_plus.dart';` and `import 'package:material_ui/material_ui.dart';`
- **Detailed Skill**: [skills/fitgrid-plus/SKILL.md](skills/fitgrid-plus/SKILL.md)
- **Claude Code Guide**: [CLAUDE.md](CLAUDE.md)

## Key APIs

- **Widgets**: `FitGridPlus`, `FitGridPlusToolbar`, `FitGridPlusGroupPanel`, `FitGridPlusFilterPanel`, `FitGridPlusFilterBuilderDialog`, `FitGridPlusColumnChooserDialog`, `FitGridPlusPivotChooserDialog`, `FitGridPlusPivotChart`, `FitGridPlusFormDialog`, `FitGridPlusCardView`, `FitGridPlusDataAuditorDialog`, `FitGridPlusContextMenu`.
- **Data Sources**: `LocalFitGridPlusDataSource`, `TypedFitGridPlusDataSource<T>`, `AsyncPagedFitGridPlusDataSource` (`FitGridPlusLoadOptions`, `FitGridPlusLoadResult`), `LazyFitGridPlusDataSource`.
- **Controller (`FitGridPlusController`)**:
  - Filtering: `filter(expr)`, `getCombinedFilter()`, `clearFilter([name])`, `setFilterValue(expr)`, `showFilterBuilderDialog(context)`.
  - Pivot: `applyPivot(FitGridPlusPivotConfig)`, `togglePivotChart()`, `clearPivot()`.
  - Columns & Layout: `pinColumnLeft(field)`, `pinColumnRight(field)`, `unpinColumn(field)`, `setColumnFreeze(field, freeze)`, `reorderColumn(oldIndex, newIndex)`, `setColumnOrder(fields)`, `resetColumnLayout()`, `showColumnChooserDialog(context)`.
  - History & Keyboard: `undo()`, `redo()`, `canUndo`, `canRedo`, `clearEditHistory()`, `editHistory` (`FitGridPlusEditHistory`), `Ctrl+Z`/`Cmd+Z`, `Ctrl+Y`/`Ctrl+Shift+Z`, `F2` edit trigger.
  - Export / Import: `exportTableWithSaveDialog(...)`, `exportCsv(...)`, `exportCsvWithSaveDialog(...)`, `importExcel(...)`.
  - Persistence: `exportSettings()`, `restoreSettings(map)`, `autoSave`, `persistenceKey`.
- **Events & Editors**: `FitGridPlusEvents` (clicks, selection, focus, filter, sort, group, page, column resize/move/visibility, row expand/collapse, row reorder, cancelable edit/validation lifecycle), `FitGridPlusEditorContext`, `FitGridPlusColumn.customEditorBuilder`, `onEditorPreparing`.
- **Localization**: `FitGridPlusStrings`, `FitGridPlusStringsDe`, `FitGridPlusLocalizations`, `FitGridPlusStringsDelegate`.
- **Pure-Dart Parsers & Auditing**: `DelimitedTableParser`, `FitGridPlusExcelParser`, `MarkdownTableExtractor`, `FitGridPlusDataCleaner`, `ClipboardContentService` (WASM-safe conditional I/O).

## Constraints

- **No AI/LLM/MCP dependencies** (use `ai_grid` for AI assistant/MCP features).
- **No unconditional `dart:io`** under `lib/` — isolate native helpers behind `if (dart.library.io)`.
- **Format before publishing**: `dart format .` keeps `pub.dev` static analysis at `50/50` (`160/160` total).

## Verify

```powershell
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-pub
flutter test --no-pub
dart pub publish --dry-run
```
