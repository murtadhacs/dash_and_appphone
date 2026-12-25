import 'dart:io';

import 'package:alrhman_dashboard/api/admin_api.dart';
import 'package:alrhman_dashboard/api/api_client.dart';
import 'package:alrhman_dashboard/api/app_services.dart';
import 'package:alrhman_dashboard/api/token_store.dart';
import 'package:alrhman_dashboard/app_shell.dart';
import 'package:alrhman_dashboard/core/baghdad_time.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'fake_server.dart';

/// التطبيق كاملاً فوق الخادم الوهمي، مع مخزن الجلسة لفحصه.
class TestApp {
  TestApp(this.t, this.server, this.store, this.services);
  final WidgetTester t;
  final FakeServer server;
  final MemoryTokenStore store;
  final AppServices services;

  static Future<TestApp> start(
    WidgetTester t, {
    FakeServer? server,
    List<String> roles = const ['manager'],
    bool loggedIn = true,
    Size size = const Size(1600, 1400),
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    server ??= FakeServer(roles: roles);
    final store = MemoryTokenStore();
    if (loggedIn) await store.save(token: fakeToken, username: 'admin');
    final client = ApiClient(
      baseUrl: 'https://fake.test',
      client: server.client,
    );
    final services = AppServices(client, AdminApi(client, store), store);
    await t.pumpWidget(
      AppScope(
        services: services,
        child: MaterialApp(
          theme: ThemeData(fontFamily: 'Cairo', useMaterial3: true),
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const AppShell(),
        ),
      ),
    );
    final app = TestApp(t, server, store, services);
    await app.settle();
    return app;
  }

  /// بلا pumpAndSettle: في الشاشات حركات متكررة.
  Future<void> settle() async {
    for (var i = 0; i < 12; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tap(Finder f) async {
    await t.ensureVisible(f);
    await t.tap(f);
    await settle();
  }

  Future<void> tapText(String text) => tap(find.text(text).last);
  Future<void> tapTip(String tip) => tap(find.byTooltip(tip).first);

  Future<void> close() async {
    await t.pumpWidget(const SizedBox());
    await t.pump();
  }
}

/// خط Cairo والتواريخ وساعة ثابتة (الأربعاء 2026-12-23 صباحاً: يوم دوام).
void setUpApp() {
  setUpAll(() async {
    await initializeDateFormatting();
    for (final family in ['Cairo', 'Roboto']) {
      final loader = FontLoader(family);
      for (final f in ['Regular', 'SemiBold', 'Bold']) {
        final bytes = File('test/fonts/Cairo-$f.ttf').readAsBytesSync();
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
      }
      await loader.load();
    }
  });
  setUp(() => BaghdadTime.clock = () => DateTime.utc(2026, 12, 23, 7));
  tearDown(() => BaghdadTime.clock = DateTime.now);
}

/// واجهة بتوكن صالح دون جلسة محمّلة ودون واجهة مستخدم.
(AdminApi, ApiClient) managerlessApi(FakeServer server, TokenStore store) {
  final client = ApiClient(baseUrl: 'https://fake.test', client: server.client)
    ..token = fakeToken;
  return (AdminApi(client, store), client);
}
