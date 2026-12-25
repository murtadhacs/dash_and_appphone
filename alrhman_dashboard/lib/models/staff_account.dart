import 'session.dart';

enum StaffStatus { active, pending, inactive }

/// حساب موظف كما في `GET /api/admin/accounts`.
class StaffAccount {
  final int id;
  final String username;
  final String? displayName;
  final StaffStatus status;
  final List<StaffRole> roles;
  final DateTime? createdAt;

  StaffAccount.fromJson(Map<String, dynamic> json)
    : id = (json['id'] as num).toInt(),
      username = json['username'] as String,
      displayName = _clean(json['display_name'] as String?),
      status = switch (json['status']) {
        'active' => StaffStatus.active,
        'pending' => StaffStatus.pending,
        _ => StaffStatus.inactive,
      },
      roles = parseRoles(json['roles']),
      createdAt = DateTime.tryParse(json['created_at'] as String? ?? '');

  String get name => displayName ?? username;

  static String? _clean(String? v) =>
      v == null || v.trim().isEmpty ? null : v.trim();
}

/// رمز تفعيل يُعرض مرة واحدة. لا يُخزَّن ولا يُسجَّل؛ [toString] لا يطبعه.
class ActivationCode {
  final String username;
  final String code;
  final DateTime? expiresAt;

  const ActivationCode({
    required this.username,
    required this.code,
    required this.expiresAt,
  });

  @override
  String toString() => 'ActivationCode(***)';
}
