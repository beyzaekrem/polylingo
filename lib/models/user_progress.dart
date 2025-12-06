class UserProgress {
  final String odilCode;
  final int totalWords;
  final int learnedWords;
  final int streak;
  final DateTime? lastStudyDate;
  final int totalStudyMinutes;
  final Map<String, int> categoryProgress; // Kategori -> Öğrenilen kelime sayısı

  UserProgress({
    required this.odilCode,
    this.totalWords = 0,
    this.learnedWords = 0,
    this.streak = 0,
    this.lastStudyDate,
    this.totalStudyMinutes = 0,
    Map<String, int>? categoryProgress,
  }) : categoryProgress = categoryProgress ?? {};

  double get progressPercentage {
    if (totalWords == 0) return 0;
    return (learnedWords / totalWords) * 100;
  }

  UserProgress copyWith({
    String? odilCode,
    int? totalWords,
    int? learnedWords,
    int? streak,
    DateTime? lastStudyDate,
    int? totalStudyMinutes,
    Map<String, int>? categoryProgress,
  }) {
    return UserProgress(
      odilCode: odilCode ?? this.odilCode,
      totalWords: totalWords ?? this.totalWords,
      learnedWords: learnedWords ?? this.learnedWords,
      streak: streak ?? this.streak,
      lastStudyDate: lastStudyDate ?? this.lastStudyDate,
      totalStudyMinutes: totalStudyMinutes ?? this.totalStudyMinutes,
      categoryProgress: categoryProgress ?? this.categoryProgress,
    );
  }
}

class DailyGoal {
  final int wordsPerDay;
  final int minutesPerDay;
  final int wordsCompleted;
  final int minutesCompleted;

  DailyGoal({
    this.wordsPerDay = 10,
    this.minutesPerDay = 15,
    this.wordsCompleted = 0,
    this.minutesCompleted = 0,
  });

  bool get isWordGoalCompleted => wordsCompleted >= wordsPerDay;
  bool get isTimeGoalCompleted => minutesCompleted >= minutesPerDay;
  bool get isFullyCompleted => isWordGoalCompleted && isTimeGoalCompleted;

  double get wordProgress => wordsPerDay > 0 ? wordsCompleted / wordsPerDay : 0;
  double get timeProgress =>
      minutesPerDay > 0 ? minutesCompleted / minutesPerDay : 0;
}
