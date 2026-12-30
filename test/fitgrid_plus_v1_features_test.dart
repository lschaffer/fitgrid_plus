import 'package:fitgrid_plus/fitgrid_plus.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _TestOrder {
  final int id;
  final String customer;
  final double amount;

  const _TestOrder({
    required this.id,
    required this.customer,
    required this.amount,
  });
}

void main() {
  const sampleColumns = [
    FitGridPlusColumn(
      field: 'id',
      title: 'Order ID',
      type: FitGridPlusColumnType.number,
      editable: false,
    ),
    FitGridPlusColumn(
      field: 'customer',
      title: 'Customer',
      type: FitGridPlusColumnType.text,
      editable: true,
    ),
    FitGridPlusColumn(
      field: 'amount',
      title: 'Amount',
      type: FitGridPlusColumnType.currency,
      editable: true,
    ),
  ];

  TypedFitGridPlusDataSource<_TestOrder> createTypedSource({
    ValueChanged<List<_TestOrder>>? onItemsChanged,
  }) {
    return TypedFitGridPlusDataSource<_TestOrder>(
      columns: sampleColumns,
      items: const [
        _TestOrder(id: 1, customer: 'Acme, "Inc."', amount: 100.0),
        _TestOrder(id: 2, customer: 'Globex', amount: 250.5),
        _TestOrder(id: 3, customer: 'Soylent', amount: 420.0),
      ],
      idOf: (o) => o.id,
      toMap: (o) => {'id': o.id, 'customer': o.customer, 'amount': o.amount},
      fromMap: (map, prev) => _TestOrder(
        id: (map['id'] as num?)?.toInt() ?? prev?.id ?? 0,
        customer: map['customer']?.toString() ?? prev?.customer ?? '',
        amount: (map['amount'] as num?)?.toDouble() ?? prev?.amount ?? 0.0,
      ),
      onItemsChanged: onItemsChanged,
    );
  }

  group('TypedFitGridPlusDataSource<T>', () {
    test('converts items to rows and syncs edits back to typed items', () {
      List<_TestOrder>? latest;
      final ds = createTypedSource(onItemsChanged: (items) => latest = items);
      addTearDown(ds.dispose);

      expect(ds.items.length, 3);
      expect(ds.data.first['customer'], 'Acme, "Inc."');
      expect(ds.itemAt(1)?.customer, 'Globex');
      expect(ds.itemAt(99), isNull);

      final updatedRows = ds.data
          .map((r) => Map<String, dynamic>.from(r))
          .toList();
      updatedRows[1]['amount'] = 999.0;
      ds.setData(updatedRows);

      expect(ds.items[1].amount, 999.0);
      expect(latest?[1].amount, 999.0);

      ds.setItems(const [_TestOrder(id: 10, customer: 'Initech', amount: 50)]);
      expect(ds.items.length, 1);
      expect(ds.data.single['customer'], 'Initech');
      expect(latest?.single.id, 10);
    });
  });

  group('Undo/Redo, Column Pinning/Reorder, and CSV Export', () {
    testWidgets(
      'supports undo/redo across cell edit and delete, synced with typed source',
      (tester) async {
        final controller = FitGridPlusController();
        final ds = createTypedSource();
        addTearDown(() {
          controller.dispose();
          ds.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 900,
                height: 600,
                child: FitGridPlus(
                  controller: controller,
                  dataSource: ds,
                  editingOptions: const FitGridPlusEditingOptions(
                    enabled: true,
                    mode: FitGridPlusEditMode.cell,
                    allowUpdating: true,
                    allowDeleting: true,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(controller.canUndo, isFalse);
        expect(controller.canRedo, isFalse);

        final row = controller.rows[1];
        await controller.commitCellEdit(
          row: row,
          rowIndex: 1,
          column: sampleColumns[1],
          newValue: 'Globex Updated',
        );
        await tester.pumpAndSettle();

        expect(controller.canUndo, isTrue);
        expect(ds.items[1].customer, 'Globex Updated');

        expect(controller.undo(), isTrue);
        await tester.pumpAndSettle();
        expect(ds.items[1].customer, 'Globex');
        expect(controller.canRedo, isTrue);

        expect(controller.redo(), isTrue);
        await tester.pumpAndSettle();
        expect(ds.items[1].customer, 'Globex Updated');

        // Delete & undo
        final deleted = await controller.deleteRow(0);
        await tester.pumpAndSettle();
        expect(deleted, isTrue);
        expect(ds.items.length, 2);

        expect(controller.undo(), isTrue);
        await tester.pumpAndSettle();
        expect(ds.items.length, 3);
        expect(ds.items.first.id, 1);

        controller.clearEditHistory();
        expect(controller.canUndo, isFalse);
        expect(controller.canRedo, isFalse);
      },
    );

    testWidgets(
      'column pinning, reordering, resetColumnLayout, and persistence round-trip',
      (tester) async {
        final controller = FitGridPlusController();
        final ds = createTypedSource();
        addTearDown(() {
          controller.dispose();
          ds.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 900,
                height: 600,
                child: FitGridPlus(controller: controller, dataSource: ds),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        controller.pinColumnLeft('id');
        controller.pinColumnRight('amount');
        expect(controller.columnFreeze('id'), FitGridFreeze.start);
        expect(controller.columnFreeze('amount'), FitGridFreeze.end);

        controller.reorderColumn(0, 3);
        expect(controller.columns.map((c) => c.field).toList(), [
          'customer',
          'amount',
          'id',
        ]);

        final exported = controller.exportSettings();
        expect(exported['columnOrder'], ['customer', 'amount', 'id']);
        expect(exported['columnFreezes'], {'id': 'start', 'amount': 'end'});

        controller.resetColumnLayout();
        expect(controller.columnFreeze('id'), FitGridFreeze.none);
        expect(controller.columnFreeze('amount'), FitGridFreeze.none);

        controller.restoreSettings(exported);
        await tester.pumpAndSettle();
        expect(controller.columns.map((c) => c.field).toList(), [
          'customer',
          'amount',
          'id',
        ]);
        expect(controller.columnFreeze('id'), FitGridFreeze.start);
        expect(controller.columnFreeze('amount'), FitGridFreeze.end);

        // Open Column Chooser dialog and verify controls render
        await tester.tap(find.byTooltip('Columns & Pinning'));
        await tester.pumpAndSettle();
        expect(find.text('3 of 3 visible'), findsOneWidget);
        expect(find.text('Left'), findsOneWidget);
        expect(find.text('Right'), findsOneWidget);
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets('exportCsv escapes RFC-4180 values and respects filteredOnly', (
      tester,
    ) async {
      final controller = FitGridPlusController();
      final ds = createTypedSource();
      addTearDown(() {
        controller.dispose();
        ds.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 900,
              height: 600,
              child: FitGridPlus(controller: controller, dataSource: ds),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final fullCsv = controller.exportCsv(filteredOnly: false);
      expect(fullCsv, contains('Order ID,Customer,Amount'));
      expect(fullCsv, contains('"Acme, ""Inc."""'));

      controller.filter(['customer', '=', 'Globex']);
      await tester.pumpAndSettle();
      final filteredCsv = controller.exportCsv(filteredOnly: true);
      expect(filteredCsv, contains('Globex'));
      expect(filteredCsv, isNot(contains('Soylent')));
    });
  });

  group('FitGridPlusLocalizations', () {
    testWidgets('renders German toolbar and filter panel strings', (
      tester,
    ) async {
      final controller = FitGridPlusController();
      final ds = createTypedSource();
      addTearDown(() {
        controller.dispose();
        ds.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 1000,
              height: 600,
              child: FitGridPlus(
                controller: controller,
                dataSource: ds,
                strings: const FitGridPlusStringsDe(),
                showToolbar: true,
                showFilterPanel: true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Filter erstellen'), findsOneWidget);
      expect(find.text('Suchen...'), findsOneWidget);
      expect(find.byTooltip('Spalten & Fixierung'), findsOneWidget);
      expect(find.byTooltip('Daten exportieren'), findsOneWidget);
    });
  });

  group('ClipboardContentService (Web-safe)', () {
    test('decodes base64 image data URI without dart:io', () async {
      const tinyPngDataUri =
          'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+/p9sAAAAASUVORK5CYII=';

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.getData') {
              return <String, dynamic>{'text': tinyPngDataUri};
            }
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null),
      );

      final payloads = await ClipboardContentService.readClipboard();
      expect(payloads, hasLength(1));
      expect(payloads.first.type, ClipboardContentType.image);
      expect(payloads.first.mimeType, 'image/png');
      expect(payloads.first.bytes, isNotEmpty);
    });
  });
}
