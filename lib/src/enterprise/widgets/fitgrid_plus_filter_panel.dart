import 'package:material_ui/material_ui.dart';

import '../controllers/fitgrid_plus_controller.dart';
import '../models/fitgrid_plus_events.dart';
import '../theme/fitgrid_plus_theme.dart';

/// Bottom Filter Panel displaying the active filter expression, enable/disable
/// checkbox, click-to-edit Filter Builder launcher, and Clear action.
class FitGridPlusFilterPanel extends StatelessWidget {
  final FitGridPlusController controller;

  const FitGridPlusFilterPanel({
    super.key,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;

    final panelBg = isDark
        ? colorScheme.surfaceContainerLow
        : FitGridPlusTheme.backgroundLight;
    final borderCol = isDark
        ? colorScheme.outlineVariant.withAlpha(80)
        : FitGridPlusTheme.borderColor;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (!controller.showFilterPanel || controller.isPivotActive) {
          return const SizedBox.shrink();
        }

        final hasFilter = controller.hasFilterBuilderExpression;
        final isEnabled = controller.filterEnabled;
        final panelOptions = controller.filterPanelOptions;
        final displayText = hasFilter
            ? controller.formatFilterDisplayText()
            : panelOptions.createFilterText;

        final activeColor = isEnabled
            ? colorScheme.primary
            : colorScheme.onSurfaceVariant.withValues(alpha: 0.6);

        return Container(
          constraints: const BoxConstraints(minHeight: 36),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: panelBg,
            border: Border(
              top: BorderSide(color: borderCol, width: 1),
            ),
          ),
          child: Row(
            children: [
              if (hasFilter) ...[
                SizedBox(
                  width: 24,
                  height: 24,
                  child: Checkbox(
                    value: isEnabled,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                    onChanged: (v) => controller.setFilterEnabled(
                      v ?? true,
                      source: FitGridPlusFilterSource.filterPanel,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Tooltip(
                  message: hasFilter
                      ? displayText
                      : 'Open Filter Builder',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(4),
                    onTap: () => controller.showFilterBuilderDialog(context),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 4,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            hasFilter
                                ? Icons.filter_alt
                                : Icons.filter_alt_outlined,
                            size: 16,
                            color: hasFilter
                                ? activeColor
                                : colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              displayText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: hasFilter
                                    ? FontWeight.w500
                                    : FontWeight.normal,
                                color: hasFilter
                                    ? activeColor
                                    : colorScheme.onSurfaceVariant,
                                decoration: hasFilter && !isEnabled
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (hasFilter && panelOptions.showClearButton) ...[
                const SizedBox(width: 8),
                TextButton(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    minimumSize: const Size(0, 28),
                  ),
                  onPressed: () => controller.clearFilter(
                    'builder',
                    FitGridPlusFilterSource.filterPanel,
                  ),
                  child: Text(
                    panelOptions.clearFilterText,
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
