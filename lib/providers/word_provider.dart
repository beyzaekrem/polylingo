import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/word.dart';

class WordProvider extends ChangeNotifier {
  final List<Word> _words = [];
  final Uuid _uuid = const Uuid();

  List<Word> get words => _words;

  // Belirli bir dildeki kelimeler
  List<Word> getWordsForLanguage(String languageCode) {
    return _words.where((w) => w.translations.containsKey(languageCode)).toList();
  }

  // Kategoriye göre kelimeler
  List<Word> getWordsByCategory(String category) {
    return _words.where((w) => w.category == category).toList();
  }

  // Kelime ekleme
  void addWord(Word word) {
    _words.add(word);
    notifyListeners();
  }

  // Yeni kelime oluşturma
  Word createWord({
    required String baseWord,
    required Map<String, String> translations,
    Map<String, String>? pronunciations,
    String? category,
    String? example,
  }) {
    final word = Word(
      id: _uuid.v4(),
      baseWord: baseWord,
      translations: translations,
      pronunciations: pronunciations,
      category: category,
      example: example,
      createdAt: DateTime.now(),
    );
    addWord(word);
    return word;
  }

  // Kelime güncelleme
  void updateWord(Word updatedWord) {
    final index = _words.indexWhere((w) => w.id == updatedWord.id);
    if (index != -1) {
      _words[index] = updatedWord;
      notifyListeners();
    }
  }

  // Kelime silme
  void deleteWord(String wordId) {
    _words.removeWhere((w) => w.id == wordId);
    notifyListeners();
  }

  // Doğru cevap kaydet
  void recordCorrectAnswer(String wordId, String languageCode) {
    final index = _words.indexWhere((w) => w.id == wordId);
    if (index != -1) {
      final word = _words[index];
      final newCorrectCount = Map<String, int>.from(word.correctCount);
      newCorrectCount[languageCode] = (newCorrectCount[languageCode] ?? 0) + 1;
      _words[index] = word.copyWith(
        correctCount: newCorrectCount,
        lastPracticed: DateTime.now(),
      );
      notifyListeners();
    }
  }

  // Yanlış cevap kaydet
  void recordWrongAnswer(String wordId, String languageCode) {
    final index = _words.indexWhere((w) => w.id == wordId);
    if (index != -1) {
      final word = _words[index];
      final newWrongCount = Map<String, int>.from(word.wrongCount);
      newWrongCount[languageCode] = (newWrongCount[languageCode] ?? 0) + 1;
      _words[index] = word.copyWith(
        wrongCount: newWrongCount,
        lastPracticed: DateTime.now(),
      );
      notifyListeners();
    }
  }

  // Pratik için kelime seç (en az pratik edilen veya en düşük başarı oranı)
  List<Word> getWordsForPractice(String languageCode, {int count = 10}) {
    final languageWords = getWordsForLanguage(languageCode);
    
    // Önce hiç pratik edilmemiş kelimeleri seç
    final unpracticed = languageWords
        .where((w) => w.lastPracticed == null)
        .toList();
    
    if (unpracticed.length >= count) {
      return unpracticed.take(count).toList();
    }

    // Sonra düşük başarı oranlı kelimeleri ekle
    final practiced = languageWords
        .where((w) => w.lastPracticed != null)
        .toList()
      ..sort((a, b) => a.getSuccessRate(languageCode)
          .compareTo(b.getSuccessRate(languageCode)));

    return [...unpracticed, ...practiced].take(count).toList();
  }

  // Buluttan kelimeleri yükle
  void loadFromCloud(List<Word> words) {
    _words.clear();
    _words.addAll(words);
    notifyListeners();
  }

  // Tüm kelimeleri temizle
  void clearWords() {
    _words.clear();
    notifyListeners();
  }

  // Örnek kelimelerle başlat
  void initWithSampleWords() {
    if (_words.isNotEmpty) return;

    final sampleWords = [
      Word(
        id: _uuid.v4(),
        baseWord: 'Merhaba',
        translations: {
          'en': 'Hello',
          'de': 'Hallo',
          'es': 'Hola',
          'fr': 'Bonjour',
        },
        pronunciations: {
          'en': 'həˈloʊ',
          'de': 'haˈloː',
        },
        category: WordCategory.greetings,
        createdAt: DateTime.now(),
      ),
      Word(
        id: _uuid.v4(),
        baseWord: 'Günaydın',
        translations: {
          'en': 'Good morning',
          'de': 'Guten Morgen',
          'es': 'Buenos días',
          'fr': 'Bonjour',
        },
        category: WordCategory.greetings,
        createdAt: DateTime.now(),
      ),
      Word(
        id: _uuid.v4(),
        baseWord: 'Teşekkürler',
        translations: {
          'en': 'Thank you',
          'de': 'Danke',
          'es': 'Gracias',
          'fr': 'Merci',
        },
        category: WordCategory.greetings,
        createdAt: DateTime.now(),
      ),
      Word(
        id: _uuid.v4(),
        baseWord: 'Evet',
        translations: {
          'en': 'Yes',
          'de': 'Ja',
          'es': 'Sí',
          'fr': 'Oui',
        },
        category: WordCategory.daily,
        createdAt: DateTime.now(),
      ),
      Word(
        id: _uuid.v4(),
        baseWord: 'Hayır',
        translations: {
          'en': 'No',
          'de': 'Nein',
          'es': 'No',
          'fr': 'Non',
        },
        category: WordCategory.daily,
        createdAt: DateTime.now(),
      ),
      Word(
        id: _uuid.v4(),
        baseWord: 'Su',
        translations: {
          'en': 'Water',
          'de': 'Wasser',
          'es': 'Agua',
          'fr': 'Eau',
        },
        category: WordCategory.food,
        createdAt: DateTime.now(),
      ),
      Word(
        id: _uuid.v4(),
        baseWord: 'Ekmek',
        translations: {
          'en': 'Bread',
          'de': 'Brot',
          'es': 'Pan',
          'fr': 'Pain',
        },
        category: WordCategory.food,
        createdAt: DateTime.now(),
      ),
      Word(
        id: _uuid.v4(),
        baseWord: 'Kedi',
        translations: {
          'en': 'Cat',
          'de': 'Katze',
          'es': 'Gato',
          'fr': 'Chat',
        },
        category: WordCategory.animals,
        createdAt: DateTime.now(),
      ),
      Word(
        id: _uuid.v4(),
        baseWord: 'Köpek',
        translations: {
          'en': 'Dog',
          'de': 'Hund',
          'es': 'Perro',
          'fr': 'Chien',
        },
        category: WordCategory.animals,
        createdAt: DateTime.now(),
      ),
      Word(
        id: _uuid.v4(),
        baseWord: 'Kitap',
        translations: {
          'en': 'Book',
          'de': 'Buch',
          'es': 'Libro',
          'fr': 'Livre',
        },
        category: WordCategory.daily,
        createdAt: DateTime.now(),
      ),
    ];

    for (final word in sampleWords) {
      _words.add(word);
    }
    notifyListeners();
  }
}
