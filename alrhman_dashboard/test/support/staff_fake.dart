import 'dart:convert';

import 'package:alrhman_dashboard/api/admin_api.dart';
import 'package:alrhman_dashboard/api/api_client.dart';
import 'package:alrhman_dashboard/api/token_store.dart';
import 'package:alrhman_dashboard/core/permissions.dart';
import 'package:alrhman_dashboard/models/session.dart';
import 'package:http/http.dart' as http;

const allPermissions = {
  P.studentsView, P.studentsContacts, P.studentsCreate, P.studentsEdit, //
  P.studentsArchive, P.parentsEdit, P.parentsResetPin, P.attendanceView,
  P.attendanceManual, P.holidaysView, P.holidaysManage, P.scheduleView,
  P.scheduleEdit, P.bannersView, P.bannersManage, P.broadcastsViewLog,
  P.broadcastsSend, P.teachersView, P.teachersEdit, P.teachersAttendance,
  P.devicesView, P.devicesManage, P.tuitionView, P.tuitionPay, P.tuitionVoid,
  P.tuitionFees, P.tuitionDiscount, P.tuitionYear, P.expensesView,
  P.expensesEdit, P.salariesView, P.salariesEdit, P.reportsView,
  P.settingsView, P.settingsEdit, P.accountsManage, P.activityLogView,
};

/// صلاحيات الأدوار الأربعة كما تزرعها قاعدة البيانات (migration 000037).
Map<String, Set<String>> seededRoles() => {
  'manager': {...allPermissions},
  'assistant': {
    P.studentsView, P.studentsContacts, P.studentsCreate, P.studentsEdit, //
    P.studentsArchive, P.parentsEdit, P.parentsResetPin, P.attendanceView,
    P.attendanceManual, P.holidaysView, P.holidaysManage, P.scheduleView,
    P.scheduleEdit, P.bannersView, P.bannersManage, P.broadcastsViewLog,
    P.broadcastsSend, P.teachersView, P.teachersEdit, P.teachersAttendance,
    P.devicesView, P.devicesManage, P.settingsView,
  },
  'accountant': {
    P.studentsView, P.tuitionView, P.tuitionPay, P.tuitionVoid, //
    P.tuitionFees, P.tuitionDiscount, P.expensesView, P.expensesEdit,
    P.salariesView, P.salariesEdit, P.reportsView,
  },
  'viewer': {
    P.studentsView, P.attendanceView, P.teachersView, P.teachersAttendance, //
    P.devicesView, P.scheduleView, P.holidaysView, P.bannersView,
    P.broadcastsViewLog,
  },
};

/// واجهة بجلسة مدير، لاختبارات تبني شاشة واحدة دون `AppShell`.
AdminApi managerApi(ApiClient client, TokenStore store) =>
    AdminApi(client, store)..session.value = managerSession;

const emptySession = Session(username: 'x');

const managerSession = Session(
  id: 1,
  username: 'admin',
  roles: [StaffRole(1, 'manager')],
  permissions: allPermissions,
);

/// حسابات الموظفين والجلسات والصلاحيات بقواعد عقد API 1.23.
/// الرموز وكلمات المرور هنا وهمية ولا تخص أي خادم حقيقي.
class StaffFake {
  StaffFake(String firstToken, List<String> firstRoles) {
    accounts.add({
      'id': 1,
      'username': 'admin',
      'display_name': null,
      'password': 'admin',
      'active': true,
      'roles': [...firstRoles],
    });
    tokens[firstToken] = 1;
  }

  final roles = seededRoles();
  final List<Map<String, dynamic>> accounts = [];

  /// التوكنات الصالحة: توكن → معرّف الحساب.
  final Map<String, int> tokens = {};

  /// الصلاحيات التي رُفض طلبها (403)، ليؤكد الاختبار أن الواجهة لم تطلب ممنوعاً.
  final List<String> denied = [];
  int _nextId = 2, _serial = 1;

  static http.Response _json(Object body, [int status = 200]) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
  static http.Response _err(int s, String m) =>
      _json({'status': 'error', 'message': m}, s);

  int _roleId(String name) => roles.keys.toList().indexOf(name) + 1;
  List<Map<String, dynamic>> _rolesOf(Map<String, dynamic> a) => [
    for (final r in a['roles'] as List<String>) {'id': _roleId(r), 'name': r},
  ];

  Map<String, dynamic>? accountOf(http.Request req) {
    final token = (req.headers['Authorization'] ?? '').replaceFirst(
      'Bearer ',
      '',
    );
    final id = tokens[token];
    return accounts.where((a) => a['id'] == id).firstOrNull;
  }

  Set<String> permissionsOf(Map<String, dynamic> a) => {
    for (final r in a['roles'] as List<String>) ...roles[r]!,
  };

  Map<String, dynamic> _public(Map<String, dynamic> a) => {
    'id': a['id'],
    'username': a['username'],
    'display_name': a['display_name'],
    'status': a['active'] != true
        ? 'inactive'
        : a['password'] == null
        ? 'pending'
        : 'active',
    'roles': _rolesOf(a),
    'created_at': '2026-12-20T09:00:00+03:00',
  };

  String _newToken(int id) {
    final t = 'fake-token-${_serial++}';
    tokens[t] = id;
    return t;
  }

  void _endSessions(int id) => tokens.removeWhere((_, v) => v == id);

  Map<String, dynamic> _issueCode(Map<String, dynamic> a) {
    a['password'] = null;
    a['code'] = 'FAKE${_serial++}ABCDE'.substring(0, 10);
    _endSessions(a['id'] as int);
    final c = a['code'] as String;
    return {
      'activation_code': '${c.substring(0, 5)}-${c.substring(5)}',
      'activation_expires_at': '2026-12-27T10:30:00+03:00',
    };
  }

  bool _passwordOk(String p, String username) {
    final n = utf8.encode(p).length;
    return n >= 10 && n <= 72 && p.toLowerCase() != username.toLowerCase();
  }

  /// مسارات بلا توكن.
  http.Response? handlePublic(
    String m,
    String path,
    Map<String, dynamic> Function() body,
    String firstToken,
  ) {
    switch ((m, path)) {
      case ('POST', '/api/admin/login'):
        final b = body();
        final a = accounts
            .where(
              (a) =>
                  a['username'] == b['username'] &&
                  a['active'] == true &&
                  a['password'] != null &&
                  a['password'] == b['password'],
            )
            .firstOrNull;
        if (a == null) return _err(401, 'بيانات الدخول غير صحيحة');
        final id = a['id'] as int;
        if (id == 1) tokens[firstToken] = 1;
        return _json({
          'status': 'success',
          'data': {
            'token': id == 1 ? firstToken : _newToken(id),
            'roles': _rolesOf(a),
            'permissions': permissionsOf(a).toList(),
          },
        });
      case ('POST', '/api/admin/activate'):
        final b = body();
        final password = b['new_password'] as String;
        if (!_passwordOk(password, b['username'] as String)) {
          return _err(
            400,
            'new_password must be 10 to 72 bytes and differ from the username',
          );
        }
        final code = (b['code'] as String)
            .replaceAll(RegExp(r'[\s-]'), '')
            .toUpperCase();
        final a = accounts
            .where((a) => a['username'] == b['username'] && a['code'] == code)
            .firstOrNull;
        if (a == null || a['active'] != true) {
          return _err(400, 'Invalid or expired activation code');
        }
        a['password'] = password;
        a['code'] = null;
        return _json({'status': 'success', 'message': 'Account activated'});
    }
    return null;
  }

  http.Response? handle(
    String m,
    String path,
    Map<String, dynamic> Function() body,
    Map<String, dynamic> me,
  ) {
    Map<String, dynamic>? byId(Object? id) =>
        accounts.where((a) => a['id'] == id).firstOrNull;
    List<String> names(List ids) => [
      for (final id in ids) roles.keys.elementAt((id as int) - 1),
    ];
    switch ((m, path)) {
      case ('GET', '/api/admin/me'):
        return _json({
          'status': 'success',
          'data': {
            'id': me['id'],
            'username': me['username'],
            'display_name': me['display_name'],
            'roles': _rolesOf(me),
            'permissions': permissionsOf(me).toList(),
          },
        });
      case ('PUT', '/api/admin/me/password'):
        final b = body();
        if (b['current_password'] != me['password']) {
          return _err(401, 'current_password is incorrect');
        }
        if (!_passwordOk(b['new_password'] as String, me['username'])) {
          return _err(
            400,
            'new_password must be 10 to 72 bytes and differ from the username',
          );
        }
        me['password'] = b['new_password'];
        _endSessions(me['id'] as int);
        return _json({
          'status': 'success',
          'data': {'token': _newToken(me['id'] as int)},
        });
      case ('GET', '/api/admin/roles'):
        return _json({
          'status': 'success',
          'data': [
            for (final r in roles.entries)
              {
                'id': _roleId(r.key),
                'name': r.key,
                'description': null,
                'is_system': r.key == 'manager',
                'permissions': r.value.toList(),
                'account_count': 0,
              },
          ],
        });
      case ('GET', '/api/admin/accounts'):
        return _json({
          'status': 'success',
          'data': [for (final a in accounts) _public(a)],
        });
      case ('POST', '/api/admin/accounts'):
        final b = body();
        final username = (b['username'] as String).toLowerCase();
        if (accounts.any((a) => a['username'] == username)) {
          return _err(409, 'username is already taken');
        }
        final a = <String, dynamic>{
          'id': _nextId++,
          'username': username,
          'display_name': b['display_name'],
          'password': null,
          'active': true,
          'roles': names(b['role_ids'] as List),
        };
        accounts.add(a);
        final code = _issueCode(a);
        return _json({
          'status': 'success',
          'data': {'account': _public(a), ...code},
        });
      case ('PUT', '/api/admin/accounts'):
        final b = body();
        final a = byId(b['id']);
        if (a == null) return _err(404, 'Account not found');
        if (b['is_active'] == false && a['id'] == me['id']) {
          return _err(403, 'You cannot deactivate your own account');
        }
        final nextRoles = b['role_ids'] == null
            ? a['roles'] as List<String>
            : names(b['role_ids'] as List);
        final nextActive = b['is_active'] ?? a['active'];
        final managerLeft = accounts.any(
          (x) => identical(x, a)
              ? nextActive == true && nextRoles.contains('manager')
              : x['active'] == true &&
                    (x['roles'] as List<String>).contains('manager'),
        );
        if (!managerLeft) {
          return _err(
            409,
            'At least one active account must keep the manager role',
          );
        }
        a['roles'] = nextRoles;
        if (b.containsKey('display_name')) {
          a['display_name'] = b['display_name'] == ''
              ? null
              : b['display_name'];
        }
        if (b['is_active'] == false) {
          _endSessions(a['id'] as int);
          a['code'] = null;
        }
        a['active'] = nextActive;
        return _json({'status': 'success', 'data': _public(a)});
      case ('POST', '/api/admin/accounts/activation-code'):
        final a = byId(body()['id']);
        if (a == null) return _err(404, 'Account not found');
        if (a['id'] == me['id']) {
          return _err(
            403,
            'You cannot issue an activation code for your own account; change your password instead',
          );
        }
        if (a['active'] != true) {
          return _err(409, 'The account is deactivated; reactivate it first');
        }
        return _json({'status': 'success', 'data': _issueCode(a)});
    }
    return null;
  }

  /// 403 إن نقصت الصلاحية (أي واحدة من القائمة تكفي)، وإلا null.
  http.Response? deny(
    String m,
    String path,
    Map<String, dynamic> Function() body,
    Set<String> has,
  ) {
    final needs = _required(m, path, body);
    if (needs == null || needs.any(has.contains)) return null;
    final names = needs.isEmpty ? 'unknown route' : needs.join('|');
    denied.add('$m $path: $names');
    return _err(403, 'Missing permission: $names');
  }

  static Set<String>? _required(
    String m,
    String path,
    Map<String, dynamic> Function() body,
  ) => switch ((m, path.replaceFirst('/api/admin/', ''))) {
    (_, 'dashboard' || 'me' || 'me/password') => null,
    ('GET', 'students') => {P.studentsView},
    ('POST', 'students') => {P.studentsCreate},
    ('PUT', 'students') => {P.studentsEdit},
    ('DELETE', 'students') => {P.studentsArchive},
    ('GET', 'attendance' || 'export/excel') => {P.attendanceView},
    (_, 'leaves') => {P.attendanceManual},
    ('GET', 'holidays') => {P.holidaysView},
    (_, 'holidays' || 'holidays/cancel') => {P.holidaysManage},
    ('GET', 'settings') => {P.settingsView},
    ('PUT', 'settings') => {
      body()['key'] == 'academic_year' ? P.tuitionYear : P.settingsEdit,
    },
    ('GET', 'schedule' || 'schedule/classes' || 'schedule/export') => {
      P.scheduleView,
    },
    (_, 'schedule' || 'schedule/import') => {P.scheduleEdit},
    ('GET', 'broadcasts') => {P.broadcastsViewLog},
    ('POST', 'broadcasts') => {P.broadcastsSend},
    ('GET', 'teachers' || 'teachers/specializations') => {P.teachersView},
    ('GET', 'teachers/attendance') => {P.teachersAttendance},
    (_, 'teachers') => {P.teachersEdit},
    ('GET', 'tuition' || 'tuition/student' || 'tuition/fees') => {
      P.tuitionView,
    },
    ('PUT', 'tuition/fees') => {P.tuitionFees},
    ('PUT', 'tuition/discount') => {P.tuitionDiscount},
    ('POST', 'tuition/payments') => {P.tuitionPay},
    ('POST', 'tuition/payments/void') => {P.tuitionVoid},
    ('GET', 'expenses' || 'expenses/categories') => {
      P.expensesView,
      P.salariesView,
    },
    ('GET', 'expenses/summary') => {P.reportsView},
    ('POST', 'expenses/categories') => {P.expensesEdit},
    ('POST', 'expenses' || 'expenses/void') => {P.expensesEdit, P.salariesEdit},
    ('GET', 'banners' || 'banners/image') => {P.bannersView},
    (_, 'banners') => {P.bannersManage},
    ('GET', 'devices') => {P.devicesView},
    (_, 'devices') => {P.devicesManage},
    ('GET', 'activity-log') => {P.activityLogView},
    (_, 'accounts' || 'accounts/activation-code' || 'roles') => {
      P.accountsManage,
    },
    _ => const {},
  };
}
