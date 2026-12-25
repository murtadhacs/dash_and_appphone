import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../api/api_exception.dart';
import '../api/app_services.dart';
import '../api/staff_errors.dart';
import '../core/app_colors.dart';
import '../core/staff_credentials.dart';
import '../models/session.dart';
import '../widgets/accounts/accounts_widgets.dart' show FigureCard;
import '../widgets/common/app_button.dart';
import '../widgets/common/app_card.dart';
import '../widgets/common/app_dialog.dart';
import '../widgets/common/app_text_field.dart';
import '../widgets/common/app_toast.dart';
import '../widgets/common/pill.dart';
import '../widgets/layout/app_header.dart';
import '../widgets/ui/ui_table.dart';

/// «حسابي»: بيانات الحساب الحالي وتغيير كلمة مروره.
class MyAccountScreen extends StatefulWidget {
  const MyAccountScreen({super.key});

  @override
  State<MyAccountScreen> createState() => _MyAccountScreenState();
}

class _MyAccountScreenState extends State<MyAccountScreen> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _repeat = TextEditingController();
  bool _saving = false;
  bool _show = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_current, _next, _repeat]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await AppScope.of(
        context,
      ).api.changePassword(current: _current.text, next: _next.text);
      if (!mounted) return;
      _form.currentState!.reset();
      for (final c in [_current, _next, _repeat]) {
        c.clear();
      }
      showAppToast(
        context,
        'تم تغيير كلمة المرور',
        subtitle: 'خرجت كل الأجهزة الأخرى من حسابك',
        background: AppColors.greenDeep,
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.staffMessage);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _password(
    String label,
    TextEditingController controller, {
    String? Function(String?)? validator,
    bool last = false,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FieldLabel(label, required: true),
      const SizedBox(height: 6),
      AppTextField(
        controller: controller,
        password: true,
        obscure: !_show,
        ltr: true,
        prefixIcon: LucideIcons.lock,
        validator:
            validator ??
            (v) => v == null || v.isEmpty ? 'هذا الحقل مطلوب' : null,
        onSubmitted: last ? (_) => _submit() : null,
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final session = AppScope.of(context).api.session.value;
    if (session == null) return const SizedBox.shrink();

    final info = AppCard(
      child: Wrap(
        spacing: 40,
        runSpacing: 16,
        children: [
          FigureCard(
            label: 'الاسم',
            value: Text(
              session.name,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
          FigureCard(
            label: 'اسم المستخدم',
            value: LtrText(session.username, size: 16, weight: FontWeight.w600),
          ),
          FigureCard(
            label: 'الأدوار',
            value: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final StaffRole r in session.roles)
                  Pill.tone(r.label, BadgeTone.tint),
              ],
            ),
          ),
        ],
      ),
    );

    final password = AppCard(
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CardTitle('تغيير كلمة المرور'),
            const SizedBox(height: 16),
            if (_error != null) ...[
              DialogNote(_error!, tone: NoteTone.bad),
              const SizedBox(height: 16),
            ],
            _password('كلمة المرور الحالية', _current),
            const SizedBox(height: 16),
            _password(
              'كلمة المرور الجديدة',
              _next,
              validator: (v) => newPasswordError(v, username: session.username),
            ),
            const SizedBox(height: 16),
            _password(
              'تأكيد كلمة المرور الجديدة',
              _repeat,
              validator: (v) =>
                  v == _next.text ? null : 'كلمتا المرور غير متطابقتين',
              last: true,
            ),
            const SizedBox(height: 16),
            const DialogNote(
              'من 10 إلى 72 حرفاً (الحرف العربي يُحسب اثنين). بعد التغيير تخرج كل الأجهزة الأخرى من حسابك.',
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                AppButton(
                  label: _saving ? 'جارٍ الحفظ...' : 'تغيير كلمة المرور',
                  icon: LucideIcons.save,
                  style: AppButtonStyle.amber,
                  onPressed: _saving ? null : _submit,
                ),
                AppButton(
                  label: _show ? 'إخفاء كلمات المرور' : 'إظهار كلمات المرور',
                  icon: _show ? LucideIcons.eyeOff : LucideIcons.eye,
                  style: AppButtonStyle.outline,
                  onPressed: () => setState(() => _show = !_show),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageHeader(title: 'حسابي'),
        const SizedBox(height: 24),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [info, const SizedBox(height: 20), password],
            ),
          ),
        ),
      ],
    );
  }
}
