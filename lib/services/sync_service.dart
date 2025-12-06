import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/word.dart';
import '../models/language.dart';
import 'auth_service.dart';

class SyncService {
  static final SyncService _instance = SyncService._internal();
  factory SyncService() => _instance;
  SyncService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _auth = AuthService();

  // Collection references
  CollectionReference get _usersCollection => _firestore.collection('users');
  
  DocumentReference? get _userDoc {
    final userId = _auth.userId;
    if (userId == null) return null;
    return _usersCollection.doc(userId);
  }

  CollectionReference? get _wordsCollection => _userDoc?.collection('words');
  CollectionReference? get _languagesCollection => _userDoc?.collection('languages');
  CollectionReference? get _progressCollection => _userDoc?.collection('progress');

  // ==================== WORDS ====================

  // Save a word to Firestore
  Future<void> saveWord(Word word) async {
    if (_wordsCollection == null) return;

    await _wordsCollection!.doc(word.id).set({
      'id': word.id,
      'baseWord': word.baseWord,
      'translations': word.translations,
      'pronunciations': word.pronunciations,
      'category': word.category,
      'example': word.example,
      'correctCount': word.correctCount,
      'wrongCount': word.wrongCount,
      'createdAt': word.createdAt.toIso8601String(),
      'lastPracticed': word.lastPracticed?.toIso8601String(),
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  // Delete a word from Firestore
  Future<void> deleteWord(String wordId) async {
    if (_wordsCollection == null) return;
    await _wordsCollection!.doc(wordId).delete();
  }

  // Get all words from Firestore
  Future<List<Word>> getWords() async {
    if (_wordsCollection == null) return [];

    final snapshot = await _wordsCollection!.get();
    return snapshot.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return Word(
        id: data['id'],
        baseWord: data['baseWord'],
        translations: Map<String, String>.from(data['translations'] ?? {}),
        pronunciations: data['pronunciations'] != null 
            ? Map<String, String>.from(data['pronunciations']) 
            : null,
        category: data['category'],
        example: data['example'],
        correctCount: Map<String, int>.from(data['correctCount'] ?? {}),
        wrongCount: Map<String, int>.from(data['wrongCount'] ?? {}),
        createdAt: DateTime.parse(data['createdAt']),
        lastPracticed: data['lastPracticed'] != null 
            ? DateTime.parse(data['lastPracticed']) 
            : null,
      );
    }).toList();
  }

  // ==================== LANGUAGES ====================

  // Save user's languages
  Future<void> saveLanguages(List<Language> languages) async {
    if (_languagesCollection == null) return;

    // Clear existing and save new
    final batch = _firestore.batch();
    
    final existingDocs = await _languagesCollection!.get();
    for (final doc in existingDocs.docs) {
      batch.delete(doc.reference);
    }

    for (final lang in languages) {
      final docRef = _languagesCollection!.doc(lang.code);
      batch.set(docRef, {
        'code': lang.code,
        'name': lang.name,
        'nativeName': lang.nativeName,
        'flagEmoji': lang.flagEmoji,
        'isActive': lang.isActive,
        'addedAt': lang.addedAt.toIso8601String(),
      });
    }

    await batch.commit();
  }

  // Get user's languages
  Future<List<String>> getLanguageCodes() async {
    if (_languagesCollection == null) return [];

    final snapshot = await _languagesCollection!.get();
    return snapshot.docs.map((doc) => doc.id).toList();
  }

  // ==================== PROGRESS ====================

  // Save progress data
  Future<void> saveProgress({
    required int currentStreak,
    required int longestStreak,
    required int totalWordsLearned,
    required int totalMinutesStudied,
  }) async {
    if (_userDoc == null) return;

    await _progressCollection?.doc('stats').set({
      'currentStreak': currentStreak,
      'longestStreak': longestStreak,
      'totalWordsLearned': totalWordsLearned,
      'totalMinutesStudied': totalMinutesStudied,
      'lastUpdated': DateTime.now().toIso8601String(),
    });
  }

  // Get progress data
  Future<Map<String, dynamic>?> getProgress() async {
    if (_progressCollection == null) return null;

    final doc = await _progressCollection!.doc('stats').get();
    if (!doc.exists) return null;
    return doc.data() as Map<String, dynamic>;
  }

  // ==================== SYNC ALL ====================

  // Full sync - upload all local data
  Future<void> syncToCloud({
    required List<Word> words,
    required List<Language> languages,
    required int currentStreak,
    required int longestStreak,
    required int totalWordsLearned,
    required int totalMinutesStudied,
  }) async {
    if (!_auth.isSignedIn) return;

    // Save words
    for (final word in words) {
      await saveWord(word);
    }

    // Save languages
    await saveLanguages(languages);

    // Save progress
    await saveProgress(
      currentStreak: currentStreak,
      longestStreak: longestStreak,
      totalWordsLearned: totalWordsLearned,
      totalMinutesStudied: totalMinutesStudied,
    );
  }

  // Full sync - download all cloud data
  Future<Map<String, dynamic>> syncFromCloud() async {
    if (!_auth.isSignedIn) {
      return {'words': <Word>[], 'languageCodes': <String>[], 'progress': null};
    }

    final words = await getWords();
    final languageCodes = await getLanguageCodes();
    final progress = await getProgress();

    return {
      'words': words,
      'languageCodes': languageCodes,
      'progress': progress,
    };
  }

  // Listen to real-time updates
  Stream<List<Word>>? watchWords() {
    if (_wordsCollection == null) return null;

    return _wordsCollection!.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return Word(
          id: data['id'],
          baseWord: data['baseWord'],
          translations: Map<String, String>.from(data['translations'] ?? {}),
          pronunciations: data['pronunciations'] != null 
              ? Map<String, String>.from(data['pronunciations']) 
              : null,
          category: data['category'],
          example: data['example'],
          correctCount: Map<String, int>.from(data['correctCount'] ?? {}),
          wrongCount: Map<String, int>.from(data['wrongCount'] ?? {}),
          createdAt: DateTime.parse(data['createdAt']),
          lastPracticed: data['lastPracticed'] != null 
              ? DateTime.parse(data['lastPracticed']) 
              : null,
        );
      }).toList();
    });
  }

  // Kullanıcının tüm verilerini sil
  Future<void> deleteAllUserData() async {
    if (_userDoc == null) return;

    // Words koleksiyonunu sil
    if (_wordsCollection != null) {
      final wordsSnapshot = await _wordsCollection!.get();
      for (final doc in wordsSnapshot.docs) {
        await doc.reference.delete();
      }
    }

    // Languages koleksiyonunu sil
    if (_languagesCollection != null) {
      final languagesSnapshot = await _languagesCollection!.get();
      for (final doc in languagesSnapshot.docs) {
        await doc.reference.delete();
      }
    }

    // Progress koleksiyonunu sil
    if (_progressCollection != null) {
      final progressSnapshot = await _progressCollection!.get();
      for (final doc in progressSnapshot.docs) {
        await doc.reference.delete();
      }
    }

    // User dokümanını sil
    await _userDoc!.delete();
  }
}
