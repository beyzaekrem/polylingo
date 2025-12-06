class Word {
  final String id;
  final String baseWord; // Ana dildeki kelime (Türkçe)
  final Map<String, String> translations; // Dil kodu -> Çeviri
  final Map<String, String>? pronunciations; // Dil kodu -> Telaffuz
  final String? category;
  final String? example;
  final Map<String, int> correctCount; // Dil kodu -> Doğru sayısı
  final Map<String, int> wrongCount; // Dil kodu -> Yanlış sayısı
  final DateTime createdAt;
  final DateTime? lastPracticed;

  Word({
    required this.id,
    required this.baseWord,
    required this.translations,
    this.pronunciations,
    this.category,
    this.example,
    Map<String, int>? correctCount,
    Map<String, int>? wrongCount,
    required this.createdAt,
    this.lastPracticed,
  })  : correctCount = correctCount ?? {},
        wrongCount = wrongCount ?? {};

  // Kelime için belirli bir dildeki başarı oranı
  double getSuccessRate(String languageCode) {
    final correct = correctCount[languageCode] ?? 0;
    final wrong = wrongCount[languageCode] ?? 0;
    final total = correct + wrong;
    if (total == 0) return 0;
    return correct / total;
  }

  // Tüm dillerdeki ortalama başarı oranı
  double get overallSuccessRate {
    if (translations.isEmpty) return 0;
    double total = 0;
    for (final code in translations.keys) {
      total += getSuccessRate(code);
    }
    return total / translations.length;
  }

  Word copyWith({
    String? id,
    String? baseWord,
    Map<String, String>? translations,
    Map<String, String>? pronunciations,
    String? category,
    String? example,
    Map<String, int>? correctCount,
    Map<String, int>? wrongCount,
    DateTime? createdAt,
    DateTime? lastPracticed,
  }) {
    return Word(
      id: id ?? this.id,
      baseWord: baseWord ?? this.baseWord,
      translations: translations ?? this.translations,
      pronunciations: pronunciations ?? this.pronunciations,
      category: category ?? this.category,
      example: example ?? this.example,
      correctCount: correctCount ?? this.correctCount,
      wrongCount: wrongCount ?? this.wrongCount,
      createdAt: createdAt ?? this.createdAt,
      lastPracticed: lastPracticed ?? this.lastPracticed,
    );
  }
}

// Örnek kategoriler
class WordCategory {
  static const String greetings = 'Selamlaşma';
  static const String numbers = 'Sayılar';
  static const String colors = 'Renkler';
  static const String food = 'Yiyecekler';
  static const String animals = 'Hayvanlar';
  static const String family = 'Aile';
  static const String travel = 'Seyahat';
  static const String work = 'İş';
  static const String daily = 'Günlük';
  static const String verbs = 'Fiiller';
  static const String adjectives = 'Sıfatlar';

  static List<String> all = [
    greetings,
    numbers,
    colors,
    food,
    animals,
    family,
    travel,
    work,
    daily,
    verbs,
    adjectives,
  ];
}
