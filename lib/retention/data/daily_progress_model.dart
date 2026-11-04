/// Modèle immuable de progression quotidienne et de rétention de l'élève.
class DailyProgressModel {
  const DailyProgressModel({
    required this.lastActiveDate,
    this.streakDays = 1,
    this.duelsToday = 0,
    this.chestClaimedToday = false,
    this.streakFreezeAvailable = true,
    this.dailyChallengeCompleted = false,
    this.currentStepIndex = 0,
    this.completedSteps = const [0],
  });

  factory DailyProgressModel.initial(DateTime now) => DailyProgressModel(
        lastActiveDate: now,
        streakDays: 1,
        duelsToday: 0,
        chestClaimedToday: false,
        streakFreezeAvailable: true,
        dailyChallengeCompleted: false,
        currentStepIndex: 0,
        completedSteps: const [0],
      );

  factory DailyProgressModel.fromJson(Map<String, dynamic> json) =>
      DailyProgressModel(
        lastActiveDate: json['last_active_date'] != null
            ? DateTime.parse(json['last_active_date'] as String)
            : DateTime.now(),
        streakDays: (json['streak_days'] as num?)?.toInt() ?? 1,
        duelsToday: (json['duels_today'] as num?)?.toInt() ?? 0,
        chestClaimedToday: (json['chest_claimed_today'] as bool?) ?? false,
        streakFreezeAvailable:
            (json['streak_freeze_available'] as bool?) ?? true,
        dailyChallengeCompleted:
            (json['daily_challenge_completed'] as bool?) ?? false,
        currentStepIndex: (json['current_step_index'] as num?)?.toInt() ?? 0,
        completedSteps: (json['completed_steps'] as List<dynamic>?)
                ?.map((e) => (e as num).toInt())
                .toList() ??
            const [0],
      );

  final DateTime lastActiveDate;
  final int streakDays;
  final int duelsToday;
  final bool chestClaimedToday;
  final bool streakFreezeAvailable;
  final bool dailyChallengeCompleted;
  final int currentStepIndex;
  final List<int> completedSteps;

  bool get isChestUnlocked => duelsToday >= 3 && !chestClaimedToday;

  bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Vérifie si une journée s'est écoulée depuis la dernière session.
  DailyProgressModel refreshForDate(DateTime now) {
    if (isSameDay(lastActiveDate, now)) {
      return this;
    }

    final differenceInDays =
        DateTime(now.year, now.month, now.day)
            .difference(
              DateTime(
                lastActiveDate.year,
                lastActiveDate.month,
                lastActiveDate.day,
              ),
            )
            .inDays;

    int newStreak = streakDays;
    bool freezeStillAvailable = streakFreezeAvailable;

    if (differenceInDays == 1) {
      newStreak = streakDays + 1;
    } else if (differenceInDays > 1) {
      if (streakFreezeAvailable) {
        // Utilisation du gel de flamme : la série est sauvée !
        freezeStillAvailable = false;
      } else {
        newStreak = 1; // Rupture de série
      }
    }

    return DailyProgressModel(
      lastActiveDate: now,
      streakDays: newStreak,
      duelsToday: 0,
      chestClaimedToday: false,
      streakFreezeAvailable: freezeStillAvailable,
      dailyChallengeCompleted: false,
    );
  }

  DailyProgressModel recordDuel(DateTime now) {
    final refreshed = refreshForDate(now);
    return refreshed.copyWith(
      duelsToday: refreshed.duelsToday + 1,
      lastActiveDate: now,
    );
  }

  DailyProgressModel claimChest() {
    return copyWith(
      chestClaimedToday: true,
      streakFreezeAvailable: true, // Recharger le gel dans le coffre
    );
  }

  DailyProgressModel completeDailyChallenge() {
    return copyWith(dailyChallengeCompleted: true);
  }

  /// Fait progresser l'élève sur le sentier après une victoire ou un quiz réussi.
  DailyProgressModel advanceStep(int stepIndex) {
    final updatedCompleted = {...completedSteps, stepIndex}.toList()..sort();
    final nextStep = (stepIndex + 1).clamp(0, 6);
    return copyWith(
      completedSteps: updatedCompleted,
      currentStepIndex: nextStep > currentStepIndex ? nextStep : currentStepIndex,
    );
  }

  DailyProgressModel copyWith({
    DateTime? lastActiveDate,
    int? streakDays,
    int? duelsToday,
    bool? chestClaimedToday,
    bool? streakFreezeAvailable,
    bool? dailyChallengeCompleted,
    int? currentStepIndex,
    List<int>? completedSteps,
  }) {
    return DailyProgressModel(
      lastActiveDate: lastActiveDate ?? this.lastActiveDate,
      streakDays: streakDays ?? this.streakDays,
      duelsToday: duelsToday ?? this.duelsToday,
      chestClaimedToday: chestClaimedToday ?? this.chestClaimedToday,
      streakFreezeAvailable:
          streakFreezeAvailable ?? this.streakFreezeAvailable,
      dailyChallengeCompleted:
          dailyChallengeCompleted ?? this.dailyChallengeCompleted,
      currentStepIndex: currentStepIndex ?? this.currentStepIndex,
      completedSteps: completedSteps ?? this.completedSteps,
    );
  }

  Map<String, dynamic> toJson() => {
        'last_active_date': lastActiveDate.toIso8601String(),
        'streak_days': streakDays,
        'duels_today': duelsToday,
        'chest_claimed_today': chestClaimedToday,
        'streak_freeze_available': streakFreezeAvailable,
        'daily_challenge_completed': dailyChallengeCompleted,
        'current_step_index': currentStepIndex,
        'completed_steps': completedSteps,
      };
}
