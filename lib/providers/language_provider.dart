import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/language.dart';

class LanguageProvider extends ChangeNotifier {
  final List<Language> _userLanguages = [];
  Language? _selectedLanguage;

  List<Language> get userLanguages => _userLanguages;
  Language? get selectedLanguage => _selectedLanguage;

  // Kullanıcının aktif dilleri
  List<Language> get activeLanguages =>
      _userLanguages.where((l) => l.isActive).toList();

  // SharedPreferences'dan yükle
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final languageCodes = prefs.getStringList('userLanguages') ?? [];
    
    for (final code in languageCodes) {
      final language = Language.supportedLanguages.firstWhere(
        (l) => l.code == code,
        orElse: () => Language.supportedLanguages.first,
      );
      if (!_userLanguages.any((l) => l.code == code)) {
        _userLanguages.add(language.copyWith(addedAt: DateTime.now()));
      }
    }
    
    if (_userLanguages.isNotEmpty) {
      _selectedLanguage = _userLanguages.first;
    }
    
    notifyListeners();
  }

  // SharedPreferences'a kaydet
  Future<void> _saveToPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final languageCodes = _userLanguages.map((l) => l.code).toList();
    await prefs.setStringList('userLanguages', languageCodes);
  }

  // Dil ekleme
  Future<void> addLanguage(Language language) async {
    if (!_userLanguages.any((l) => l.code == language.code)) {
      _userLanguages.add(language.copyWith(addedAt: DateTime.now()));
      _selectedLanguage ??= language;
      await _saveToPrefs();
      notifyListeners();
    }
  }

  // Dil kaldırma
  Future<void> removeLanguage(String languageCode) async {
    _userLanguages.removeWhere((l) => l.code == languageCode);
    if (_selectedLanguage?.code == languageCode) {
      _selectedLanguage = _userLanguages.isNotEmpty ? _userLanguages.first : null;
    }
    await _saveToPrefs();
    notifyListeners();
  }

  // Dil aktif/pasif yapma
  Future<void> toggleLanguage(String languageCode) async {
    final index = _userLanguages.indexWhere((l) => l.code == languageCode);
    if (index != -1) {
      _userLanguages[index].isActive = !_userLanguages[index].isActive;
      await _saveToPrefs();
      notifyListeners();
    }
  }

  // Seçili dili değiştirme
  void selectLanguage(Language language) {
    _selectedLanguage = language;
    notifyListeners();
  }

  // Kullanıcının bu dili ekleyip eklemediğini kontrol et
  bool hasLanguage(String languageCode) {
    return _userLanguages.any((l) => l.code == languageCode);
  }

  // Tüm dilleri temizle
  Future<void> clearLanguages() async {
    _userLanguages.clear();
    _selectedLanguage = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('userLanguages');
    notifyListeners();
  }

  // Desteklenen ama henüz eklenmemiş diller
  List<Language> get availableLanguages {
    return Language.supportedLanguages
        .where((l) => !_userLanguages.any((ul) => ul.code == l.code))
        .toList();
  }
}
