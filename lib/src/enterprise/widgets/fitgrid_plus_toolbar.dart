import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../config/fitgrid_plus_dynamic_storage.dart';
import '../controllers/fitgrid_plus_controller.dart';
import '../data/clipboard_content_service.dart';
import '../data/delimited_table_parser.dart';
import '../data/markdown_table_extractor.dart';
import '../models/fitgrid_plus_dynamic_datasource.dart';
import '../models/fitgrid_plus_editing_options.dart';
import '../models/fitgrid_plus_view_mode.dart';
import '../theme/fitgrid_plus_localizations.dart';
import '../theme/fitgrid_plus_theme.dart';
import 'fitgrid_plus_datasource_dialogs.dart';
import 'fitgrid_plus_pivot_chooser_dialog.dart';

/// Top Toolbar for [FitGridPlus], providing search, filter toggle, group toggle,
/// undo/redo, column chooser & pinning, refresh, Excel/CSV export, pivot aggregation,
/// and dynamic datasource controls.
class FitGridPlusToolbar extends StatefulWidget {
  final FitGridPlusController controller;
  final VoidCallback? onRefresh;
  final bool dynamicGrid;
  final bool? showUndoRedoButtons;

  const FitGridPlusToolbar({
    super.key,
    required this.controller,
    this.onRefresh,
    this.dynamicGrid = false,
    this.showUndoRedoButtons,
  });

  @override
  State<FitGridPlusToolbar> createState() => _FitGridPlusToolbarState();
}

class _FitGridPlusToolbarState extends State<FitGridPlusToolbar> {
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _searchCtrl.text = widget.controller.searchQuery;
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      widget.controller.search(value);
    });
  }

  Future<void> _handleExport(BuildContext context) async {
    final strings = FitGridPlusLocalizations.of(context);
    try {
      final savedPath = await widget.controller.exportTableWithSaveDialog();
      if (savedPath != null && savedPath.isNotEmpty && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(
                  Icons.check_circle_outline,
                  color: Colors.white,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(strings.exportSuccess(savedPath))),
              ],
            ),
            backgroundColor: Colors.green.shade700,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(strings.exportFailed(e.toString()))),
              ],
            ),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _handleExportCsv(BuildContext context) async {
    final strings = FitGridPlusLocalizations.of(context);
    try {
      final savedPath = await widget.controller.exportCsvWithSaveDialog();
      if (savedPath != null && savedPath.isNotEmpty && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(
                  Icons.check_circle_outline,
                  color: Colors.white,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(strings.exportSuccess(savedPath))),
              ],
            ),
            backgroundColor: Colors.green.shade700,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(strings.exportFailed(e.toString()))),
              ],
            ),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _handleNewFromFile(BuildContext context) async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['csv', 'tsv', 'json', 'md', 'txt', 'xlsx'],
      );
      if (file != null) {
        final ext = file.extension?.toLowerCase() ?? '';
        if (ext == 'xlsx') {
          final bytes = await file.xFile.readAsBytes();
          if (context.mounted) {
            final sheet = await widget.controller.importExcel(
              bytes: bytes,
              fileName: file.name,
              context: context,
            );
            if (sheet != null && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Successfully imported Excel worksheet "${sheet.name}"!',
                  ),
                ),
              );
            }
          }
          return;
        }
        final content = await file.xFile.readAsString();

        List<FitGridPlusDynamicColumnModel> columns = [];
        List<Map<String, dynamic>> rows = [];

        if (ext == 'json') {
          final decoded = jsonDecode(content);
          if (decoded is List) {
            for (final item in decoded) {
              if (item is Map) rows.add(Map<String, dynamic>.from(item));
            }
            if (rows.isNotEmpty) {
              for (final key in rows.first.keys) {
                columns.add(
                  FitGridPlusDynamicColumnModel(field: key, title: key),
                );
              }
            }
          }
        } else if (ext == 'md') {
          final res = MarkdownTableExtractor.extractFirst(content);
          if (res != null) {
            columns = res.columns;
            rows = res.rows;
          }
        } else {
          final res = DelimitedTableParser.parse(content);
          columns = res.columns;
          rows = res.rows;
        }

        if (rows.isNotEmpty && context.mounted) {
          final rawName = file.name
              .replaceAll(RegExp(r'\.[a-zA-Z0-9]+$'), '')
              .replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_')
              .toLowerCase();
          final name = rawName.isEmpty ? 'dataset' : rawName;
          final modelName = '${name}_mdl.yaml';
          final datasourceName = '$name.json';
          final now = DateTime.now();

          final dynamicModel = FitGridPlusDynamicModel(
            modelName: modelName,
            datasourceName: datasourceName,
            title: file.name,
            sourceType: 'file',
            sourceOrigin: file.name,
            createdAt: now,
            columns: columns,
          );

          final descriptor = FitGridPlusDynamicDescriptor(
            name: name,
            modelName: modelName,
            datasourceName: datasourceName,
            title: file.name,
            sourceType: 'file',
            sourceOrigin: file.name,
            createdAt: now,
            updatedAt: now,
            rowCount: rows.length,
          );

          await FitGridPlusDynamicStorage.saveDatasource(
            descriptor: descriptor,
            model: dynamicModel,
            rows: rows,
          );

          widget.controller.loadDynamicDatasource(
            descriptor,
            dynamicModel.toColumns(),
            rows,
          );

          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Created dynamic grid from "${file.name}" (${rows.length} rows)!',
              ),
            ),
          );
        } else if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Could not extract tabular data from selected file.',
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to load file: $e')));
      }
    }
  }

  Future<void> _handleNewFromClipboard(BuildContext context) async {
    try {
      final payloads = await ClipboardContentService.readClipboard();
      if (payloads.isEmpty) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Clipboard is empty or contains no supported tabular data.',
              ),
            ),
          );
        }
        return;
      }

      final textPayload = payloads
          .where((p) => p.type == ClipboardContentType.text)
          .firstOrNull;
      if (textPayload != null &&
          textPayload.text != null &&
          textPayload.text!.isNotEmpty) {
        final text = textPayload.text!;
        List<FitGridPlusDynamicColumnModel> columns = [];
        List<Map<String, dynamic>> rows = [];

        final mdRes = MarkdownTableExtractor.extractFirst(text);
        if (mdRes != null) {
          columns = mdRes.columns;
          rows = mdRes.rows;
        } else {
          final delRes = DelimitedTableParser.parse(text);
          if (delRes.rows.isNotEmpty) {
            columns = delRes.columns;
            rows = delRes.rows;
          }
        }

        if (rows.isNotEmpty && context.mounted) {
          final timestamp = DateTime.now().millisecondsSinceEpoch;
          final name = 'clipboard_$timestamp';
          final model = FitGridPlusDynamicModel(
            modelName: '${name}_mdl.yaml',
            datasourceName: '$name.json',
            title: 'Clipboard Table',
            sourceType: 'clipboard',
            sourceOrigin: 'clipboard',
            createdAt: DateTime.now(),
            columns: columns,
          );
          final desc = FitGridPlusDynamicDescriptor(
            name: name,
            modelName: '${name}_mdl.yaml',
            datasourceName: '$name.json',
            title: 'Clipboard Table',
            sourceType: 'clipboard',
            sourceOrigin: 'clipboard',
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
            rowCount: rows.length,
          );

          await FitGridPlusDynamicStorage.saveDatasource(
            descriptor: desc,
            model: model,
            rows: rows,
          );
          widget.controller.loadDynamicDatasource(
            desc,
            model.toColumns(),
            rows,
          );
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Created dynamic grid from clipboard (${rows.length} rows)!',
              ),
            ),
          );
          return;
        }
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Clipboard contains no recognizable tabular CSV, TSV, or Markdown data.',
            ),
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to read clipboard: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;

    final toolbarBg = isDark
        ? colorScheme.surface
        : FitGridPlusTheme.backgroundLight;
    final borderCol = isDark
        ? colorScheme.outlineVariant.withAlpha(80)
        : FitGridPlusTheme.borderColor;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final isMobile = constraints.maxWidth < 620;

            return Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: toolbarBg,
                border: Border(bottom: BorderSide(color: borderCol, width: 1)),
              ),
              child: isMobile
                  ? _buildMobileToolbar(context, isDark, colorScheme, borderCol)
                  : _buildDesktopToolbar(
                      context,
                      isDark,
                      colorScheme,
                      borderCol,
                    ),
            );
          },
        );
      },
    );
  }

  Widget _buildMobileToolbar(
    BuildContext context,
    bool isDark,
    ColorScheme colorScheme,
    Color borderCol,
  ) {
    return Row(
      children: [
        // Dropdown menu for mobile actions
        PopupMenuButton<String>(
          icon: Icon(
            Icons.more_vert,
            size: 20,
            color: colorScheme.onSurfaceVariant,
          ),
          tooltip: 'Grid Actions',
          onSelected: (value) {
            switch (value) {
              case 'group':
                widget.controller.toggleGroupPanel();
                break;
              case 'view_mode':
                widget.controller.toggleViewMode();
                break;
              case 'filter':
                widget.controller.toggleColumnFilterRow();
                break;
              case 'filter_builder':
                widget.controller.showFilterBuilderDialog(context);
                break;
              case 'column_chooser':
                widget.controller.showColumnChooserDialog(context);
                break;
              case 'undo':
                widget.controller.undo();
                break;
              case 'redo':
                widget.controller.redo();
                break;
              case 'reset':
                widget.controller.reset();
                _searchCtrl.clear();
                widget.onRefresh?.call();
                break;
              case 'export':
                _handleExport(context);
                break;
              case 'export_csv':
                _handleExportCsv(context);
                break;
              case 'pivot':
                FitGridPlusPivotChooserDialog.show(context, widget.controller);
                break;
              case 'add':
                if (widget.controller.editingOptions.mode ==
                    FitGridPlusEditMode.form) {
                  widget.controller.showEditDialog(context);
                } else {
                  widget.controller.startAdd();
                }
                break;
            }
          },
          itemBuilder: (context) {
            final strings = FitGridPlusLocalizations.of(context);
            final showUndoRedo =
                (widget.showUndoRedoButtons ??
                (widget.controller.enableUndoRedo &&
                    widget.controller.editingOptions.enabled &&
                    !widget.controller.isReadonly));
            return [
              if (widget.controller.editingOptions.enabled &&
                  widget.controller.editingOptions.allowAdding &&
                  widget.controller.editingOptions.mode !=
                      FitGridPlusEditMode.cell) ...[
                PopupMenuItem(
                  value: 'add',
                  child: Row(
                    children: [
                      const Icon(Icons.add, size: 18),
                      const SizedBox(width: 10),
                      Text(
                        strings.addRecord,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
              ],
              if (showUndoRedo) ...[
                PopupMenuItem(
                  value: 'undo',
                  enabled: widget.controller.canUndo,
                  child: Row(
                    children: [
                      const Icon(Icons.undo_rounded, size: 18),
                      const SizedBox(width: 10),
                      Text(strings.undo, style: const TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'redo',
                  enabled: widget.controller.canRedo,
                  child: Row(
                    children: [
                      const Icon(Icons.redo_rounded, size: 18),
                      const SizedBox(width: 10),
                      Text(strings.redo, style: const TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
              ],
              PopupMenuItem(
                value: 'group',
                child: Row(
                  children: [
                    Icon(
                      Icons.layers_outlined,
                      size: 18,
                      color: widget.controller.showGroupPanel
                          ? colorScheme.primary
                          : colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      widget.controller.showGroupPanel
                          ? strings.hideGroupPanel
                          : strings.showGroupPanel,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'view_mode',
                child: Row(
                  children: [
                    Icon(
                      widget.controller.viewMode == FitGridPlusViewMode.card
                          ? Icons.table_chart_outlined
                          : Icons.view_agenda_outlined,
                      size: 18,
                      color:
                          widget.controller.viewMode == FitGridPlusViewMode.card
                          ? colorScheme.primary
                          : colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      widget.controller.viewMode == FitGridPlusViewMode.card
                          ? strings.switchToGridView
                          : strings.switchToCardView,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'filter',
                child: Row(
                  children: [
                    Icon(
                      Icons.filter_alt_outlined,
                      size: 18,
                      color: widget.controller.showColumnFilterRow
                          ? colorScheme.primary
                          : colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      widget.controller.showColumnFilterRow
                          ? strings.hideFilterRow
                          : strings.showFilterRow,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                ),
              ),
              if (widget.controller.showFilterBuilderButton)
                PopupMenuItem(
                  value: 'filter_builder',
                  child: Row(
                    children: [
                      Icon(
                        Icons.filter_list_rounded,
                        size: 18,
                        color:
                            widget.controller.hasFilterBuilderExpression &&
                                widget.controller.filterEnabled
                            ? colorScheme.primary
                            : colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        strings.filterBuilder,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                ),
              if (widget.controller.showColumnChooserButton &&
                  !widget.controller.isPivotActive)
                PopupMenuItem(
                  value: 'column_chooser',
                  child: Row(
                    children: [
                      Icon(
                        Icons.view_column_outlined,
                        size: 18,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        strings.columnChooser,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                ),
              PopupMenuItem(
                value: 'export',
                child: Row(
                  children: [
                    const Icon(Icons.file_download_outlined, size: 18),
                    const SizedBox(width: 10),
                    Text(
                      strings.exportExcel,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'export_csv',
                child: Row(
                  children: [
                    const Icon(Icons.table_rows_outlined, size: 18),
                    const SizedBox(width: 10),
                    Text(
                      strings.exportCsv,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'pivot',
                child: Row(
                  children: [
                    Icon(
                      widget.controller.isPivotActive
                          ? Icons.pivot_table_chart
                          : Icons.pivot_table_chart_outlined,
                      size: 18,
                      color: widget.controller.isPivotActive
                          ? colorScheme.primary
                          : colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      widget.controller.isPivotActive
                          ? strings.configurePivotTable
                          : strings.pivotTable,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'reset',
                child: Row(
                  children: [
                    const Icon(Icons.refresh, size: 18),
                    const SizedBox(width: 10),
                    Text(
                      strings.resetGridState,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                ),
              ),
            ];
          },
        ),
        const SizedBox(width: 4),
        // Flexible search box that expands dynamically without overflowing
        Expanded(
          child: _buildSearchBox(context, isDark, colorScheme, borderCol),
        ),
      ],
    );
  }

  Widget _buildDesktopToolbar(
    BuildContext context,
    bool isDark,
    ColorScheme colorScheme,
    Color borderCol,
  ) {
    final strings = FitGridPlusLocalizations.of(context);
    final isReadonly = widget.controller.isReadonly;
    final showUndoRedo =
        widget.showUndoRedoButtons ??
        (widget.controller.enableUndoRedo &&
            widget.controller.editingOptions.enabled &&
            !isReadonly);

    return Row(
      children: [
        if (!isReadonly &&
            widget.controller.editingOptions.enabled &&
            widget.controller.editingOptions.allowAdding &&
            widget.controller.editingOptions.mode !=
                FitGridPlusEditMode.cell) ...[
          IconButton(
            icon: Icon(
              Icons.add,
              size: 20,
              color: colorScheme.onSurfaceVariant,
            ),
            tooltip: strings.addRecord,
            onPressed: () {
              if (widget.controller.editingOptions.mode ==
                  FitGridPlusEditMode.form) {
                widget.controller.showEditDialog(context);
              } else {
                widget.controller.startAdd();
              }
            },
          ),
        ],
        if (showUndoRedo) ...[
          IconButton(
            icon: const Icon(Icons.undo_rounded, size: 19),
            tooltip: strings.undo,
            onPressed: widget.controller.canUndo
                ? widget.controller.undo
                : null,
          ),
          IconButton(
            icon: const Icon(Icons.redo_rounded, size: 19),
            tooltip: strings.redo,
            onPressed: widget.controller.canRedo
                ? widget.controller.redo
                : null,
          ),
        ],
        IconButton(
          icon: Icon(
            Icons.layers_outlined,
            size: 20,
            color: widget.controller.showGroupPanel
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant,
          ),
          tooltip: strings.toggleGroupPanel,
          onPressed: widget.controller.toggleGroupPanel,
        ),
        IconButton(
          icon: Icon(
            Icons.filter_alt_outlined,
            size: 20,
            color: widget.controller.showColumnFilterRow
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant,
          ),
          tooltip: strings.toggleFilterRow,
          onPressed: widget.controller.toggleColumnFilterRow,
        ),
        if (widget.controller.showFilterBuilderButton)
          IconButton(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  Icons.filter_list_rounded,
                  size: 20,
                  color:
                      widget.controller.hasFilterBuilderExpression &&
                          widget.controller.filterEnabled
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                ),
                if (widget.controller.hasFilterBuilderExpression &&
                    widget.controller.filterEnabled)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: colorScheme.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            tooltip: strings.filterBuilder,
            onPressed: () => widget.controller.showFilterBuilderDialog(context),
          ),
        if (widget.controller.showColumnChooserButton &&
            !widget.controller.isPivotActive)
          IconButton(
            icon: Icon(
              Icons.view_column_outlined,
              size: 20,
              color: colorScheme.onSurfaceVariant,
            ),
            tooltip: strings.columnChooser,
            onPressed: () => widget.controller.showColumnChooserDialog(context),
          ),
        IconButton(
          icon: Icon(
            widget.controller.viewMode == FitGridPlusViewMode.card
                ? Icons.table_chart_outlined
                : Icons.view_agenda_outlined,
            size: 20,
            color: widget.controller.viewMode == FitGridPlusViewMode.card
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant,
          ),
          tooltip: widget.controller.viewMode == FitGridPlusViewMode.card
              ? strings.switchToGridView
              : strings.switchToCardView,
          onPressed: widget.controller.toggleViewMode,
        ),
        IconButton(
          icon: Icon(
            Icons.refresh,
            size: 20,
            color: colorScheme.onSurfaceVariant,
          ),
          tooltip: strings.resetGridState,
          onPressed: () {
            widget.controller.reset();
            _searchCtrl.clear();
            widget.onRefresh?.call();
          },
        ),
        PopupMenuButton<String>(
          icon: Icon(
            Icons.file_download_outlined,
            size: 20,
            color: colorScheme.onSurfaceVariant,
          ),
          tooltip: strings.exportData,
          onSelected: (value) {
            if (value == 'xlsx') {
              _handleExport(context);
            } else if (value == 'csv') {
              _handleExportCsv(context);
            }
          },
          itemBuilder: (ctx) => [
            PopupMenuItem(
              value: 'xlsx',
              child: Row(
                children: [
                  const Icon(Icons.file_download_outlined, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    strings.exportExcel,
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'csv',
              child: Row(
                children: [
                  const Icon(Icons.table_rows_outlined, size: 18),
                  const SizedBox(width: 8),
                  Text(strings.exportCsv, style: const TextStyle(fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
        IconButton(
          icon: Icon(
            Icons.auto_fix_high_rounded,
            size: 20,
            color: colorScheme.onSurfaceVariant,
          ),
          tooltip: strings.dataQualityAuditor,
          onPressed: () => widget.controller.showDataAuditorDialog(context),
        ),
        IconButton(
          icon: Icon(
            widget.controller.isPivotActive
                ? Icons.pivot_table_chart
                : Icons.pivot_table_chart_outlined,
            size: 20,
            color: widget.controller.isPivotActive
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant,
          ),
          tooltip: widget.controller.isPivotActive
              ? strings.configurePivotTable
              : strings.pivotTable,
          onPressed: () =>
              FitGridPlusPivotChooserDialog.show(context, widget.controller),
        ),
        if (widget.controller.isPivotActive) ...[
          IconButton(
            icon: Icon(
              widget.controller.pivotConfig?.showChart == true
                  ? Icons.bar_chart
                  : Icons.bar_chart_outlined,
              size: 20,
              color: widget.controller.pivotConfig?.showChart == true
                  ? colorScheme.primary
                  : colorScheme.onSurfaceVariant,
            ),
            tooltip: strings.togglePivotChart,
            onPressed: widget.controller.togglePivotChart,
          ),
          IconButton(
            icon: const Icon(Icons.undo, size: 20, color: Colors.redAccent),
            tooltip: strings.exitPivot,
            onPressed: widget.controller.clearPivot,
          ),
        ],
        if (widget.dynamicGrid) ...[
          const SizedBox(width: 4),
          _buildDatasourcesButton(context, colorScheme),
          _buildNewDatasourceButton(context, colorScheme),
          if (!isReadonly)
            IconButton(
              icon: Icon(
                Icons.view_column_outlined,
                size: 20,
                color: colorScheme.onSurfaceVariant,
              ),
              tooltip: 'Columns Editor (Manage All Columns)',
              onPressed: () =>
                  widget.controller.showColumnsEditorDialog(context),
            ),
        ],
        const SizedBox(width: 8),
        // Global Search Box
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 220),
              child: _buildSearchBox(context, isDark, colorScheme, borderCol),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBox(
    BuildContext context,
    bool isDark,
    ColorScheme colorScheme,
    Color borderCol,
  ) {
    return SizedBox(
      height: 32,
      child: TextField(
        controller: _searchCtrl,
        onChanged: _onSearchChanged,
        style: TextStyle(
          fontSize: 13,
          color: colorScheme.onSurface,
          fontFamily: 'Segoe UI',
        ),
        decoration: InputDecoration(
          hintText: FitGridPlusLocalizations.of(context).searchPlaceholder,
          hintStyle: TextStyle(
            fontSize: 13,
            color: colorScheme.onSurfaceVariant.withAlpha(160),
          ),
          prefixIcon: Icon(
            Icons.search,
            size: 16,
            color: colorScheme.onSurfaceVariant,
          ),
          suffixIcon: _searchCtrl.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, size: 14),
                  onPressed: () {
                    _searchCtrl.clear();
                    widget.controller.clearSearch();
                  },
                )
              : null,
          contentPadding: EdgeInsets.zero,
          filled: true,
          fillColor: isDark
              ? colorScheme.surfaceContainerHighest
              : const Color(0xFFF8FAFC),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
            borderSide: BorderSide(color: borderCol, width: 1),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
            borderSide: BorderSide(color: borderCol, width: 1),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
            borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
          ),
        ),
      ),
    );
  }

  Widget _buildDatasourcesButton(
    BuildContext context,
    ColorScheme colorScheme,
  ) {
    final active = widget.controller.activeDynamicDatasource;
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        side: BorderSide(
          color: active != null
              ? colorScheme.primary
              : colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      icon: Icon(
        Icons.table_view_outlined,
        size: 16,
        color: active != null
            ? colorScheme.primary
            : colorScheme.onSurfaceVariant,
      ),
      label: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 160),
        child: Text(
          active != null ? active.title : 'Datasources',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: active != null ? FontWeight.bold : FontWeight.normal,
            color: active != null
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant,
          ),
        ),
      ),
      onPressed: () =>
          FitGridPlusDatasourceManagerDialog.show(context, widget.controller),
    );
  }

  Widget _buildNewDatasourceButton(
    BuildContext context,
    ColorScheme colorScheme,
  ) {
    return PopupMenuButton<String>(
      icon: Icon(
        Icons.add_circle_outline,
        size: 20,
        color: colorScheme.primary,
      ),
      tooltip: 'New Datasource...',
      onSelected: (val) {
        if (val == 'excel') {
          widget.controller.importExcel(context: context);
        } else if (val == 'file') {
          _handleNewFromFile(context);
        } else if (val == 'clipboard') {
          _handleNewFromClipboard(context);
        } else if (val == 'clear') {
          widget.controller.clearDynamicDatasource();
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Cleared grid to an empty table.')),
            );
          }
        }
      },
      itemBuilder: (ctx) => const [
        PopupMenuItem(
          value: 'excel',
          child: Row(
            children: [
              Icon(
                Icons.table_chart_rounded,
                size: 18,
                color: Color(0xFF107C41),
              ),
              SizedBox(width: 8),
              Text('Import Excel Workbook (.xlsx)...'),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'file',
          child: Row(
            children: [
              Icon(Icons.upload_file_outlined, size: 18),
              SizedBox(width: 8),
              Text('From File (CSV, TSV, JSON, MD)...'),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'clipboard',
          child: Row(
            children: [
              Icon(Icons.content_paste_go_outlined, size: 18),
              SizedBox(width: 8),
              Text('From Clipboard...'),
            ],
          ),
        ),
        PopupMenuDivider(),
        PopupMenuItem(
          value: 'clear',
          child: Row(
            children: [
              Icon(Icons.clear_all, size: 18),
              SizedBox(width: 8),
              Text('Clear to Empty Table'),
            ],
          ),
        ),
      ],
    );
  }
}
