import 'package:fitgrid_plus/fitgrid_plus.dart';
import 'package:material_ui/material_ui.dart';

/// Feature 10: Events Lifecycle & Custom Column Editors
///
/// Demonstrates:
/// - Unified `FitGridPlusEvents` covering interaction, focus, selection, filter,
///   sort, grouping, paging, context menu customization, and editing lifecycle.
/// - Cancelable guards (`onEditingStart`, `onRowValidating`, `onEditCanceling`,
///   `onRowRemoving`).
/// - Custom column editors (`customEditorBuilder`) across Cell, Row, and Form modes.
/// - Dynamic cascading options via `onEditorPreparing`.
class EventsAndCustomEditorsExamplePage extends StatefulWidget {
  final bool isDarkMode;
  final VoidCallback onToggleTheme;

  const EventsAndCustomEditorsExamplePage({
    super.key,
    required this.isDarkMode,
    required this.onToggleTheme,
  });

  @override
  State<EventsAndCustomEditorsExamplePage> createState() =>
      _EventsAndCustomEditorsExamplePageState();
}

class _EventLogEntry {
  final String time;
  final String category;
  final String name;
  final String details;
  final Color color;

  const _EventLogEntry({
    required this.time,
    required this.category,
    required this.name,
    required this.details,
    required this.color,
  });
}

class _EventsAndCustomEditorsExamplePageState
    extends State<EventsAndCustomEditorsExamplePage> {
  static const Map<String, List<String>> _subCategoriesByCategory = {
    'Technology': ['Phones', 'Laptops', 'Accessories', 'Monitors'],
    'Furniture': ['Chairs', 'Tables', 'Bookcases', 'Desks'],
    'Office Supplies': ['Binders', 'Paper', 'Storage', 'Labels'],
  };

  late final FitGridPlusController _controller;
  late LocalFitGridPlusDataSource _dataSource;

  FitGridPlusEditMode _editMode = FitGridPlusEditMode.cell;
  bool _lockCompletedRows = true;
  bool _enforceMaxDiscount = true;
  bool _blockCancelWithChanges = false;
  bool _showEventLog = true;
  String _logFilter = 'All';

  final List<_EventLogEntry> _eventLog = [];

  @override
  void initState() {
    super.initState();
    _controller = FitGridPlusController();
    _dataSource = LocalFitGridPlusDataSource(
      columns: _buildColumns(),
      initialData: _createInitialRows(),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _createInitialRows() => [
    {
      'id': 1001,
      'product': 'ProBook 16 Workstation',
      'category': 'Technology',
      'subCategory': 'Laptops',
      'status': 'Pending',
      'price': 1899.0,
      'discount': 10,
      'rating': 5,
      'notes': 'Priority enterprise order',
    },
    {
      'id': 1002,
      'product': 'Ergonomic Mesh Chair',
      'category': 'Furniture',
      'subCategory': 'Chairs',
      'status': 'Completed',
      'price': 449.0,
      'discount': 5,
      'rating': 4,
      'notes': 'Delivered & signed',
    },
    {
      'id': 1003,
      'product': '4K USB-C Display 27"',
      'category': 'Technology',
      'subCategory': 'Monitors',
      'status': 'Draft',
      'price': 529.0,
      'discount': 15,
      'rating': 5,
      'notes': 'Awaiting warehouse check',
    },
    {
      'id': 1004,
      'product': 'Executive Standing Desk',
      'category': 'Furniture',
      'subCategory': 'Desks',
      'status': 'Pending',
      'price': 780.0,
      'discount': 20,
      'rating': 4,
      'notes': 'Oak top finish',
    },
    {
      'id': 1005,
      'product': 'Archival Ring Binders (24pk)',
      'category': 'Office Supplies',
      'subCategory': 'Binders',
      'status': 'Completed',
      'price': 64.0,
      'discount': 0,
      'rating': 3,
      'notes': 'Standard stock replenishment',
    },
    {
      'id': 1006,
      'product': 'Wireless Noise-Canceling Dock',
      'category': 'Technology',
      'subCategory': 'Accessories',
      'status': 'Draft',
      'price': 195.0,
      'discount': 25,
      'rating': 4,
      'notes': 'Bundle discount eligible',
    },
    {
      'id': 1007,
      'product': 'Modular Bookcase Trio',
      'category': 'Furniture',
      'subCategory': 'Bookcases',
      'status': 'Pending',
      'price': 620.0,
      'discount': 12,
      'rating': 5,
      'notes': 'Assembly included',
    },
    {
      'id': 1008,
      'product': 'Premium Cotton Paper Reams',
      'category': 'Office Supplies',
      'subCategory': 'Paper',
      'status': 'Draft',
      'price': 48.0,
      'discount': 5,
      'rating': 4,
      'notes': 'A4 120gsm',
    },
  ];

  List<FitGridPlusColumn> _buildColumns() => [
    const FitGridPlusColumn(
      field: 'id',
      title: 'ID',
      type: FitGridPlusColumnType.number,
      width: 72,
      editable: false,
    ),
    const FitGridPlusColumn(
      field: 'product',
      title: 'Product',
      width: 210,
      editable: true,
      required: true,
      editorIndex: 0,
    ),
    FitGridPlusColumn(
      field: 'category',
      title: 'Category',
      type: FitGridPlusColumnType.select,
      selectOptions: const ['Technology', 'Furniture', 'Office Supplies'],
      width: 145,
      editable: true,
      required: true,
      editorIndex: 1,
      onChanged: (value, draftRow) {
        final allowed = _subCategoriesByCategory[value?.toString()] ?? const [];
        if (!allowed.contains(draftRow['subCategory'])) {
          draftRow['subCategory'] = allowed.isNotEmpty ? allowed.first : null;
        }
      },
    ),
    const FitGridPlusColumn(
      field: 'subCategory',
      title: 'Sub-Category',
      type: FitGridPlusColumnType.select,
      selectOptions: [
        'Phones',
        'Laptops',
        'Accessories',
        'Monitors',
        'Chairs',
        'Tables',
        'Bookcases',
        'Desks',
        'Binders',
        'Paper',
        'Storage',
        'Labels',
      ],
      width: 145,
      editable: true,
      editorIndex: 2,
    ),
    const FitGridPlusColumn(
      field: 'status',
      title: 'Status',
      type: FitGridPlusColumnType.select,
      selectOptions: ['Draft', 'Pending', 'Completed'],
      width: 120,
      editable: true,
      editorIndex: 3,
    ),
    const FitGridPlusColumn(
      field: 'price',
      title: 'Price',
      type: FitGridPlusColumnType.currency,
      width: 110,
      editable: true,
      editorIndex: 4,
    ),
    FitGridPlusColumn(
      field: 'discount',
      title: 'Discount (%)',
      type: FitGridPlusColumnType.number,
      width: 175,
      editable: true,
      editorIndex: 5,
      customEditorBuilder: (context, ctx) {
        final current = ((ctx.value as num?)?.toDouble() ?? 0.0).clamp(
          0.0,
          50.0,
        );
        final theme = Theme.of(context);
        final sliderRow = Row(
          children: [
            Expanded(
              child: Slider(
                value: current,
                min: 0,
                max: 50,
                divisions: 50,
                onChanged: (ctx.disabled || ctx.readOnly)
                    ? null
                    : (v) => ctx.onChanged(v.round()),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: current > 30
                    ? Colors.red.withValues(alpha: 0.15)
                    : theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '${current.round()}%',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: current > 30
                      ? Colors.redAccent
                      : theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ),
            if (ctx.mode == FitGridPlusEditMode.cell)
              IconButton(
                tooltip: 'Apply Discount',
                icon: const Icon(Icons.check, size: 16, color: Colors.green),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                onPressed: ctx.onCommit,
              ),
          ],
        );

        if (ctx.mode == FitGridPlusEditMode.form) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${ctx.column.title} (Custom Slider Editor)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              sliderRow,
              if (ctx.errorText != null)
                Text(
                  ctx.errorText!,
                  style: TextStyle(
                    color: theme.colorScheme.error,
                    fontSize: 12,
                  ),
                ),
            ],
          );
        }
        return sliderRow;
      },
    ),
    FitGridPlusColumn(
      field: 'rating',
      title: 'Rating',
      type: FitGridPlusColumnType.number,
      width: 160,
      editable: true,
      editorIndex: 6,
      cellBuilder: (context, row, rowIndex) {
        final stars = ((row['rating'] as num?)?.toInt() ?? 0).clamp(0, 5);
        return Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(
              5,
              (i) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Icon(
                  i < stars ? Icons.star_rounded : Icons.star_border_rounded,
                  size: 18,
                  color: i < stars
                      ? Colors.amber.shade700
                      : Colors.grey.shade400,
                ),
              ),
            ),
          ),
        );
      },
      customEditorBuilder: (context, ctx) {
        final stars = ((ctx.value as num?)?.toInt() ?? 0).clamp(0, 5);
        final starRow = Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(5, (i) {
            final starValue = i + 1;
            return Tooltip(
              message: 'Rate $starValue / 5',
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: (ctx.disabled || ctx.readOnly)
                    ? null
                    : () {
                        ctx.onChanged(starValue);
                        if (ctx.mode == FitGridPlusEditMode.cell) {
                          ctx.onCommit?.call();
                        }
                      },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 2,
                    vertical: 4,
                  ),
                  child: Icon(
                    starValue <= stars
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    size: ctx.mode == FitGridPlusEditMode.form ? 24 : 18,
                    color: starValue <= stars
                        ? Colors.amber.shade700
                        : Colors.grey.shade400,
                  ),
                ),
              ),
            );
          }),
        );

        if (ctx.mode == FitGridPlusEditMode.form) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${ctx.column.title} (Custom Star Editor) — $stars/5',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              starRow,
            ],
          );
        }
        return Center(child: starRow);
      },
    ),
    const FitGridPlusColumn(
      field: 'notes',
      title: 'Notes',
      width: 220,
      editable: true,
      editorIndex: 7,
    ),
  ];

  void _recordEvent(String category, String name, String details, Color color) {
    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    final ss = now.second.toString().padLeft(2, '0');
    final ms = (now.millisecond ~/ 10).toString().padLeft(2, '0');
    final entry = _EventLogEntry(
      time: '$hh:$mm:$ss.$ms',
      category: category,
      name: name,
      details: details,
      color: color,
    );
    if (!mounted) return;
    setState(() {
      _eventLog.insert(0, entry);
      if (_eventLog.length > 150) {
        _eventLog.removeLast();
      }
    });
  }

  void _updateEditMode(FitGridPlusEditMode mode) {
    setState(() => _editMode = mode);
    _controller.setEditingOptions(
      _controller.editingOptions.copyWith(mode: mode),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isWide = MediaQuery.sizeOf(context).width >= 1000;

    final filteredLog = _logFilter == 'All'
        ? _eventLog
        : _eventLog.where((e) => e.category == _logFilter).toList();

    final grid = FitGridPlus(
      controller: _controller,
      dataSource: _dataSource,
      editingOptions: FitGridPlusEditingOptions(
        enabled: true,
        mode: _editMode,
        allowAdding: true,
        allowUpdating: true,
        allowDeleting: true,
        formLayout: const FitGridPlusFormLayout.grid(columns: 2),
      ),
      events: FitGridPlusEvents(
        onContentReady: (e) => _recordEvent(
          'Data',
          'onContentReady',
          '${e.visibleRows}/${e.totalRows} rows ready',
          Colors.teal,
        ),
        onCellClick: (e) => _recordEvent(
          'Interaction',
          'onCellClick',
          'row #${e.rowIndex}, ${e.field}=${e.value}',
          Colors.blue,
        ),
        onRowClick: (e) => _recordEvent(
          'Interaction',
          'onRowClick',
          'row #${e.rowIndex} (${e.row['product']})',
          Colors.indigo,
        ),
        onSelectionChanged: (e) => _recordEvent(
          'Interaction',
          'onSelectionChanged',
          '${e.selectedRowIndices.length} selected (+${e.currentSelectedRowIndices.length} / -${e.currentDeselectedRowIndices.length})',
          Colors.deepPurple,
        ),
        onFocusedCellChanged: (e) => _recordEvent(
          'Interaction',
          'onFocusedCellChanged',
          'row #${e.rowIndex}, field=${e.field}',
          Colors.cyan,
        ),
        onSortingChanged: (e) => _recordEvent(
          'Query',
          'onSortingChanged',
          e.primaryField == null
              ? 'Cleared sort'
              : '${e.primaryField} (${e.descending ? "DESC" : "ASC"})',
          Colors.orange,
        ),
        onGroupingChanged: (e) => _recordEvent(
          'Query',
          'onGroupingChanged',
          e.groupFields.isEmpty ? 'No grouping' : e.groupFields.join(' → '),
          Colors.orange,
        ),
        onFilterChanged: (e) => _recordEvent(
          'Query',
          'onFilterChanged',
          'source=${e.source.name}, visible=${e.visibleRowCount}',
          Colors.amber.shade800,
        ),
        onSearchChanged: (e) => _recordEvent(
          'Query',
          'onSearchChanged',
          '"${e.query}" (${e.visibleRowCount} rows)',
          Colors.amber.shade800,
        ),
        onContextMenuPreparing: (e) {
          if (e.row != null) {
            e.items.add(const PopupMenuDivider());
            e.items.add(
              PopupMenuItem<void>(
                onTap: () => _recordEvent(
                  'Interaction',
                  'Custom Menu Action',
                  'Inspect "${e.row!['product']}"',
                  Colors.blueGrey,
                ),
                child: const Row(
                  children: [
                    Icon(Icons.bolt, size: 18),
                    SizedBox(width: 8),
                    Text('Log Row Snapshot'),
                  ],
                ),
              ),
            );
          }
          _recordEvent(
            'Interaction',
            'onContextMenuPreparing',
            'row #${e.rowIndex}, items=${e.items.length}',
            Colors.blueGrey,
          );
        },
        onInitNewRow: (e) {
          final maxId = _controller.rows.fold<int>(
            1000,
            (prev, r) => (r['id'] is int && (r['id'] as int) > prev)
                ? r['id'] as int
                : prev,
          );
          e.data['id'] = maxId + 1;
          e.data['category'] = 'Technology';
          e.data['subCategory'] = 'Laptops';
          e.data['status'] = 'Draft';
          e.data['price'] = 99.0;
          e.data['discount'] = 0;
          e.data['rating'] = 4;
          _recordEvent(
            'Edit',
            'onInitNewRow',
            'Defaulted id=${e.data['id']}, category=Technology',
            Colors.green,
          );
        },
        onEditingStart: (e) {
          if (_lockCompletedRows && e.row['status'] == 'Completed') {
            e.cancel = true;
            _recordEvent(
              'Edit',
              'onEditingStart [CANCELED]',
              'Locked Completed row #${e.rowIndex}',
              Colors.redAccent,
            );
            return;
          }
          _recordEvent(
            'Edit',
            'onEditingStart',
            'row #${e.rowIndex}${e.field != null ? " (${e.field})" : ""} mode=${e.mode.name}',
            Colors.green,
          );
        },
        onEditorPreparing: (e) {
          if (e.field == 'subCategory') {
            final cat = e.row['category']?.toString() ?? 'Technology';
            final items =
                _subCategoriesByCategory[cat] ?? const ['Accessories'];
            e.editorOptions = {...?e.editorOptions, 'items': items};
          }
          if (_lockCompletedRows &&
              e.row['status'] == 'Completed' &&
              e.field != 'notes') {
            e.readOnly = true;
          }
          _recordEvent(
            'Edit',
            'onEditorPreparing',
            '${e.field} (${e.mode.name})${e.field == "subCategory" ? " → cascading items" : ""}',
            Colors.lightGreen.shade700,
          );
        },
        onRowValidating: (e) {
          if (_enforceMaxDiscount) {
            final disc = (e.newData['discount'] as num?)?.toDouble() ?? 0.0;
            if (disc > 30) {
              e.isValid = false;
              e.brokenRules['discount'] =
                  'Discount cannot exceed 30% (got ${disc.round()}%)';
              e.errorText = e.brokenRules['discount'];
            }
          }
          _recordEvent(
            'Edit',
            'onRowValidating',
            e.isValid ? 'Passed' : 'Failed: ${e.errorText}',
            e.isValid ? Colors.green : Colors.redAccent,
          );
        },
        onSaving: (e) => _recordEvent(
          'Edit',
          'onSaving',
          'type=${e.changeType.name}, changes=${e.changes.keys.toList()}',
          Colors.green.shade700,
        ),
        onRowInserting: (e) => _recordEvent(
          'Edit',
          'onRowInserting',
          'product=${e.data['product']}',
          Colors.green.shade700,
        ),
        onRowInserted: (e) => _recordEvent(
          'Edit',
          'onRowInserted',
          'id=${e.data['id']} at #${e.rowIndex}',
          Colors.green.shade800,
        ),
        onRowUpdating: (e) => _recordEvent(
          'Edit',
          'onRowUpdating',
          'row #${e.rowIndex} keys=${e.changes.keys.toList()}',
          Colors.green.shade700,
        ),
        onRowUpdated: (e) => _recordEvent(
          'Edit',
          'onRowUpdated',
          'row #${e.rowIndex} (${e.data['product']})',
          Colors.green.shade800,
        ),
        onRowRemoving: (e) => _recordEvent(
          'Edit',
          'onRowRemoving',
          'row #${e.rowIndex} (${e.row['product']})',
          Colors.deepOrange,
        ),
        onRowRemoved: (e) => _recordEvent(
          'Edit',
          'onRowRemoved',
          'Removed "${e.row['product']}"',
          Colors.deepOrange,
        ),
        onSaved: (e) => _recordEvent(
          'Edit',
          'onSaved',
          'Committed ${e.changeType.name} on row #${e.rowIndex}',
          Colors.green.shade900,
        ),
        onEditCanceling: (e) {
          if (_blockCancelWithChanges && e.changes.isNotEmpty) {
            e.cancel = true;
            _recordEvent(
              'Edit',
              'onEditCanceling [BLOCKED]',
              'Blocked cancel with ${e.changes.length} pending changes',
              Colors.redAccent,
            );
            return;
          }
          _recordEvent(
            'Edit',
            'onEditCanceling',
            'row #${e.rowIndex}, pending=${e.changes.length}',
            Colors.grey,
          );
        },
        onEditCanceled: (e) => _recordEvent(
          'Edit',
          'onEditCanceled',
          'row #${e.rowIndex}, isNewRow=${e.isNewRow}',
          Colors.grey.shade700,
        ),
        onDataErrorOccurred: (e) => _recordEvent(
          'Data',
          'onDataErrorOccurred',
          '${e.operation.name}: ${e.error}',
          Colors.red,
        ),
      ),
    );

    final logPanel = Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        border: Border(
          left: isWide
              ? BorderSide(
                  color: theme.colorScheme.outlineVariant.withAlpha(90),
                )
              : BorderSide.none,
          top: !isWide
              ? BorderSide(
                  color: theme.colorScheme.outlineVariant.withAlpha(90),
                )
              : BorderSide.none,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 8, 6),
            child: Row(
              children: [
                Icon(
                  Icons.timeline_rounded,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Live Event Log (${filteredLog.length})',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.clear_all, size: 16),
                  label: const Text('Clear'),
                  onPressed: () => setState(() => _eventLog.clear()),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: Row(
              children: ['All', 'Interaction', 'Edit', 'Query', 'Data']
                  .map(
                    (cat) => Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(
                          cat,
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        selected: _logFilter == cat,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) => setState(() => _logFilter = cat),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: filteredLog.isEmpty
                ? Center(
                    child: Text(
                      'Click, sort, filter, or edit cells to observe events.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(8),
                    itemCount: filteredLog.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 4),
                    itemBuilder: (context, idx) {
                      final ev = filteredLog[idx];
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: ev.color.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: ev.color.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    ev.name,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: ev.color,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  ev.time,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              ev.details,
                              style: const TextStyle(fontSize: 11.5),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLow,
            border: Border(
              bottom: BorderSide(
                color: theme.colorScheme.outlineVariant.withAlpha(80),
              ),
            ),
          ),
          child: Wrap(
            spacing: 16,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Edit Mode:',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  SegmentedButton<FitGridPlusEditMode>(
                    segments: const [
                      ButtonSegment(
                        value: FitGridPlusEditMode.cell,
                        label: Text('Cell'),
                      ),
                      ButtonSegment(
                        value: FitGridPlusEditMode.row,
                        label: Text('Row'),
                      ),
                      ButtonSegment(
                        value: FitGridPlusEditMode.form,
                        label: Text('Form'),
                      ),
                    ],
                    selected: {_editMode},
                    onSelectionChanged: (sel) => _updateEditMode(sel.first),
                  ),
                ],
              ),
              FilterChip(
                label: const Text('Lock "Completed" (onEditingStart)'),
                selected: _lockCompletedRows,
                onSelected: (v) => setState(() => _lockCompletedRows = v),
              ),
              FilterChip(
                label: const Text('Discount <= 30% (onRowValidating)'),
                selected: _enforceMaxDiscount,
                onSelected: (v) => setState(() => _enforceMaxDiscount = v),
              ),
              FilterChip(
                label: const Text('Block Cancel w/ Edits (onEditCanceling)'),
                selected: _blockCancelWithChanges,
                onSelected: (v) => setState(() => _blockCancelWithChanges = v),
              ),
              FilterChip(
                label: const Text('Event Log Panel'),
                selected: _showEventLog,
                onSelected: (v) => setState(() => _showEventLog = v),
              ),
            ],
          ),
        ),
        Expanded(
          child: !_showEventLog
              ? grid
              : (isWide
                    ? Row(
                        children: [
                          Expanded(flex: 7, child: grid),
                          SizedBox(width: 340, child: logPanel),
                        ],
                      )
                    : Column(
                        children: [
                          Expanded(flex: 6, child: grid),
                          SizedBox(height: 220, child: logPanel),
                        ],
                      )),
        ),
      ],
    );
  }
}
