import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/language.dart';
import '../providers/language_provider.dart';
import '../theme/app_theme.dart';
import 'home_page.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final Set<String> _selectedLanguages = {};
  int _currentStep = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              // Logo ve başlık
              const SizedBox(height: 40),
              _buildHeader(),
              const SizedBox(height: 40),

              // Adım içeriği
              Expanded(
                child: _currentStep == 0 ? _buildWelcome() : _buildLanguageSelection(),
              ),

              // Alt butonlar
              _buildBottomButtons(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            gradient: AppTheme.primaryGradient,
            borderRadius: BorderRadius.circular(25),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryColor.withValues(alpha: 0.3),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: const Icon(
            Icons.language_rounded,
            size: 50,
            color: Colors.white,
          ),
        ).animate().scale(duration: 600.ms, curve: Curves.elasticOut),
        const SizedBox(height: 24),
        Text(
          'PolyLingo',
          style: Theme.of(context).textTheme.displayMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.3),
        const SizedBox(height: 8),
        Text(
          'Çoklu Dil Öğrenme Platformu',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: AppTheme.textSecondary,
              ),
        ).animate().fadeIn(delay: 400.ms),
      ],
    );
  }

  Widget _buildWelcome() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildFeatureItem(
          icon: Icons.auto_awesome,
          title: 'Birden Fazla Dil',
          description: 'Aynı anda birden fazla dil öğren',
          delay: 0,
        ),
        const SizedBox(height: 16),
        _buildFeatureItem(
          icon: Icons.compare_arrows,
          title: 'Karşılaştırmalı Öğrenme',
          description: 'Kelimeleri yan yana karşılaştır',
          delay: 100,
        ),
        const SizedBox(height: 16),
        _buildFeatureItem(
          icon: Icons.trending_up,
          title: 'İlerleme Takibi',
          description: 'Her dil için ayrı istatistikler',
          delay: 200,
        ),
        const SizedBox(height: 16),
        _buildFeatureItem(
          icon: Icons.style,
          title: 'Akıllı Flashcard\'lar',
          description: 'Zayıf kelimelere odaklan',
          delay: 300,
        ),
      ],
    );
  }

  Widget _buildFeatureItem({
    required IconData icon,
    required String title,
    required String description,
    required int delay,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: AppTheme.primaryColor,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: delay)).slideX(begin: 0.2);
  }

  Widget _buildLanguageSelection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Hangi dilleri öğrenmek istiyorsun?',
          style: Theme.of(context).textTheme.headlineMedium,
        ).animate().fadeIn(),
        const SizedBox(height: 8),
        Text(
          'Birden fazla dil seçebilirsin',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.textSecondary,
              ),
        ).animate().fadeIn(delay: 100.ms),
        const SizedBox(height: 24),
        Expanded(
          child: GridView.builder(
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
          ),
        ),
        if (_selectedLanguages.isNotEmpty)
          Container(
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
          ).animate().fadeIn().slideY(begin: 0.5),
      ],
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
          color: isSelected ? language.color : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? language.color : Colors.grey.shade200,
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
                      color: isSelected ? Colors.white : AppTheme.textPrimary,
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

  Widget _buildBottomButtons() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _canProceed() ? _handleNext : null,
            child: Text(_currentStep == 0 ? 'Başla' : 'Devam Et'),
          ),
        ),
        if (_currentStep > 0) ...[
          const SizedBox(height: 12),
          TextButton(
            onPressed: () {
              setState(() {
                _currentStep--;
              });
            },
            child: const Text('Geri'),
          ),
        ],
      ],
    );
  }

  bool _canProceed() {
    if (_currentStep == 0) return true;
    return _selectedLanguages.length >= 2;
  }

  Future<void> _handleNext() async {
    if (_currentStep == 0) {
      setState(() {
        _currentStep = 1;
      });
    } else {
      // Seçilen dilleri kaydet ve ana sayfaya git
      final languageProvider = context.read<LanguageProvider>();
      for (final code in _selectedLanguages) {
        final language = Language.supportedLanguages.firstWhere(
          (l) => l.code == code,
        );
        await languageProvider.addLanguage(language);
      }

      // SharedPreferences'a kaydet
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('hasCompletedOnboarding', true);

      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomePage()),
      );
    }
  }
}
