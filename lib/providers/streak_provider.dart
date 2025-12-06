import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StreakProvider extends ChangeNotifier {
  int _currentStreak = 0;
  int _longestStreak = 0;
  int _todayWordsLearned = 0;
  int _todayMinutesStudied = 0;
  int _dailyWordGoal = 10;
  int _dailyMinuteGoal = 15;
  DateTime? _lastStudyDate;
  DateTime? _sessionStartTime;
  int _totalWordsLearned = 0;
  int _totalMinutesStudied = 0;

  // Getters
  int get currentStreak => _currentStreak;
  int get longestStreak => _longestStreak;
  int get todayWordsLearned => _todayWordsLearned;
  int get todayMinutesStudied => _todayMinutesStudied;
  int get dailyWordGoal => _dailyWordGoal;
  int get dailyMinuteGoal => _dailyMinuteGoal;
  int get totalWordsLearned => _totalWordsLearned;
  int get totalMinutesStudied => _totalMinutesStudied;

  bool get isWordGoalCompleted => _todayWordsLearned >= _dailyWordGoal;
  bool get isTimeGoalCompleted => _todayMinutesStudied >= _dailyMinuteGoal;
  bool get isDailyGoalCompleted => isWordGoalCompleted && isTimeGoalCompleted;

  double get wordProgress => _dailyWordGoal > 0 
      ? (_todayWordsLearned / _dailyWordGoal).clamp(0.0, 1.0) 
      : 0.0;
  double get timeProgress => _dailyMinuteGoal > 0 
      ? (_todayMinutesStudied / _dailyMinuteGoal).clamp(0.0, 1.0) 
      : 0.0;

  // Initialize from SharedPreferences
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    
    _currentStreak = prefs.getInt('currentStreak') ?? 0;
    _longestStreak = prefs.getInt('longestStreak') ?? 0;
    _dailyWordGoal = prefs.getInt('dailyWordGoal') ?? 10;
    _dailyMinuteGoal = prefs.getInt('dailyMinuteGoal') ?? 15;
    _totalWordsLearned = prefs.getInt('totalWordsLearned') ?? 0;
    _totalMinutesStudied = prefs.getInt('totalMinutesStudied') ?? 0;
    
    final lastStudyDateStr = prefs.getString('lastStudyDate');
    if (lastStudyDateStr != null) {
      _lastStudyDate = DateTime.parse(lastStudyDateStr);
    }

    final todayWordsDate = prefs.getString('todayWordsDate');
    final today = DateTime.now();
    final todayStr = '${today.year}-${today.month}-${today.day}';
    
    if (todayWordsDate == todayStr) {
      _todayWordsLearned = prefs.getInt('todayWordsLearned') ?? 0;
      _todayMinutesStudied = prefs.getInt('todayMinutesStudied') ?? 0;
    } else {
      // Yeni gün, sayaçları sıfırla
      _todayWordsLearned = 0;
      _todayMinutesStudied = 0;
      await prefs.setString('todayWordsDate', todayStr);
      await prefs.setInt('todayWordsLearned', 0);
      await prefs.setInt('todayMinutesStudied', 0);
    }

    // Streak kontrolü
    _checkStreak();
    
    notifyListeners();
  }

  void _checkStreak() {
    if (_lastStudyDate == null) return;

    final today = DateTime.now();
    final yesterday = today.subtract(const Duration(days: 1));
    
    final lastDate = DateTime(
      _lastStudyDate!.year, 
      _lastStudyDate!.month, 
      _lastStudyDate!.day,
    );
    final todayDate = DateTime(today.year, today.month, today.day);
    final yesterdayDate = DateTime(yesterday.year, yesterday.month, yesterday.day);

    if (lastDate != todayDate && lastDate != yesterdayDate) {
      // Streak kırıldı
      _currentStreak = 0;
      _saveToPrefs();
    }
  }

  // Kelime öğrenildiğinde çağır
  Future<void> recordWordLearned() async {
    _todayWordsLearned++;
    _totalWordsLearned++;
    await _updateStudyDate();
    await _saveToPrefs();
    notifyListeners();
  }

  // Birden fazla kelime için
  Future<void> recordWordsLearned(int count) async {
    _todayWordsLearned += count;
    _totalWordsLearned += count;
    await _updateStudyDate();
    await _saveToPrefs();
    notifyListeners();
  }

  // Çalışma süresi ekle (dakika)
  Future<void> addStudyMinutes(int minutes) async {
    _todayMinutesStudied += minutes;
    _totalMinutesStudied += minutes;
    await _updateStudyDate();
    await _saveToPrefs();
    notifyListeners();
  }

  // Oturum başlat
  void startSession() {
    _sessionStartTime = DateTime.now();
  }

  // Oturum bitir ve süreyi kaydet
  Future<void> endSession() async {
    if (_sessionStartTime != null) {
      final duration = DateTime.now().difference(_sessionStartTime!);
      final minutes = duration.inMinutes;
      if (minutes > 0) {
        await addStudyMinutes(minutes);
      }
      _sessionStartTime = null;
    }
  }

  Future<void> _updateStudyDate() async {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    
    if (_lastStudyDate != null) {
      final lastDate = DateTime(
        _lastStudyDate!.year, 
        _lastStudyDate!.month, 
        _lastStudyDate!.day,
      );
      final yesterday = todayDate.subtract(const Duration(days: 1));

      if (lastDate == yesterday) {
        // Ardışık gün, streak artır
        _currentStreak++;
        if (_currentStreak > _longestStreak) {
          _longestStreak = _currentStreak;
        }
      } else if (lastDate != todayDate) {
        // Streak kırıldı, yeniden başla
        _currentStreak = 1;
      }
    } else {
      // İlk çalışma günü
      _currentStreak = 1;
      _longestStreak = 1;
    }

    _lastStudyDate = today;
  }

  // Günlük hedefleri ayarla
  Future<void> setDailyGoals({int? words, int? minutes}) async {
    if (words != null) _dailyWordGoal = words;
    if (minutes != null) _dailyMinuteGoal = minutes;
    await _saveToPrefs();
    notifyListeners();
  }

  Future<void> _saveToPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    
    await prefs.setInt('currentStreak', _currentStreak);
    await prefs.setInt('longestStreak', _longestStreak);
    await prefs.setInt('dailyWordGoal', _dailyWordGoal);
    await prefs.setInt('dailyMinuteGoal', _dailyMinuteGoal);
    await prefs.setInt('totalWordsLearned', _totalWordsLearned);
    await prefs.setInt('totalMinutesStudied', _totalMinutesStudied);
    await prefs.setInt('todayWordsLearned', _todayWordsLearned);
    await prefs.setInt('todayMinutesStudied', _todayMinutesStudied);
    
    if (_lastStudyDate != null) {
      await prefs.setString('lastStudyDate', _lastStudyDate!.toIso8601String());
    }
    
    final today = DateTime.now();
    await prefs.setString('todayWordsDate', '${today.year}-${today.month}-${today.day}');
  }

  // Haftalık istatistikler için
  List<bool> getWeeklyActivity() {
    // Son 7 günün aktivite durumu (demo için rastgele)
    return List.generate(7, (index) => index < _currentStreak);
  }

  // Tüm verileri sıfırla (yeni kullanıcı için)
  Future<void> reset() async {
    _currentStreak = 0;
    _longestStreak = 0;
    _todayWordsLearned = 0;
    _todayMinutesStudied = 0;
    _dailyWordGoal = 10;
    _dailyMinuteGoal = 15;
    _lastStudyDate = null;
    _sessionStartTime = null;
    _totalWordsLearned = 0;
    _totalMinutesStudied = 0;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('currentStreak');
    await prefs.remove('longestStreak');
    await prefs.remove('dailyWordGoal');
    await prefs.remove('dailyMinuteGoal');
    await prefs.remove('totalWordsLearned');
    await prefs.remove('totalMinutesStudied');
    await prefs.remove('todayWordsLearned');
    await prefs.remove('todayMinutesStudied');
    await prefs.remove('lastStudyDate');
    await prefs.remove('todayWordsDate');

    notifyListeners();
  }

  // Firebase'den ilerleme verilerini yükle
  Future<void> loadFromCloud({
    required int currentStreak,
    required int longestStreak,
    required int totalWordsLearned,
    required int totalMinutesStudied,
  }) async {
    _currentStreak = currentStreak;
    _longestStreak = longestStreak;
    _totalWordsLearned = totalWordsLearned;
    _totalMinutesStudied = totalMinutesStudied;

    await _saveToPrefs();
    notifyListeners();
  }
}
