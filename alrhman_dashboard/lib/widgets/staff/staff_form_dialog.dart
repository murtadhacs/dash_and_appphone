import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../api/api_exception.dart';
import '../../api/staff_errors.dart';
import '../../core/app_colors.dart';
import '../../core/staff_credentials.dart';
import '../../models/session.dart';
import '../../models/staff_account.dart';
import '../accounts/accounts_widgets.dart' show ConfirmCheck;
import '../common/app_button.dart';
import '../common/app_dialog.dart';
import '../common/app_text_field.dart';

typedef StaffInput = ({String username, String displayName, List<int> roleIds});

/// إضافة حساب موظف أو تعديل اسمه وأدواره. اسم المستخدم لا يتغير بعد الإنشاء.
class StaffFormDialog extends StatefulWidget {
  final StaffAccount? editing;
  final List<StaffRole> roles;

  /// تنفّذ الطلب؛ إن رمت [ApiException] تبقى النافذة مفتوحة وتعرض الرسالة.
  final Future<void> Function(StaffInput input) onSubmit;

  const StaffFormDialog({
    super.key,
    this.editing,
    required this.roles,
    required this.onSubmit,
  });

  static Future<bool> show(
    BuildContext context, {
    StaffAccount? editing,
    required List<StaffRole> roles,
    required Future<void> Function(StaffInput input) onSubmit,
  }) async =>
      await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) =>
            StaffFormDialog(editing: editing, roles: roles, onSubmit: onSubmit),
      ) ??
      false;

  @override
  State<StaffFormDialog> createState() => _StaffFormDialogState();
}

class _StaffFormDialogState extends State<StaffFormDialog> {
  final _form = GlobalKey<FormState>();
  final _username = TextEditingController();
  late final _name = TextEditingController(
    text: widget.editing?.displayName ?? '',
  );
  late final _roleIds = {
    for (final r in widget.editing?.roles ?? const <StaffRole>[]) r.id,
  };
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.editing != null;

  @override
  void dispose() {
    _username.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_form.currentState!.validate()) return;
    if (_roleIds.isEmpty) {
      setState(() => _error = 'اختر دوراً واحداً على الأقل');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSubmit((
        username: cleanUsername(_username.text),
        displayName: _name.text.trim(),
        roleIds: _roleIds.toList()..sort(),
      ));
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.staffMessage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      maxWidth: 540,
      icon: _isEdit ? LucideIcons.pencil : LucideIcons.userPlus,
      title: _isEdit ? 'تعديل الحساب' : 'إضافة حساب موظف',
      subtitle: _isEdit
          ? widget.editing!.username
          : 'يظهر رمز التفعيل مرة واحدة بعد الحفظ',
      onClose: _saving ? () {} : null,
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_error != null) ...[
              DialogNote(_error!, tone: NoteTone.bad),
              const SizedBox(height: 16),
            ],
            if (!_isEdit) ...[
              const FieldLabel('اسم المستخدم', required: true),
              const SizedBox(height: 6),
              AppTextField(
                controller: _username,
                password: true, // بلا تصحيح تلقائي ولا اقتراحات
                ltr: true,
                maxLength: 50,
                hint: 'ahmad.ali',
                validator: usernameError,
              ),
              const SizedBox(height: 6),
              const Text(
                'أحرف إنجليزية وأرقام و . _ - فقط. يُحفظ بأحرف صغيرة ولا يمكن تغييره لاحقاً، ويجب أن يكتبه الموظف عند الدخول كما هو محفوظ.',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
              const SizedBox(height: 16),
            ],
            const FieldLabel('الاسم المعروض', hint: 'اختياري'),
            const SizedBox(height: 6),
            AppTextField(
              controller: _name,
              maxLength: 100,
              hint: 'مثال: أحمد علي',
            ),
            const SizedBox(height: 16),
            const FieldLabel('الأدوار', required: true),
            const SizedBox(height: 6),
            for (final r in widget.roles)
              ConfirmCheck(
                value: _roleIds.contains(r.id),
                label: r.label,
                onChanged: _saving
                    ? null
                    : (on) => setState(
                        () => on ? _roleIds.add(r.id) : _roleIds.remove(r.id),
                      ),
              ),
            const SizedBox(height: 16),
            DialogActions(
              children: [
                AppButton(
                  label: 'إلغاء',
                  style: AppButtonStyle.outline,
                  onPressed: _saving
                      ? null
                      : () => Navigator.of(context).pop(false),
                ),
                AppButton(
                  label: _saving
                      ? 'جارٍ الحفظ...'
                      : (_isEdit ? 'حفظ التعديلات' : 'إنشاء الحساب'),
                  icon: _isEdit ? LucideIcons.save : LucideIcons.plus,
                  style: AppButtonStyle.amber,
                  onPressed: _saving ? null : _submit,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
