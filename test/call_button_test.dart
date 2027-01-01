import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartbandhu_admin/core/config/app_config.dart';
import 'package:smartbandhu_admin/core/network/api_client.dart';
import 'package:smartbandhu_admin/core/theme/app_theme.dart';
import 'package:smartbandhu_admin/data/admin_api.dart';
import 'package:smartbandhu_admin/features/bookings/bookings_page.dart';
import 'package:smartbandhu_admin/widgets/call_button.dart';

Map<String, dynamic> _booking(String id, String? phone) => {
      'id': id,
      'booking_number': 'SB-$id',
      'customer_name': 'Customer $id',
      'customer_email': null,
      'customer_phone': phone,
      'service_name': 'Bike wash',
      'address_summary': '1 Lane, Kolkata',
      'scheduled_at': '2027-01-02T05:00:00Z',
      'status': 'pending',
      'total_amount': '149.00',
      'created_at': '2027-01-01T05:00:00Z',
    };

void main() {
  setUpAll(AppConfig.init);

  test('numbers are dialled with the country code', () {
    for (final saved in ['9876543210', '+919876543210', '919876543210', '+91 98765-43210']) {
      expect(CallButton.dialNumber(saved), '+919876543210');
      expect(CallButton.displayNumber(saved), '+91 98765 43210');
    }
    expect(CallButton.dialNumber('+1 202 555 0100'), '+12025550100');
  });

  testWidgets('an order shows the customer number and a tap opens the dial pad', (tester) async {
    tester.view.physicalSize = const Size(320, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final opened = <String>[];
    var dialPadWorks = true;
    final messenger = tester.binding.defaultBinaryMessenger;
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'launch') opened.add((call.arguments as Map)['url'] as String);
      return dialPadWorks;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final client = ApiClient();
    client.dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) => handler.resolve(Response<Map<String, dynamic>>(
        requestOptions: options,
        statusCode: 200,
        data: {
          'items': [_booking('1', '9876543210'), _booking('2', null)],
          'total': 2,
          'page': 1,
          'page_size': 20,
          'total_pages': 1,
        },
      )),
    ));
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: BookingsPage(api: AdminApi(client))),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Customer 1'), findsOneWidget);
    expect(find.text('Customer 2'), findsOneWidget);
    expect(find.byIcon(Icons.call), findsOneWidget);

    await tester.tap(find.text('+91 98765 43210'));
    await tester.pumpAndSettle();
    expect(opened.single, 'tel:+919876543210');
    expect(find.byType(SnackBar), findsNothing);

    dialPadWorks = false;
    await tester.tap(find.byIcon(Icons.call));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not open the dial pad'), findsOneWidget);
  });
}
