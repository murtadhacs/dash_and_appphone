import 'dart:async';
import 'dart:convert';

import 'package:alrhman_dashboard/api/api_exception.dart';
import 'package:alrhman_dashboard/api/token_store.dart';
import 'package:alrhman_dashboard/widgets/common/app_dialog.dart';
import 'package:alrhman_dashboard/widgets/layout/sidebar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'support/app_harness.dart';
import 'support/fake_server.dart';

http.Response _fail(int status, String message) => http.Response(
  jsonEncode({'status': 'error', 'message': message}),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

final _login = find.text('أدخل بيانات حساب الإدارة للمتابعة');

void main() {
  setUpApp();

  testWidgets('الدخول يحفظ الصلاحيات والاسم، ولا يخزّن إلا التوكن', (t) async {
    final server = FakeServer(roles: ['viewer']);
    server.staff.accounts.first['display_name'] = 'سارة أحمد';
    final app = await TestApp.start(t, server: server, loggedIn: false);
    await t.enterText(find.byType(TextFormField).at(0), 'admin');
    await t.enterText(find.byType(TextFormField).at(1), 'admin');
    await app.tapText('دخول إلى اللوحة');
    expect(find.byType(Sidebar), findsOneWidget);
    expect(find.text('سارة أحمد'), findsOneWidget);
    expect(find.text('مشاهد'), findsOneWidget);
    expect(await app.store.readToken(), fakeToken);
    expect(await app.store.readUsername(), 'admin');
    await app.close();
  });

  testWidgets('إعادة التشغيل: لا صفحة ولا طلب آخر قبل رد /me', (t) async {
    final server = FakeServer();
    final gate = Completer<http.Response?>();
    server.intercept = (r) =>
        r.url.path.endsWith('/me') ? gate.future : Future.value();
    final app = await TestApp.start(t, server: server);
    expect(find.byType(Sidebar), findsNothing);
    expect(server.requests.map((r) => r.url.path).toSet()..remove('/health'), {
      '/api/admin/me',
    });
    gate.complete(null);
    await app.settle();
    expect(find.byType(Sidebar), findsOneWidget);
    await app.close();
  });

  testWidgets('فشل /me: إعادة محاولة دون أي صفحة، ثم دخول', (t) async {
    final server = FakeServer();
    server.intercept = (r) async =>
        r.url.path.endsWith('/me') ? _fail(503, 'unavailable') : null;
    final app = await TestApp.start(t, server: server);
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    expect(find.text('تسجيل الخروج'), findsOneWidget);
    expect(find.byType(Sidebar), findsNothing);
    expect(await app.store.readToken(), fakeToken);
    server.intercept = null;
    await app.tapText('إعادة المحاولة');
    expect(find.byType(Sidebar), findsOneWidget);
    await app.close();
  });

  testWidgets('شاشة إعادة المحاولة: الخروج يمسح التوكن', (t) async {
    final server = FakeServer();
    server.intercept = (r) async =>
        r.url.path.endsWith('/me') ? _fail(500, 'x') : null;
    final app = await TestApp.start(t, server: server);
    await app.tapText('تسجيل الخروج');
    expect(_login, findsOneWidget);
    expect(await app.store.readToken(), isNull);
    await app.close();
  });

  testWidgets('توكن منتهٍ عند التشغيل يعيد إلى الدخول', (t) async {
    final server = FakeServer();
    server.staff.tokens.clear();
    final app = await TestApp.start(t, server: server);
    expect(_login, findsOneWidget);
    expect(await app.store.readToken(), isNull);
    await app.close();
  });

  testWidgets('انتهاء الجلسة يغلق كل النوافذ المفتوحة', (t) async {
    final app = await TestApp.start(t);
    await app.tapText('إضافة طالب');
    await app.tapText('اختيار ولي أمر مسجّل');
    expect(find.byType(AppDialog), findsNWidgets(2));
    app.server.staff.tokens.clear();
    unawaited(app.services.api.devices().then((_) {}, onError: (_) {}));
    await app.settle();
    expect(find.byType(AppDialog), findsNothing);
    expect(_login, findsOneWidget);
    await app.close();
  });

  testWidgets('401 متأخر من توكن قديم لا يمس الجلسة الجديدة', (t) async {
    final server = FakeServer();
    final app = await TestApp.start(t, server: server);
    final late = Completer<http.Response?>();
    server.intercept = (r) =>
        r.url.path.endsWith('/settings') ? late.future : Future.value();
    final old = app.services.api.settings().then<Object?>(
      (v) => v,
      onError: (Object e) => e,
    );
    server.staff.tokens['new-token'] = 1;
    app.services.client.token = 'new-token';
    late.complete(_fail(401, 'Unauthorized'));
    expect(await old, isA<ApiException>());
    await app.settle();
    expect(app.services.client.token, 'new-token');
    expect(find.byType(Sidebar), findsOneWidget);
    await app.close();
  });

  Future<void> change(TestApp app, String current, String next) async {
    final f = find.byType(TextFormField);
    await app.t.enterText(f.at(0), current);
    await app.t.enterText(f.at(1), next);
    await app.t.enterText(f.at(2), next);
    await app.tapText('تغيير كلمة المرور');
  }

  testWidgets('كلمة مرور حالية خاطئة لا تُخرج، والصحيحة تحفظ التوكن الجديد', (
    t,
  ) async {
    final app = await TestApp.start(t);
    await app.tapTip('حسابي');
    await change(app, 'wrong', 'new-password-1');
    expect(find.text('كلمة المرور الحالية غير صحيحة'), findsOneWidget);
    expect(find.byType(Sidebar), findsOneWidget);
    expect(await app.store.readToken(), fakeToken);

    await change(app, 'admin', 'new-password-1');
    final token = await app.store.readToken();
    expect(token, isNot(fakeToken));
    expect(app.services.client.token, token);
    expect(find.text('كلمة المرور الحالية غير صحيحة'), findsNothing);
    await app.tapText('الأجهزة');
    expect(find.text('إضافة جهاز'), findsOneWidget);
    await app.close();
  });

  testWidgets('جلسة ميتة أثناء تغيير كلمة المرور تُخرج فعلاً', (t) async {
    final app = await TestApp.start(t);
    await app.tapTip('حسابي');
    app.server.staff.tokens.clear();
    await change(app, 'admin', 'new-password-1');
    expect(_login, findsOneWidget);
    await app.close();
  });

  test('رد /me لتوكن قديم يُتجاهل', () async {
    final server = FakeServer();
    final gate = Completer<http.Response?>();
    server.intercept = (r) => gate.future;
    final api = managerlessApi(server, MemoryTokenStore());
    final pending = api.$1.refreshMe();
    api.$2.token = 'other';
    gate.complete(null);
    await pending;
    expect(api.$1.session.value, isNull);
  });
}
