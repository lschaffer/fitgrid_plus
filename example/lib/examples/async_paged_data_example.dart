import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:fitgrid_plus/fitgrid_plus.dart';

import '../data/sample_sales_data.dart';
import '../utils/source_launcher.dart';

/// Feature 8: DevExtreme-Style Async Paged Data Loader
///
/// Demonstrates server-side pagination (`skip` / `take`), multi-column sorting,
/// structured column filtering, global search, and remote CRUD callbacks
/// using [AsyncPagedFitGridPlusDataSource] and [FitGridPlusLoadOptions].
class AsyncPagedDataExamplePage extends StatefulWidget {
  final bool isDarkMode;
  final VoidCallback onToggleTheme;

  const AsyncPagedDataExamplePage({
    super.key,
    required this.isDarkMode,
    required this.onToggleTheme,
  });

  @override
  State<AsyncPagedDataExamplePage> createState() =>
      _AsyncPagedDataExamplePageState();
}

class _AsyncPagedDataExamplePageState extends State<AsyncPagedDataExamplePage> {
  late final FitGridPlusController _controller;
  late final AsyncPagedFitGridPlusDataSource _dataSource;
  late List<Map<String, dynamic>> _serverDatabase;

  int _simulatedLatencyMs = 240;
  int _requestCounter = 0;
  FitGridPlusLoadOptions? _lastRequestOptions;
  int _lastReturnedCount = 0;
  int _lastTotalCount = 0;
  bool _showDevExtremePayload = false;

  @override
  void initState() {
    super.initState();
    _controller = FitGridPlusController();
    _serverDatabase = SampleSalesData.generateSuperstore1000(count: 2500);

    final columns = SampleSalesData.superstoreColumns;

    _dataSource = AsyncPagedFitGridPlusDataSource(
      columns: columns,
      initialPageSize: 25,
      keyField: 'OrderID',
      load: (FitGridPlusLoadOptions options) async {
        if (_simulatedLatencyMs > 0) {
          await Future<void>.delayed(
            Duration(milliseconds: _simulatedLatencyMs),
          );
        }
        final result = AsyncPagedFitGridPlusDataSource.executeInMemoryServer(
          _serverDatabase,
          options,
          columns: columns,
        );
        if (mounted) {
          setState(() {
            _requestCounter++;
            _lastRequestOptions = options;
            _lastReturnedCount = result.rows.length;
            _lastTotalCount = result.totalCount;
          });
        }
        return result;
      },
      insert: (Map<String, dynamic> values) async {
        await Future<void>.delayed(Duration(milliseconds: _simulatedLatencyMs));
        final newRow = Map<String, dynamic>.from(values);
        newRow['OrderID'] ??= 'ORD-${10000 + _serverDatabase.length + 1}';
        _serverDatabase.insert(0, newRow);
        return newRow;
      },
      update: (Object key, Map<String, dynamic> values) async {
        await Future<void>.delayed(Duration(milliseconds: _simulatedLatencyMs));
        final idx = _serverDatabase.indexWhere((r) => r['OrderID'] == key);
        if (idx >= 0) {
          _serverDatabase[idx] = {
            ..._serverDatabase[idx],
            ...values,
          };
          return _serverDatabase[idx];
        }
        return values;
      },
      remove: (Object key, Map<String, dynamic> row) async {
        await Future<void>.delayed(Duration(milliseconds: _simulatedLatencyMs));
        _serverDatabase.removeWhere((r) => r['OrderID'] == key);
        return true;
      },
    );

    _controller.setEditingOptions(
      const FitGridPlusEditingOptions(
        enabled: true,
        mode: FitGridPlusEditMode.row,
        allowAdding: true,
        allowUpdating: true,
        allowDeleting: true,
      ),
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildTopControlsBar(context, theme, colorScheme, isDark),
            if (_showDevExtremePayload && _lastRequestOptions != null)
              _buildInspectorPanel(context, theme, colorScheme, isDark),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: FitGridPlus(
                  dataSource: _dataSource,
                  controller: _controller,
                  enablePagination: true,
                  pageSize: 25,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopControlsBar(
    BuildContext context,
    ThemeData theme,
    ColorScheme colorScheme,
    bool isDark,
  ) {
    final opts = _lastRequestOptions;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: colorScheme.outlineVariant.withAlpha(80),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.cloud_sync_rounded,
                    color: colorScheme.primary,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Async Server-Side Paged DataSource (2,500 Server Records)',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer.withAlpha(140),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Requests: #$_requestCounter  •  skip: ${opts?.skip ?? 0}, take: ${opts?.take ?? 25}  •  Showing $_lastReturnedCount of $_lastTotalCount',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Latency: ${_simulatedLatencyMs}ms',
                    style: const TextStyle(fontSize: 12),
                  ),
                  SizedBox(
                    width: 110,
                    child: Slider(
                      value: _simulatedLatencyMs.toDouble(),
                      min: 0,
                      max: 800,
                      divisions: 8,
                      onChanged: (v) =>
                          setState(() => _simulatedLatencyMs = v.round()),
                    ),
                  ),
                ],
              ),
              FilterChip(
                label: const Text('Inspect LoadOptions JSON'),
                selected: _showDevExtremePayload,
                avatar: const Icon(Icons.data_object_rounded, size: 16),
                onSelected: (v) =>
                    setState(() => _showDevExtremePayload = v),
              ),
              const ExampleSourceButton(
                relativeFilePath:
                    'example/lib/examples/async_paged_data_example.dart',
                label: 'Source',
              ),
            ],
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Text(
                  'Server Query Presets:',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 8),
                ActionChip(
                  label: const Text('Filter: Technology + Sort Sales DESC'),
                  onPressed: () {
                    _controller.setFilter(
                      'Category',
                      operator: 'equals',
                      value: 'Technology',
                    );
                    _controller.sort('Sales', descending: true);
                  },
                ),
                const SizedBox(width: 6),
                ActionChip(
                  label: const Text('Filter: Sales > 1000 & Region = West'),
                  onPressed: () {
                    _controller.setFilters([
                      {
                        'field': 'Sales',
                        'operator': 'greaterThan',
                        'value': 1000,
                      },
                      {
                        'field': 'Region',
                        'operator': 'equals',
                        'value': 'West',
                      },
                    ], replace: true);
                  },
                ),
                const SizedBox(width: 6),
                ActionChip(
                  label: const Text('Jump to Page 5'),
                  onPressed: () => _controller.setPage(5),
                ),
                const SizedBox(width: 6),
                ActionChip(
                  label: const Text('Reset All Server Filters'),
                  onPressed: () => _controller.reset(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInspectorPanel(
    BuildContext context,
    ThemeData theme,
    ColorScheme colorScheme,
    bool isDark,
  ) {
    final opts = _lastRequestOptions!;
    final dxJson = const JsonEncoder.withIndent('  ').convert(
      opts.toDevExtremeParams(),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
        border: Border(
          bottom: BorderSide(color: colorScheme.outlineVariant.withAlpha(80)),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DevExtreme LoadOptions Payload (opts.toDevExtremeParams()):',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 4),
                SelectableText(
                  dxJson,
                  style: const TextStyle(
                    fontFamily: 'Consolas',
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'REST Query Params (opts.toRestQueryParameters()):',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.secondary,
                  ),
                ),
                const SizedBox(height: 4),
                SelectableText(
                  const JsonEncoder.withIndent('  ').convert(
                    opts.toRestQueryParameters(),
                  ),
                  style: const TextStyle(
                    fontFamily: 'Consolas',
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
