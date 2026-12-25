import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../api/api_exception.dart';
import '../../api/app_services.dart';
import '../../api/staff_errors.dart';
import '../../core/app_colors.dart';
import '../../core/staff_credentials.dart';
import '../common/app_text_field.dart';
import 'login_parts.dart';

/// «تفعيل الحساب»: اسم المستخدم ورمز المدير وكلمة مرور جديدة.
/// لا يعيد الخادم توكن؛ بعد النجاح يعود الموظف إلى شاشة الدخول.
class ActivateFormPanel extends StatefulWidget {
  final ValueChanged<String> onActivated;
  final VoidCallback onBack;
  const ActivateFormPanel({
    super.key,
    required this.onActivated,
    required this.onBack,
  });

  @override
  State<ActivateFormPanel> createState() => _ActivateFormPanelState();
}

class _ActivateFormPanelState extends State<ActivateFormPanel> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _repeat = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_username, _code, _password, _repeat]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    final username = cleanUsername(_username.text);
    setState(() {
      _error = null;
      _loading = true;
    });
    try {
      await AppScope.of(context).api.activate(
        username: username,
        code: cleanActivationCode(_code.text),
        newPassword: _password.text,
      );
      if (mounted) widget.onActivated(username);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.staffMessage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'تفعيل الحساب',
          style: TextStyle(
            fontSize: 28,
            height: 1.4,
            fontWeight: FontWeight.bold,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'أدخل رمز التفعيل الذي سلّمه لك المدير، ثم اختر كلمة مرور جديدة',
          style: TextStyle(fontSize: 14, color: AppColors.textMuted),
        ),
        const SizedBox(height: 24),
        if (_error != null)
          LoginErrorBanner(
            _error!,
            onClose: () => setState(() => _error = null),
          ),
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const FieldLabel('اسم المستخدم'),
              const SizedBox(height: 6),
              LoginField(
                controller: _username,
                hint: 'أدخل اسم المستخدم',
                icon: LucideIcons.user,
                enabled: !_loading,
              ),
              const SizedBox(height: 6),
              const UsernameCaseHint(),
              const SizedBox(height: 16),
              const FieldLabel('رمز التفعيل'),
              const SizedBox(height: 6),
              LoginField(
                controller: _code,
                hint: 'XXXXX-XXXXX',
                icon: LucideIcons.keyRound,
                enabled: !_loading,
                validator: (v) => cleanActivationCode(v ?? '').isEmpty
                    ? 'هذا الحقل مطلوب'
                    : null,
              ),
              const SizedBox(height: 16),
              const FieldLabel('كلمة المرور الجديدة'),
              const SizedBox(height: 6),
              LoginField(
                controller: _password,
                hint: '10 أحرف على الأقل',
                icon: LucideIcons.lock,
                password: true,
                enabled: !_loading,
                autofillHints: const [AutofillHints.newPassword],
                validator: (v) => newPasswordError(
                  v,
                  username: cleanUsername(_username.text),
                ),
              ),
              const SizedBox(height: 16),
              const FieldLabel('تأكيد كلمة المرور'),
              const SizedBox(height: 6),
              LoginField(
                controller: _repeat,
                hint: 'أعد كتابة كلمة المرور',
                icon: LucideIcons.lock,
                password: true,
                enabled: !_loading,
                onSubmitted: _submit,
                validator: (v) =>
                    v == _password.text ? null : 'كلمتا المرور غير متطابقتين',
              ),
              const SizedBox(height: 24),
              LoginSubmitButton(
                label: 'تفعيل الحساب',
                icon: LucideIcons.check,
                loading: _loading,
                onPressed: _submit,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: TextButton(
            onPressed: _loading ? null : widget.onBack,
            child: const Text('العودة إلى تسجيل الدخول'),
          ),
        ),
      ],
    );
  }
}
