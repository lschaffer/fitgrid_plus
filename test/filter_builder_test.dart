import 'package:fitgrid_plus/fitgrid_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final testColumns = <FitGridPlusColumn>[
    const FitGridPlusColumn(
      field: 'id',
      title: 'Order ID',
      type: FitGridPlusColumnType.number,
    ),
    const FitGridPlusColumn(
      field: 'employee',
      title: 'Employee',
      type: FitGridPlusColumnType.text,
    ),
    const FitGridPlusColumn(
      field: 'cost',
      title: 'Cost',
      type: FitGridPlusColumnType.currency,
    ),
    const FitGridPlusColumn(
      field: 'orderDate',
      title: 'Order Date',
      type: FitGridPlusColumnType.date,
    ),
    const FitGridPlusColumn(
      field: 'region',
      title: 'Region',
      type: FitGridPlusColumnType.select,
      selectOptions: ['North', 'South', 'East', 'West'],
    ),
    const FitGridPlusColumn(
      field: 'active',
      title: 'Active',
      type: FitGridPlusColumnType.boolean,
    ),
  ];

  final sampleRows = <Map<String, dynamic>>[
    {
      'id': 1,
      'employee': 'Harvey Specter',
      'cost': 1500.0,
      'orderDate': '2025-05-10', // Saturday
      'region': 'North',
      'active': true,
    },
    {
      'id': 2,
      'employee': 'Donna Paulsen',
      'cost': 800.0,
      'orderDate': '2025-05-12', // Monday
      'region': 'South',
      'active': true,
    },
    {
      'id': 3,
      'employee': 'Louis Litt',
      'cost': 2000.0,
      'orderDate': '2025-05-11', // Sunday
      'region': 'East',
      'active': false,
    },
    {
      'id': 4,
      'employee': 'Rachel Zane',
      'cost': 0.0,
      'orderDate': '2025-05-13', // Tuesday
      'region': 'West',
      'active': true,
    },
    {
      'id': 5,
      'employee': '',
      'cost': 2500.0,
      'orderDate': null,
      'region': 'North',
      'active': false,
    },
  ];

  group('FitGridPlusFilterNode & Expression Parsing', () {
    test('parses and serializes simple and nested compound expressions', () {
      final expr = [
        ['cost', '>', 1000],
        'and',
        ['cost', '<=', 2000],
      ];
      final node = FitGridPlusFilterNode.fromExpression(expr);
      expect(node, isA<FitGridPlusFilterGroup>());
      final group = node as FitGridPlusFilterGroup;
      expect(group.groupOperation, FitGridPlusFilterGroupOperation.and);
      expect(group.children.length, 2);
      expect(node.toExpression(), expr);
    });

    test('parses Not And / Not Or negation arrays and round-trips', () {
      final notOrExpr = [
        '!',
        [
          ['region', '=', 'North'],
          'or',
          ['active', '=', false],
        ],
      ];
      final node = FitGridPlusFilterNode.fromExpression(notOrExpr);
      expect(node, isA<FitGridPlusFilterGroup>());
      expect(
        (node as FitGridPlusFilterGroup).groupOperation,
        FitGridPlusFilterGroupOperation.notOr,
      );
      expect(node.toExpression(), notOrExpr);
      expect(
        node.formatDisplayText(columns: testColumns),
        "Not ([Region] = 'North' Or [Active] = False)",
      );
    });

    test('parses between, anyof, unary, and custom operations', () {
      final customOps = [
        const FitGridPlusCustomFilterOperation(
          name: 'weekends',
          caption: 'Weekends',
          hasValue: false,
        ),
      ];

      final betweenNode = FitGridPlusFilterNode.fromExpression([
        'cost',
        'between',
        [500, 1500],
      ]);
      expect(betweenNode, isA<FitGridPlusFilterCondition>());
      final bCond = betweenNode as FitGridPlusFilterCondition;
      expect(bCond.value, 500);
      expect(bCond.value2, 1500);
      expect(betweenNode.toExpression(), [
        'cost',
        'between',
        [500, 1500],
      ]);

      final multiExpr = [
        ['employee', 'contains', 'harv'],
        'and',
        ['orderDate', 'weekends'],
      ];
      final multiNode = FitGridPlusFilterNode.fromExpression(
        multiExpr,
        customOperations: customOps,
      );
      expect(multiNode!.toExpression(), multiExpr);
      expect(
        multiNode.formatDisplayText(
          columns: testColumns,
          customOperations: customOps,
        ),
        "[Employee] Contains 'harv' And [Order Date] Weekends",
      );
    });

    test('serializes and restores AST via toJson / fromJson', () {
      final node = FitGridPlusFilterNode.fromExpression([
        [
          'region',
          'anyof',
          ['North', 'East'],
        ],
        'or',
        ['employee', 'isblank'],
      ])!;
      final restored = FitGridPlusFilterNode.fromJson(node.toJson());
      expect(restored, node);
    });
  });

  group('FitGridPlusFilterEvaluator', () {
    test(
      'evaluates numeric, text, date, boolean, select, and blank conditions',
      () {
        bool matchExpr(
          dynamic expr,
          Map<String, dynamic> row, {
          List<FitGridPlusCustomFilterOperation> custom = const [],
        }) {
          final node = FitGridPlusFilterNode.fromExpression(
            expr,
            customOperations: custom,
          )!;
          return FitGridPlusFilterEvaluator.matches(
            row,
            node,
            columns: testColumns,
            customOperations: custom,
          );
        }

        expect(
          matchExpr(['employee', 'contains', 'harv'], sampleRows[0]),
          isTrue,
        );
        expect(
          matchExpr(['employee', 'startswith', 'donna'], sampleRows[1]),
          isTrue,
        );
        expect(
          matchExpr(['employee', 'endswith', 'litt'], sampleRows[2]),
          isTrue,
        );
        expect(matchExpr(['employee', 'isblank'], sampleRows[4]), isTrue);
        expect(matchExpr(['employee', 'isnotblank'], sampleRows[0]), isTrue);

        expect(
          matchExpr([
            ['cost', '>', 1000],
            'and',
            ['cost', '<=', 2000],
          ], sampleRows[0]),
          isTrue,
        );
        expect(
          matchExpr([
            ['cost', '>', 1000],
            'and',
            ['cost', '<=', 2000],
          ], sampleRows[4]),
          isFalse,
        );
        expect(
          matchExpr([
            'cost',
            'between',
            [800, 1500],
          ], sampleRows[1]),
          isTrue,
        );
        expect(
          matchExpr([
            'region',
            'anyof',
            ['North', 'West'],
          ], sampleRows[3]),
          isTrue,
        );
        expect(
          matchExpr([
            'region',
            'noneof',
            ['North', 'West'],
          ], sampleRows[1]),
          isTrue,
        );
        expect(matchExpr(['active', '=', true], sampleRows[0]), isTrue);
        expect(
          matchExpr(['orderDate', '>=', '2025-05-12'], sampleRows[1]),
          isTrue,
        );
      },
    );

    test(
      'evaluates custom operations via calculateFilterExpression and evaluate',
      () {
        final customOps = [
          FitGridPlusCustomFilterOperation(
            name: 'isZero',
            caption: 'Is Zero',
            hasValue: false,
            calculateFilterExpression: (_, col) => [col.field, '=', 0],
          ),
          FitGridPlusCustomFilterOperation(
            name: 'weekends',
            caption: 'Weekends',
            hasValue: false,
            evaluate: (val, _, _, _) {
              final dt = DateTime.tryParse(val?.toString() ?? '');
              if (dt == null) return false;
              return dt.weekday == DateTime.saturday ||
                  dt.weekday == DateTime.sunday;
            },
          ),
        ];

        final zeroNode = FitGridPlusFilterNode.fromExpression([
          'cost',
          'isZero',
        ], customOperations: customOps)!;
        final zeroMatches = sampleRows
            .where(
              (r) => FitGridPlusFilterEvaluator.matches(
                r,
                zeroNode,
                columns: testColumns,
                customOperations: customOps,
              ),
            )
            .toList();
        expect(zeroMatches.length, 1);
        expect(zeroMatches.first['id'], 4);

        final weekendNode = FitGridPlusFilterNode.fromExpression([
          'orderDate',
          'weekends',
        ], customOperations: customOps)!;
        final weekendMatches = sampleRows
            .where(
              (r) => FitGridPlusFilterEvaluator.matches(
                r,
                weekendNode,
                columns: testColumns,
                customOperations: customOps,
              ),
            )
            .toList();
        expect(weekendMatches.map((r) => r['id']).toList(), [1, 3]);
      },
    );
  });

  group('FitGridPlusController Filter Builder & Programmatic API', () {
    late FitGridPlusController controller;
    late LocalFitGridPlusDataSource ds;

    setUp(() {
      controller = FitGridPlusController();
      ds = LocalFitGridPlusDataSource(
        columns: testColumns,
        initialData: sampleRows,
      );
      controller.attach(columns: testColumns, dataSource: ds);
    });

    tearDown(() {
      controller.dispose();
      ds.dispose();
    });

    test(
      'setFilterValue filters rows and filterEnabled pauses without clearing',
      () {
        controller.setFilterValue([
          ['cost', '>', 1000],
          'and',
          ['cost', '<=', 2000],
        ]);
        expect(controller.viewRows.map((r) => r['id']).toList(), [1, 3]);
        expect(controller.hasFilterBuilderExpression, isTrue);

        controller.setFilterEnabled(false);
        expect(controller.viewRows.length, 5);
        expect(controller.hasFilterBuilderExpression, isTrue);

        controller.setFilterEnabled(true);
        expect(controller.viewRows.map((r) => r['id']).toList(), [1, 3]);
      },
    );

    test('filterSyncEnabled syncs between Filter Row and Filter Builder', () {
      controller.setFilterSyncEnabled(true);
      controller.setFilterValue([
        ['employee', 'contains', 'harv'],
        'and',
        ['region', '=', 'North'],
      ]);
      expect(controller.activeFilters.containsKey('employee'), isTrue);
      expect(controller.activeFilters.containsKey('region'), isTrue);
      expect(controller.viewRows.map((r) => r['id']).toList(), [1]);

      // Clearing one column via Filter Row removes it from Filter Builder tree
      controller.removeFilter('employee');
      expect(controller.filterValue, ['region', '=', 'North']);
      expect(controller.viewRows.map((r) => r['id']).toList(), [1, 5]);

      // Disabling sync keeps Filter Row independent of Filter Builder
      controller.setFilterSyncEnabled(false);
      controller.setFilterValue(['cost', '=', 0]);
      expect(controller.activeFilters.containsKey('region'), isTrue);
      // Both active filters combine with AND (region = North AND cost = 0 -> none)
      expect(controller.viewRows, isEmpty);
    });

    test('programmatic filter(expr) persists across UI clearAllFilters and clearFilter("builder")', () {
      // Programmatic data-source pre-filter
      controller.filter([
        ['cost', '>', 1000],
        'and',
        ['cost', '<=', 2000],
      ]);
      expect(controller.viewRows.map((r) => r['id']).toList(), [1, 3]);

      // Apply an additional UI filter
      controller.setFilterValue(['region', '=', 'North']);
      expect(controller.viewRows.map((r) => r['id']).toList(), [1]);

      expect(controller.getCombinedFilter(), [
        ['region', '=', 'North'],
        'and',
        [
          ['cost', '>', 1000],
          'and',
          ['cost', '<=', 2000],
        ],
      ]);

      // UI clear removes UI filter but preserves programmatic pre-filter
      controller.clearFilter('builder');
      expect(controller.filterValue, isNull);
      expect(controller.dataSourceFilter, isNotNull);
      expect(controller.viewRows.map((r) => r['id']).toList(), [1, 3]);

      controller.clearAllFilters();
      expect(controller.viewRows.map((r) => r['id']).toList(), [1, 3]);

      // Programmatic clear removes pre-filter
      controller.filter(null);
      expect(controller.dataSourceFilter, isNull);
      expect(controller.viewRows.length, 5);
    });

    test('settings export & restore preserves filterValue, filterEnabled, showFilterPanel', () {
      controller.setFilterValue([
        ['region', '=', 'North'],
        'or',
        ['region', '=', 'West'],
      ]);
      controller.setFilterEnabled(false);
      controller.showFilterPanel = false;

      final exported = controller.exportSettings();

      final restoredController = FitGridPlusController();
      final ds2 = LocalFitGridPlusDataSource(
        columns: testColumns,
        initialData: sampleRows,
      );
      restoredController.attach(columns: testColumns, dataSource: ds2);
      restoredController.restoreSettings(exported);

      expect(restoredController.showFilterPanel, isFalse);
      expect(restoredController.filterEnabled, isFalse);
      expect(restoredController.filterValue, [
        ['region', '=', 'North'],
        'or',
        ['region', '=', 'West'],
      ]);
      expect(restoredController.viewRows.length, 5);

      restoredController.setFilterEnabled(true);
      expect(restoredController.viewRows.map((r) => r['id']).toList(), [
        1,
        4,
        5,
      ]);

      restoredController.dispose();
      ds2.dispose();
    });

    test(
      'AsyncPagedFitGridPlusDataSource receives and executes filterExpression',
      () async {
        FitGridPlusLoadOptions? captured;
        final asyncDs = AsyncPagedFitGridPlusDataSource(
          columns: testColumns,
          load: (options) async {
            captured = options;
            return AsyncPagedFitGridPlusDataSource.executeInMemoryServer(
              sampleRows,
              options,
              columns: testColumns,
            );
          },
        );
        final asyncController = FitGridPlusController();
        asyncController.attach(columns: testColumns, dataSource: asyncDs);

        asyncController.setFilterValue([
          ['cost', '>=', 1500],
          'and',
          ['active', '=', true],
        ]);

        await asyncController.reloadRemotePage();
        expect(captured?.filterExpression, isNotNull);
        expect(asyncController.viewRows.map((r) => r['id']).toList(), [1]);

        asyncController.dispose();
        asyncDs.dispose();
      },
    );
  });

  group('FitGridPlus Filter Builder & Filter Panel Widget Tests', () {
    testWidgets(
      'shows bottom Filter Panel and toolbar icon by default and honors toggles',
      (tester) async {
        final ds = LocalFitGridPlusDataSource(
          columns: testColumns,
          initialData: sampleRows,
        );
        final controller = FitGridPlusController();

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: FitGridPlus(dataSource: ds, controller: controller),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Default both true: Create Filter prompt and Filter Builder toolbar icon shown
        expect(find.text('Create Filter'), findsOneWidget);
        expect(find.byTooltip('Filter Builder'), findsOneWidget);

        // Hide both
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: FitGridPlus(
                dataSource: ds,
                controller: controller,
                showFilterPanel: false,
                showFilterBuilderButton: false,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Create Filter'), findsNothing);
        expect(find.byTooltip('Filter Builder'), findsNothing);

        controller.dispose();
        ds.dispose();
      },
    );

    testWidgets(
      'applies initialFilterValue, pauses via checkbox, clears UI filter without clearing pre-filter',
      (tester) async {
        final ds = LocalFitGridPlusDataSource(
          columns: testColumns,
          initialData: sampleRows,
        );
        final controller = FitGridPlusController();

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: FitGridPlus(
                dataSource: ds,
                controller: controller,
                initialFilterValue: ['region', '=', 'North'],
                initialDataSourceFilter: ['cost', '>', 1000],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Initially filtered by region = North (1, 5) AND cost > 1000 (1, 5)
        expect(controller.viewRows.map((r) => r['id']).toList(), [1, 5]);
        expect(find.textContaining("[Region] = 'North'"), findsOneWidget);

        // Uncheck the Filter Panel checkbox -> UI filter paused, pre-filter still active (1, 3, 5)
        await tester.tap(find.byType(Checkbox).first);
        await tester.pumpAndSettle();
        expect(controller.filterEnabled, isFalse);
        expect(controller.viewRows.map((r) => r['id']).toList(), [1, 3, 5]);

        // Tap Clear -> UI filter cleared, pre-filter still active
        await tester.tap(find.text('Clear'));
        await tester.pumpAndSettle();
        expect(controller.filterValue, isNull);
        expect(find.text('Create Filter'), findsOneWidget);
        expect(controller.viewRows.map((r) => r['id']).toList(), [1, 3, 5]);

        controller.dispose();
        ds.dispose();
      },
    );

    testWidgets(
      'opens Filter Builder dialog, adds condition, types value, and commits on OK',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final ds = LocalFitGridPlusDataSource(
          columns: testColumns,
          initialData: sampleRows,
        );
        final controller = FitGridPlusController();

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: FitGridPlus(dataSource: ds, controller: controller),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Open dialog from bottom Filter Panel
        await tester.tap(find.text('Create Filter'));
        await tester.pumpAndSettle();

        expect(find.text('Filter Builder'), findsOneWidget);
        expect(find.text('And'), findsOneWidget);

        // Click '+' to add a condition
        await tester.tap(find.byTooltip('Add condition or group'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Add Condition'));
        await tester.pumpAndSettle();

        // Enter '1' in the value TextField for the default first column (Order ID)
        final dialogFinder = find.byType(FitGridPlusFilterBuilderDialog);
        final textFieldFinder = find.descendant(
          of: dialogFinder,
          matching: find.byType(TextField),
        );
        await tester.enterText(textFieldFinder.first, '1');
        await tester.pumpAndSettle();

        // Commit with OK
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();

        expect(controller.filterValue, ['id', '=', 1]);
        expect(controller.viewRows.map((r) => r['id']).toList(), [1]);
        expect(find.textContaining('[Order ID] = 1'), findsOneWidget);

        controller.dispose();
        ds.dispose();
      },
    );
  });
}
