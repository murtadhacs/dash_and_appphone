import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/app_colors.dart';
import '../common/app_button.dart';

/// حقل بطاقة الدخول والتفعيل. الكتابة دائماً من اليسار لليمين.
class LoginField extends StatefulWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final Iterable<String>? autofillHints;
  final bool password;
  final bool enabled;
  final VoidCallback? onSubmitted;
  final String? Function(String?)? validator;

  const LoginField({
    super.key,
    required this.controller,
    required this.hint,
    required this.icon,
    this.autofillHints,
    this.password = false,
    this.enabled = true,
    this.onSubmitted,
    this.validator,
  });

  @override
  State<LoginField> createState() => _LoginFieldState();
}

class _LoginFieldState extends State<LoginField> {
  bool _show = false;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: BorderSide(color: color, width: width),
        );
    return TextFormField(
      controller: widget.controller,
      enabled: widget.enabled,
      textDirection: TextDirection.ltr,
      obscureText: widget.password && !_show,
      autocorrect: false,
      enableSuggestions: false,
      autofillHints: widget.autofillHints,
      textInputAction: widget.onSubmitted != null
          ? TextInputAction.done
          : TextInputAction.next,
      onFieldSubmitted: widget.onSubmitted == null
          ? null
          : (_) => widget.onSubmitted!(),
      validator:
          widget.validator ??
          (value) =>
              value == null || value.trim().isEmpty ? 'هذا الحقل مطلوب' : null,
      style: const TextStyle(fontSize: 14, color: AppColors.text),
      cursorColor: AppColors.brand,
      decoration: InputDecoration(
        hintText: widget.hint,
        hintTextDirection: TextDirection.rtl,
        hintStyle: const TextStyle(fontSize: 12, color: AppColors.textMuted),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        prefixIcon: Icon(widget.icon, size: 20, color: AppColors.textMuted),
        suffixIcon: widget.password
            ? IconButton(
                tooltip: _show ? 'إخفاء كلمة المرور' : 'إظهار كلمة المرور',
                onPressed: () => setState(() => _show = !_show),
                icon: Icon(
                  _show ? LucideIcons.eyeOff : LucideIcons.eye,
                  size: 19,
                  color: AppColors.textMuted,
                ),
              )
            : null,
        enabledBorder: border(AppColors.border),
        disabledBorder: border(AppColors.border),
        focusedBorder: border(AppColors.brand, 1.5),
        errorBorder: border(AppColors.red),
        focusedErrorBorder: border(AppColors.red, 1.5),
        errorMaxLines: 2,
        errorStyle: const TextStyle(color: AppColors.redDark),
      ),
    );
  }
}

class UsernameCaseHint extends StatelessWidget {
  const UsernameCaseHint({super.key});

  @override
  Widget build(BuildContext context) => const Text(
    'اكتبه كما سلّمه لك المدير: الأحرف الكبيرة والصغيرة مختلفة.',
    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
  );
}

class LoginErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback onClose;
  const LoginErrorBanner(this.message, {super.key, required this.onClose});

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 16),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.redSoft,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.redBorder),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(LucideIcons.circleAlert, size: 16, color: AppColors.redDark),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppColors.redDark,
            ),
          ),
        ),
        InkWell(
          onTap: onClose,
          child: const Icon(LucideIcons.x, size: 16, color: AppColors.redDark),
        ),
      ],
    ),
  );
}

class LoginSubmitButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool loading;
  final VoidCallback onPressed;
  const LoginSubmitButton({
    super.key,
    required this.label,
    required this.icon,
    required this.loading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) => loading
      ? Container(
          height: 50,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.amber.withValues(alpha: .6),
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
          child: const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.text,
            ),
          ),
        )
      : AppButton(
          label: label,
          icon: icon,
          style: AppButtonStyle.amber,
          height: 50,
          expand: true,
          onPressed: onPressed,
        );
}
