import 'package:flutter/material.dart';

class Language {
  final String id;
  final String name;
  final String nativeName;
  final String code; // ISO 639-1 code
  final String flagEmoji;
  final Color color;
  final DateTime addedAt;
  bool isActive;

  Language({
    required this.id,
    required this.name,
    required this.nativeName,
    required this.code,
    required this.flagEmoji,
    required this.color,
    required this.addedAt,
    this.isActive = true,
  });

  // Desteklenen diller listesi
  static List<Language> supportedLanguages = [
    Language(
      id: 'en',
      name: 'English',
      nativeName: 'English',
      code: 'en',
      flagEmoji: '🇬🇧',
      color: const Color(0xFF1E3A5F),
      addedAt: DateTime.now(),
    ),
    Language(
      id: 'de',
      name: 'German',
      nativeName: 'Deutsch',
      code: 'de',
      flagEmoji: '🇩🇪',
      color: const Color(0xFFDD0000),
      addedAt: DateTime.now(),
    ),
    Language(
      id: 'es',
      name: 'Spanish',
      nativeName: 'Español',
      code: 'es',
      flagEmoji: '🇪🇸',
      color: const Color(0xFFC60B1E),
      addedAt: DateTime.now(),
    ),
    Language(
      id: 'fr',
      name: 'French',
      nativeName: 'Français',
      code: 'fr',
      flagEmoji: '🇫🇷',
      color: const Color(0xFF0055A4),
      addedAt: DateTime.now(),
    ),
    Language(
      id: 'it',
      name: 'Italian',
      nativeName: 'Italiano',
      code: 'it',
      flagEmoji: '🇮🇹',
      color: const Color(0xFF009246),
      addedAt: DateTime.now(),
    ),
    Language(
      id: 'pt',
      name: 'Portuguese',
      nativeName: 'Português',
      code: 'pt',
      flagEmoji: '🇵🇹',
      color: const Color(0xFF006600),
      addedAt: DateTime.now(),
    ),
    Language(
      id: 'tr',
      name: 'Turkish',
      nativeName: 'Türkçe',
      code: 'tr',
      flagEmoji: '🇹🇷',
      color: const Color(0xFFE30A17),
      addedAt: DateTime.now(),
    ),
    Language(
      id: 'ja',
      name: 'Japanese',
      nativeName: '日本語',
      code: 'ja',
      flagEmoji: '🇯🇵',
      color: const Color(0xFFBC002D),
      addedAt: DateTime.now(),
    ),
    Language(
      id: 'ko',
      name: 'Korean',
      nativeName: '한국어',
      code: 'ko',
      flagEmoji: '🇰🇷',
      color: const Color(0xFF003478),
      addedAt: DateTime.now(),
    ),
    Language(
      id: 'zh',
      name: 'Chinese',
      nativeName: '中文',
      code: 'zh',
      flagEmoji: '🇨🇳',
      color: const Color(0xFFDE2910),
      addedAt: DateTime.now(),
    ),
    Language(
      id: 'ru',
      name: 'Russian',
      nativeName: 'Русский',
      code: 'ru',
      flagEmoji: '🇷🇺',
      color: const Color(0xFF0039A6),
      addedAt: DateTime.now(),
    ),
    Language(
      id: 'ar',
      name: 'Arabic',
      nativeName: 'العربية',
      code: 'ar',
      flagEmoji: '🇸🇦',
      color: const Color(0xFF006C35),
      addedAt: DateTime.now(),
    ),
  ];

  Language copyWith({
    String? id,
    String? name,
    String? nativeName,
    String? code,
    String? flagEmoji,
    Color? color,
    DateTime? addedAt,
    bool? isActive,
  }) {
    return Language(
      id: id ?? this.id,
      name: name ?? this.name,
      nativeName: nativeName ?? this.nativeName,
      code: code ?? this.code,
      flagEmoji: flagEmoji ?? this.flagEmoji,
      color: color ?? this.color,
      addedAt: addedAt ?? this.addedAt,
      isActive: isActive ?? this.isActive,
    );
  }
}
