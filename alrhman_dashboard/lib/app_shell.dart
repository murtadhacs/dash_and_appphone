import 'dart:async';

import 'package:flutter/material.dart';

import 'api/api_exception.dart';
import 'api/app_services.dart';
import 'core/app_colors.dart';
import 'core/permissions.dart';
import 'core/responsive.dart';
import 'core/school_day_info.dart';
import 'models/navigation_tab.dart';
import 'models/session.dart';
import 'screens/academic_year_screen.dart';
import 'screens/attendance_screen.dart';
import 'screens/activity_log_screen.dart';
import 'screens/expenses_screen.dart';
import 'screens/teachers_screen.dart';
import 'screens/tuition_screen.dart';
import 'screens/communications_screen.dart';
import 'screens/schedule_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/devices_screen.dart';
import 'screens/login_screen.dart';
import 'screens/my_account_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/staff_accounts_screen.dart';
import 'screens/students_screen.dart';
import 'widgets/common/app_button.dart';
import 'widgets/common/async_states.dart';
import 'widgets/layout/shell_scope.dart';
import 'widgets/layout/sidebar.dart';

/// الهيكل العام بعرض الشاشة كاملة: شريط جانبي كحلي ملاصق لحافة الشاشة
/// (يمين في RTL)، ولوحة محتوى رمادية تملأ الباقي بزاويتين مدوّرتين عند الشريط.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _dayInfo = ValueNotifier<SchoolDayInfo?>(null);

  NavigationTab _tab = NavigationTab.login;
  bool _booting = true;

  /// تعذرت قراءة الحساب عند التشغيل: شاشة إعادة محاولة بدل افتراض أي صلاحية.
  String? _bootError;
  bool _started = false;
  bool? _serverOnline;
  Timer? _pingTimer;

  // اختصارات تفتح نوافذ داخل شاشات أخرى
  bool _openAddStudent = false;
  bool _openLeave = false;
  bool _openSchedule = false, _openBanner = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    final services = AppScope.of(context);
    // عند 401 على أي طلب موثَّق: نرجع لشاشة الدخول.
    services.client.onUnauthorized = _endSession;
    services.client.onForbidden = services.api.refreshAfterForbidden;
    _restore();
    _ping();
    _pingTimer = Timer.periodic(const Duration(minutes: 1), (_) => _ping());
  }

  /// يقرأ الحساب وصلاحياته من الخادم قبل عرض أي صفحة.
  Future<void> _restore() async {
    final api = AppScope.of(context).api;
    if (!await api.restoreSession()) {
      if (mounted) setState(() => _booting = false);
      return;
    }
    if (mounted) await _loadAccount();
  }

  Future<void> _loadAccount() async {
    final api = AppScope.of(context).api;
    setState(() {
      _booting = true;
      _bootError = null;
    });
    String? error;
    try {
      await api.refreshMe();
    } on ApiException catch (e) {
      // 401 يُنهي الجلسة عبر onUnauthorized فتظهر شاشة الدخول.
      if (api.hasSession) error = e.message;
    } catch (_) {
      if (api.hasSession) error = 'استجابة غير متوقعة من الخادم';
    }
    if (!mounted) return;
    setState(() {
      _booting = false;
      _bootError = error;
      _tab = api.session.value == null
          ? NavigationTab.login
          : NavigationTab.dashboard;
    });
    if (api.session.value != null) _loadDayInfo();
  }

  /// نهاية الجلسة (خروج أو 401): تُغلق كل النوافذ وتُنسى الاختصارات.
  Future<void> _endSession() async {
    final cleared = AppScope.of(context).api.logout();
    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      _dayInfo.value = null;
      setState(() {
        _tab = NavigationTab.login;
        _bootError = null;
        _clearShortcuts();
      });
    }
    await cleared;
  }

  void _clearShortcuts() =>
      _openAddStudent = _openLeave = _openSchedule = _openBanner = false;

  @override
  void dispose() {
    _pingTimer?.cancel();
    _dayInfo.dispose();
    super.dispose();
  }

  Future<void> _ping() async {
    final ok = await AppScope.of(context).client.ping();
    if (mounted && ok != _serverOnline) setState(() => _serverOnline = ok);
  }

  /// حالة اليوم لشارة «الدوام الرسمي قائم» في رأس كل صفحة.
  Future<void> _loadDayInfo() async {
    try {
      final stats = await AppScope.of(context).api.dashboard();
      if (mounted) _dayInfo.value = stats.dayInfo;
    } catch (_) {
      // الشارة اختيارية؛ تبقى مخفية إن تعذرت القراءة.
    }
  }

  void _select(NavigationTab tab) {
    final session = AppScope.of(context).api.session.value;
    if (session == null || !tab.allowedFor(session)) return;
    setState(() => _tab = tab);
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.of(context).pop();
    }
  }

  /// اختصار يفتح صفحة ونافذة فيها، أو null إن نقصت صلاحية أي منهما.
  VoidCallback? _shortcut(
    NavigationTab tab,
    String permission,
    VoidCallback mark,
  ) {
    final session = AppScope.of(context).api.session.value;
    if (session == null ||
        !tab.allowedFor(session) ||
        !session.can(permission)) {
      return null;
    }
    return () => setState(() {
      _tab = tab;
      mark();
    });
  }

  Widget _buildScreen(Session session) {
    final scope = AppScope.of(context);
    switch (_tab) {
      case NavigationTab.dashboard:
        return DashboardScreen(
          onNavigate: _select,
          onOpenSchedule: _shortcut(
            NavigationTab.schedule,
            P.scheduleEdit,
            () => _openSchedule = true,
          ),
          onOpenBanner: _shortcut(
            NavigationTab.banners,
            P.bannersManage,
            () => _openBanner = true,
          ),
          onOpenQuickLeave: scope.can(P.studentsView)
              ? _shortcut(
                  NavigationTab.attendance,
                  P.attendanceManual,
                  () => _openLeave = true,
                )
              : null,
          onOpenAddStudent: scope.can(P.studentsContacts)
              ? _shortcut(
                  NavigationTab.students,
                  P.studentsCreate,
                  () => _openAddStudent = true,
                )
              : null,
        );
      case NavigationTab.students:
        return StudentsScreen(
          openAddOnStart: _openAddStudent,
          onStartHandled: () => _openAddStudent = false,
        );
      case NavigationTab.attendance:
        return AttendanceScreen(
          openLeaveOnStart: _openLeave,
          onStartHandled: () => _openLeave = false,
        );
      case NavigationTab.devices:
        return const DevicesScreen();
      case NavigationTab.settings:
        return const SettingsScreen();
      case NavigationTab.activityLog:
        return const ActivityLogScreen();
      case NavigationTab.banners:
      case NavigationTab.broadcasts:
        return CommunicationsScreen(
          showBroadcasts: _tab == NavigationTab.broadcasts,
          canBanners: NavigationTab.banners.allowedFor(session),
          canBroadcasts: NavigationTab.broadcasts.allowedFor(session),
          onSwitch: (broadcasts) => _select(
            broadcasts ? NavigationTab.broadcasts : NavigationTab.banners,
          ),
          openAddOnStart: _openBanner,
          onStartHandled: () => _openBanner = false,
        );
      case NavigationTab.schedule:
        return ScheduleScreen(
          openAddOnStart: _openSchedule,
          onStartHandled: () => _openSchedule = false,
        );
      case NavigationTab.tuition:
        return TuitionScreen(
          onOpenAcademicYear: NavigationTab.academicYear.allowedFor(session)
              ? () => _select(NavigationTab.academicYear)
              : null,
        );
      case NavigationTab.academicYear:
        return AcademicYearScreen(onBack: () => _select(NavigationTab.tuition));
      case NavigationTab.expenses:
        return const ExpensesScreen();
      case NavigationTab.teachers:
        return const TeachersScreen();
      case NavigationTab.staffAccounts:
        return const StaffAccountsScreen();
      case NavigationTab.myAccount:
        return const MyAccountScreen();
      case NavigationTab.login:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_booting) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_bootError != null) {
      return _BootErrorView(
        message: _bootError!,
        onRetry: _loadAccount,
        onLogout: _endSession,
      );
    }
    final session = AppScope.of(context).api.session.value;
    if (_tab == NavigationTab.login || session == null) {
      return LoginScreen(
        onLoginSuccess: () {
          setState(() => _tab = NavigationTab.dashboard);
          _loadDayInfo();
        },
      );
    }

    // الحاجز الأخير: صفحة لم تعد مسموحة (سُحبت الصلاحية) تعود إلى النظرة العامة.
    if (!_tab.allowedFor(session)) {
      _tab = NavigationTab.dashboard;
      _clearShortcuts();
    }

    final desktop = Breakpoints.isDesktop(context);
    final width = MediaQuery.sizeOf(context).width;
    final sidebar = Sidebar(
      currentTab: _tab,
      onSelectTab: _select,
      session: session,
      serverOnline: _serverOnline,
    );
    final pad = width >= Breakpoints.md ? 32.0 : 16.0;
    // كل قسم في التواصل (البنرات/الإشعارات) يبقى نفس الشاشة دون إعادة بناء.
    final screenKey = _tab == NavigationTab.broadcasts
        ? NavigationTab.banners
        : _tab;

    final content = ShellScope(
      onLogout: _endSession,
      onOpenMenu: () => _scaffoldKey.currentState?.openDrawer(),
      showMenuButton: !desktop,
      dayInfo: _dayInfo,
      reportDay: (info) => _dayInfo.value = info,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(pad, 28, pad, 40),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 320),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          layoutBuilder: (current, previous) =>
              current ?? const SizedBox.shrink(),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, .015),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
          child: KeyedSubtree(
            key: ValueKey(screenKey),
            child: _buildScreen(session),
          ),
        ),
      ),
    );

    if (desktop) {
      return Scaffold(
        key: _scaffoldKey,
        backgroundColor: AppColors.primary,
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            sidebar,
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadiusDirectional.only(
                  topStart: Radius.circular(AppRadius.canvas),
                  bottomStart: Radius.circular(AppRadius.canvas),
                ).resolve(Directionality.of(context)),
                child: ColoredBox(color: AppColors.background, child: content),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.background,
      // في RTL يفتح الـ drawer من اليمين، مطابقاً لموضع الشريط الجانبي.
      drawer: Drawer(
        width: Breakpoints.sidebarWidth,
        backgroundColor: AppColors.primary,
        child: sidebar,
      ),
      body: SafeArea(child: content),
    );
  }
}

/// تعذرت قراءة الحساب عند التشغيل: إعادة محاولة أو خروج، ولا تُعرض أي صفحة.
class _BootErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final VoidCallback onLogout;
  const _BootErrorView({
    required this.message,
    required this.onRetry,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ErrorView(message: message, onRetry: onRetry),
            AppButton(
              label: 'تسجيل الخروج',
              style: AppButtonStyle.outline,
              onPressed: onLogout,
            ),
          ],
        ),
      ),
    ),
  );
}
