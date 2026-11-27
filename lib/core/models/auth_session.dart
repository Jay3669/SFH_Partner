class AuthSession {
  AuthSession({required this.accessToken, required this.user});

  final String accessToken;
  final Map<String, dynamic> user;

  static String normalizeRole(dynamic role) {
    final normalized = role?.toString().trim().toLowerCase().replaceAll(
      RegExp(r'[\s_-]+'),
      '',
    );
    if (normalized == null) return 'unsupported';
    if (normalized == 'manager') return 'manager';
    if (normalized == 'employee') return 'employee';
    if (normalized == 'cashier') return 'cashier';
    if (normalized == 'admin') return 'admin';
    if (normalized == 'customer') return 'customer';
    return 'unsupported';
  }

  String get role => normalizeRole(user['role']);
  String get displayName {
    final name = user['name']?.toString().trim();
    if (name != null && name.isNotEmpty) return name;
    return [
      user['firstName']?.toString() ?? '',
      user['lastName']?.toString() ?? '',
    ].where((value) => value.trim().isNotEmpty).join(' ').trim();
  }

  List<String> get permissions => (user['permissions'] is List)
      ? (user['permissions'] as List)
            .map((value) => value.toString())
            .toSet()
            .toList()
      : const [];

  bool hasPermission(String permission) => permissions.contains(permission);
}
