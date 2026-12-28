import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartbandhu_admin/core/config/app_config.dart';
import 'package:smartbandhu_admin/core/network/api_client.dart';
import 'package:smartbandhu_admin/data/admin_api.dart';
import 'package:smartbandhu_admin/data/models/admin_models.dart';
import 'package:smartbandhu_admin/features/control/control_page.dart';

class _FakeServer extends Interceptor {
  final settings = <String, dynamic>{'booking_paused': false, 'push_ready': true};
  final sent = <Map<String, dynamic>>[];

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final Object? body;
    switch ((options.method, options.path)) {
      case ('PATCH', '/admin/settings'):
        body = settings..addAll(options.data as Map<String, dynamic>);
      case ('POST', '/admin/notifications/broadcast'):
        sent.add(options.data as Map<String, dynamic>);
        body = <String, dynamic>{'message': 'ok', 'recipients': 12, 'delivered': 9};
      case ('GET', '/admin/catalog'):
        body = <String, dynamic>{'categories': <dynamic>[]};
      default:
        body = settings;
    }
    handler.resolve(Response<dynamic>(requestOptions: options, statusCode: 200, data: Map<String, dynamic>.of(body as Map<String, dynamic>)));
  }
}

void main() {
  late _FakeServer server;
  setUpAll(AppConfig.init);

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    server = _FakeServer();
    final client = ApiClient();
    client.dio.interceptors
      ..clear()
      ..add(server);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: ControlPage(api: AdminApi(client)))));
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text('Save app settings'));
    await tester.pumpAndSettle();
  }

  testWidgets('an update is optional first, then required after a question', (tester) async {
    await open(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Newest version in the Play Store'), 'new');
    await save(tester);
    expect(server.settings, isNot(contains('latest_android_version')));

    await tester.enterText(find.widgetWithText(TextField, 'Newest version in the Play Store'), '1.3.0');
    await save(tester);
    expect(server.settings['latest_android_version'], '1.3.0');
    expect(server.settings['min_android_version'], '1.0.0');

    await tester.tap(find.text('Customers must update'));
    await tester.pumpAndSettle();
    await save(tester);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(server.settings['min_android_version'], '1.0.0');
    await save(tester);
    await tester.tap(find.text('Yes, it is there'));
    await tester.pumpAndSettle();
    expect(server.settings['min_android_version'], '1.3.0');
    expect(server.settings['force_update'], false);

    await tester.tap(find.text('Customers must update'));
    await tester.pumpAndSettle();
    await save(tester);
    expect(server.settings['min_android_version'], '1.0.0');
  });

  test('an optional newer version keeps the earlier limit', () {
    final settings = AppSettings.fromJson(const {'latest_android_version': '1.3.0', 'min_android_version': '1.3.0'});
    expect(settings.mustUpdate, isTrue);
    expect(settings.minVersionFor('1.4.0', must: false), '1.3.0');
    expect(settings.minVersionFor('1.4.0', must: true), '1.4.0');
  });

  testWidgets('a notification is sent only after the question', (tester) async {
    await open(tester);
    await tester.tap(find.text('Send notification'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Send'));
    await tester.pumpAndSettle();
    expect(find.text('Please fill this in'), findsNWidgets(2));
    await tester.enterText(find.widgetWithText(TextFormField, 'Title'), 'Diwali');
    await tester.enterText(find.widgetWithText(TextFormField, 'Message'), '20% off');
    await tester.tap(find.widgetWithText(FilledButton, 'Send'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(server.sent, isEmpty);
    await tester.tap(find.widgetWithText(FilledButton, 'Send'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Send').last);
    await tester.pumpAndSettle();
    expect(server.sent.single['title'], 'Diwali');
    expect(server.sent.single['screen'], 'home');
    expect(find.text('Sent to 12 customers, 9 phones'), findsOneWidget);
  });
}
