import 'package:alrhman_dashboard/core/permissions.dart';
import 'package:alrhman_dashboard/models/navigation_tab.dart';
import 'package:alrhman_dashboard/widgets/common/app_dropdown.dart';
import 'package:alrhman_dashboard/widgets/common/async_states.dart';
import 'package:alrhman_dashboard/widgets/layout/sidebar.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_harness.dart';
import 'support/fake_server.dart';
import 'support/staff_fake.dart';

/// عناصر القائمة بترتيبها. المجموعة وأبناؤها عناصر مستقلة.
const _menu = [
  'نظرة عامة', 'الطلاب', 'الحضور والإجازات', 'الحسابات', 'الأقساط', //
  'المصروفات', 'المعلمون', 'الأجهزة', 'التواصل والإعلانات', 'البنرات',
  'الإشعارات الجماعية', 'الجداول الأسبوعية', 'إعدادات المدرسة',
  'سجل النشاط', 'حسابات الموظفين',
];

class _Role {
  final List<String> roles;
  final String label;
  final Set<String> hiddenMenu;

  /// صفحة → (ما يجب أن يظهر، ما يجب ألا يظهر). `tip:` لتلميح زر أيقونة.
  final Map<String, (List<String>, List<String>)> pages;
  const _Role(this.roles, this.label, this.hiddenMenu, this.pages);
}

const _shortcuts = ['إضافة طالب', 'منح إجازة', 'إضافة جدول', 'إضافة بانر'];
const _operations = <String, (List<String>, List<String>)>{
  'نظرة عامة': (
    [
      ..._shortcuts, 'تصدير الحضور', 'أولياء الأمور', 'آخر الوصولات', //
      'عرض سجل الحضور', 'إدارة الأجهزة',
    ],
    [],
  ),
  'الطلاب': (
    [
      'إضافة طالب', 'تصدير Excel', 'أولياء الأمور', 'الهاتف', 'الإجراءات', //
      'tip:تعديل بيانات الطالب', 'tip:تعطيل الطالب',
    ],
    [],
  ),
  'الحضور والإجازات': (
    [
      'منح إجازة', 'إلغاء الإجازة', 'إدارة العطل', 'إيقاف الدوام', //
      'تصدير Excel', 'تسجيل حضور يدوي',
    ],
    [],
  ),
  'المعلمون': (['إضافة معلم', 'حضور المعلمين', 'tip:تعديل بيانات المعلم'], []),
  'الأجهزة': (['إضافة جهاز', 'تعديل الموقع', 'تعطيل'], []),
  'البنرات': (
    ['إضافة بانر', 'tip:معاينة', 'tip:تعديل', 'tip:تحميل', 'tip:حذف'],
    [],
  ),
  'الإشعارات الجماعية': (['معاينة وإرسال', 'ولي أمر', 'سجل الإشعارات'], []),
  'الجداول الأسبوعية': (['إضافة جدول', 'إعداد الجدول', 'إعداد جدول الصف'], []),
};
const _money = <String, (List<String>, List<String>)>{
  'المصروفات': (
    ['إضافة مصروف', 'فئة جديدة', 'تقرير السنة', 'tip:إلغاء المصروف'],
    [],
  ),
};
const _noStaffMoney = {
  'الأقساط', 'المصروفات', 'سجل النشاط', 'حسابات الموظفين', //
};

final _roles = [
  _Role(
    const ['manager'],
    'مدير النظام',
    const {},
    {
      ..._operations,
      ..._money,
      'الأقساط': const (['تغيير السنة الدراسية'], []),
      'إعدادات المدرسة': const (
        ['حفظ التغييرات', 'استعادة القيم المحفوظة'],
        ['للقراءة فقط'],
      ),
      'سجل النشاط': const ([], []),
      'حسابات الموظفين': const (['إضافة حساب'], []),
    },
  ),
  _Role(
    const ['assistant'],
    'معاون',
    _noStaffMoney,
    {
      ..._operations,
      'إعدادات المدرسة': const (
        ['للقراءة فقط'],
        ['حفظ التغييرات', 'استعادة القيم المحفوظة'],
      ),
    },
  ),
  const _Role(
    ['accountant'],
    'محاسب',
    {
      'الحضور والإجازات', 'المعلمون', 'الأجهزة', 'التواصل والإعلانات', //
      'البنرات', 'الإشعارات الجماعية', 'الجداول الأسبوعية',
      'إعدادات المدرسة', 'سجل النشاط', 'حسابات الموظفين',
    },
    {
      'نظرة عامة': (
        ['إجمالي الطلاب'],
        [
          ..._shortcuts, 'تصدير الحضور', 'أولياء الأمور', 'آخر الوصولات', //
          'إدارة الأجهزة', 'عرض الأجهزة',
        ],
      ),
      'الطلاب': (
        ['تصدير Excel'],
        [
          'إضافة طالب', 'أولياء الأمور', 'الهاتف', 'الإجراءات', //
          'tip:تعديل بيانات الطالب', 'tip:تعطيل الطالب',
        ],
      ),
      'الأقساط': (['أقساط الصفوف'], ['تغيير السنة الدراسية']),
      'المصروفات': (
        ['إضافة مصروف', 'فئة جديدة', 'تقرير السنة', 'tip:إلغاء المصروف'],
        ['كل المعلمين'],
      ),
    },
  ),
  const _Role(['viewer'], 'مشاهد', {..._noStaffMoney, 'إعدادات المدرسة'}, {
    'نظرة عامة': (
      ['تصدير الحضور', 'آخر الوصولات', 'عرض الأجهزة'],
      [..._shortcuts, 'أولياء الأمور', 'إدارة الأجهزة'],
    ),
    'الطلاب': (
      ['تصدير Excel'],
      [
        'إضافة طالب', 'أولياء الأمور', 'الهاتف', 'الإجراءات', //
        'tip:تعديل بيانات الطالب', 'tip:تعطيل الطالب',
      ],
    ),
    'الحضور والإجازات': (
      ['تصدير Excel'],
      [
        'منح إجازة', 'إلغاء الإجازة', 'إدارة العطل', 'إيقاف الدوام', //
        'تسجيل حضور يدوي', 'العمليات',
      ],
    ),
    'المعلمون': (
      ['حضور المعلمين'],
      ['إضافة معلم', 'tip:تعديل بيانات المعلم', 'الإجراءات'],
    ),
    'الأجهزة': (['المدخل الرئيسي'], ['إضافة جهاز', 'تعديل الموقع', 'تعطيل']),
    'البنرات': (
      ['tip:معاينة', 'tip:تحميل'],
      ['إضافة بانر', 'tip:تعديل', 'tip:حذف'],
    ),
    'الإشعارات الجماعية': (['سجل الإشعارات'], ['معاينة وإرسال']),
    'الجداول الأسبوعية': (
      ['لم يُعدّ جدول هذا الصف بعد'],
      ['إضافة جدول', 'إعداد الجدول', 'إعداد جدول الصف'],
    ),
  }),
  _Role(
    const ['assistant', 'accountant'],
    'معاون، محاسب',
    const {'سجل النشاط', 'حسابات الموظفين'},
    {
      ..._operations,
      'الأقساط': const (['أقساط الصفوف'], ['تغيير السنة الدراسية']),
      'المصروفات': (
        [..._money['المصروفات']!.$1, 'كل المعلمين'],
        const <String>[],
      ),
      'إعدادات المدرسة': const (['للقراءة فقط'], ['حفظ التغييرات']),
    },
  ),
];

FakeServer _server(List<String> roles) {
  final s = FakeServer(roles: roles);
  s.leaves.add('3|2026-12-23');
  s.accounts.teachers.add({
    'id': 1,
    'first_name': 'علي',
    'father_name': 'حسن',
    'grandfather_name': 'كاظم',
    'full_name': 'علي حسن كاظم',
    'phone': '+9647701234567',
    'gender': 'male',
    'status': 'active',
  });
  s.accounts.expenses.addAll([
    for (final c in s.accounts.categories.take(2))
      {
        'id': c['id'],
        'category': {'id': c['id'], 'name': c['name']},
        'amount': 1000,
        'expense_date': '2026-10-30',
        'note': null,
        'teacher': null,
        'academic_year': '2026-2027',
        'status': 'active',
        'created_at': '2026-10-30T10:00:00+03:00',
      },
  ]);
  return s;
}

Finder _inMenu(String label) =>
    find.descendant(of: find.byType(Sidebar), matching: find.text(label));

/// نص داخل الصفحة لا في القائمة الجانبية.
Finder _inPage(String what) {
  final f = what.startsWith('tip:')
      ? find.byTooltip(what.substring(4))
      : find.text(what);
  return find.byElementPredicate((e) {
    if (!f.evaluate().contains(e)) return false;
    return e.findAncestorWidgetOfExactType<Sidebar>() == null;
  }, description: '«$what» في الصفحة');
}

void main() {
  setUpApp();

  for (final role in _roles) {
    testWidgets('${role.label}: الصفحات والأزرار بلا أي طلب مرفوض', (t) async {
      final app = await TestApp.start(t, server: _server(role.roles));
      expect(_inMenu(role.label), findsOneWidget);
      for (final item in _menu) {
        expect(
          _inMenu(item),
          role.hiddenMenu.contains(item) ? findsNothing : findsOneWidget,
          reason: item,
        );
      }
      final visible = {
        for (final m in _menu)
          if (!role.hiddenMenu.contains(m)) m,
      }..removeAll({'الحسابات', 'التواصل والإعلانات'});
      expect(role.pages.keys.toSet(), visible, reason: 'كل صفحة مرئية مفحوصة');

      for (final MapEntry(key: page, value: (shown, hidden))
          in role.pages.entries) {
        await app.tap(_inMenu(page));
        expect(find.byType(ErrorView), findsNothing, reason: page);
        expect(find.byType(LoadingView), findsNothing, reason: page);
        for (final s in shown) {
          expect(_inPage(s), findsAtLeastNWidgets(1), reason: '$page: $s');
        }
        for (final h in hidden) {
          expect(_inPage(h), findsNothing, reason: '$page: $h');
        }
      }
      await app.tapTip('حسابي');
      expect(_inPage('تغيير كلمة المرور'), findsWidgets);
      expect(app.server.staff.denied, isEmpty);
      expect(t.takeException(), isNull);
      await app.close();
    });
  }

  testWidgets('المدير: كل الأقسام الفرعية وأزرار الأقساط والتقرير', (t) async {
    final server = _server(const ['manager']);
    server.accounts.gradeFees['روضة 1'] = 500000;
    final app = await TestApp.start(t, server: server);
    await app.tap(_inMenu('الأقساط'));
    await app.tapText('أقساط الصفوف');
    expect(find.byTooltip('تعديل القسط'), findsWidgets);
    await app.tapText('أقساط الطلاب');
    await app.tapText('عمر فيصل المنصور');
    expect(find.text('تسجيل دفعة'), findsOneWidget);
    expect(find.text('تحديد الخصم'), findsOneWidget);
    await app.tapText('رجوع للقائمة');
    await app.tapText('تغيير السنة الدراسية');
    expect(find.byType(ErrorView), findsNothing);
    await app.tap(_inMenu('المصروفات'));
    await app.tapText('تقرير السنة');
    expect(find.text('حسب الفئة'), findsOneWidget);
    expect(server.staff.denied, isEmpty);
    await app.close();
  });

  testWidgets('المحاسب: مصروف راتب بلا حقل معلم، والمعلمون لا يُطلبون', (
    t,
  ) async {
    final app = await TestApp.start(t, server: _server(const ['accountant']));
    await app.tap(_inMenu('المصروفات'));
    await app.tapText('إضافة مصروف');
    expect(find.text('اكتب اسم صاحب الراتب في الملاحظة.'), findsOneWidget);
    expect(find.text('المعلم'), findsNothing);
    expect(
      app.server.requests.where((r) => r.url.path.contains('teachers')),
      isEmpty,
    );
    await app.close();
  });

  testWidgets('expenses.edit وحدها: فئات غير الرواتب فقط', (t) async {
    final server = _server(const ['accountant']);
    server.staff.roles['accountant']!.remove(P.salariesEdit);
    final app = await TestApp.start(t, server: server);
    await app.tap(_inMenu('المصروفات'));
    // مصروفان: راتب وإيجار؛ زر الإلغاء للإيجار فقط.
    expect(find.byTooltip('إلغاء المصروف'), findsOneWidget);
    await app.tapText('إضافة مصروف');
    final items = t
        .widget<AppDropdown<int>>(find.byType(AppDropdown<int>))
        .items
        .map((i) => i.label);
    expect(items, isNot(contains('رواتب')));
    expect(items, contains('إيجار'));
    await app.close();
  });

  testWidgets('رأس المجموعة يفتح أول ابن مسموح', (t) async {
    final app = await TestApp.start(t, server: _server(const ['assistant']));
    await app.tap(_inMenu('الحسابات'));
    expect(_inPage('إضافة معلم'), findsOneWidget);
    await app.close();
  });

  testWidgets('سحب الصلاحية: 403 يعيد قراءة الحساب وتختفي الصفحة', (t) async {
    final app = await TestApp.start(t, server: _server(const ['assistant']));
    await app.tap(_inMenu('الأجهزة'));
    app.server.staff.roles['assistant']!.removeAll({
      P.devicesView,
      P.devicesManage,
    });
    app.server.requests.clear();
    await app.tapText('تحديث');
    expect(_inMenu('الأجهزة'), findsNothing);
    expect(_inPage('نظرة عامة'), findsOneWidget);
    expect(find.text('تسجيل الدخول'), findsNothing);
    expect(
      app.server.requests.where((r) => r.url.path.endsWith('/me')).length,
      1,
    );
    await app.close();
  });

  testWidgets('403 متكرر دون تغيّر الصلاحيات لا يدور ولا يُخرج', (t) async {
    final server = _server(const ['manager']);
    final app = await TestApp.start(t, server: server);
    var notified = 0;
    app.services.api.session.addListener(() => notified++);
    server.intercept = (r) async => r.url.path.endsWith('/devices')
        ? server.staff.deny('GET', '/api/admin/devices', () => {}, {})
        : null;
    server.requests.clear();
    await app.tap(_inMenu('الأجهزة'));
    expect(find.text('ليس لديك صلاحية لهذا الإجراء'), findsOneWidget);
    expect(server.requests.where((r) => r.url.path.endsWith('/me')).length, 1);
    expect(notified, 0);
    await app.close();
  });

  test('بلا صلاحيات: النظرة العامة و«حسابي» فقط', () {
    const none = <NavigationTab>[
      NavigationTab.dashboard,
      NavigationTab.myAccount,
    ];
    expect(NavigationTab.values.where((x) => x.allowedFor(emptySession)), none);
  });

  testWidgets('القائمة المنسدلة تقبل العودة إلى «الكل»', (t) async {
    final app = await TestApp.start(t, server: _server(const ['manager']));
    await app.tap(_inMenu('المصروفات'));
    await app.tap(find.text('جميع الفئات'));
    await app.tapText('إيجار');
    expect(app.server.requests.last.url.queryParameters['category_id'], '2');
    await app.tap(find.byType(AppDropdown<int?>).first);
    await app.tapText('جميع الفئات');
    expect(
      app.server.requests.last.url.queryParameters.containsKey('category_id'),
      isFalse,
    );
    await app.close();
  });
}
