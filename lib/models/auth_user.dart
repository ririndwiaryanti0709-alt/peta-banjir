/// Model immutable pengguna terautentikasi (murni Dart, tanpa SDK Firebase/UI).
class AuthUser {
  const AuthUser({
    required this.uid,
    required this.isAnonymous,
    this.email,
    this.displayName,
  });

  final String uid;
  final bool isAnonymous;
  final String? email;
  final String? displayName;

  String get label =>
      isAnonymous ? 'Warga Anonim' : (displayName ?? email ?? 'Warga Terdaftar');

  AuthUser copyWith({
    String? uid,
    bool? isAnonymous,
    String? email,
    String? displayName,
  }) {
    return AuthUser(
      uid: uid ?? this.uid,
      isAnonymous: isAnonymous ?? this.isAnonymous,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
    );
  }

  Map<String, dynamic> toJson() => {
    'uid': uid,
    'isAnonymous': isAnonymous,
    'email': email,
    'displayName': displayName,
  };

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      uid: json['uid'] as String? ?? '',
      isAnonymous: json['isAnonymous'] as bool? ?? true,
      email: json['email'] as String?,
      displayName: json['displayName'] as String?,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AuthUser &&
        other.uid == uid &&
        other.isAnonymous == isAnonymous &&
        other.email == email &&
        other.displayName == displayName;
  }

  @override
  int get hashCode => Object.hash(uid, isAnonymous, email, displayName);
}
