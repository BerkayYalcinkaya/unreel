DateTime? _date(dynamic v) =>
    v is int ? DateTime.fromMillisecondsSinceEpoch(v) : null;

class UserModel {
  final String uid;
  final String email;
  final String? username;
  final String? displayName;
  final String? photoURL;
  final String? bio;
  final int followersCount;
  final int followingCount;
  final DateTime createdAt;
  final DateTime? lastLoginAt;
  final int coins;
  // Nullable on purpose: legacy users created before this field existed will
  // have it missing in Firestore. We treat null as "legacy → assume complete
  // if they already have a username". New accounts set this explicitly.
  final bool? profileSetupComplete;

  // --- Observability / onboarding audit fields ---
  // Primary sign-in provider used when the account was created: "apple",
  // "google", or "password".
  final String? signUpProvider;
  // Provider used for the most recent successful sign-in.
  final String? lastSignInProvider;
  // All Firebase Auth provider IDs currently linked on this user.
  final List<String> linkedProviders;
  // Total number of successful sign-ins observed by the client.
  final int signInCount;
  // First time the user opened the profile setup screen.
  final DateTime? profileSetupStartedAt;
  // Time the user successfully completed profile setup.
  final DateTime? profileSetupCompletedAt;
  // Snapshot of the last device the user signed in from. Shape:
  //   { platform, osVersion, model, appVersion, buildNumber, locale,
  //     recordedAt }
  final Map<String, dynamic>? lastDeviceInfo;
  // App version of the most recent sign-in (also present inside lastDeviceInfo
  // but promoted for easier querying).
  final String? lastAppVersion;
  // UIDs of users this user has blocked.
  final List<String> blockedUsers;

  UserModel({
    required this.uid,
    required this.email,
    this.username,
    this.displayName,
    this.photoURL,
    this.bio,
    this.followersCount = 0,
    this.followingCount = 0,
    required this.createdAt,
    this.lastLoginAt,
    this.coins = 0,
    this.profileSetupComplete,
    this.signUpProvider,
    this.lastSignInProvider,
    this.linkedProviders = const [],
    this.signInCount = 0,
    this.profileSetupStartedAt,
    this.profileSetupCompletedAt,
    this.lastDeviceInfo,
    this.lastAppVersion,
    this.blockedUsers = const [],
  });

  factory UserModel.fromFirebaseUser(
    String uid,
    String email, {
    String? username,
    String? displayName,
    String? photoURL,
    String? bio,
  }) {
    return UserModel(
      uid: uid,
      email: email,
      username: username,
      displayName: displayName,
      photoURL: photoURL,
      bio: bio,
      createdAt: DateTime.now(),
      lastLoginAt: DateTime.now(),
    );
  }

  factory UserModel.fromMap(String id, Map<String, dynamic> data) {
    return UserModel(
      uid: id,
      email: data['email'] ?? '',
      username: data['username'],
      displayName: data['displayName'],
      photoURL: data['photoURL'],
      bio: data['bio'],
      followersCount: (data['followersCount'] as num?)?.toInt() ?? 0,
      followingCount: (data['followingCount'] as num?)?.toInt() ?? 0,
      createdAt: _date(data['createdAt']) ?? DateTime.now(),
      lastLoginAt: _date(data['lastLoginAt']),
      coins: (data['coins'] as num?)?.toInt() ?? 0,
      profileSetupComplete: data['profileSetupComplete'] as bool?,
      signUpProvider: data['signUpProvider'] as String?,
      lastSignInProvider: data['lastSignInProvider'] as String?,
      linkedProviders: (data['linkedProviders'] as List?)
              ?.whereType<String>()
              .toList() ??
          const [],
      signInCount: (data['signInCount'] as num?)?.toInt() ?? 0,
      profileSetupStartedAt: _date(data['profileSetupStartedAt']),
      profileSetupCompletedAt: _date(data['profileSetupCompletedAt']),
      lastDeviceInfo: (data['lastDeviceInfo'] as Map?)?.cast<String, dynamic>(),
      lastAppVersion: data['lastAppVersion'] as String?,
      blockedUsers: (data['blockedUsers'] as List?)
              ?.whereType<String>()
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'username': username,
      'displayName': displayName,
      'photoURL': photoURL,
      'bio': bio,
      'followersCount': followersCount,
      'followingCount': followingCount,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'lastLoginAt': lastLoginAt?.millisecondsSinceEpoch,
      'coins': coins,
      if (profileSetupComplete != null)
        'profileSetupComplete': profileSetupComplete,
      if (signUpProvider != null) 'signUpProvider': signUpProvider,
      if (lastSignInProvider != null) 'lastSignInProvider': lastSignInProvider,
      if (linkedProviders.isNotEmpty) 'linkedProviders': linkedProviders,
      if (signInCount > 0) 'signInCount': signInCount,
      if (profileSetupStartedAt != null)
        'profileSetupStartedAt': profileSetupStartedAt!.millisecondsSinceEpoch,
      if (profileSetupCompletedAt != null)
        'profileSetupCompletedAt': profileSetupCompletedAt!.millisecondsSinceEpoch,
      if (lastDeviceInfo != null) 'lastDeviceInfo': lastDeviceInfo,
      if (lastAppVersion != null) 'lastAppVersion': lastAppVersion,
      if (blockedUsers.isNotEmpty) 'blockedUsers': blockedUsers,
    };
  }

  UserModel copyWith({
    String? uid,
    String? email,
    String? username,
    String? displayName,
    String? photoURL,
    String? bio,
    int? followersCount,
    int? followingCount,
    DateTime? createdAt,
    DateTime? lastLoginAt,
    int? coins,
    bool? profileSetupComplete,
    String? signUpProvider,
    String? lastSignInProvider,
    List<String>? linkedProviders,
    int? signInCount,
    DateTime? profileSetupStartedAt,
    DateTime? profileSetupCompletedAt,
    Map<String, dynamic>? lastDeviceInfo,
    String? lastAppVersion,
    List<String>? blockedUsers,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      username: username ?? this.username,
      displayName: displayName ?? this.displayName,
      photoURL: photoURL ?? this.photoURL,
      bio: bio ?? this.bio,
      followersCount: followersCount ?? this.followersCount,
      followingCount: followingCount ?? this.followingCount,
      createdAt: createdAt ?? this.createdAt,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
      coins: coins ?? this.coins,
      profileSetupComplete: profileSetupComplete ?? this.profileSetupComplete,
      signUpProvider: signUpProvider ?? this.signUpProvider,
      lastSignInProvider: lastSignInProvider ?? this.lastSignInProvider,
      linkedProviders: linkedProviders ?? this.linkedProviders,
      signInCount: signInCount ?? this.signInCount,
      profileSetupStartedAt:
          profileSetupStartedAt ?? this.profileSetupStartedAt,
      profileSetupCompletedAt:
          profileSetupCompletedAt ?? this.profileSetupCompletedAt,
      lastDeviceInfo: lastDeviceInfo ?? this.lastDeviceInfo,
      lastAppVersion: lastAppVersion ?? this.lastAppVersion,
      blockedUsers: blockedUsers ?? this.blockedUsers,
    );
  }
}

/// Canonical identifiers for the sign-in provider used to create/enter an
/// account. Kept outside the model so non-auth layers can reference the
/// constants without importing Firebase types.
class AuthProviderId {
  static const String apple = 'apple';
  static const String google = 'google';
  static const String password = 'password';
}
