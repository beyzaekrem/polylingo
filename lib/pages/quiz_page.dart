import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../models/language.dart';
import '../models/word.dart';
import '../providers/word_provider.dart';
import '../providers/streak_provider.dart';
import '../services/tts_service.dart';
import '../theme/app_theme.dart';

enum QuizType {
  multipleChoice,  // Çoktan seçmeli
  trueFalse,       // Doğru/Yanlış
  typing,          // Yazarak cevaplama
  listening,       // Dinleyerek cevaplama
  mixed,           // Karışık
}

class QuizPage extends StatefulWidget {
  final Language language;
  final QuizType quizType;

  const QuizPage({
    super.key,
    required this.language,
    this.quizType = QuizType.mixed,
  });

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  late List<Word> _quizWords;
  late List<QuizQuestion> _questions;
  int _currentIndex = 0;
  int _correctCount = 0;
  int _wrongCount = 0;
  bool _showResult = false;
  bool _answered = false;
  String? _selectedAnswer;
  final TextEditingController _typingController = TextEditingController();
  final Random _random = Random();

  @override
  void initState() {
    super.initState();
    _loadQuiz();
    // Çalışma oturumunu başlat
    context.read<StreakProvider>().startSession();
  }

  @override
  void dispose() {
    // Çalışma oturumunu bitir ve süreyi kaydet
    context.read<StreakProvider>().endSession();
    _typingController.dispose();
    super.dispose();
  }

  void _loadQuiz() {
    final wordProvider = context.read<WordProvider>();
    _quizWords = wordProvider.getWordsForPractice(widget.language.code, count: 10);
    _quizWords.shuffle(_random);
    _generateQuestions();
  }

  void _generateQuestions() {
    _questions = [];
    final allWords = context.read<WordProvider>().getWordsForLanguage(widget.language.code);

    for (final word in _quizWords) {
      QuizType type;
      if (widget.quizType == QuizType.mixed) {
        final types = [QuizType.multipleChoice, QuizType.trueFalse, QuizType.typing, QuizType.listening];
        type = types[_random.nextInt(types.length)];
      } else {
        type = widget.quizType;
      }

      switch (type) {
        case QuizType.multipleChoice:
          _questions.add(_generateMultipleChoice(word, allWords));
          break;
        case QuizType.trueFalse:
          _questions.add(_generateTrueFalse(word, allWords));
          break;
        case QuizType.typing:
          _questions.add(_generateTyping(word));
          break;
        case QuizType.listening:
          _questions.add(_generateListening(word, allWords));
          break;
        default:
          _questions.add(_generateMultipleChoice(word, allWords));
      }
    }
  }

  QuizQuestion _generateMultipleChoice(Word word, List<Word> allWords) {
    final correctAnswer = word.translations[widget.language.code] ?? '';
    final wrongAnswers = allWords
        .where((w) => w.id != word.id && w.translations.containsKey(widget.language.code))
        .map((w) => w.translations[widget.language.code]!)
        .toList()
      ..shuffle(_random);
    
    final options = [correctAnswer, ...wrongAnswers.take(3)]..shuffle(_random);

    return QuizQuestion(
      type: QuizType.multipleChoice,
      word: word,
      question: '"${word.baseWord}" kelimesinin ${widget.language.name} karşılığı nedir?',
      correctAnswer: correctAnswer,
      options: options,
    );
  }

  QuizQuestion _generateTrueFalse(Word word, List<Word> allWords) {
    final isTrue = _random.nextBool();
    String shownTranslation;
    
    if (isTrue) {
      shownTranslation = word.translations[widget.language.code] ?? '';
    } else {
      final wrongWords = allWords
          .where((w) => w.id != word.id && w.translations.containsKey(widget.language.code))
          .toList();
      if (wrongWords.isNotEmpty) {
        shownTranslation = wrongWords[_random.nextInt(wrongWords.length)]
            .translations[widget.language.code]!;
      } else {
        shownTranslation = word.translations[widget.language.code] ?? '';
      }
    }

    return QuizQuestion(
      type: QuizType.trueFalse,
      word: word,
      question: '"${word.baseWord}" = "$shownTranslation"',
      correctAnswer: isTrue ? 'Doğru' : 'Yanlış',
      options: ['Doğru', 'Yanlış'],
    );
  }

  QuizQuestion _generateTyping(Word word) {
    return QuizQuestion(
      type: QuizType.typing,
      word: word,
      question: '"${word.baseWord}" kelimesini ${widget.language.name} yazın:',
      correctAnswer: word.translations[widget.language.code] ?? '',
      options: [],
    );
  }

  QuizQuestion _generateListening(Word word, List<Word> allWords) {
    final correctAnswer = word.translations[widget.language.code] ?? '';
    final wrongAnswers = allWords
        .where((w) => w.id != word.id && w.translations.containsKey(widget.language.code))
        .map((w) => w.translations[widget.language.code]!)
        .toList()
      ..shuffle(_random);
    
    final options = [correctAnswer, ...wrongAnswers.take(3)]..shuffle(_random);

    return QuizQuestion(
      type: QuizType.listening,
      word: word,
      question: 'Dinlediğiniz kelimeyi seçin:',
      correctAnswer: correctAnswer,
      options: options,
      audioText: correctAnswer,
    );
  }

  void _checkAnswer(String answer) {
    if (_answered) return;

    setState(() {
      _answered = true;
      _selectedAnswer = answer;
    });

    final question = _questions[_currentIndex];
    final wordProvider = context.read<WordProvider>();
    final streakProvider = context.read<StreakProvider>();
    final isCorrect = answer.toLowerCase().trim() == 
        question.correctAnswer.toLowerCase().trim();

    if (isCorrect) {
      wordProvider.recordCorrectAnswer(question.word.id, widget.language.code);
      // Günlük hedef için kelime say
      streakProvider.recordWordLearned();
      setState(() => _correctCount++);
    } else {
      wordProvider.recordWrongAnswer(question.word.id, widget.language.code);
      setState(() => _wrongCount++);
    }

    Future.delayed(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      _nextQuestion();
    });
  }

  void _nextQuestion() {
    _typingController.clear();
    if (_currentIndex < _questions.length - 1) {
      setState(() {
        _currentIndex++;
        _answered = false;
        _selectedAnswer = null;
      });
    } else {
      setState(() {
        _showResult = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text('${widget.language.flagEmoji} Quiz')),
        body: const Center(child: Text('Quiz için yeterli kelime yok')),
      );
    }

    if (_showResult) {
      return _buildResultScreen();
    }

    final question = _questions[_currentIndex];

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text('${widget.language.flagEmoji} Quiz'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                '${_currentIndex + 1}/${_questions.length}',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: (_currentIndex + 1) / _questions.length,
                minHeight: 8,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation(widget.language.color),
              ),
            ),
            const SizedBox(height: 16),

            // Score
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildScoreChip(Icons.check_circle, _correctCount, AppTheme.successColor),
                const SizedBox(width: 16),
                _buildScoreChip(Icons.cancel, _wrongCount, AppTheme.errorColor),
              ],
            ),
            const SizedBox(height: 32),

            // Question type icon
            _buildQuestionTypeIcon(question.type),
            const SizedBox(height: 16),

            // Question
            Text(
              question.question,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
              textAlign: TextAlign.center,
            ).animate().fadeIn(),
            const SizedBox(height: 32),

            // Answer area based on question type
            Expanded(child: _buildAnswerArea(question)),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionTypeIcon(QuizType type) {
    IconData icon;
    String label;
    Color color;

    switch (type) {
      case QuizType.multipleChoice:
        icon = Icons.check_box;
        label = 'Çoktan Seçmeli';
        color = AppTheme.primaryColor;
        break;
      case QuizType.trueFalse:
        icon = Icons.swap_horiz;
        label = 'Doğru/Yanlış';
        color = Colors.orange;
        break;
      case QuizType.typing:
        icon = Icons.keyboard;
        label = 'Yazarak Cevapla';
        color = Colors.teal;
        break;
      case QuizType.listening:
        icon = Icons.headphones;
        label = 'Dinle ve Seç';
        color = Colors.purple;
        break;
      default:
        icon = Icons.quiz;
        label = 'Quiz';
        color = AppTheme.primaryColor;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(color: color, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildAnswerArea(QuizQuestion question) {
    switch (question.type) {
      case QuizType.multipleChoice:
      case QuizType.trueFalse:
        return _buildMultipleChoiceOptions(question);
      case QuizType.typing:
        return _buildTypingInput(question);
      case QuizType.listening:
        return _buildListeningOptions(question);
      default:
        return _buildMultipleChoiceOptions(question);
    }
  }

  Widget _buildMultipleChoiceOptions(QuizQuestion question) {
    return Column(
      children: question.options!.asMap().entries.map((entry) {
        final index = entry.key;
        final option = entry.value;
        final isSelected = _selectedAnswer == option;
        final isCorrect = option == question.correctAnswer;
        
        Color bgColor = Colors.white;
        Color borderColor = Colors.grey.shade200;
        Color textColor = AppTheme.textPrimary;

        if (_answered) {
          if (isCorrect) {
            bgColor = AppTheme.successColor.withValues(alpha: 0.1);
            borderColor = AppTheme.successColor;
            textColor = AppTheme.successColor;
          } else if (isSelected && !isCorrect) {
            bgColor = AppTheme.errorColor.withValues(alpha: 0.1);
            borderColor = AppTheme.errorColor;
            textColor = AppTheme.errorColor;
          }
        } else if (isSelected) {
          borderColor = widget.language.color;
        }

        return GestureDetector(
          onTap: () => _checkAnswer(option),
          child: Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor, width: 2),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: borderColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Text(
                      String.fromCharCode(65 + index),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    option,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: textColor,
                    ),
                  ),
                ),
                if (_answered && isCorrect)
                  const Icon(Icons.check_circle, color: AppTheme.successColor),
                if (_answered && isSelected && !isCorrect)
                  const Icon(Icons.cancel, color: AppTheme.errorColor),
              ],
            ),
          ),
        ).animate(delay: Duration(milliseconds: index * 100)).fadeIn().slideX(begin: 0.1);
      }).toList(),
    );
  }

  Widget _buildTypingInput(QuizQuestion question) {
    final isCorrect = _answered && 
        _typingController.text.toLowerCase().trim() == 
        question.correctAnswer.toLowerCase().trim();

    return Column(
      children: [
        TextField(
          controller: _typingController,
          enabled: !_answered,
          autofocus: true,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            hintText: 'Cevabınızı yazın...',
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: _answered 
                    ? (isCorrect ? AppTheme.successColor : AppTheme.errorColor)
                    : Colors.grey.shade200,
                width: 2,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: Colors.grey.shade200, width: 2),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: widget.language.color, width: 2),
            ),
          ),
          onSubmitted: (_) => _checkAnswer(_typingController.text),
        ),
        const SizedBox(height: 16),
        if (!_answered)
          ElevatedButton(
            onPressed: () => _checkAnswer(_typingController.text),
            style: ElevatedButton.styleFrom(
              backgroundColor: widget.language.color,
              padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
            ),
            child: const Text('Kontrol Et'),
          ),
        if (_answered) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isCorrect 
                  ? AppTheme.successColor.withValues(alpha: 0.1)
                  : AppTheme.errorColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isCorrect ? Icons.check_circle : Icons.cancel,
                  color: isCorrect ? AppTheme.successColor : AppTheme.errorColor,
                ),
                const SizedBox(width: 8),
                Text(
                  isCorrect ? 'Doğru!' : 'Doğru cevap: ${question.correctAnswer}',
                  style: TextStyle(
                    color: isCorrect ? AppTheme.successColor : AppTheme.errorColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildListeningOptions(QuizQuestion question) {
    return Column(
      children: [
        // Play audio button
        GestureDetector(
          onTap: () {
            TTSService().speak(question.audioText!, languageCode: widget.language.code);
          },
          child: Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [widget.language.color, widget.language.color.withValues(alpha: 0.7)],
              ),
              borderRadius: BorderRadius.circular(50),
              boxShadow: [
                BoxShadow(
                  color: widget.language.color.withValues(alpha: 0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: const Icon(
              Icons.volume_up,
              color: Colors.white,
              size: 48,
            ),
          ),
        ).animate(onPlay: (c) => c.repeat(reverse: true))
            .scale(begin: const Offset(1, 1), end: const Offset(1.1, 1.1), duration: 1000.ms),
        const SizedBox(height: 8),
        Text(
          'Dinlemek için dokun',
          style: TextStyle(color: Colors.grey.shade600),
        ),
        const SizedBox(height: 24),
        Expanded(child: _buildMultipleChoiceOptions(question)),
      ],
    );
  }

  Widget _buildScoreChip(IconData icon, int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Text(
            count.toString(),
            style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildResultScreen() {
    final total = _correctCount + _wrongCount;
    final percentage = total > 0 ? (_correctCount / total * 100).round() : 0;
    final isGood = percentage >= 70;

    String message;
    String emoji;
    if (percentage >= 90) {
      message = 'Mükemmel!';
      emoji = '🏆';
    } else if (percentage >= 70) {
      message = 'Harika!';
      emoji = '🎉';
    } else if (percentage >= 50) {
      message = 'İyi!';
      emoji = '👍';
    } else {
      message = 'Pratik yapmaya devam!';
      emoji = '💪';
    }

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                emoji,
                style: const TextStyle(fontSize: 80),
              ).animate().scale(duration: 600.ms, curve: Curves.elasticOut),
              const SizedBox(height: 24),
              Text(
                message,
                style: Theme.of(context).textTheme.displaySmall,
              ).animate().fadeIn(delay: 200.ms),
              const SizedBox(height: 8),
              Text(
                'Quiz tamamlandı',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: AppTheme.textSecondary,
                    ),
              ).animate().fadeIn(delay: 300.ms),
              const SizedBox(height: 40),
              Container(
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 20,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Text(
                      '$percentage%',
                      style: Theme.of(context).textTheme.displayLarge?.copyWith(
                            color: isGood ? AppTheme.successColor : AppTheme.warningColor,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildResultStat(Icons.check_circle, 'Doğru', _correctCount, AppTheme.successColor),
                        Container(width: 1, height: 40, color: Colors.grey.shade200),
                        _buildResultStat(Icons.cancel, 'Yanlış', _wrongCount, AppTheme.errorColor),
                      ],
                    ),
                  ],
                ),
              ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.2),
              const SizedBox(height: 40),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _currentIndex = 0;
                          _correctCount = 0;
                          _wrongCount = 0;
                          _answered = false;
                          _selectedAnswer = null;
                          _showResult = false;
                        });
                        _loadQuiz();
                      },
                      child: const Text('Tekrar'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Bitir'),
                    ),
                  ),
                ],
              ).animate().fadeIn(delay: 600.ms),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResultStat(IconData icon, String label, int value, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 8),
        Text(
          value.toString(),
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color),
        ),
        Text(label, style: TextStyle(color: Colors.grey.shade600, fontSize: 14)),
      ],
    );
  }
}

class QuizQuestion {
  final QuizType type;
  final Word word;
  final String question;
  final String correctAnswer;
  final List<String>? options;
  final String? audioText;

  QuizQuestion({
    required this.type,
    required this.word,
    required this.question,
    required this.correctAnswer,
    this.options,
    this.audioText,
  });
}
