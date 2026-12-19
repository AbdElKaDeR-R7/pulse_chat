class AppUser {
  final String id;
  final String displayName;
  final String email;
  final String avatarInitials;
  final bool isOnline;
  final String statusText;

  const AppUser({
    required this.id,
    required this.displayName,
    required this.email,
    required this.avatarInitials,
    this.isOnline = true,
    this.statusText = 'Available',
  });

  factory AppUser.fromMap(String id, Map<String, dynamic> map) {
    final name = (map['displayName'] as String?)?.trim().isNotEmpty == true
        ? (map['displayName'] as String).trim()
        : 'User';
    return AppUser(
      id: id,
      displayName: name,
      email: (map['email'] as String?) ?? '',
      avatarInitials: _buildInitials(name),
      isOnline: (map['isOnline'] as bool?) ?? false,
      statusText: (map['statusText'] as String?) ?? 'Available',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'displayName': displayName,
      'email': email,
      'isOnline': isOnline,
      'statusText': statusText,
    };
  }

  static String _buildInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'U';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}
