import 'dart:convert';

import 'latin_digits.dart';

/// اسم المستخدم كما يُرسل: أرقام لاتينية وبلا مسافات طرفية.
/// لا نغيّر حالة الأحرف: الدخول يفرّق بين الكبيرة والصغيرة.
String cleanUsername(String input) => toLatinDigits(input).trim();

/// رمز التفعيل كما يُرسل: أرقام لاتينية، بلا مسافات ولا شرطات، وبأحرف كبيرة.
String cleanActivationCode(String input) {
  final raw = toLatinDigits(
    input,
  ).replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
  return raw.length == 10 ? '${raw.substring(0, 5)}-${raw.substring(5)}' : raw;
}

final _username = RegExp(r'^[A-Za-z0-9._-]{3,50}$');

String? usernameError(String? input) {
  final v = cleanUsername(input ?? '');
  if (v.isEmpty) return 'هذا الحقل مطلوب';
  return _username.hasMatch(v)
      ? null
      : 'من 3 إلى 50 حرفاً: أحرف إنجليزية وأرقام و . _ - فقط';
}

/// قاعدة الخادم: 10 إلى 72 بايت UTF-8 (الحرف العربي بايتان) ولا تساوي اسم المستخدم.
String? newPasswordError(String? password, {required String username}) {
  final v = password ?? '';
  if (v.isEmpty) return 'هذا الحقل مطلوب';
  final bytes = utf8.encode(v).length;
  if (bytes < 10) return 'كلمة المرور قصيرة، اكتب 10 أحرف على الأقل';
  if (bytes > 72) {
    return 'كلمة المرور طويلة، الحد 72 حرفاً إنجليزياً أو 36 عربياً';
  }
  if (v.toLowerCase() == username.toLowerCase()) {
    return 'كلمة المرور يجب أن تختلف عن اسم المستخدم';
  }
  return null;
}
