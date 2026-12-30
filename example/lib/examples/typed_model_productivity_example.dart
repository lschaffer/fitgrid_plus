import 'package:fitgrid_plus/fitgrid_plus.dart';
import 'package:material_ui/material_ui.dart';

/// Strongly typed domain model bound directly to [TypedFitGridPlusDataSource].
class OrderModel {
  final int id;
  final String customer;
  final String region;
  final double revenue;
  final String status;

  const OrderModel({
    required this.id,
    required this.customer,
    required this.region,
    required this.revenue,
    required this.status,
  });

  OrderModel copyWith({
    int? id,
    String? customer,
    String? region,
    double? revenue,
    String? status,
  }) {
    return OrderModel(
      id: id ?? this.id,
      customer: customer ?? this.customer,
      region: region ?? this.region,
      revenue: revenue ?? this.revenue,
      status: status ?? this.status,
    );
  }
}

/// Showcases FitGrid Plus v1.0 features:
/// - [TypedFitGridPlusDataSource] with live two-way domain model sync
/// - Interactive Column Chooser, Reorder & Left/Right Pinning
/// - Edit Undo/Redo (`Ctrl+Z` / `Ctrl+Y`) and `F2` keyboard edit trigger
/// - Live English / German localization switching via [FitGridPlusStrings]
/// - Pure-Dart Excel (.xlsx) & CSV (.csv) export menu
class TypedModelProductivityExamplePage extends StatefulWidget {
  final bool isDarkMode;
  final VoidCallback onToggleTheme;

  const TypedModelProductivityExamplePage({
    super.key,
    required this.isDarkMode,
    required this.onToggleTheme,
  });

  @override
  State<TypedModelProductivityExamplePage> createState() =>
      _TypedModelProductivityExamplePageState();
}

class _TypedModelProductivityExamplePageState
    extends State<TypedModelProductivityExamplePage> {
  final FitGridPlusController _controller = FitGridPlusController();
  late final TypedFitGridPlusDataSource<OrderModel> _dataSource;
  bool _useGerman = false;
  List<OrderModel> _typedSnapshot = const [];

  static const _columns = [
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
      width: 210,
      editable: true,
      required: true,
    ),
    FitGridPlusColumn(
      field: 'region',
      title: 'Region',
      type: FitGridPlusColumnType.select,
      selectOptions: ['North America', 'EMEA', 'APAC', 'LATAM'],
      width: 150,
      editable: true,
      isGroupable: true,
    ),
    FitGridPlusColumn(
      field: 'revenue',
      title: 'Revenue',
      type: FitGridPlusColumnType.currency,
      width: 140,
      editable: true,
      aggregateType: FitGridPlusAggregateType.sum,
    ),
    FitGridPlusColumn(
      field: 'status',
      title: 'Status',
      type: FitGridPlusColumnType.select,
      selectOptions: ['Pending', 'Processing', 'Shipped', 'Delivered'],
      width: 140,
      editable: true,
      isGroupable: true,
    ),
  ];

  @override
  void initState() {
    super.initState();
    final initialItems = const [
      OrderModel(
        id: 5001,
        customer: 'Acme Logistics',
        region: 'North America',
        revenue: 4280.50,
        status: 'Delivered',
      ),
      OrderModel(
        id: 5002,
        customer: 'Nordic Freight GmbH',
        region: 'EMEA',
        revenue: 7920.00,
        status: 'Processing',
      ),
      OrderModel(
        id: 5003,
        customer: 'Pacific Marine Ltd',
        region: 'APAC',
        revenue: 3150.75,
        status: 'Shipped',
      ),
      OrderModel(
        id: 5004,
        customer: 'Andes Supply Co',
        region: 'LATAM',
        revenue: 1940.00,
        status: 'Pending',
      ),
      OrderModel(
        id: 5005,
        customer: 'Alpine Robotics AG',
        region: 'EMEA',
        revenue: 11450.25,
        status: 'Delivered',
      ),
      OrderModel(
        id: 5006,
        customer: 'Helios Energy Inc',
        region: 'North America',
        revenue: 6300.00,
        status: 'Processing',
      ),
    ];
    _typedSnapshot = initialItems;
    _dataSource = TypedFitGridPlusDataSource<OrderModel>(
      columns: _columns,
      items: initialItems,
      idOf: (o) => o.id,
      toMap: (o) => {
        'id': o.id,
        'customer': o.customer,
        'region': o.region,
        'revenue': o.revenue,
        'status': o.status,
      },
      fromMap: (map, prev) => OrderModel(
        id: (map['id'] as num?)?.toInt() ?? prev?.id ?? 0,
        customer: map['customer']?.toString() ?? prev?.customer ?? '',
        region: map['region']?.toString() ?? prev?.region ?? 'EMEA',
        revenue: (map['revenue'] as num?)?.toDouble() ?? prev?.revenue ?? 0.0,
        status: map['status']?.toString() ?? prev?.status ?? 'Pending',
      ),
      onItemsChanged: (updated) {
        if (mounted) {
          setState(() => _typedSnapshot = updated);
        }
      },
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
    final totalRevenue = _typedSnapshot.fold<double>(
      0.0,
      (sum, item) => sum + item.revenue,
    );
    final strings = _useGerman
        ? const FitGridPlusStringsDe()
        : const FitGridPlusStrings();

    return Column(
      children: [
        // Compact v1.0 controls & live typed model readout
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            border: Border(
              bottom: BorderSide(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
          ),
          child: Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Chip(
                    avatar: const Icon(Icons.data_object_rounded, size: 16),
                    label: Text(
                      'Typed List<OrderModel>: ${_typedSnapshot.length} items',
                    ),
                  ),
                  Chip(
                    avatar: const Icon(Icons.attach_money_rounded, size: 16),
                    label: Text(
                      'Model Revenue Sum: \$${totalRevenue.toStringAsFixed(2)}',
                    ),
                  ),
                  ListenableBuilder(
                    listenable: _controller.editHistory,
                    builder: (context, _) => Chip(
                      avatar: const Icon(Icons.history_rounded, size: 16),
                      label: Text(
                        'Undo: ${_controller.editHistory.undoCount} • Redo: ${_controller.editHistory.redoCount}',
                      ),
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: false, label: Text('EN')),
                      ButtonSegment(value: true, label: Text('DE')),
                    ],
                    selected: {_useGerman},
                    onSelectionChanged: (sel) {
                      setState(() => _useGerman = sel.first);
                    },
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.view_column_outlined, size: 16),
                    label: Text(strings.columnChooser),
                    onPressed: () =>
                        _controller.showColumnChooserDialog(context),
                  ),
                  const Text(
                    'Tip: F2 edits • Ctrl+Z/Y undo/redo',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: FitGridPlus(
            controller: _controller,
            dataSource: _dataSource,
            strings: strings,
            showToolbar: true,
            showColumnChooserButton: true,
            enableUndoRedo: true,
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
        ),
      ],
    );
  }
}
