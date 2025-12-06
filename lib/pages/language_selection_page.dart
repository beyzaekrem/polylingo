import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/language.dart';
import '../providers/language_provider.dart';
import '../providers/streak_provider.dart';
import '../services/sync_service.dart';
import '../theme/app_theme.dart';
import 'home_page.dart';

class LanguageSelectionPage extends StatefulWidget {
  const LanguageSelectionPage({super.key});

  @override
  State<LanguageSelectionPage> createState() => _LanguageSelectionPageState();
}

class _LanguageSelectionPageState extends State<LanguageSelectionPage> {
  final Set<String> _selectedLanguages = {};
  bool _isSaving = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              _buildHeader(),
              const SizedBox(height: 24),
              Expanded(child: _buildLanguageGrid()),
              if (_selectedLanguages.isNotEmpty) _buildSelectedInfo(),
              const SizedBox(height: 16),
              _buildContinueButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Hangi dilleri öğrenmek istiyorsun?',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ).animate().fadeIn(),
        const SizedBox(height: 8),
        Text(
          'En az 2 dil seç (birden fazla seçebilirsin)',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.textSecondary,
              ),
        ).animate().fadeIn(delay: 100.ms),
      ],
    );
  }

  Widget _buildLanguageGrid() {
    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1.5,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: Language.supportedLanguages.length,
      itemBuilder: (context, index) {
        final language = Language.supportedLanguages[index];
        final isSelected = _selectedLanguages.contains(language.code);
        return _buildLanguageCard(language, isSelected, index);
      },
    );
  }

  Widget _buildLanguageCard(Language language, bool isSelected, int index) {
    return GestureDetector(
      onTap: () {
        setState(() {
          if (isSelected) {
            _selectedLanguages.remove(language.code);
          } else {
            _selectedLanguages.add(language.code);
          }
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: isSelected ? language.color : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? language.color : Colors.grey.shade300,
            width: 2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: language.color.withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    language.flagEmoji,
                    style: const TextStyle(fontSize: 32),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    language.name,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? Colors.white
                          : Theme.of(context).textTheme.bodyLarge?.color,
                    ),
                  ),
                  Text(
                    language.nativeName,
                    style: TextStyle(
                      fontSize: 12,
                      color: isSelected
                          ? Colors.white.withValues(alpha: 0.8)
                          : AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              const Positioned(
                top: 8,
                right: 8,
                child: Icon(
                  Icons.check_circle,
                  color: Colors.white,
                  size: 20,
                ),
              ),
          ],
        ),
      ),
    ).animate(delay: Duration(milliseconds: index * 50)).fadeIn().scale(begin: const Offset(0.8, 0.8));
  }

  Widget _buildSelectedInfo() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.check_circle,
            color: AppTheme.primaryColor,
          ),
          const SizedBox(width: 12),
          Text(
            '${_selectedLanguages.length} dil seçildi',
            style: const TextStyle(
              color: AppTheme.primaryColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ).animate().fadeIn().slideY(begin: 0.5);
  }

  Widget _buildContinueButton() {
    final canContinue = _selectedLanguages.length >= 2;

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: canContinue && !_isSaving ? _saveAndContinue : null,
        child: _isSaving
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Text('Devam Et'),
      ),
    );
  }

  Future<void> _saveAndContinue() async {
    setState(() => _isSaving = true);

    try {
      // Yeni kullanıcı için streak'i sıfırla
      final streakProvider = context.read<StreakProvider>();
      await streakProvider.reset();

      // Provider'a dilleri ekle
      final languageProvider = context.read<LanguageProvider>();
      for (final code in _selectedLanguages) {
        final language = Language.supportedLanguages.firstWhere(
          (l) => l.code == code,
        );
        await languageProvider.addLanguage(language);
      }

      // Yerel kaydet
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('hasCompletedOnboarding', true);

      // Firebase'e kaydet (kullanıcı giriş yaptıysa)
      try {
        final languages = _selectedLanguages.map((code) {
          return Language.supportedLanguages.firstWhere((l) => l.code == code);
        }).toList();
        await SyncService().saveLanguages(languages);
      } catch (e) {
        debugPrint('Firebase dil kaydetme hatası: $e');
      }

      if (!mounted) return;

      // Ana sayfaya git
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const HomePage()),
        (route) => false,
      );
    } catch (e) {
      setState(() => _isSaving = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hata: $e')),
        );
      }
    }
  }
}
