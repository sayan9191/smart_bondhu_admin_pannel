import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartbandhu_admin/core/config/app_config.dart';
import 'package:smartbandhu_admin/core/network/api_client.dart';
import 'package:smartbandhu_admin/data/admin_api.dart';
import 'package:smartbandhu_admin/features/coupons/coupons_page.dart';

/// Keeps offers and rewards in memory, like the real server.
class _FakeServer extends Interceptor {
  final offers = <Map<String, dynamic>>[
    {'id': 'o1', 'code': 'SAVE50', 'coupon_type': 'fixed', 'value': '50.00', 'min_order_amount': '499.00', 'is_active': true},
  ];
  List<dynamic>? rewards = [];

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    void answer(Object? body, [int status = 200]) {
      final response = Response<dynamic>(requestOptions: options, statusCode: status, data: body);
      status < 400
          ? handler.resolve(response)
          : handler.reject(DioException.badResponse(statusCode: status, requestOptions: options, response: response));
    }

    final id = options.path.split('/').last;
    switch ((options.method, options.path)) {
      case ('GET', '/admin/coupons'):
        answer(offers.toList());
      case ('POST', '/admin/coupons'):
        final body = options.data as Map<String, dynamic>;
        if (offers.any((o) => o['code'] == body['code'])) {
          return answer(<String, dynamic>{'message': 'A coupon with this code already exists'}, 409);
        }
        offers.add({...body, 'id': 'o${offers.length + 1}'});
        answer(offers.last);
      case ('PATCH', '/admin/settings'):
        rewards = (options.data as Map)['rewards'] as List;
        answer(<String, dynamic>{'rewards': rewards});
      case ('PATCH', _):
        offers.firstWhere((o) => o['id'] == id).addAll(options.data as Map<String, dynamic>);
        answer(null);
      case ('DELETE', _):
        offers.removeWhere((o) => o['id'] == id);
        answer(null);
      default:
        answer(<String, dynamic>{if (rewards != null) 'rewards': rewards});
    }
  }
}

void main() {
  late _FakeServer server;

  setUpAll(AppConfig.init);

  Future<void> open(WidgetTester tester, {List<dynamic>? rewards = const []}) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    server = _FakeServer()..rewards = rewards;
    final client = ApiClient()..dio.interceptors.insert(1, server);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: CouponsPage(api: AdminApi(client)))));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  testWidgets('add, edit, hide and delete an offer', (tester) async {
    await open(tester);
    await tap(tester, find.text('Add offer'));
    await tester.enterText(field('Offer code'), 'save50');
    await tester.enterText(field('Discount (₹)'), '75');
    await tap(tester, find.text('Save'));
    expect(find.text('A coupon with this code already exists'), findsOneWidget);
    expect(find.text('75'), findsOneWidget, reason: 'nothing typed is lost');

    await tester.enterText(field('Offer code'), 'new75');
    await tap(tester, find.text('Save'));
    expect(find.text('NEW75'), findsOneWidget);

    await tap(tester, find.text('Edit').first);
    await tester.enterText(field('Minimum order in ₹ (optional)'), '');
    await tap(tester, find.text('Save'));
    expect(server.offers.first['min_order_amount'], isNull);

    await tap(tester, find.byType(Switch).first);
    expect(server.offers.first['is_active'], isFalse);

    await tap(tester, find.text('Delete').first);
    await tap(tester, find.widgetWithText(FilledButton, 'Delete'));
    expect(server.offers.map((o) => o['code']), ['NEW75']);
  });

  testWidgets('add and delete a reward', (tester) async {
    await open(tester);
    await tap(tester, find.text('Add reward'));
    await tester.enterText(field('Title'), 'Refer a friend');
    await tap(tester, find.text('Save'));
    expect(server.rewards, [{'title': 'Refer a friend', 'detail': ''}]);
    await tap(tester, find.text('Delete').last);
    await tap(tester, find.widgetWithText(FilledButton, 'Delete'));
    expect(server.rewards, isEmpty);
  });

  testWidgets('explains when the server cannot store rewards yet', (tester) async {
    await open(tester, rewards: null);
    expect(find.textContaining('after the new server is live'), findsOneWidget);
  });
}
