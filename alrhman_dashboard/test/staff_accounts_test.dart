import 'dart:convert';

import 'package:alrhman_dashboard/core/staff_credentials.dart';
import 'package:alrhman_dashboard/models/staff_account.dart';
import 'package:alrhman_dashboard/widgets/accounts/accounts_widgets.dart';
import 'package:alrhman_dashboard/widgets/layout/sidebar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_harness.dart';
import 'support/fake_server.dart';

void _addStaff(
  FakeServer s, {
  int id = 50,
  String username = 'sara',
  List<String> roles = const ['viewer'],
  bool active = true,
}) => s.staff.accounts.add({
  'id': id,
  'username': username,
  'display_name': 'سارة',
  'password': 'sara-password',
  'active': active,
  'roles': [...roles],
});

Future<TestApp> _open(WidgetTester t, {FakeServer? server}) async {
  final app = await TestApp.start(t, server: server);
  await app.tapText('حسابات الموظفين');
  return app;
}

Map<String, dynamic> _lastBody(FakeServer s, String method, String path) =>
    jsonDecode(
          s.requests
              .lastWhere((r) => r.method == method && r.url.path == path)
              .body,
        )
        as Map<String, dynamic>;

/// كل نص ظاهر، بما فيه القابل للتحديد.
bool _onScreen(String text) => find.textContaining(text).evaluate().isNotEmpty;

void main() {
  setUpApp();

  group('التحويل والتحقق', () {
    test('الأرقام العربية والفارسية تصير لاتينية', () {
      expect(cleanUsername('  Ali.٠١٢۳۴۵ '), 'Ali.012345');
      expect(cleanActivationCode('ab٢٣۴-cd۵٦٧'), 'AB234-CD567');
      expect(cleanActivationCode(' ab234 cd567 '), 'AB234-CD567');
      expect(cleanActivationCode('ab234cd567'), 'AB234-CD567');
      expect(cleanActivationCode('ab2'), 'AB2');
    });

    test('حدود كلمة المرور بالبايت', () {
      String? e(String p) => newPasswordError(p, username: 'Sara.Ahmad1');
      expect(e('123456789'), isNotNull);
      expect(e('1234567890'), isNull);
      expect(e('سسسس'), isNotNull); // 8 بايت
      expect(e('سسسسس'), isNull); // 10 بايت
      expect(e('س' * 36), isNull); // 72 بايت
      expect(e('س' * 37), isNotNull);
      expect(e('a' * 73), isNotNull);
      expect(e('sara.ahmad1'), isNotNull); // تساوي اسم المستخدم
    });

    test('نص الرمز لا يظهر عند طباعته', () {
      const c = ActivationCode(username: 'x', code: 'SECRET', expiresAt: null);
      expect('$c', isNot(contains('SECRET')));
    });
  });

  testWidgets(
    'الدخول: أرقام عربية في الاسم، وحالة الأحرف كما كُتبت، واتجاه LTR',
    (t) async {
      final app = await TestApp.start(t, loggedIn: false);
      expect(
        find.text('نسيت كلمة المرور؟ اطلب رمز تفعيل من مدير النظام'),
        findsOneWidget,
      );
      expect(find.textContaining('الدعم الفني'), findsNothing);
      for (final f in t.widgetList<TextField>(find.byType(TextField))) {
        expect(f.textDirection, TextDirection.ltr);
      }
      await t.enterText(find.byType(TextFormField).at(0), 'Ali٠۱');
      await t.enterText(find.byType(TextFormField).at(1), 'كلمة٠١');
      await app.tapText('دخول إلى اللوحة');
      final body = _lastBody(app.server, 'POST', '/api/admin/login');
      expect(body['username'], 'Ali01');
      expect(body['password'], 'كلمة٠١'); // كلمة المرور لا تُغيَّر
      await app.close();
    },
  );

  testWidgets('التفعيل: رمز خاطئ ثم صحيح بأرقام عربية ثم الدخول', (t) async {
    final server = FakeServer();
    _addStaff(server);
    server.staff.accounts.last
      ..['password'] = null
      ..['code'] = 'AB234CD567';
    final app = await TestApp.start(t, server: server, loggedIn: false);
    await app.tapText('تفعيل الحساب');
    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(4));
    for (final f in t.widgetList<TextField>(find.byType(TextField))) {
      expect(f.textDirection, TextDirection.ltr);
    }
    Future<void> submit(String code, String p1, String p2) async {
      await t.enterText(fields.at(0), 'sara');
      await t.enterText(fields.at(1), code);
      await t.enterText(fields.at(2), p1);
      await t.enterText(fields.at(3), p2);
      await app.tapText('تفعيل الحساب');
    }

    int sent() => server.requests
        .where((r) => r.url.path == '/api/admin/activate')
        .length;

    await submit('ab234-cd567', 'new-password-1', 'different-one');
    expect(find.text('كلمتا المرور غير متطابقتين'), findsOneWidget);
    expect(sent(), 0);

    await submit('zzzzz-zzzzz', 'new-password-1', 'new-password-1');
    expect(
      find.text('الرمز غير صالح أو منتهي، اطلب رمزًا جديدًا من المدير'),
      findsOneWidget,
    );

    await submit('ab٢٣٤ cd۵۶۷', 'new-password-1', 'new-password-1');
    expect(
      _lastBody(server, 'POST', '/api/admin/activate')['code'],
      'AB234-CD567',
    );
    expect(
      server.requests
          .lastWhere((r) => r.url.path == '/api/admin/activate')
          .headers
          .containsKey('Authorization'),
      isFalse,
    );
    expect(find.textContaining('تم تفعيل الحساب'), findsOneWidget);
    expect(find.text('sara'), findsOneWidget); // الاسم جاهز للدخول
    await t.enterText(find.byType(TextFormField).at(1), 'new-password-1');
    await app.tapText('دخول إلى اللوحة');
    expect(find.byType(Sidebar), findsOneWidget);
    expect(find.text('مشاهد'), findsOneWidget);
    await app.close();
  });

  testWidgets('التفعيل على الجوال يبدأ من أعلى النموذج', (t) async {
    final app = await TestApp.start(
      t,
      loggedIn: false,
      size: const Size(390, 600),
    );
    await app.tapText('تفعيل الحساب');
    expect(t.getTopLeft(find.byType(TextFormField).first).dy, greaterThan(0));
    await app.close();
  });

  testWidgets('إنشاء حساب: أدوار بمربعات، والرمز مرة واحدة ولا يُخزَّن', (
    t,
  ) async {
    String? clipboard;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    final logs = <String>[];
    final print = debugPrint;
    debugPrint = (m, {wrapWidth}) => logs.add(m ?? '');
    final app = await _open(t);
    await app.tapText('إضافة حساب');
    expect(find.byType(ConfirmCheck), findsNWidgets(4));
    await t.enterText(find.byType(TextFormField).at(0), 'Sara.٠١');
    await t.enterText(find.byType(TextFormField).at(1), 'سارة أحمد');
    await app.tapText('إنشاء الحساب');
    expect(find.text('اختر دوراً واحداً على الأقل'), findsOneWidget);
    await app.tapText('معاون');
    await app.tapText('محاسب');
    await app.tapText('إنشاء الحساب');
    expect(_lastBody(app.server, 'POST', '/api/admin/accounts'), {
      'username': 'Sara.01',
      'display_name': 'سارة أحمد',
      'role_ids': [2, 3],
    });
    final raw = app.server.staff.accounts.last['code'] as String;
    final code = '${raw.substring(0, 5)}-${raw.substring(5)}';
    expect(find.text(code), findsOneWidget);
    expect(_onScreen('sara.01'), isTrue); // الاسم كما حفظه الخادم
    expect(_onScreen('2026-12-27 10:30'), isTrue);
    await app.tapText('نسخ الرمز');
    expect(clipboard, code);
    await app.tapText('إغلاق');
    expect(_onScreen(code), isFalse);
    expect(find.text('بانتظار التفعيل'), findsOneWidget);
    expect(await app.store.readToken(), isNot(contains(raw)));
    expect(await app.store.readUsername(), 'admin');
    expect(logs.join().contains(raw) || logs.join().contains(code), isFalse);
    debugPrint = print;
    await app.close();
  });

  testWidgets('اسم مستخدم مكرر أو غير صالح يبقي النافذة مفتوحة', (t) async {
    final server = FakeServer();
    _addStaff(server);
    final app = await _open(t, server: server);
    await app.tapText('إضافة حساب');
    await app.tapText('مشاهد');
    await t.enterText(find.byType(TextFormField).at(0), 'سارة');
    await app.tapText('إنشاء الحساب');
    expect(find.textContaining('من 3 إلى 50 حرفاً'), findsOneWidget);
    await t.enterText(find.byType(TextFormField).at(0), 'SARA');
    await app.tapText('إنشاء الحساب');
    expect(find.text('اسم المستخدم مستخدم لحساب آخر'), findsOneWidget);
    await app.close();
  });

  testWidgets('تعديل الأدوار، وحماية آخر مدير', (t) async {
    final server = FakeServer();
    _addStaff(server);
    final app = await _open(t, server: server);
    await app.tap(find.byTooltip('تعديل الحساب').last);
    await app.tap(
      find.descendant(
        of: find.byType(ConfirmCheck),
        matching: find.text('محاسب'),
      ),
    );
    await app.tapText('حفظ التعديلات');
    expect(server.staff.accounts.last['roles'], ['accountant', 'viewer']);

    await app.tap(find.byTooltip('تعديل الحساب').first);
    for (final r in ['مدير النظام', 'مشاهد']) {
      await app.tap(
        find.descendant(of: find.byType(ConfirmCheck), matching: find.text(r)),
      );
    }
    await app.tapText('حفظ التعديلات');
    expect(
      find.text('يجب أن يبقى حساب مدير نظام فعّال واحد على الأقل'),
      findsOneWidget,
    );
    await app.close();
  });

  testWidgets('حسابي في القائمة: بلا تعطيل ولا رمز جديد', (t) async {
    final app = await _open(t);
    expect(find.text('admin (أنت)'), findsOneWidget);
    expect(find.byTooltip('تعديل الحساب'), findsOneWidget);
    expect(find.byTooltip('تعطيل الحساب'), findsNothing);
    expect(find.byTooltip('رمز تفعيل جديد'), findsNothing);
    await app.close();
  });

  testWidgets('تعطيل ثم تفعيل بتأكيد، ولا رمز لحساب معطّل', (t) async {
    final server = FakeServer();
    _addStaff(server);
    final app = await _open(t, server: server);
    await app.tapTip('تعطيل الحساب');
    await app.tapText('تراجع');
    expect(server.staff.accounts.last['active'], isTrue);
    await app.tapTip('تعطيل الحساب');
    await app.tapText('نعم، عطّل الحساب');
    expect(server.staff.accounts.last['active'], isFalse);
    expect(find.text('معطّل'), findsOneWidget);
    expect(find.byTooltip('رمز تفعيل جديد'), findsNothing);
    await app.tapTip('تفعيل الحساب');
    await app.tapText('نعم، فعّل الحساب');
    expect(server.staff.accounts.last['active'], isTrue);
    await app.close();
  });

  testWidgets('رمز جديد: تأكيد أولاً، ثم يُقفل الحساب ويظهر الرمز', (t) async {
    final server = FakeServer();
    _addStaff(server);
    final app = await _open(t, server: server);
    await app.tapTip('رمز تفعيل جديد');
    expect(find.textContaining('سيُقفل حساب «سارة» فوراً'), findsOneWidget);
    expect(server.staff.accounts.last['password'], isNotNull);
    await app.tapText('نعم، أصدر رمزاً');
    expect(server.staff.accounts.last['password'], isNull);
    expect(find.text('نسخ الرمز'), findsOneWidget);
    await app.tapText('إغلاق');
    expect(find.text('بانتظار التفعيل'), findsOneWidget);
    await app.close();
  });
}
