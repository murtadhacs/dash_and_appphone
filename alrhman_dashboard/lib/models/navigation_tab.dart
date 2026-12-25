import '../core/permissions.dart';
import 'session.dart';

enum NavigationTab {
  dashboard,
  students,
  attendance,
  devices,
  banners,
  broadcasts,
  schedule,
  settings,
  activityLog,

  /// قسم «الحسابات»: الأقساط والمصروفات والمعلمون.
  tuition,
  academicYear,
  expenses,
  teachers,

  /// حسابات دخول الموظفين (غير «الحسابات» المالية).
  staffAccounts,
  myAccount,
  login;

  /// من يفتح هذه الصفحة؟ المصدر الوحيد للقائمة والاختصارات و`_buildScreen`.
  bool allowedFor(Session s) => switch (this) {
    dashboard || myAccount => true,
    students => s.can(P.studentsView),
    attendance => s.can(P.attendanceView),
    devices => s.can(P.devicesView),
    banners => s.can(P.bannersView),
    broadcasts => s.canAny(const [P.broadcastsViewLog, P.broadcastsSend]),
    schedule => s.can(P.scheduleView),
    settings => s.can(P.settingsView),
    activityLog => s.can(P.activityLogView),
    tuition => s.can(P.tuitionView),
    academicYear => s.can(P.tuitionView) && s.can(P.tuitionYear),
    expenses => s.canAny(const [P.expensesView, P.salariesView]),
    teachers => s.can(P.teachersView),
    staffAccounts => s.can(P.accountsManage),
    login => false,
  };

  /// شاشات قسم «الحسابات» (تُظلَّل مجموعتها في الشريط الجانبي).
  bool get isAccounts =>
      this == tuition ||
      this == academicYear ||
      this == expenses ||
      this == teachers;
}
