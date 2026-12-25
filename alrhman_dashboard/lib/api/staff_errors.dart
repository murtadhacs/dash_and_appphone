import 'api_exception.dart';

/// رسائل عربية لأخطاء حسابات الموظفين والتفعيل وتغيير كلمة المرور.
/// الأساس رمز HTTP، والنص الإنجليزي يُطابَق بكلمات مفتاحية فقط.
extension StaffErrors on ApiException {
  String get staffMessage {
    final m = (serverMessage ?? '').toLowerCase();
    switch (statusCode) {
      case 400:
        if (m.contains('activation code')) {
          return 'الرمز غير صالح أو منتهي، اطلب رمزًا جديدًا من المدير';
        }
        if (m.contains('new_password')) {
          return 'كلمة المرور من 10 إلى 72 حرفاً ولا تساوي اسم المستخدم';
        }
        if (m.contains('username')) {
          return 'اسم المستخدم من 3 إلى 50 حرفاً: أحرف إنجليزية وأرقام و . _ -';
        }
        if (m.contains('role')) return 'اختر دوراً واحداً صالحاً على الأقل';
        return message;
      case 401:
        if (m.contains('current_password')) {
          return 'كلمة المرور الحالية غير صحيحة';
        }
        return message;
      case 403:
        if (m.contains('deactivate your own')) {
          return 'لا يمكنك تعطيل حسابك';
        }
        if (m.contains('activation code for your own')) {
          return 'لا يمكنك إصدار رمز لحسابك، غيّر كلمة المرور من «حسابي»';
        }
        return message;
      case 404:
        return 'الحساب غير موجود، حدّث القائمة';
      case 409:
        if (m.contains('already taken')) return 'اسم المستخدم مستخدم لحساب آخر';
        if (m.contains('manager role')) {
          return 'يجب أن يبقى حساب مدير نظام فعّال واحد على الأقل';
        }
        if (m.contains('deactivated')) return 'الحساب معطّل، فعّله أولاً';
        return 'تعذر الحفظ: يتعارض مع بيانات محفوظة';
      default:
        return message;
    }
  }
}
