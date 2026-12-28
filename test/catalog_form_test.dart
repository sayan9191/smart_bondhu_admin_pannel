import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartbandhu_admin/core/config/app_config.dart';
import 'package:smartbandhu_admin/core/network/api_client.dart';
import 'package:smartbandhu_admin/data/admin_api.dart';
import 'package:smartbandhu_admin/features/catalog/catalog_form_page.dart';

void main() {
  setUpAll(AppConfig.init);

  Future<List<RequestOptions>> open(WidgetTester tester, CatalogFormPage Function(AdminApi api) page) async {
    final sent = <RequestOptions>[];
    final client = ApiClient();
    client.dio.interceptors.insert(
      0,
      InterceptorsWrapper(
        onRequest: (o, h) {
          sent.add(o);
          h.resolve(Response(requestOptions: o, statusCode: 200, data: <String, dynamic>{}));
        },
      ),
    );
    await tester.binding.setSurfaceSize(const Size(320, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home: page(AdminApi(client))));
    return sent;
  }

  Future<void> save(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('a new category needs both languages and sends both', (tester) async {
    final sent = await open(tester, (api) => CatalogFormPage(api: api, kind: CatalogKind.category));
    await tester.enterText(find.byKey(const Key('name_en')), 'Pet Care');
    await save(tester);
    expect(find.text('Enter the Bengali name'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('name_bn')), 'Pet');
    await save(tester);
    expect(find.text('Write this in Bengali letters'), findsOneWidget);
    expect(sent, isEmpty);
    await tester.enterText(find.byKey(const Key('name_bn')), 'পোষা প্রাণী');
    await tester.enterText(find.byKey(const Key('description_bn')), 'যত্ন');
    await save(tester);
    final data = sent.single.data as Map;
    expect(sent.single.path, '/admin/catalog/categories');
    expect(
      [data['name'], data['slug'], data['name_bn'], data['description_bn']],
      ['Pet Care', 'pet-care', 'পোষা প্রাণী', 'যত্ন'],
    );
  });

  testWidgets('a service checks its price even when scrolled away', (tester) async {
    final sent = await open(
      tester,
      (api) => CatalogFormPage(api: api, kind: CatalogKind.service, id: 's1', name: 'Fan', price: 0),
    );
    await save(tester);
    expect(sent, isEmpty);
    await tester.enterText(find.byKey(const Key('price')), '250');
    await save(tester);
    expect(sent.single.method, 'PATCH');
    expect((sent.single.data as Map)['base_price'], 250);
  });
}
