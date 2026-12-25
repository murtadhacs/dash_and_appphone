import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../api/api_exception.dart';
import '../../api/app_services.dart';
import '../../core/app_colors.dart';
import '../../core/assets.dart';
import '../../core/staff_credentials.dart';
import '../common/app_dialog.dart';
import '../common/app_text_field.dart';
import 'login_parts.dart';

/// حقول الدخول المدمجة في خلفية الصفحة مع الحفاظ على المصادقة.
class LoginFormPanel extends StatefulWidget {
  final VoidCallback onLoginSuccess;
  final VoidCallback onActivate;

  /// اسم المستخدم بعد تفعيل ناجح، مع رسالة النجاح.
  final String? activatedUsername;
  const LoginFormPanel({
    super.key,
    required this.onLoginSuccess,
    required this.onActivate,
    this.activatedUsername,
  });

  @override
  State<LoginFormPanel> createState() => _LoginFormPanelState();
}

class _LoginFormPanelState extends State<LoginFormPanel> {
  final _formKey = GlobalKey<FormState>();
  late final _username = TextEditingController(text: widget.activatedUsername);
  final _password = TextEditingController();

  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    final api = AppScope.of(context).api;
    setState(() {
      _error = null;
      _loading = true;
    });
    try {
      await api.login(cleanUsername(_username.text), _password.text);
      if (!mounted) return;
      widget.onLoginSuccess();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Container(
            width: 72,
            height: 72,
            padding: const EdgeInsets.all(6),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: AppShadows.card,
            ),
            child: Image.asset(appLogoAsset, fit: BoxFit.contain),
          ),
        ),
        const Text(
          'تسجيل الدخول',
          style: TextStyle(
            fontSize: 28,
            height: 1.4,
            fontWeight: FontWeight.bold,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'أدخل بيانات حساب الإدارة للمتابعة',
          style: TextStyle(fontSize: 14, color: AppColors.textMuted),
        ),
        const SizedBox(height: 24),
        if (_error != null)
          LoginErrorBanner(
            _error!,
            onClose: () => setState(() => _error = null),
          )
        else if (widget.activatedUsername != null) ...[
          const DialogNote(
            'تم تفعيل الحساب. سجّل الدخول بكلمة المرور الجديدة.',
            tone: NoteTone.ok,
          ),
          const SizedBox(height: 16),
        ],
        AutofillGroup(
          child: Form(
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
                  autofillHints: const [AutofillHints.username],
                ),
                const SizedBox(height: 6),
                const UsernameCaseHint(),
                const SizedBox(height: 20),
                const FieldLabel('كلمة المرور'),
                const SizedBox(height: 6),
                LoginField(
                  controller: _password,
                  hint: 'أدخل كلمة المرور',
                  icon: LucideIcons.lock,
                  password: true,
                  enabled: !_loading,
                  onSubmitted: _submit,
                  autofillHints: const [AutofillHints.password],
                ),
                const SizedBox(height: 24),
                LoginSubmitButton(
                  label: 'دخول إلى اللوحة',
                  icon: LucideIcons.logIn,
                  loading: _loading,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: TextButton(
            onPressed: _loading ? null : widget.onActivate,
            child: const Text('تفعيل الحساب'),
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'نسيت كلمة المرور؟ اطلب رمز تفعيل من مدير النظام',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: AppColors.textMuted),
        ),
      ],
    );
  }
}
