# FitGrid Plus Quick Start Example

A minimal, copy-pasteable example using `TypedFitGridPlusDataSource<T>`, inline editing with Undo/Redo (`Ctrl+Z` / `Ctrl+Y`), `F2` keyboard editing, Column Chooser & Pinning, CSV/Excel export, and localization (`FitGridPlusStrings` / `FitGridPlusStringsDe`).

```dart
import 'package:fitgrid_plus/fitgrid_plus.dart';
import 'package:material_ui/material_ui.dart';

class Order {
  final int id;
  final String customer;
  final double amount;
  final String status;

  const Order({
    required this.id,
    required this.customer,
    required this.amount,
    required this.status,
  });

  Order copyWith({
    int? id,
    String? customer,
    double? amount,
    String? status,
  }) => Order(
    id: id ?? this.id,
    customer: customer ?? this.customer,
    amount: amount ?? this.amount,
    status: status ?? this.status,
  );
}

void main() => runApp(const MaterialApp(home: OrdersGridPage()));

class OrdersGridPage extends StatefulWidget {
  const OrdersGridPage({super.key});

  @override
  State<OrdersGridPage> createState() => _OrdersGridPageState();
}

class _OrdersGridPageState extends State<OrdersGridPage> {
  final _controller = FitGridPlusController();
  late final TypedFitGridPlusDataSource<Order> _dataSource;

  @override
  void initState() {
    super.initState();
    _dataSource = TypedFitGridPlusDataSource<Order>(
      columns: const [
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
          width: 200,
          editable: true,
          required: true,
        ),
        FitGridPlusColumn(
          field: 'amount',
          title: 'Amount',
          type: FitGridPlusColumnType.currency,
          width: 140,
          editable: true,
        ),
        FitGridPlusColumn(
          field: 'status',
          title: 'Status',
          type: FitGridPlusColumnType.select,
          selectOptions: ['Pending', 'Processing', 'Delivered'],
          width: 150,
          editable: true,
          isGroupable: true,
        ),
      ],
      items: const [
        Order(id: 1001, customer: 'Acme Corp', amount: 1250.0, status: 'Delivered'),
        Order(id: 1002, customer: 'Globex Inc', amount: 840.5, status: 'Processing'),
        Order(id: 1003, customer: 'Soylent Corp', amount: 2300.0, status: 'Pending'),
      ],
      idOf: (order) => order.id,
      toMap: (order) => {
        'id': order.id,
        'customer': order.customer,
        'amount': order.amount,
        'status': order.status,
      },
      fromMap: (map, prev) => Order(
        id: (map['id'] as num?)?.toInt() ?? prev?.id ?? 0,
        customer: map['customer']?.toString() ?? prev?.customer ?? '',
        amount: (map['amount'] as num?)?.toDouble() ?? prev?.amount ?? 0.0,
        status: map['status']?.toString() ?? prev?.status ?? 'Pending',
      ),
      onItemsChanged: (updated) {
        debugPrint('Updated typed models: ${updated.length}');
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
    return Scaffold(
      appBar: AppBar(title: const Text('FitGrid Plus v1.0')),
      body: FitGridPlus(
        controller: _controller,
        dataSource: _dataSource,
        showToolbar: true,
        showColumnChooserButton: true,
        enableUndoRedo: true,
        cellSelection: true,
        showSelectionStatusBar: true,
        // Swap with `const FitGridPlusStringsDe()` for German localization.
        strings: const FitGridPlusStrings(),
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
