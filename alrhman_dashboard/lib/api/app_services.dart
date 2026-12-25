import 'package:flutter/widgets.dart';

import '../models/session.dart';
import 'admin_api.dart';
import 'api_client.dart';
import 'token_store.dart';

/// الخدمات المشتركة للتطبيق (عميل الشبكة + واجهة الإدارة + تخزين الجلسة).
class AppServices {
  AppServices(this.client, this.api, this.store);

  factory AppServices.create({String baseUrl = apiBaseUrl, TokenStore? store}) {
    final s = store ?? SecureTokenStore();
    final c = ApiClient(baseUrl: baseUrl);
    return AppServices(c, AdminApi(c, s), s);
  }

  final ApiClient client;
  final AdminApi api;
  final TokenStore store;

  /// هل يملك الحساب الحالي الصلاحية؟ بلا جلسة = لا.
  bool can(String permission) => api.session.value?.can(permission) ?? false;
  bool canAny(Iterable<String> any) => api.session.value?.canAny(any) ?? false;
}

/// يمرّر [AppServices] لأي ودجت دون تمريرها يدوياً، ويعيد بناء من يستخدمه
/// عند تغيّر الحساب أو صلاحياته.
class AppScope extends InheritedNotifier<ValueNotifier<Session?>> {
  AppScope({super.key, required this.services, required super.child})
    : super(notifier: services.api.session);

  final AppServices services;

  static AppServices of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope غير موجود فوق هذا الودجت');
    return scope!.services;
  }
}
