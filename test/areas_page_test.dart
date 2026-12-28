import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartbandhu_admin/core/config/app_config.dart';
import 'package:smartbandhu_admin/core/network/api_client.dart';
import 'package:smartbandhu_admin/data/admin_api.dart';
import 'package:smartbandhu_admin/features/areas/areas_page.dart';
import 'package:smartbandhu_admin/features/catalog/catalog_page.dart';

/// Answers every request locally and records what the screens send.
class _FakeServer extends Interceptor {
  final sent = <String>[];
  bool hasAreas = true;
  Object catalog = _catalog;

  static const _area = {
    'id': 'a1', 'name': 'Salt Lake', 'city': 'Kolkata', 'district': 'North 24 Parganas',
    'state': 'West Bengal', 'is_active': false, 'partner_count': 1, 'waiting_count': 2,
    'pincodes': [{'pincode': '700091', 'is_active': true}],
  };
  static const _partner = {
    'id': 'p1', 'name': 'Ravi', 'phone': '+919876543210', 'status': 'verified',
    'is_available': true, 'service_ids': ['s1'], 'area_ids': ['a1'],
  };
  static const _catalog = {
    'categories': [
      {
        'category': {'id': 'c1', 'name': 'Shifting Helper', 'slug': 'carpenter', 'is_paused': false},
        'sub_categories': [
          {
            'id': 'sc1', 'category_id': 'c1', 'name': 'Hourly', 'slug': 'hourly',
            'services': [
              {'id': 's1', 'name': 'Helper 1 Hour', 'slug': 'h1', 'base_price': '199', 'duration_minutes': 60, 'is_paused': true},
            ],
          },
        ],
      },
    ],
  };

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (options.method != 'GET') sent.add('${options.method} ${options.path} ${options.data}');
    final Object data = switch (options.path) {
      '/admin/service-areas' => [_area],
      '/admin/partners' => [_partner],
      '/admin/catalog' => catalog,
      '/admin/waitlist' => <Object>[],
      _ => _area,
    };
    if (!hasAreas && options.path.contains('service-areas')) {
      handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.badResponse,
          response: Response(requestOptions: options, statusCode: 404, data: {'message': 'Not Found'}),
        ),
      );
      return;
    }
    dynamic body = data;
    if (data is List) body = data.toList();
    handler.resolve(Response(requestOptions: options, statusCode: 200, data: body));
  }
}

void main() {
  late _FakeServer server;
  late AdminApi api;

  setUpAll(AppConfig.init);

  setUp(() {
    server = _FakeServer();
    final client = ApiClient();
    client.dio.interceptors.insert(0, server);
    api = AdminApi(client);
  });

  Future<void> show(WidgetTester tester, Widget page) async {
    await tester.binding.setSurfaceSize(const Size(360, 740));
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: page)));
    await tester.pumpAndSettle();
  }

  testWidgets('an area can be switched on and partners are listed', (tester) async {
    await show(tester, AreasPage(api: api));
    expect(find.text('Salt Lake'), findsOneWidget);
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(server.sent, ['PATCH /admin/service-areas/a1 {is_active: true}']);

    await tester.tap(find.text('Partners'));
    await tester.pumpAndSettle();
    expect(find.text('Ravi'), findsOneWidget);
  });

  testWidgets('a server without areas is explained, not called maintenance', (tester) async {
    server.hasAreas = false;
    await show(tester, AreasPage(api: api));
    expect(find.text('Areas are not switched on yet'), findsOneWidget);
    expect(find.textContaining('maintenance'), findsNothing);
  });

  testWidgets('showing a service also shows its hidden category', (tester) async {
    // As the live server answers: no pause fields.
    server.catalog = {
      'categories': [
        {
          'category': {'id': 'c9', 'name': 'Painting', 'slug': 'painting', 'is_active': false},
          'sub_categories': [
            {
              'id': 'sc9', 'category_id': 'c9', 'name': 'Rooms', 'slug': 'rooms', 'is_active': true,
              'services': [
                {'id': 's9', 'name': 'One room', 'slug': 'r', 'base_price': '899', 'duration_minutes': 60, 'is_active': true},
              ],
            },
          ],
        },
      ],
    };
    await show(tester, CatalogPage(api: api));
    await tester.tap(find.text('Painting'));
    await tester.pumpAndSettle();
    expect(find.textContaining('HIDDEN'), findsNWidgets(2), reason: 'the category and the service inside it');
    await tester.tap(find.byTooltip('Service options'));
    await tester.pumpAndSettle();
    expect(find.text('Pause booking'), findsNothing);
    await tester.tap(find.text('Show in app'));
    await tester.pumpAndSettle();
    expect(server.sent.last, 'PATCH /admin/catalog/categories/c9 {is_active: true}');
    expect(find.text('Also shown in the app: Painting'), findsOneWidget);
  });

  testWidgets('a paused service shows its state and can be resumed', (tester) async {
    await show(tester, CatalogPage(api: api));
    await tester.tap(find.text('Shifting Helper'));
    await tester.pumpAndSettle();
    expect(find.textContaining('PAUSED'), findsOneWidget);
    await tester.tap(find.byTooltip('Service options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Resume booking'));
    await tester.pumpAndSettle();
    expect(server.sent, ['PATCH /admin/catalog/services/s1 {is_paused: false}']);
  });

  testWidgets('pausing a category asks for a message first', (tester) async {
    await show(tester, CatalogPage(api: api));
    await tester.tap(find.byTooltip('Category options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pause booking'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Back on Monday');
    await tester.tap(find.text('Pause'));
    await tester.pumpAndSettle();
    expect(
      server.sent,
      ['PATCH /admin/catalog/categories/c1 {is_paused: true, pause_message: Back on Monday}'],
    );
  });
}
