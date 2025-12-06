import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/language.dart';
import '../providers/language_provider.dart';
import '../providers/streak_provider.dart';
import '../providers/word_provider.dart';
import '../services/auth_service.dart';
import '../services/sync_service.dart';
import '../theme/app_theme.dart';
import 'home_page.dart';
import 'language_selection_page.dart';

class AuthPage extends StatefulWidget {
  final VoidCallback? onSuccess;

  const AuthPage({super.key, this.onSuccess});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _authService = AuthService();

  bool _isLogin = true;
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      if (_isLogin) {
        // Giriş yap
        await _authService.signInWithEmail(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );

        if (!mounted) return;

        // Firebase'den dilleri, ilerlemeyi ve kelimeleri çek
        await _loadUserLanguagesFromCloud();
        await _loadUserProgressFromCloud();
        await _loadUserWordsFromCloud();

        if (!mounted) return;

        // Ana sayfaya git
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const HomePage()),
          (route) => false,
        );
      } else {
        // Kayıt ol
        await _authService.signUpWithEmail(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          displayName: _nameController.text.trim(),
        );

        if (!mounted) return;

        // Yeni kullanıcı için tüm verileri sıfırla
        await _resetAllUserData();

        if (!mounted) return;

        // Dil seçim sayfasına git
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LanguageSelectionPage()),
          (route) => false,
        );
      }

      widget.onSuccess?.call();
    } catch (e) {
      setState(() {
        _errorMessage = _getErrorMessage(e.toString());
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String _getErrorMessage(String error) {
    if (error.contains('user-not-found')) {
      return 'Bu e-posta ile kayıtlı kullanıcı bulunamadı';
    } else if (error.contains('wrong-password')) {
      return 'Şifre yanlış';
    } else if (error.contains('email-already-in-use')) {
      return 'Bu e-posta zaten kullanılıyor';
    } else if (error.contains('weak-password')) {
      return 'Şifre çok zayıf';
    } else if (error.contains('invalid-email')) {
      return 'Geçersiz e-posta adresi';
    } else if (error.contains('network')) {
      return 'İnternet bağlantısı hatası';
    }
    return error;
  }

  Future<void> _loadUserLanguagesFromCloud() async {
    try {
      final syncService = SyncService();
      final languageCodes = await syncService.getLanguageCodes();

      if (languageCodes.isNotEmpty && mounted) {
        final languageProvider = context.read<LanguageProvider>();

        // Mevcut dilleri temizle
        await languageProvider.clearLanguages();

        // Firebase'den gelen dilleri ekle
        for (final code in languageCodes) {
          final language = Language.supportedLanguages.firstWhere(
            (l) => l.code == code,
            orElse: () => Language.supportedLanguages.first,
          );
          await languageProvider.addLanguage(language);
        }

        // SharedPreferences'a da kaydet
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('hasCompletedOnboarding', true);
        await prefs.setStringList('userLanguages', languageCodes);
      }
    } catch (e) {
      debugPrint('Dilleri yükleme hatası: $e');
    }
  }

  Future<void> _loadUserProgressFromCloud() async {
    try {
      final syncService = SyncService();
      final progress = await syncService.getProgress();

      if (progress != null && mounted) {
        final streakProvider = context.read<StreakProvider>();
        await streakProvider.loadFromCloud(
          currentStreak: progress['currentStreak'] ?? 0,
          longestStreak: progress['longestStreak'] ?? 0,
          totalWordsLearned: progress['totalWordsLearned'] ?? 0,
          totalMinutesStudied: progress['totalMinutesStudied'] ?? 0,
        );
      }
    } catch (e) {
      debugPrint('İlerleme yükleme hatası: $e');
    }
  }

  Future<void> _loadUserWordsFromCloud() async {
    try {
      final syncService = SyncService();
      final words = await syncService.getWords();

      if (words.isNotEmpty && mounted) {
        final wordProvider = context.read<WordProvider>();
        wordProvider.loadFromCloud(words);
      }
    } catch (e) {
      debugPrint('Kelime yükleme hatası: $e');
    }
  }

  Future<void> _resetAllUserData() async {
    try {
      // Streak verilerini sıfırla
      final streakProvider = context.read<StreakProvider>();
      await streakProvider.reset();

      // Dilleri temizle
      final languageProvider = context.read<LanguageProvider>();
      await languageProvider.clearLanguages();

      // Kelimeleri temizle
      final wordProvider = context.read<WordProvider>();
      wordProvider.clearWords();

      // SharedPreferences'tan kullanıcı verilerini temizle
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('hasCompletedOnboarding');
    } catch (e) {
      debugPrint('Veri sıfırlama hatası: $e');
    }
  }

  Future<void> _resetPassword() async {
    if (_emailController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('E-posta adresinizi girin')),
      );
      return;
    }

    try {
      await _authService.sendPasswordResetEmail(_emailController.text.trim());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Şifre sıfırlama e-postası gönderildi'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 40),

                // Logo
                Container(
                  width: 80,
                  height: 80,
                  margin: const EdgeInsets.only(bottom: 32),
                  decoration: BoxDecoration(
                    gradient: AppTheme.primaryGradient,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    color: Colors.white,
                    size: 40,
                  ),
                ).animate().scale(duration: 400.ms),

                Text(
                  _isLogin ? 'Tekrar Hoşgeldin!' : 'Hesap Oluştur',
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                  textAlign: TextAlign.center,
                ).animate().fadeIn(),

                const SizedBox(height: 8),

                Text(
                  _isLogin
                      ? 'Kaldığın yerden devam et'
                      : 'Dil öğrenme yolculuğuna başla',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                  textAlign: TextAlign.center,
                ).animate().fadeIn(delay: 100.ms),

                const SizedBox(height: 40),

                // Error message
                if (_errorMessage != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: AppTheme.errorColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: AppTheme.errorColor.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline,
                            color: AppTheme.errorColor),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(color: AppTheme.errorColor),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Name field (only for signup)
                if (!_isLogin) ...[
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'İsim',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    textCapitalization: TextCapitalization.words,
                    validator: (value) {
                      if (!_isLogin && (value == null || value.isEmpty)) {
                        return 'İsim gerekli';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                ],

                // Email field
                TextFormField(
                  controller: _emailController,
                  decoration: const InputDecoration(
                    labelText: 'E-posta',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'E-posta gerekli';
                    }
                    if (!value.contains('@')) {
                      return 'Geçerli bir e-posta girin';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Password field
                TextFormField(
                  controller: _passwordController,
                  decoration: InputDecoration(
                    labelText: 'Şifre',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                    ),
                  ),
                  obscureText: _obscurePassword,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Şifre gerekli';
                    }
                    if (value.length < 6) {
                      return 'Şifre en az 6 karakter olmalı';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 8),

                // Forgot password (only for login)
                if (_isLogin)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _resetPassword,
                      child: const Text('Şifremi Unuttum'),
                    ),
                  ),

                const SizedBox(height: 24),

                // Submit button
                ElevatedButton(
                  onPressed: _isLoading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(_isLogin ? 'Giriş Yap' : 'Kayıt Ol'),
                ),

                const SizedBox(height: 16),

                // Toggle login/signup
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _isLogin ? 'Hesabın yok mu?' : 'Zaten hesabın var mı?',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _isLogin = !_isLogin;
                          _errorMessage = null;
                        });
                      },
                      child: Text(_isLogin ? 'Kayıt Ol' : 'Giriş Yap'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
