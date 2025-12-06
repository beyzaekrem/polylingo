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

class PracticePage extends StatefulWidget {
  final Language language;

  const PracticePage({super.key, required this.language});

  @override
  State<PracticePage> createState() => _PracticePageState();
}

class _PracticePageState extends State<PracticePage> with SingleTickerProviderStateMixin {
  late List<Word> _practiceWords;
  int _currentIndex = 0;
  bool _isFlipped = false;
  bool _showResult = false;
  int _correctCount = 0;
  int _wrongCount = 0;

  late AnimationController _flipController;
  late Animation<double> _flipAnimation;
  
  // dispose() içinde güvenli kullanım için provider referansını sakla
  late StreakProvider _streakProvider;
  bool _sessionStarted = false;

  @override
  void initState() {
    super.initState();
    _loadWords();
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _flipAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _flipController, curve: Curves.easeInOut),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Provider referansını sakla ve çalışma oturumunu sadece bir kez başlat
    _streakProvider = context.read<StreakProvider>();
    if (!_sessionStarted) {
      _streakProvider.startSession();
      _sessionStarted = true;
    }
  }

  void _loadWords() {
    final wordProvider = context.read<WordProvider>();
    _practiceWords = wordProvider.getWordsForPractice(widget.language.code);
    _practiceWords.shuffle(Random());
  }

  @override
  void dispose() {
    // Çalışma oturumunu bitir ve süreyi kaydet
    _streakProvider.endSession();
    _flipController.dispose();
    super.dispose();
  }

  void _flipCard() {
    if (_isFlipped) {
      _flipController.reverse();
    } else {
      _flipController.forward();
    }
    setState(() {
      _isFlipped = !_isFlipped;
    });
  }

  void _handleAnswer(bool isCorrect) {
    final word = _practiceWords[_currentIndex];
    final wordProvider = context.read<WordProvider>();
    final streakProvider = context.read<StreakProvider>();

    if (isCorrect) {
      wordProvider.recordCorrectAnswer(word.id, widget.language.code);
      // Günlük hedef için kelime say
      streakProvider.recordWordLearned();
      setState(() => _correctCount++);
    } else {
      wordProvider.recordWrongAnswer(word.id, widget.language.code);
      setState(() => _wrongCount++);
    }

    _nextCard();
  }

  void _nextCard() {
    if (_currentIndex < _practiceWords.length - 1) {
      setState(() {
        _currentIndex++;
        _isFlipped = false;
      });
      _flipController.reset();
    } else {
      setState(() {
        _showResult = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_practiceWords.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: Text('${widget.language.flagEmoji} Pratik'),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.sentiment_dissatisfied,
                size: 80,
                color: AppTheme.textSecondary,
              ),
              const SizedBox(height: 16),
              Text(
                'Pratik yapılacak kelime yok',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'Önce kelime eklemelisin',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textSecondary,
                    ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Geri Dön'),
              ),
            ],
          ),
        ),
      );
    }

    if (_showResult) {
      return _buildResultScreen();
    }

    final currentWord = _practiceWords[_currentIndex];

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text('${widget.language.flagEmoji} Pratik'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                '${_currentIndex + 1}/${_practiceWords.length}',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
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
                value: (_currentIndex + 1) / _practiceWords.length,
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
                _buildScoreChip(
                  icon: Icons.check_circle,
                  count: _correctCount,
                  color: AppTheme.successColor,
                ),
                const SizedBox(width: 16),
                _buildScoreChip(
                  icon: Icons.cancel,
                  count: _wrongCount,
                  color: AppTheme.errorColor,
                ),
              ],
            ),
            
            const Spacer(),

            // Flashcard
            GestureDetector(
              onTap: _flipCard,
              child: AnimatedBuilder(
                animation: _flipAnimation,
                builder: (context, child) {
                  final angle = _flipAnimation.value * pi;
                  final isFront = angle < pi / 2;
                  return Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.001)
                      ..rotateY(angle),
                    child: isFront
                        ? _buildCardFront(currentWord)
                        : Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.identity()..rotateY(pi),
                            child: _buildCardBack(currentWord),
                          ),
                  );
                },
              ),
            ).animate().fadeIn().scale(begin: const Offset(0.9, 0.9)),

            const Spacer(),

            // Hint
            if (!_isFlipped)
              Text(
                'Kartı çevirmek için dokun',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textSecondary,
                    ),
              ).animate(onPlay: (controller) => controller.repeat(reverse: true))
                .fade(begin: 0.5, end: 1, duration: 1000.ms),

            // Answer buttons
            if (_isFlipped) ...[
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _handleAnswer(false),
                      icon: const Icon(Icons.close),
                      label: const Text('Bilmedim'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.errorColor,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _handleAnswer(true),
                      icon: const Icon(Icons.check),
                      label: const Text('Bildim'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.successColor,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildScoreChip({
    required IconData icon,
    required int count,
    required Color color,
  }) {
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
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardFront(Word word) {
    return Container(
      width: double.infinity,
      height: 300,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            '🇹🇷',
            style: TextStyle(fontSize: 40),
          ),
          const SizedBox(height: 20),
          Text(
            word.baseWord,
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
            textAlign: TextAlign.center,
          ),
          if (word.category != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                word.category!,
                style: const TextStyle(
                  color: AppTheme.primaryColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCardBack(Word word) {
    final translation = word.translations[widget.language.code] ?? '';
    final pronunciation = word.pronunciations?[widget.language.code];

    return Container(
      width: double.infinity,
      height: 300,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            widget.language.color,
            widget.language.color.withValues(alpha: 0.8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: widget.language.color.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Ses butonu sağ üstte
          Positioned(
            top: 0,
            right: 0,
            child: GestureDetector(
              onTap: () {
                TTSService().speak(translation, languageCode: widget.language.code);
              },
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.volume_up,
                  color: Colors.white,
                  size: 24,
                ),
              ),
            ),
          ),
          // İçerik
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  widget.language.flagEmoji,
                  style: const TextStyle(fontSize: 40),
                ),
                const SizedBox(height: 20),
                Text(
                  translation,
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                  textAlign: TextAlign.center,
                ),
                if (pronunciation != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    '/$pronunciation/',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 16,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultScreen() {
    final total = _correctCount + _wrongCount;
    final percentage = total > 0 ? (_correctCount / total * 100).round() : 0;
    final isGood = percentage >= 70;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isGood ? Icons.celebration : Icons.sentiment_neutral,
                size: 80,
                color: isGood ? AppTheme.successColor : AppTheme.warningColor,
              ).animate().scale(duration: 600.ms, curve: Curves.elasticOut),
              const SizedBox(height: 24),
              Text(
                isGood ? 'Harika! 🎉' : 'İyi deneme!',
                style: Theme.of(context).textTheme.displaySmall,
              ).animate().fadeIn(delay: 200.ms),
              const SizedBox(height: 8),
              Text(
                'Pratik tamamlandı',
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
                            color: isGood
                                ? AppTheme.successColor
                                : AppTheme.warningColor,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildResultStat(
                          icon: Icons.check_circle,
                          label: 'Doğru',
                          value: _correctCount.toString(),
                          color: AppTheme.successColor,
                        ),
                        Container(
                          width: 1,
                          height: 40,
                          color: Colors.grey.shade200,
                        ),
                        _buildResultStat(
                          icon: Icons.cancel,
                          label: 'Yanlış',
                          value: _wrongCount.toString(),
                          color: AppTheme.errorColor,
                        ),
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
                          _isFlipped = false;
                          _showResult = false;
                          _practiceWords.shuffle(Random());
                        });
                        _flipController.reset();
                      },
                      child: const Text('Tekrar Et'),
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

  Widget _buildResultStat({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey.shade600,
            fontSize: 14,
          ),
        ),
      ],
    );
  }
}
