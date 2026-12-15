class User {
  final int id;
  final String username;
  final String phone;
  final bool isStaff;
  final bool isSuperuser;
  final String fullName;

  bool get isAdmin => isStaff || isSuperuser;

  User({
    required this.id,
    required this.username,
    required this.phone,
    this.isStaff = false,
    this.isSuperuser = false,
    this.fullName = '',
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: _parseId(json['id']),
      username: json['username']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      isStaff: _parseBool(json, ['is_staff', 'isStaff', 'staff']),
      isSuperuser: _parseBool(json, ['is_superuser', 'isSuperuser', 'superuser']),
      fullName: json['full_name']?.toString() ?? json['fullName']?.toString() ?? '',
    );
  }

  static int _parseId(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static bool _parseBool(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value != null) {
        if (value is bool) return value;
        if (value is String) {
          final lower = value.toLowerCase();
          if (lower == 'true' || lower == '1' || lower == 'yes') return true;
          if (lower == 'false' || lower == '0' || lower == 'no') return false;
        }
        if (value is num) return value != 0;
      }
    }
    return false;
  }
}
