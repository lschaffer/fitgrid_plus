import 'package:fitgrid_plus/fitgrid_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  List<FitGridPlusColumn> makeColumns({
    FitGridPlusCustomEditorBuilder? ratingCustomEditor,
  }) => [
    const FitGridPlusColumn(
      field: 'id',
      title: 'ID',
      type: FitGridPlusColumnType.number,
      editable: false,
      width: 70,
    ),
    const FitGridPlusColumn(
      field: 'name',
      title: 'Product',
      type: FitGridPlusColumnType.text,
      editable: true,
      required: true,
      width: 150,
    ),
    const FitGridPlusColumn(
      field: 'status',
      title: 'Status',
      type: FitGridPlusColumnType.select,
      selectOptions: ['Draft', 'Completed'],
      editable: true,
      width: 110,
    ),
    const FitGridPlusColumn(
      field: 'discount',
      title: 'Discount',
      type: FitGridPlusColumnType.number,
      editable: true,
      width: 100,
    ),
    FitGridPlusColumn(
      field: 'rating',
      title: 'Rating',
      type: FitGridPlusColumnType.number,
      editable: true,
      width: 140,
      customEditorBuilder: ratingCustomEditor,
    ),
  ];

  List<Map<String, dynamic>> makeRows() => [
    {'id': 1, 'name': 'Laptop', 'status': 'Draft', 'discount': 10, 'rating': 4},
    {
      'id': 2,
      'name': 'Desk',
      'status': 'Completed',
      'discount': 5,
      'rating': 5,
    },
    {'id': 3, 'name': 'Chair', 'status': 'Draft', 'discount': 15, 'rating': 3},
  ];

  FitGridPlusController attachController(
    List<FitGridPlusColumn> cols,
    List<Map<String, dynamic>> rows,
  ) {
    final ds = LocalFitGridPlusDataSource(columns: cols, initialData: rows);
    final controller = FitGridPlusController();
    final fitController = FitGridController<Map<String, dynamic>>(
      columns: cols.map((c) => c.toFitGridColumn()).toList(),
      rows: rows,
    );
    controller.attach(
      fitController: fitController,
      columns: cols,
      dataSource: ds,
    );
    return controller;
  }

  group('FitGridPlus Editing & Validation Lifecycle Events', () {
    test('fires exact callback sequence for Add (insert)', () async {
      final order = <String>[];
      final cols = makeColumns();
      final controller = attachController(cols, makeRows());

      controller.setEditingOptions(
        FitGridPlusEditingOptions(
          enabled: true,
          mode: FitGridPlusEditMode.form,
          allowAdding: true,
          beforeSave: (row, changes) {
            order.add('beforeSave');
            return null;
          },
          commit: (col, val) {
            order.add('commit:$col');
          },
          afterSave: (row) {
            order.add('afterSave');
          },
        ),
      );

      controller.setEvents(
        FitGridPlusEvents(
          onInitNewRow: (e) {
            order.add('onInitNewRow');
            e.data['id'] = 99;
            e.data['discount'] = 0;
          },
          onRowValidating: (e) {
            order.add('onRowValidating');
            expect(e.isNewRow, isTrue);
          },
          onSaving: (e) {
            order.add('onSaving:${e.changeType.name}');
          },
          onRowInserting: (e) {
            order.add('onRowInserting');
            e.data['status'] = 'Draft';
          },
          onRowInserted: (e) {
            order.add('onRowInserted:${e.data['name']}');
          },
          onSaved: (e) {
            order.add('onSaved:${e.changeType.name}');
          },
        ),
      );

      controller.startAdd();
      expect(controller.draftRow?['id'], 99);
      controller.updateDraftValue('name', 'Monitor');

      final err = await controller.saveEdit();
      expect(err, isNull);
      expect(
        order,
        containsAllInOrder([
          'onInitNewRow',
          'onRowValidating',
          'beforeSave',
          'onSaving:insert',
          'onRowInserting',
          'commit:id',
          'commit:name',
          'onRowInserted:Monitor',
          'onSaved:insert',
          'afterSave',
        ]),
      );
      expect(controller.rows.first['status'], 'Draft');
      controller.dispose();
    });

    test(
      'fires exact callback sequence for Update, Delete, and Cancel',
      () async {
        final order = <String>[];
        final cols = makeColumns();
        final controller = attachController(cols, makeRows());

        controller.setEditingOptions(
          FitGridPlusEditingOptions(
            enabled: true,
            mode: FitGridPlusEditMode.row,
            allowUpdating: true,
            allowDeleting: true,
            beforeSave: (_, _) {
              order.add('beforeSave');
              return null;
            },
            afterSave: (_) => order.add('afterSave'),
            beforeDelete: (_) {
              order.add('beforeDelete');
              return true;
            },
            afterDelete: (_) => order.add('afterDelete'),
          ),
        );

        bool blockCancel = true;
        controller.setEvents(
          FitGridPlusEvents(
            onEditingStart: (e) => order.add('onEditingStart:${e.rowIndex}'),
            onEditCanceling: (e) {
              order.add('onEditCanceling:block=$blockCancel');
              if (blockCancel) e.cancel = true;
            },
            onEditCanceled: (e) => order.add('onEditCanceled:${e.rowIndex}'),
            onRowValidating: (_) => order.add('onRowValidating'),
            onSaving: (e) => order.add('onSaving:${e.changeType.name}'),
            onRowUpdating: (_) => order.add('onRowUpdating'),
            onRowUpdated: (e) => order.add('onRowUpdated:${e.data['name']}'),
            onRowRemoving: (_) => order.add('onRowRemoving'),
            onRowRemoved: (e) => order.add('onRowRemoved:${e.row['id']}'),
            onSaved: (e) => order.add('onSaved:${e.changeType.name}'),
          ),
        );

        // Start edit row 0, test blocked cancel then allowed cancel
        expect(controller.startEdit(0), isTrue);
        controller.updateDraftValue('name', 'Changed');
        expect(await controller.cancelEditAsync(), isFalse);
        expect(controller.isEditingRow, isTrue);

        blockCancel = false;
        expect(await controller.cancelEditAsync(), isTrue);
        expect(controller.isEditingRow, isFalse);

        // Edit row 0 and save
        expect(controller.startEdit(0), isTrue);
        controller.updateDraftValue('name', 'Laptop Pro');
        expect(await controller.saveEdit(), isNull);
        expect(controller.rows[0]['name'], 'Laptop Pro');

        // Delete row 2
        expect(await controller.deleteRow(2), isTrue);
        expect(controller.rows.length, 2);

        expect(
          order,
          equals([
            'onEditingStart:0',
            'onEditCanceling:block=true',
            'onEditCanceling:block=false',
            'onEditCanceled:0',
            'onEditingStart:0',
            'onRowValidating',
            'beforeSave',
            'onSaving:update',
            'onRowUpdating',
            'onRowUpdated:Laptop Pro',
            'onSaved:update',
            'afterSave',
            'beforeDelete',
            'onSaving:remove',
            'onRowRemoving',
            'onRowRemoved:3',
            'onSaved:remove',
            'afterDelete',
          ]),
        );
        controller.dispose();
      },
    );

    test(
      'cancelable guards block editing, saving, validating, and removing',
      () async {
        final cols = makeColumns();
        final controller = attachController(cols, makeRows());

        var cancelUpdating = false;
        var cancelRemoving = true;
        Object? capturedError;

        controller.setEvents(
          FitGridPlusEvents(
            onEditingStart: (e) {
              if (e.row['status'] == 'Completed') e.cancel = true;
            },
            onRowValidating: (e) async {
              await Future<void>.delayed(const Duration(milliseconds: 5));
              final disc = (e.newData['discount'] as num?) ?? 0;
              if (disc > 30) {
                e.isValid = false;
                e.brokenRules['discount'] = 'Max 30% allowed';
                e.errorText = 'Max 30% allowed';
              }
            },
            onRowUpdating: (e) async {
              if (cancelUpdating) e.cancel = true;
            },
            onRowRemoving: (e) async {
              if (cancelRemoving) e.cancel = true;
            },
            onDataErrorOccurred: (e) => capturedError = e.error,
          ),
        );

        // Completed row cannot start edit
        expect(controller.startEdit(1), isFalse);
        expect(controller.isEditingRow, isFalse);

        // Draft row can start edit; async onRowValidating rejects >30 discount
        expect(controller.startEdit(0), isTrue);
        controller.updateDraftValue('discount', 45);
        final valErr = await controller.saveEdit();
        expect(valErr, 'Max 30% allowed');
        expect(controller.validationErrors['discount'], 'Max 30% allowed');
        expect(controller.isEditingRow, isTrue);

        // Valid discount but async onRowUpdating cancels commit
        cancelUpdating = true;
        controller.updateDraftValue('discount', 20);
        final canceledErr = await controller.saveEdit();
        expect(canceledErr, isNull);
        expect(controller.lastSaveWasCanceled, isTrue);
        expect(controller.isEditingRow, isTrue);
        expect(controller.rows[0]['discount'], 10);

        // Deleting row 0 is canceled by onRowRemoving
        expect(await controller.deleteRow(0), isFalse);
        expect(controller.rows.length, 3);

        // Throwing inside onRowValidating triggers onDataErrorOccurred
        controller.setEvents(
          FitGridPlusEvents(
            onRowValidating: (_) => throw StateError('Network timeout'),
            onDataErrorOccurred: (e) => capturedError = e.error,
          ),
        );
        final errStr = await controller.saveEdit();
        expect(errStr, contains('Network timeout'));
        expect(capturedError, isA<StateError>());

        controller.dispose();
      },
    );

    test(
      'commitCellEdit preserves typed values and fires full lifecycle',
      () async {
        final cols = makeColumns();
        final controller = attachController(cols, makeRows());
        FitGridPlusRowUpdatedEvent? updated;

        controller.setEditingOptions(
          const FitGridPlusEditingOptions(
            enabled: true,
            mode: FitGridPlusEditMode.cell,
          ),
        );
        controller.setEvents(
          FitGridPlusEvents(onRowUpdated: (e) => updated = e),
        );

        final ratingCol = cols.firstWhere((c) => c.field == 'rating');
        final err = await controller.commitCellEdit(
          row: controller.rows[0],
          rowIndex: 0,
          column: ratingCol,
          newValue: 5,
        );

        expect(err, isNull);
        expect(controller.rows[0]['rating'], isA<int>());
        expect(controller.rows[0]['rating'], 5);
        expect(updated?.changes, {'rating': 5});
        controller.dispose();
      },
    );
  });

  group('Custom Column Editors & onEditorPreparing across Cell/Row/Form', () {
    testWidgets('customEditorBuilder and onEditorPreparing work in Form mode', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1100, 760));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final preparedFields = <String>[];
      FitGridPlusEditorContext? lastFormCtx;

      final cols = makeColumns(
        ratingCustomEditor: (context, ctx) {
          lastFormCtx = ctx;
          return FilledButton(
            key: const Key('custom_rating_btn'),
            onPressed: () {
              ctx.onChanged(5);
              ctx.setFieldValue('discount', 25);
            },
            child: Text('Set Rating 5 (cur=${ctx.value})'),
          );
        },
      );
      final ds = LocalFitGridPlusDataSource(
        columns: cols,
        initialData: makeRows(),
      );
      final controller = FitGridPlusController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FitGridPlus(
              controller: controller,
              dataSource: ds,
              editingOptions: const FitGridPlusEditingOptions(
                enabled: true,
                mode: FitGridPlusEditMode.form,
                allowUpdating: true,
              ),
              events: FitGridPlusEvents(
                onEditorPreparing: (e) {
                  preparedFields.add(e.field);
                  if (e.field == 'status') {
                    e.editorOptions = {
                      'items': ['Draft', 'Approved', 'Completed'],
                    };
                  }
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      controller.showEditDialog(
        tester.element(find.byType(FitGridPlus)),
        rowIndex: 0,
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('custom_rating_btn')), findsOneWidget);
      expect(lastFormCtx?.mode, FitGridPlusEditMode.form);
      expect(
        preparedFields,
        containsAll(['name', 'status', 'discount', 'rating']),
      );

      await tester.tap(find.byKey(const Key('custom_rating_btn')));
      await tester.pumpAndSettle();
      expect(controller.draftRow?['rating'], 5);
      expect(controller.draftRow?['discount'], 25);

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(controller.rows[0]['rating'], 5);
      expect(controller.rows[0]['discount'], 25);
    });

    testWidgets(
      'customEditorBuilder works in Row mode and Cell mode with typed commit',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1100, 760));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final cols = makeColumns(
          ratingCustomEditor: (context, ctx) {
            return TextButton(
              key: const Key('inline_custom_rating'),
              onPressed: () {
                ctx.onChanged(2);
                if (ctx.mode == FitGridPlusEditMode.cell) {
                  ctx.onCommit?.call();
                }
              },
              child: Text('Rate:${ctx.value}'),
            );
          },
        );
        final ds = LocalFitGridPlusDataSource(
          columns: cols,
          initialData: makeRows(),
        );
        final controller = FitGridPlusController();

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: FitGridPlus(
                controller: controller,
                dataSource: ds,
                editingOptions: const FitGridPlusEditingOptions(
                  enabled: true,
                  mode: FitGridPlusEditMode.row,
                  allowUpdating: true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Row mode test
        expect(controller.startEdit(0), isTrue);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('inline_custom_rating')), findsOneWidget);
        await tester.tap(find.byKey(const Key('inline_custom_rating')));
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();
        expect(controller.draftRow?['rating'], 2);
        expect(await controller.saveEdit(), isNull);
        expect(controller.rows[0]['rating'], 2);

        // Cell mode test (begin programmatically on rating cell of row 1)
        controller.setEditingOptions(
          const FitGridPlusEditingOptions(
            enabled: true,
            mode: FitGridPlusEditMode.cell,
            allowUpdating: true,
          ),
        );
        await tester.pumpAndSettle();
        controller.setEvents(
          FitGridPlusEvents(
            onEditorPreparing: (e) {
              if (e.field == 'rating') {
                e.editorOptions = {'source': 'cellTest'};
              }
            },
          ),
        );
        controller.fitController!.editing.begin(1, 'rating');
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('inline_custom_rating')), findsOneWidget);
        await tester.tap(find.byKey(const Key('inline_custom_rating')));
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();
        expect(controller.rows[1]['rating'], isA<int>());
        expect(controller.rows[1]['rating'], 2);
      },
    );
  });

  group('Interaction, Filter, Search, Sort, Group, Paging & Ready Events', () {
    testWidgets(
      'fires click, selection, filter, search, sort, group, page, visibility, and onContentReady',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1100, 760));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final cols = makeColumns();
        final ds = LocalFitGridPlusDataSource(
          columns: cols,
          initialData: makeRows(),
        );
        final controller = FitGridPlusController();

        final eventsLog = <String>[];
        bool blockNextFilter = false;
        bool blockRowClickViaCell = false;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: FitGridPlus(
                controller: controller,
                dataSource: ds,
                editingOptions: const FitGridPlusEditingOptions(enabled: false),
                enablePagination: true,
                pageSize: 2,
                onRowClick: (e) =>
                    eventsLog.add('shorthandRowClick:${e.rowIndex}'),
                onCellClick: (e) =>
                    eventsLog.add('shorthandCellClick:${e.field}'),
                onSelectionChanged: (e) => eventsLog.add(
                  'shorthandSel:${e.selectedRowIndices.length}',
                ),
                onFilterChanged: (e) =>
                    eventsLog.add('shorthandFilter:${e.visibleRowCount}'),
                events: FitGridPlusEvents(
                  onContentReady: (e) =>
                      eventsLog.add('contentReady:${e.totalRows}'),
                  onCellClick: (e) {
                    eventsLog.add('cellClick:${e.field}');
                    if (blockRowClickViaCell) e.handled = true;
                  },
                  onRowClick: (e) => eventsLog.add('rowClick:${e.rowIndex}'),
                  onFilterChanging: (e) {
                    if (blockNextFilter) e.cancel = true;
                  },
                  onFilterChanged: (e) => eventsLog.add(
                    'filterChanged:${e.source.name}:${e.visibleRowCount}',
                  ),
                  onFilterEnabledChanged: (e) =>
                      eventsLog.add('filterEnabled:${e.enabled}'),
                  onSearchChanged: (e) =>
                      eventsLog.add('search:${e.previousQuery}->${e.query}'),
                  onSortingChanged: (e) => eventsLog.add(
                    'sort:${e.primaryField ?? "none"}:${e.descending}',
                  ),
                  onGroupingChanged: (e) =>
                      eventsLog.add('group:${e.groupFields.join(",")}'),
                  onPageChanged: (e) =>
                      eventsLog.add('page:${e.page}/${e.pageSize}'),
                  onColumnVisibilityChanged: (e) =>
                      eventsLog.add('vis:${e.field}=${e.visible}'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(eventsLog, contains('contentReady:3'));

        // Tap a cell in row 0 -> onCellClick & onRowClick + selection change
        final bodySection = find.byWidgetPredicate(
          (w) => w.runtimeType.toString().startsWith('FitGridSection'),
        );
        final sectionOrigin = tester.getTopLeft(bodySection);
        await tester.tapAt(sectionOrigin + const Offset(120, 20));
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();

        expect(eventsLog.any((e) => e.startsWith('cellClick:')), isTrue);
        expect(eventsLog.any((e) => e.startsWith('rowClick:')), isTrue);
        expect(eventsLog.any((e) => e.startsWith('shorthandSel:')), isTrue);

        // Suppressed rowClick when cellClick sets handled = true
        eventsLog.clear();
        blockRowClickViaCell = true;
        await tester.tapAt(sectionOrigin + const Offset(120, 20));
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();
        expect(eventsLog.any((e) => e.startsWith('cellClick:')), isTrue);
        expect(eventsLog.any((e) => e.startsWith('rowClick:')), isFalse);
        blockRowClickViaCell = false;

        // Canceled filter change leaves dataset intact
        blockNextFilter = true;
        controller.setFilterValue(['name', '=', 'Desk']);
        expect(controller.viewRows.length, 3);
        blockNextFilter = false;

        // Allowed filter change fires onFilterChanged + shorthand
        controller.setFilterValue([
          'name',
          '=',
          'Desk',
        ], source: FitGridPlusFilterSource.filterBuilder);
        expect(controller.viewRows.length, 1);
        expect(eventsLog, contains('filterChanged:filterBuilder:1'));
        expect(eventsLog, contains('shorthandFilter:1'));

        controller.setFilterEnabled(false);
        expect(eventsLog, contains('filterEnabled:false'));
        controller.clearAllFilters();

        // Search, sort, group, page, column visibility
        controller.search('Lap');
        expect(eventsLog, contains('search:->Lap'));
        controller.clearSearch();

        controller.sort('discount', descending: true);
        expect(eventsLog, contains('sort:discount:true'));

        controller.setGrouping(['status']);
        expect(eventsLog, contains('group:status'));
        controller.clearGrouping();

        controller.setPage(2);
        expect(eventsLog, contains('page:2/2'));

        controller.setColumnVisibility('discount', false);
        expect(eventsLog, contains('vis:discount=false'));
      },
    );

    testWidgets(
      'cellBuilder hides while customEditorBuilder is active in Cell mode (no overlap)',
      (tester) async {
        final rows = <Map<String, dynamic>>[
          {'id': 1, 'rating': 5},
        ];
        final columns = [
          const FitGridPlusColumn(
            field: 'id',
            title: 'ID',
            type: FitGridPlusColumnType.number,
            width: 80,
            editable: false,
          ),
          FitGridPlusColumn(
            field: 'rating',
            title: 'Rating',
            type: FitGridPlusColumnType.number,
            width: 180,
            editable: true,
            cellBuilder: (context, row, rowIndex) => Center(
              key: ValueKey('readonly_stars_$rowIndex'),
              child: Text('Stars:${row['rating']}'),
            ),
            customEditorBuilder: (context, ctx) => Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(5, (i) {
                  final starVal = i + 1;
                  return InkWell(
                    key: ValueKey('editor_star_$starVal'),
                    onTap: () {
                      ctx.onChanged(starVal);
                      ctx.onCommit?.call();
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        starVal <= ((ctx.value as num?)?.toInt() ?? 0)
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        size: 18,
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ];

        final ds = LocalFitGridPlusDataSource(
          columns: columns,
          initialData: rows,
        );
        final controller = FitGridPlusController();
        addTearDown(() {
          controller.dispose();
          ds.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 600,
                height: 300,
                child: FitGridPlus(
                  controller: controller,
                  dataSource: ds,
                  showToolbar: false,
                  showFilterPanel: false,
                  editingOptions: const FitGridPlusEditingOptions(
                    enabled: true,
                    mode: FitGridPlusEditMode.cell,
                    allowUpdating: true,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('readonly_stars_0')), findsOneWidget);
        expect(find.text('Stars:5'), findsOneWidget);

        // Open Cell editor on row 0, rating column
        controller.fitController!.editing.begin(0, 'rating');
        await tester.pumpAndSettle();

        // Read-only cellBuilder must NOT render underneath/over the active editor
        expect(find.byKey(const ValueKey('readonly_stars_0')), findsNothing);
        expect(find.byKey(const ValueKey('editor_star_2')), findsOneWidget);

        // Tap star 2 -> commits value 2, closes editor, remounts cellBuilder
        await tester.tap(find.byKey(const ValueKey('editor_star_2')));
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();

        expect(controller.rows.first['rating'], 2);
        expect(find.byKey(const ValueKey('editor_star_2')), findsNothing);
        expect(find.byKey(const ValueKey('readonly_stars_0')), findsOneWidget);
        expect(find.text('Stars:2'), findsOneWidget);
      },
    );
  });
}
