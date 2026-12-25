import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartbandhu_admin/core/config/app_config.dart';
import 'package:smartbandhu_admin/core/network/api_client.dart';
import 'package:smartbandhu_admin/core/session/admin_session.dart';
import 'package:smartbandhu_admin/data/admin_api.dart';
import 'package:smartbandhu_admin/features/auth/login_page.dart';
import 'package:smartbandhu_admin/main.dart';
import 'package:smartbandhu_admin/shell/admin_shell_page.dart';

/// Accepts password "right" and the session "good"; refuses everything else.
class _FakeServer extends Interceptor {
  String accepted = 'good';
  bool hasLogin = true;
  bool isOpen = false;
  final seen = <String?>[];

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    void answer(int status, Object body) {
      final response = Response<dynamic>(requestOptions: options, statusCode: status, data: body);
      status < 400
          ? handler.resolve(response)
          : handler.reject(
              DioException.badResponse(statusCode: status, requestOptions: options, response: response),
              true,
            );
    }

    if (options.path == '/auth/admin/login') {
      if (!hasLogin) return answer(404, <String, dynamic>{'message': 'Not Found'});
      return (options.data as Map)['password'] == 'right'
          ? answer(200, <String, dynamic>{'access_token': 'good'})
          : answer(401, <String, dynamic>{'message': 'Wrong email or password'});
    }
    seen.add(options.headers['Authorization'] as String?);
    if (!isOpen && options.headers['Authorization'] != 'Bearer $accepted') {
      return answer(401, <String, dynamic>{'message': 'Please log in as admin'});
    }
    answer(400, <String, dynamic>{'message': 'not needed in this test'});
  }
}

void main() {
  const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  late Map<String, String> saved;
  late _FakeServer server;
  late AdminSession session;
  late AdminApi api;

  setUpAll(AppConfig.init);

  void start(WidgetTester tester) {
    saved = {};
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      final args = call.arguments as Map;
      switch (call.method) {
        case 'write':
          saved[args['key'] as String] = args['value'] as String;
        case 'delete':
          saved.remove(args['key']);
        case 'read':
          return saved[args['key']];
      }
      return null;
    });
    server = _FakeServer();
    session = AdminSession();
    final client = ApiClient(session);
    client.dio.interceptors.insert(2, server); // after the session header is added
    api = AdminApi(client);
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> logIn(WidgetTester tester, String password) async {
    await tester.enterText(find.byType(TextField).first, 'admin@example.com');
    await tester.enterText(find.byType(TextField).last, password);
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Log in'));
    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await settle(tester);
  }

  testWidgets('wrong password is refused, right one opens the app, log out closes it', (tester) async {
    start(tester);
    await tester.pumpWidget(SmartBondhuAdminApp(api: api, session: session));
    await logIn(tester, 'wrong');
    expect(find.text('Wrong email or password'), findsOneWidget);
    expect(server.seen, isEmpty, reason: 'no data is requested before login');

    await logIn(tester, 'right');
    expect(find.byTooltip('Log out'), findsOneWidget);
    expect(server.seen, isNotEmpty);
    expect(server.seen.toSet(), {'Bearer good'});
    expect(saved.values, ['good'], reason: 'the session is kept, the password is not');

    await tester.tap(find.byTooltip('Log out'));
    await settle(tester);
    expect(find.widgetWithText(FilledButton, 'Log in'), findsOneWidget);
    expect(saved, isEmpty);
  });

  testWidgets('a server without admin login opens directly, and asks for login once it has one', (tester) async {
    start(tester);
    server.hasLogin = false;
    expect(await tester.runAsync(api.serverHasLogin), isFalse);
    session.allowWithoutLogin();
    await tester.pumpWidget(SmartBondhuAdminApp(api: api, session: session));
    await tester.pump();
    expect(find.byType(AdminShellPage), findsOneWidget);
    expect(find.byTooltip('Log out'), findsNothing, reason: 'there is no login to end');
    // The server gets its login while the app is open.
    server.hasLogin = true;
    await settle(tester);
    expect(find.widgetWithText(FilledButton, 'Log in'), findsOneWidget);
  });

  testWidgets('the login page opens the app when the server turns out to have no login', (tester) async {
    start(tester);
    server
      ..hasLogin = false
      ..isOpen = true;
    await tester.pumpWidget(SmartBondhuAdminApp(api: api, session: session));
    await settle(tester);
    expect(find.byType(AdminShellPage), findsOneWidget);
    expect(find.byType(LoginPage), findsNothing);
  });

  testWidgets('an ended session returns to the login page', (tester) async {
    start(tester);
    saved['admin_token'] = 'old';
    await session.restore();
    await tester.pumpWidget(SmartBondhuAdminApp(api: api, session: session));
    await settle(tester);
    expect(find.widgetWithText(FilledButton, 'Log in'), findsOneWidget);
  });
}
