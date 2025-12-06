import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/language_provider.dart';
import '../models/language.dart';
import '../services/auth_service.dart';
import '../services/sync_service.dart';
import '../theme/app_theme.dart';
import 'home_page.dart';
import 'welcome_page.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    _checkStatus();
  }

  Future<void> _checkStatus() async {
    await Future.delayed(const Duration(milliseconds: 800));

    if (!mounted) return;

    final authService = AuthService();
    final isLoggedIn = authService.isSignedIn;

    if (isLoggedIn) {
      // Kullanıcı giriş yapmış, dilleri yükle
      await _loadUserLanguages();

      if (!mounted) return;

      // Ana sayfaya git
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomePage()),
      );
    } else {
      // Kullanıcı giriş yapmamış, karşılama sayfasına git
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const WelcomePage()),
      );
    }
  }

  Future<void> _loadUserLanguages() async {
    try {
      final languageProvider = context.read<LanguageProvider>();

      // Önce Firebase'den dene
      try {
        final syncService = SyncService();
        final cloudLanguages = await syncService.getLanguageCodes();

        if (cloudLanguages.isNotEmpty) {
          await languageProvider.clearLanguages();
          for (final code in cloudLanguages) {
            final language = Language.supportedLanguages.firstWhere(
              (l) => l.code == code,
              orElse: () => Language.supportedLanguages.first,
            );
            await languageProvider.addLanguage(language);
          }
          return;
        }
      } catch (e) {
        debugPrint('Firebase dil yükleme hatası: $e');
      }

      // Firebase'de yoksa SharedPreferences'tan yükle (LanguageProvider.init() zaten yükledi)
      // Bu kısım gereksiz oldu çünkü main.dart'ta init() çağrılıyor
    } catch (e) {
      debugPrint('Dil yükleme hatası: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryColor.withValues(alpha: 0.3),
                    blurRadius: 30,
                    offset: const Offset(0, 15),
                  ),
                ],
              ),
              child: const Icon(
                Icons.language_rounded,
                size: 60,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'PolyLingo',
              style: Theme.of(context).textTheme.displayMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 40),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
