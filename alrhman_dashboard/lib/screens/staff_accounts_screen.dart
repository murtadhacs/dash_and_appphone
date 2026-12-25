import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../api/admin_api.dart';
import '../api/api_exception.dart';
import '../api/app_services.dart';
import '../api/staff_errors.dart';
import '../core/app_colors.dart';
import '../core/baghdad_time.dart';
import '../models/session.dart';
import '../models/staff_account.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_card.dart';
import '../widgets/common/app_dialog.dart';
import '../widgets/common/app_toast.dart';
import '../widgets/common/async_states.dart';
import '../widgets/common/pill.dart';
import '../widgets/layout/app_header.dart';
import '../widgets/staff/activation_code_dialog.dart';
import '../widgets/staff/staff_form_dialog.dart';
import '../widgets/ui/letter_avatar.dart';
import '../widgets/ui/ui_table.dart';

/// «حسابات الموظفين» (`accounts.manage`): لا حذف؛ التعطيل هو البديل.
class StaffAccountsScreen extends StatefulWidget {
  const StaffAccountsScreen({super.key});

  @override
  State<StaffAccountsScreen> createState() => _StaffAccountsScreenState();
}

class _StaffAccountsScreenState extends State<StaffAccountsScreen> {
  List<StaffAccount>? _accounts;
  List<StaffRole> _roles = const [];
  String? _error;
  bool _loading = false;
  bool _started = false;
  final _busy = <int>{};

  AdminApi get _api => AppScope.of(context).api;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _api.staffAccounts(),
        _api.staffRoles(),
      ]);
      if (!mounted) return;
      setState(() {
        _accounts = results[0] as List<StaffAccount>;
        _roles = results[1] as List<StaffRole>;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.staffMessage);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// قد تتغير صلاحيات الحساب الحالي إن عدّل المدير نفسه.
  Future<void> _reloadAfterEdit(StaffAccount a) async {
    if (_isSelf(a)) {
      try {
        await _api.refreshMe();
      } on ApiException {
        // القائمة تكفي؛ وأي 403 لاحق يعيد القراءة.
      }
    }
    if (mounted) await _load();
  }

  bool _isSelf(StaffAccount a) {
    final me = _api.session.value;
    // المعرّف قد يتأخر لحظة بعد الدخول، والاسم فريد دون اعتبار حالة الأحرف.
    return me != null &&
        (me.id == a.id ||
            me.username.toLowerCase() == a.username.toLowerCase());
  }

  Future<void> _add() async {
    ActivationCode? code;
    final saved = await StaffFormDialog.show(
      context,
      roles: _roles,
      onSubmit: (input) async {
        code = await _api.createStaffAccount(
          username: input.username,
          displayName: input.displayName,
          roleIds: input.roleIds,
        );
      },
    );
    if (!saved || !mounted) return;
    _load();
    await ActivationCodeDialog.show(context, code!);
  }

  Future<void> _edit(StaffAccount a) async {
    final saved = await StaffFormDialog.show(
      context,
      editing: a,
      roles: _roles,
      onSubmit: (input) => _api.updateStaffAccount(
        a.id,
        displayName: input.displayName,
        roleIds: input.roleIds,
      ),
    );
    if (!saved || !mounted) return;
    showAppToast(context, 'تم حفظ الحساب');
    await _reloadAfterEdit(a);
  }

  Future<void> _toggle(StaffAccount a) async {
    final activate = a.status == StaffStatus.inactive;
    final ok = await showConfirmDialog(
      context,
      title: activate ? 'إعادة تفعيل الحساب' : 'تعطيل الحساب',
      message: activate
          ? 'سيتمكن «${a.name}» من الدخول من جديد. إن لم يكن قد فعّل حسابه من قبل فسيحتاج إلى رمز تفعيل جديد.'
          : 'سيخرج «${a.name}» من كل الأجهزة فوراً ولن يتمكن من الدخول. لا يُحذف الحساب ويمكن تفعيله لاحقاً.',
      confirmLabel: activate ? 'نعم، فعّل الحساب' : 'نعم، عطّل الحساب',
      danger: !activate,
      icon: activate ? LucideIcons.userCheck : LucideIcons.userX,
    );
    if (!ok || !mounted) return;
    await _run(a, () async {
      await _api.updateStaffAccount(a.id, isActive: activate);
      if (!mounted) return;
      showAppToast(context, activate ? 'تم تفعيل الحساب' : 'تم تعطيل الحساب');
      await _load();
    });
  }

  Future<void> _newCode(StaffAccount a) async {
    final ok = await showConfirmDialog(
      context,
      title: 'رمز تفعيل جديد',
      message:
          'سيُقفل حساب «${a.name}» فوراً: تتوقف كلمة مروره ويخرج من كل الأجهزة حتى يفعّل الحساب بالرمز الجديد.',
      confirmLabel: 'نعم، أصدر رمزاً',
      danger: a.status == StaffStatus.active,
      icon: LucideIcons.keyRound,
    );
    if (!ok || !mounted) return;
    await _run(a, () async {
      final code = await _api.newActivationCode(a);
      if (!mounted) return;
      _load();
      await ActivationCodeDialog.show(context, code);
    });
  }

  Future<void> _run(StaffAccount a, Future<void> Function() action) async {
    if (_busy.contains(a.id)) return;
    setState(() => _busy.add(a.id));
    try {
      await action();
    } on ApiException catch (e) {
      if (mounted) {
        showAppToast(
          context,
          e.staffMessage,
          icon: LucideIcons.circleAlert,
          iconColor: AppColors.red,
        );
      }
    } finally {
      if (mounted) setState(() => _busy.remove(a.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final accounts = _accounts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: 'حسابات الموظفين',
          badge: accounts == null
              ? null
              : Pill.tone('${accounts.length} حسابات', BadgeTone.tint),
          actions: [
            AppButton(
              label: 'تحديث',
              icon: LucideIcons.refreshCw,
              style: AppButtonStyle.outline,
              onPressed: _loading ? null : _load,
            ),
          ],
          cta: AppButton(
            label: 'إضافة حساب',
            icon: LucideIcons.userPlus,
            style: AppButtonStyle.amber,
            onPressed: _roles.isEmpty ? null : _add,
          ),
        ),
        const SizedBox(height: 24),
        if (accounts == null)
          _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : const LoadingView()
        else ...[
          if (_error != null) ...[
            DialogNote(_error!, tone: NoteTone.bad),
            const SizedBox(height: 16),
          ],
          AppCard(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: accounts.isEmpty
                ? const EmptyView(
                    message: 'لا توجد حسابات',
                    icon: LucideIcons.users,
                  )
                : UiTable(
                    columns: const [
                      UiCol('الموظف', flex: 4, minWidth: 230),
                      UiCol('الأدوار', flex: 4, minWidth: 200),
                      UiCol('الحالة', flex: 2, minWidth: 140),
                      UiCol('تاريخ الإنشاء', flex: 2, minWidth: 130),
                      UiCol('الإجراءات', flex: 3, minWidth: 170),
                    ],
                    rows: [for (final a in accounts) _row(a)],
                  ),
          ),
          const SizedBox(height: 24),
          const Text(
            'لا تُحذف الحسابات؛ عطّل حساب من ترك العمل. الموظف الذي نسي كلمة مروره يحتاج رمز تفعيل جديداً.',
            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
        ],
      ],
    );
  }

  UiRow _row(StaffAccount a) {
    final self = _isSelf(a);
    final inactive = a.status == StaffStatus.inactive;
    final busy = _busy.contains(a.id);
    return UiRow(
      key: ValueKey(a.id),
      cells: [
        PersonCell(
          avatar: LetterAvatar(name: a.name),
          title: self ? '${a.name} (أنت)' : a.name,
          subtitle: a.username,
        ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final r in a.roles) Pill.tone(r.label, BadgeTone.tint),
          ],
        ),
        switch (a.status) {
          StaffStatus.active => Pill.tone('فعّال', BadgeTone.ok),
          StaffStatus.pending => Pill.tone('بانتظار التفعيل', BadgeTone.warn),
          StaffStatus.inactive => Pill.tone('معطّل', BadgeTone.gray),
        },
        a.createdAt == null
            ? const Text('—', style: TextStyle(color: AppColors.textMuted))
            : LtrText(
                BaghdadTime.apiDate(
                  a.createdAt!.toUtc().add(const Duration(hours: 3)),
                ),
              ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconActionButton(
              icon: LucideIcons.pencil,
              tooltip: 'تعديل الحساب',
              onPressed: busy ? null : () => _edit(a),
            ),
            if (!self && !inactive) ...[
              const SizedBox(width: 8),
              IconActionButton(
                icon: LucideIcons.keyRound,
                tooltip: 'رمز تفعيل جديد',
                onPressed: busy ? null : () => _newCode(a),
              ),
            ],
            if (!self) ...[
              const SizedBox(width: 8),
              inactive
                  ? IconActionButton(
                      icon: LucideIcons.userCheck,
                      tooltip: 'تفعيل الحساب',
                      onPressed: busy ? null : () => _toggle(a),
                    )
                  : IconActionButton.danger(
                      icon: LucideIcons.userX,
                      tooltip: 'تعطيل الحساب',
                      onPressed: busy ? null : () => _toggle(a),
                    ),
            ],
          ],
        ),
      ],
    );
  }
}
