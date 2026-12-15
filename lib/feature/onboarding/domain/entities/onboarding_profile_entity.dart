class OnboardingProfileEntity {
  final String? goal;
  final String? experienceLevel;
  final int daysPerWeek;
  final int sessionMinutes;
  final List<String> equipmentAccess;
  final List<String> injuries;

  const OnboardingProfileEntity({
    this.goal,
    this.experienceLevel,
    this.daysPerWeek = 4,
    this.sessionMinutes = 45,
    this.equipmentAccess = const [],
    this.injuries = const ['None'],
  });

  OnboardingProfileEntity copyWith({
    String? goal,
    String? experienceLevel,
    int? daysPerWeek,
    int? sessionMinutes,
    List<String>? equipmentAccess,
    List<String>? injuries,
  }) {
    return OnboardingProfileEntity(
      goal: goal ?? this.goal,
      experienceLevel: experienceLevel ?? this.experienceLevel,
      daysPerWeek: daysPerWeek ?? this.daysPerWeek,
      sessionMinutes: sessionMinutes ?? this.sessionMinutes,
      equipmentAccess: equipmentAccess ?? this.equipmentAccess,
      injuries: injuries ?? this.injuries,
    );
  }

  Map<String, dynamic> toJson() => {
    'goal': goal ?? 'Build Muscle',
    'experience_level': experienceLevel ?? 'Intermediate',
    'days_per_week': daysPerWeek,
    'session_minutes': sessionMinutes,
    'equipment_access': equipmentAccess.isEmpty
        ? ['Full Gym']
        : equipmentAccess,
    'injuries': injuries.isEmpty ? ['None'] : injuries,
  };
}
