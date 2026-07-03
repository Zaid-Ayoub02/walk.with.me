enum AgeVisibility {
  hidden,
  exact,
  fiveYearRange,
  tenYearRange,
}

class UserProfile {
  final String id;
  final String email;
  final String fullName;
  final bool fullNameVisible;
  final String alias;
  final bool aliasVisible;
  final DateTime? dateOfBirth;
  final AgeVisibility ageVisibility;
  final bool dateOfBirthVisible;
  final String gender;
  final bool genderVisible;
  final bool profileHidden;
  final List<String> interests;
  final bool interestsVisible;
  final List<String> languages;
  final bool languagesVisible;
  final List<String> walkingGoals;
  final bool walkingGoalsVisible;
  final List<String> accessibilityPreferences;
  final bool accessibilityVisible;
  final String relationshipIntent;
  final bool relationshipIntentVisible;
  final String profilePhotoUrl;
  final List<String> positiveRatingTags;
  final int positiveRatingCount;
  final bool communityGuidelinesAccepted;
  final bool profileSetupComplete;
  final DateTime memberSince;
  final DateTime? visibilityLastChangedAt;

  const UserProfile({
    required this.id,
    required this.email,
    required this.fullName,
    this.fullNameVisible = false,
    required this.alias,
    this.aliasVisible = true,
    this.dateOfBirth,
    required this.ageVisibility,
    this.dateOfBirthVisible = false,
    required this.gender,
    required this.genderVisible,
    required this.profileHidden,
    required this.interests,
    this.interestsVisible = true,
    this.languages = const [],
    this.languagesVisible = true,
    required this.walkingGoals,
    this.walkingGoalsVisible = true,
    required this.accessibilityPreferences,
    this.accessibilityVisible = true,
    this.relationshipIntent = 'Prefer not to say',
    this.relationshipIntentVisible = false,
    this.profilePhotoUrl = '',
    this.positiveRatingTags = const [],
    this.positiveRatingCount = 0,
    this.communityGuidelinesAccepted = false,
    this.profileSetupComplete = false,
    required this.memberSince,
    this.visibilityLastChangedAt,
  });

  int get age {
    final birthDate = dateOfBirth;
    if (birthDate == null) return 0;
    final today = DateTime.now();
    var value = today.year - birthDate.year;
    final hadBirthday = today.month > birthDate.month ||
        (today.month == birthDate.month && today.day >= birthDate.day);
    if (!hadBirthday) value--;
    return value;
  }

  String get displayAge {
    if (dateOfBirth == null) return 'Hidden';
    switch (ageVisibility) {
      case AgeVisibility.hidden:
        return 'Hidden';
      case AgeVisibility.exact:
        return '$age';
      case AgeVisibility.fiveYearRange:
        if (age < 20) return '18-20';
        final start = (age ~/ 5) * 5;
        return '$start-${start + 5}';
      case AgeVisibility.tenYearRange:
        if (age < 25) return '18-25';
        final start = 25 + (((age - 25) ~/ 10) * 10);
        return '$start-${start + 10}';
    }
  }

  String get participationStatus {
    return profileHidden
        ? 'Taking a break from Walk With Me'
        : 'Available for walks';
  }

  String get publicDisplayName {
    if (profileHidden || !aliasVisible || alias.isEmpty) return 'Participant';
    return alias;
  }

  UserProfile copyWith({
    String? fullName,
    bool? fullNameVisible,
    String? alias,
    bool? aliasVisible,
    DateTime? dateOfBirth,
    bool clearDateOfBirth = false,
    AgeVisibility? ageVisibility,
    bool? dateOfBirthVisible,
    String? gender,
    bool? genderVisible,
    bool? profileHidden,
    List<String>? interests,
    bool? interestsVisible,
    List<String>? languages,
    bool? languagesVisible,
    List<String>? walkingGoals,
    bool? walkingGoalsVisible,
    List<String>? accessibilityPreferences,
    bool? accessibilityVisible,
    String? relationshipIntent,
    bool? relationshipIntentVisible,
    String? profilePhotoUrl,
    List<String>? positiveRatingTags,
    int? positiveRatingCount,
    bool? communityGuidelinesAccepted,
    bool? profileSetupComplete,
    DateTime? visibilityLastChangedAt,
    bool clearVisibilityLastChangedAt = false,
  }) {
    return UserProfile(
      id: id,
      email: email,
      fullName: fullName ?? this.fullName,
      fullNameVisible: fullNameVisible ?? this.fullNameVisible,
      alias: alias ?? this.alias,
      aliasVisible: aliasVisible ?? this.aliasVisible,
      dateOfBirth: clearDateOfBirth ? null : dateOfBirth ?? this.dateOfBirth,
      ageVisibility: ageVisibility ?? this.ageVisibility,
      dateOfBirthVisible: dateOfBirthVisible ?? this.dateOfBirthVisible,
      gender: gender ?? this.gender,
      genderVisible: genderVisible ?? this.genderVisible,
      profileHidden: profileHidden ?? this.profileHidden,
      interests: interests ?? this.interests,
      interestsVisible: interestsVisible ?? this.interestsVisible,
      languages: languages ?? this.languages,
      languagesVisible: languagesVisible ?? this.languagesVisible,
      walkingGoals: walkingGoals ?? this.walkingGoals,
      walkingGoalsVisible: walkingGoalsVisible ?? this.walkingGoalsVisible,
      accessibilityPreferences:
          accessibilityPreferences ?? this.accessibilityPreferences,
      accessibilityVisible: accessibilityVisible ?? this.accessibilityVisible,
      relationshipIntent: relationshipIntent ?? this.relationshipIntent,
      relationshipIntentVisible:
          relationshipIntentVisible ?? this.relationshipIntentVisible,
      profilePhotoUrl: profilePhotoUrl ?? this.profilePhotoUrl,
      positiveRatingTags: positiveRatingTags ?? this.positiveRatingTags,
      positiveRatingCount: positiveRatingCount ?? this.positiveRatingCount,
      communityGuidelinesAccepted:
          communityGuidelinesAccepted ?? this.communityGuidelinesAccepted,
      profileSetupComplete: profileSetupComplete ?? this.profileSetupComplete,
      memberSince: memberSince,
      visibilityLastChangedAt: clearVisibilityLastChangedAt
          ? null
          : visibilityLastChangedAt ?? this.visibilityLastChangedAt,
    );
  }

  bool get canUseGenderFilter {
    return genderVisible &&
        (gender == 'Male' || gender == 'Female' || gender == 'Other');
  }

  bool get canUseAgeFilter {
    return dateOfBirthVisible && ageVisibility != AgeVisibility.hidden;
  }

  bool get hasHiddenSharedProfilePart {
    return profileHidden ||
        !aliasVisible ||
        !dateOfBirthVisible ||
        ageVisibility == AgeVisibility.hidden ||
        !genderVisible ||
        !interestsVisible ||
        !languagesVisible ||
        !walkingGoalsVisible ||
        !relationshipIntentVisible;
  }

  bool visibilitySettingsMatch(UserProfile other) {
    return profileHidden == other.profileHidden &&
        aliasVisible == other.aliasVisible &&
        dateOfBirthVisible == other.dateOfBirthVisible &&
        ageVisibility == other.ageVisibility &&
        genderVisible == other.genderVisible &&
        interestsVisible == other.interestsVisible &&
        languagesVisible == other.languagesVisible &&
        walkingGoalsVisible == other.walkingGoalsVisible &&
        relationshipIntentVisible == other.relationshipIntentVisible;
  }
}
