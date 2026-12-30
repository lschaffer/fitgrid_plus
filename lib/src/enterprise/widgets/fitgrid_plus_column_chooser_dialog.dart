import 'package:material_ui/material_ui.dart';

import '../../core/fitgrid_table.dart';
import '../controllers/fitgrid_plus_controller.dart';
import '../models/fitgrid_plus_column.dart';
import '../theme/fitgrid_plus_localizations.dart';

/// Interactive modal dialog for managing column visibility, drag-to-reorder
/// sequencing, and left/right pinning on a [FitGridPlusController].
///
/// Renders as a full-screen dialog on mobile viewports (`< 600px`) and as a
/// compact centered dialog on tablet and desktop screens.
class FitGridPlusColumnChooserDialog extends StatefulWidget {
  /// The controller whose columns will be inspected and updated.
  final FitGridPlusController controller;

  /// Creates a column chooser dialog bound to [controller].
  const FitGridPlusColumnChooserDialog({super.key, required this.controller});

  /// Displays the [FitGridPlusColumnChooserDialog] for [controller].
  static Future<void> show(
    BuildContext context,
    FitGridPlusController controller,
  ) {
    final isMobile = MediaQuery.sizeOf(context).width < 600;
    return showDialog<void>(
      context: context,
      builder: (_) => isMobile
          ? Dialog.fullscreen(
              child: FitGridPlusColumnChooserDialog(controller: controller),
            )
          : Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 480,
                  maxHeight: 620,
                ),
                child: FitGridPlusColumnChooserDialog(controller: controller),
              ),
            ),
    );
  }

  @override
  State<FitGridPlusColumnChooserDialog> createState() =>
      _FitGridPlusColumnChooserDialogState();
}

class _FitGridPlusColumnChooserDialogState
    extends State<FitGridPlusColumnChooserDialog> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = FitGridPlusLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final allColumns = widget.controller.columns;
        final visibleFields = widget.controller.visibleColumns.toSet();
        final visibleCount = allColumns
            .where((c) => visibleFields.contains(c.field))
            .length;
        final q = _query.trim().toLowerCase();
        final filtered = q.isEmpty
            ? allColumns
            : allColumns.where((c) {
                return c.title.toLowerCase().contains(q) ||
                    c.field.toLowerCase().contains(q);
              }).toList();

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Row(
                children: [
                  Icon(
                    Icons.view_column_outlined,
                    size: 20,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.columnChooserTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          strings.visibleColumnsSummary(
                            visibleCount,
                            allColumns.length,
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    tooltip: strings.done,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Search + quick actions
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: TextField(
                controller: _searchCtrl,
                decoration: InputDecoration(
                  hintText: strings.searchColumnsHint,
                  prefixIcon: const Icon(Icons.search, size: 18),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 16),
                          onPressed: () {
                            setState(() {
                              _searchCtrl.clear();
                              _query = '';
                            });
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            const SizedBox(height: 6),
            const Divider(height: 1),

            // Column list (reorderable when search is empty)
            Expanded(
              child: q.isEmpty
                  ? ReorderableListView.builder(
                      buildDefaultDragHandles: false,
                      itemCount: allColumns.length,
                      onReorderItem: (oldIndex, newIndex) {
                        widget.controller.reorderColumn(
                          oldIndex,
                          newIndex,
                          adjustForRemoval: false,
                        );
                      },
                      itemBuilder: (context, index) {
                        final col = allColumns[index];
                        return _buildColumnRow(
                          context: context,
                          col: col,
                          index: index,
                          isVisible: visibleFields.contains(col.field),
                          canHide: visibleCount > 1,
                          showDragHandle: true,
                          strings: strings,
                        );
                      },
                    )
                  : ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final col = filtered[index];
                        return _buildColumnRow(
                          context: context,
                          col: col,
                          index: index,
                          isVisible: visibleFields.contains(col.field),
                          canHide: visibleCount > 1,
                          showDragHandle: false,
                          strings: strings,
                        );
                      },
                    ),
            ),

            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(
                        onPressed: widget.controller.showAllColumns,
                        child: Text(strings.showAll),
                      ),
                      TextButton(
                        onPressed: widget.controller.resetColumnLayout,
                        child: Text(strings.resetLayout),
                      ),
                    ],
                  ),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(strings.done),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildColumnRow({
    required BuildContext context,
    required FitGridPlusColumn col,
    required int index,
    required bool isVisible,
    required bool canHide,
    required bool showDragHandle,
    required FitGridPlusStrings strings,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final freeze = widget.controller.columnFreeze(col.field);
    final isLeft = freeze == FitGridFreeze.start;
    final isRight = freeze == FitGridFreeze.end;

    return Material(
      key: ValueKey('col_chooser_${col.field}'),
      color: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: colorScheme.outlineVariant.withValues(alpha: 0.35),
            ),
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            if (showDragHandle)
              ReorderableDragStartListener(
                index: index,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Icon(
                    Icons.drag_indicator,
                    size: 18,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              const SizedBox(width: 8),
            Checkbox(
              value: isVisible,
              visualDensity: VisualDensity.compact,
              onChanged: (!isVisible || canHide)
                  ? (val) => widget.controller.setColumnVisibility(
                      col.field,
                      val ?? false,
                    )
                  : null,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          col.title.isEmpty ? col.field : col.title,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: isVisible
                                ? colorScheme.onSurface
                                : colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      if (isLeft || isRight) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            isLeft
                                ? strings.pinnedLeftBadge
                                : strings.pinnedRightBadge,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (col.title != col.field)
                    Text(
                      col.field,
                      style: TextStyle(
                        fontSize: 11,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            IconButton(
              icon: Icon(
                Icons.align_horizontal_left_rounded,
                size: 18,
                color: isLeft
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
              ),
              tooltip: isLeft ? strings.unpinColumn : strings.pinLeft,
              onPressed: () {
                if (isLeft) {
                  widget.controller.unpinColumn(col.field);
                } else {
                  widget.controller.pinColumnLeft(col.field);
                }
              },
            ),
            IconButton(
              icon: Icon(
                Icons.align_horizontal_right_rounded,
                size: 18,
                color: isRight
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
              ),
              tooltip: isRight ? strings.unpinColumn : strings.pinRight,
              onPressed: () {
                if (isRight) {
                  widget.controller.unpinColumn(col.field);
                } else {
                  widget.controller.pinColumnRight(col.field);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
