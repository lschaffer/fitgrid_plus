import 'dart:convert';

import 'package:fitgrid_plus/fitgrid_plus.dart';
import 'package:material_ui/material_ui.dart';

import '../data/sample_sales_data.dart';
import '../utils/source_launcher.dart';

/// Feature 9: Interactive Filter Builder, Bottom Filter Panel & Runtime Filter API
///
/// Demonstrates:
/// - Default initial filter expression applied on startup
/// - Bottom Filter Panel with enable/disable checkbox, click-to-edit expression, and Clear
/// - Toggling `showFilterPanel`, `showFilterBuilderButton`, and `filterSyncEnabled`
/// - Custom operations (`Is Zero`, `Weekends`, `High Value (> $1,000)`)
/// - Programmatic data-source pre-filter (`controller.filter(expr)`) preserved across UI Clear
class FilterBuilderExamplePage extends StatefulWidget {
  final bool isDarkMode;
  final VoidCallback onToggleTheme;

  const FilterBuilderExamplePage({
    super.key,
    required this.isDarkMode,
    required this.onToggleTheme,
  });

  @override
  State<FilterBuilderExamplePage> createState() =>
      _FilterBuilderExamplePageState();
}

class _FilterBuilderExamplePageState extends State<FilterBuilderExamplePage> {
  late final FitGridPlusController _controller;
  late final LocalFitGridPlusDataSource _dataSource;

  bool _showFilterPanel = true;
  bool _showFilterBuilderButton = true;
  bool _filterSyncEnabled = true;

  static final List<dynamic> _defaultFilterExpression = [
    ['Sales', '>', 500],
    'and',
    [
      'Region',
      'anyof',
      ['North America', 'Europe'],
    ],
  ];

  static final List<dynamic> _programmaticPreFilter = [
    ['Sales', '>', 200],
    'and',
    ['Sales', '<=', 2000],
  ];

  late final FitGridPlusFilterBuilderOptions _filterBuilderOptions;

  @override
  void initState() {
    super.initState();
    _controller = FitGridPlusController();
    _dataSource = LocalFitGridPlusDataSource(
      columns: SampleSalesData.superstoreColumns,
      initialData: SampleSalesData.generateSuperstore1000(count: 1000),
    );

    _filterBuilderOptions = FitGridPlusFilterBuilderOptions(
      customOperations: [
        FitGridPlusCustomFilterOperation(
          name: 'isZero',
          caption: 'Is Zero',
          dataTypes: const {
            FitGridPlusColumnType.number,
            FitGridPlusColumnType.currency,
          },
          hasValue: false,
          icon: Icons.exposure_zero_rounded,
          calculateFilterExpression: (_, col) => [col.field, '=', 0],
        ),
        FitGridPlusCustomFilterOperation(
          name: 'weekends',
          caption: 'Weekends',
          dataTypes: const {
            FitGridPlusColumnType.date,
            FitGridPlusColumnType.datetime,
          },
          hasValue: false,
          icon: Icons.weekend_outlined,
          evaluate: (cellValue, _, _, _) {
            final dt = cellValue is DateTime
                ? cellValue
                : DateTime.tryParse(cellValue?.toString() ?? '');
            if (dt == null) return false;
            return dt.weekday == DateTime.saturday ||
                dt.weekday == DateTime.sunday;
          },
        ),
        FitGridPlusCustomFilterOperation(
          name: 'highValue',
          caption: 'High Value (> \$1,000)',
          dataTypes: const {FitGridPlusColumnType.currency},
          hasValue: false,
          icon: Icons.trending_up_rounded,
          calculateFilterExpression: (_, col) => [col.field, '>', 1000],
        ),
      ],
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _dataSource.dispose();
    super.dispose();
  }

  void _toggleDataSourcePreFilter() {
    if (_controller.dataSourceFilter != null) {
      _controller.clearFilter('dataSource');
    } else {
      _controller.filter(_programmaticPreFilter);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildControlsBar(context, theme, colorScheme),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: FitGridPlus(
                  dataSource: _dataSource,
                  controller: _controller,
                  showFilterPanel: _showFilterPanel,
                  showFilterBuilderButton: _showFilterBuilderButton,
                  filterSyncEnabled: _filterSyncEnabled,
                  initialFilterValue: _defaultFilterExpression,
                  filterBuilderOptions: _filterBuilderOptions,
                  filterBuilderPopupOptions:
                      const FitGridPlusFilterBuilderPopupOptions(
                        title: 'Filter Builder',
                        showExpressionPreview: true,
                      ),
                ),
              ),
            ),
            _buildLiveStatusFooter(context, colorScheme),
          ],
        ),
      ),
    );
  }

  Widget _buildControlsBar(
    BuildContext context,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: colorScheme.outlineVariant.withAlpha(80),
          ),
        ),
      ),
      child: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final hasPreFilter = _controller.dataSourceFilter != null;
          return Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.filter_list_rounded,
                    color: colorScheme.primary,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Interactive Filter Builder & Panel',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              FilledButton.tonalIcon(
                icon: const Icon(Icons.tune_rounded, size: 16),
                label: const Text('Open Filter Builder'),
                onPressed: () => _controller.showFilterBuilderDialog(context),
              ),
              OutlinedButton.icon(
                icon: Icon(
                  hasPreFilter ? Icons.lock_open_rounded : Icons.lock_outline,
                  size: 16,
                  color: hasPreFilter ? colorScheme.primary : null,
                ),
                label: Text(
                  hasPreFilter
                      ? 'Clear Pre-Filter (\$200 < Sales <= \$2,000)'
                      : 'Apply DataSource Pre-Filter (\$200 < Sales <= \$2,000)',
                ),
                onPressed: _toggleDataSourcePreFilter,
              ),
              _buildToggleChip(
                label: 'Filter Panel',
                value: _showFilterPanel,
                onChanged: (v) => setState(() => _showFilterPanel = v),
              ),
              _buildToggleChip(
                label: 'Toolbar Icon',
                value: _showFilterBuilderButton,
                onChanged: (v) => setState(() => _showFilterBuilderButton = v),
              ),
              _buildToggleChip(
                label: 'Sync Filter Row',
                value: _filterSyncEnabled,
                onChanged: (v) => setState(() => _filterSyncEnabled = v),
              ),
              const ExampleSourceButton(
                relativeFilePath:
                    'example/lib/examples/filter_builder_example.dart',
                label: 'Source',
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildToggleChip({
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return FilterChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      selected: value,
      onSelected: onChanged,
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _buildLiveStatusFooter(BuildContext context, ColorScheme colorScheme) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final combined = _controller.getCombinedFilter();
        final exprText = combined == null
            ? 'null (all rows shown)'
            : jsonEncode(combined);
        final matched = _controller.viewRows.length;
        final total = _controller.rows.length;

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
            border: Border(
              top: BorderSide(
                color: colorScheme.outlineVariant.withAlpha(80),
              ),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$matched / $total rows',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Combined Filter: $exprText',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontFamily: 'monospace',
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
