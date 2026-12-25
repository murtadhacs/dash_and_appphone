import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/app_colors.dart';
import '../../models/staff_account.dart';
import '../common/app_button.dart';
import '../common/app_dialog.dart';
import '../common/app_toast.dart';

/// رمز التفعيل: يُعرض هنا مرة واحدة ولا يُحفظ في أي مكان.
class ActivationCodeDialog extends StatelessWidget {
  static final _expiry = DateFormat('yyyy-MM-dd HH:mm', 'en');

  final ActivationCode code;
  const ActivationCodeDialog({super.key, required this.code});

  static Future<void> show(BuildContext context, ActivationCode code) =>
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => ActivationCodeDialog(code: code),
      );

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: code.code));
    if (context.mounted) showAppToast(context, 'تم نسخ الرمز');
  }

  @override
  Widget build(BuildContext context) {
    final expires = code.expiresAt;
    return AppDialog(
      icon: LucideIcons.keyRound,
      title: 'رمز التفعيل',
      subtitle: 'اسم المستخدم: \u2066${code.username}\u2069',
      maxWidth: 480,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.canvas,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.line),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SelectableText(
                code.code,
                textDirection: TextDirection.ltr,
                style: const TextStyle(
                  fontSize: 28,
                  letterSpacing: 2,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'monospace',
                  color: AppColors.text,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: AppButton(
              label: 'نسخ الرمز',
              icon: LucideIcons.copy,
              style: AppButtonStyle.outline,
              small: true,
              onPressed: () => _copy(context),
            ),
          ),
          const SizedBox(height: 16),
          DialogNote(
            'لا يمكن عرض هذا الرمز مرة أخرى. سلّمه للموظف مع اسم المستخدم مباشرة أو برسالة خاصة، '
            'ويُدخله من «تفعيل الحساب» في شاشة الدخول.'
            '${expires == null ? '' : '\nينتهي: \u2066${_expiry.format(expires.toUtc().add(const Duration(hours: 3)))}\u2069'}',
            tone: NoteTone.warn,
          ),
          const SizedBox(height: 20),
          DialogActions(
            children: [
              AppButton(
                label: 'إغلاق',
                style: AppButtonStyle.primary,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
