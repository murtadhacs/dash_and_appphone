import 'package:flutter/foundation.dart';

/// دور كما يرجعه الخادم. اسمه للعرض فقط ولا تُبنى عليه أي صلاحية.
@immutable
class StaffRole {
  final int id;
  final String name;
  const StaffRole(this.id, this.name);

  factory StaffRole.fromJson(Map<String, dynamic> json) =>
      StaffRole((json['id'] as num).toInt(), json['name'] as String);

  /// الاسم العربي للأدوار الأربعة الأساسية؛ الدور المضاف يظهر باسمه كما هو.
  String get label => switch (name) {
    'manager' => 'مدير النظام',
    'assistant' => 'معاون',
    'accountant' => 'محاسب',
    'viewer' => 'مشاهد',
    _ => name,
  };

  @override
  bool operator ==(Object other) =>
      other is StaffRole && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);
}

String rolesLabel(Iterable<StaffRole> roles) =>
    roles.map((r) => r.label).join('، ');

List<StaffRole> parseRoles(Object? json) => [
  for (final r in json as List? ?? const [])
    StaffRole.fromJson(r as Map<String, dynamic>),
];

/// الحساب المسجَّل دخوله وصلاحياته. الصلاحيات لا تُخزَّن على الجهاز أبداً.
@immutable
class Session {
  /// null بعد الدخول مباشرة، حتى تصل بيانات `/api/admin/me`.
  final int? id;
  final String username;
  final String? displayName;
  final List<StaffRole> roles;
  final Set<String> permissions;

  const Session({
    this.id,
    required this.username,
    this.displayName,
    this.roles = const [],
    this.permissions = const {},
  });

  /// غياب `permissions` يعني بلا صلاحيات، لا صلاحيات كاملة.
  factory Session.fromJson(Map<String, dynamic> json, {String? username}) {
    final name = (json['display_name'] as String?)?.trim();
    return Session(
      id: (json['id'] as num?)?.toInt(),
      username: json['username'] as String? ?? username ?? '',
      displayName: name == null || name.isEmpty ? null : name,
      roles: parseRoles(json['roles']),
      permissions: {
        for (final p in json['permissions'] as List? ?? const []) p as String,
      },
    );
  }

  String get name => displayName ?? username;

  bool can(String permission) => permissions.contains(permission);
  bool canAny(Iterable<String> any) => any.any(permissions.contains);

  @override
  bool operator ==(Object other) =>
      other is Session &&
      other.id == id &&
      other.username == username &&
      other.displayName == displayName &&
      listEquals(other.roles, roles) &&
      setEquals(other.permissions, permissions);

  @override
  int get hashCode =>
      Object.hash(id, username, displayName, Object.hashAll(roles));
}
