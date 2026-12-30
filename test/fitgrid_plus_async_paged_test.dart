import 'package:flutter_test/flutter_test.dart';
import 'package:fitgrid_plus/fitgrid_plus.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('DevExtreme-Style AsyncPagedFitGridPlusDataSource Tests', () {
    final sampleColumns = <FitGridPlusColumn>[
      const FitGridPlusColumn(
        field: 'id',
        title: 'ID',
        type: FitGridPlusColumnType.number,
      ),
      const FitGridPlusColumn(
        field: 'name',
        title: 'Product Name',
        type: FitGridPlusColumnType.text,
      ),
      const FitGridPlusColumn(
        field: 'category',
        title: 'Category',
        type: FitGridPlusColumnType.text,
      ),
      const FitGridPlusColumn(
        field: 'price',
        title: 'Price',
        type: FitGridPlusColumnType.currency,
        aggregateType: FitGridPlusAggregateType.sum,
      ),
    ];

    final serverData = List<Map<String, dynamic>>.generate(
      120,
      (i) => {
        'id': i + 1,
        'name': 'Product ${i + 1}',
        'category': i % 3 == 0
            ? 'Technology'
            : (i % 3 == 1 ? 'Furniture' : 'Office'),
        'price': (i + 1) * 10.0,
      },
    );

    test(
      'FitGridPlusLoadOptions builds DevExtreme filter and sort payload',
      () {
        const options = FitGridPlusLoadOptions(
          skip: 25,
          take: 25,
          sort: [
            FitGridPlusSortDescriptor(field: 'price', descending: true),
            FitGridPlusSortDescriptor(field: 'name', descending: false),
          ],
          filters: {
            'category': FitGridPlusFilterDescriptor(
              field: 'category',
              operator: 'equals',
              value: 'Technology',
            ),
            'price': FitGridPlusFilterDescriptor(
              field: 'price',
              operator: 'greaterThan',
              value: 200,
            ),
          },
          searchQuery: 'Prod',
        );

        expect(options.page, 2);
        expect(options.pageSize, 25);
        expect(options.primarySortField, 'price');
        expect(options.isPrimarySortDescending, isTrue);

        final dxParams = options.toDevExtremeParams();
        expect(dxParams['skip'], 25);
        expect(dxParams['take'], 25);
        expect(dxParams['requireTotalCount'], isTrue);
        expect(dxParams['searchValue'], 'Prod');
        expect(dxParams['sort'], [
          {'selector': 'price', 'desc': true},
          {'selector': 'name', 'desc': false},
        ]);
        expect(dxParams['filter'], [
          ['category', '=', 'Technology'],
          'and',
          ['price', '>', 200],
        ]);

        final restParams = options.toRestQueryParameters();
        expect(restParams['skip'], '25');
        expect(restParams['take'], '25');
        expect(restParams['page'], '2');
        expect(restParams['sortBy'], 'price,name');
        expect(restParams['sortDir'], 'desc,asc');
      },
    );

    test(
      'AsyncPagedFitGridPlusDataSource executes paging, filtering, and sorting',
      () async {
        FitGridPlusLoadOptions? capturedOptions;

        final dataSource = AsyncPagedFitGridPlusDataSource(
          columns: sampleColumns,
          initialPageSize: 10,
          load: (options) async {
            capturedOptions = options;
            return AsyncPagedFitGridPlusDataSource.executeInMemoryServer(
              serverData,
              options,
              columns: sampleColumns,
            );
          },
        );

        // 1. Load Page 1 (skip 0, take 10)
        final page1 = await dataSource.loadPage(
          const FitGridPlusLoadOptions(skip: 0, take: 10),
        );
        expect(page1.rows.length, 10);
        expect(page1.totalCount, 120);
        expect(page1.rows.first['id'], 1);
        expect(dataSource.totalRowCount, 120);

        // 2. Load with Category = Technology filter and Price DESC sort
        final filteredResult = await dataSource.loadPage(
          const FitGridPlusLoadOptions(
            skip: 0,
            take: 10,
            sort: [FitGridPlusSortDescriptor(field: 'price', descending: true)],
            filters: {
              'category': FitGridPlusFilterDescriptor(
                field: 'category',
                operator: 'equals',
                value: 'Technology',
              ),
            },
          ),
        );

        expect(capturedOptions?.primarySortField, 'price');
        // 120 items, every 3rd is Technology => 40 items total
        expect(filteredResult.totalCount, 40);
        expect(filteredResult.rows.length, 10);
        // Highest Technology item is index 117 => id 118, price 1180.0
        expect(filteredResult.rows.first['id'], 118);
        expect(filteredResult.rows.first['category'], 'Technology');
        expect(filteredResult.summary?['price'], isNotNull);
      },
    );

    test('FitGridPlusController coordinates remote paging, sorting, and filtering with AsyncPagedFitGridPlusDataSource', () async {
      final requests = <FitGridPlusLoadOptions>[];

      final dataSource = AsyncPagedFitGridPlusDataSource(
        columns: sampleColumns,
        initialPageSize: 15,
        load: (options) async {
          requests.add(options);
          return AsyncPagedFitGridPlusDataSource.executeInMemoryServer(
            serverData,
            options,
            columns: sampleColumns,
          );
        },
      );

      final controller = FitGridPlusController();
      controller.attach(columns: sampleColumns, dataSource: dataSource);

      expect(controller.isRemotePaged, isTrue);
      expect(controller.isPaginated, isTrue);
      expect(controller.pageSize, 15);

      // Initial load
      await controller.reloadRemotePage();
      expect(requests.length, 1);
      expect(controller.rows.length, 15);
      expect(controller.totalPage, 8); // 120 / 15 = 8 pages

      // Navigate to page 3
      controller.setPage(3);
      await Future<void>.delayed(Duration.zero);
      expect(requests.last.page, 3);
      expect(requests.last.skip, 30);
      expect(controller.rows.first['id'], 31);

      // Sort by price descending -> resets to page 1 and fetches sorted from server
      controller.sort('price', descending: true);
      await Future<void>.delayed(Duration.zero);
      expect(requests.last.page, 1);
      expect(requests.last.primarySortField, 'price');
      expect(requests.last.isPrimarySortDescending, isTrue);
      expect(controller.rows.first['id'], 120);

      // Apply filter Category = Furniture -> resets to page 1 and filters on server
      controller.setFilter('category', operator: 'equals', value: 'Furniture');
      await Future<void>.delayed(Duration.zero);
      expect(requests.last.filters['category']?.value, 'Furniture');
      expect(
        controller.totalPage,
        3,
      ); // 40 Furniture items / 15 per page = 3 pages
      expect(
        controller.rows.every((r) => r['category'] == 'Furniture'),
        isTrue,
      );

      controller.dispose();
      dataSource.dispose();
    });
  });
}
