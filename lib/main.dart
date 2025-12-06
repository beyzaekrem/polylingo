import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'providers/language_provider.dart';
import 'providers/word_provider.dart';
import 'providers/streak_provider.dart';
import 'providers/theme_provider.dart';
import 'services/tts_service.dart';
import 'theme/app_theme.dart';
import 'pages/splash_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    // Firebase'i başlat
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase init error: $e');
  }
  
  try {
    // TTS servisini başlat
    await TTSService().init();
  } catch (e) {
    debugPrint('TTS init error: $e');
  }
  
  // Streak provider'ı başlat
  final streakProvider = StreakProvider();
  try {
    await streakProvider.init();
  } catch (e) {
    debugPrint('Streak init error: $e');
  }
  
  // Language provider'ı başlat
  final languageProvider = LanguageProvider();
  try {
    await languageProvider.init();
  } catch (e) {
    debugPrint('Language init error: $e');
  }
  
  // Theme provider'ı başlat
  final themeProvider = ThemeProvider();
  try {
    await themeProvider.init();
  } catch (e) {
    debugPrint('Theme init error: $e');
  }
  
  runApp(PolyLingoApp(
    streakProvider: streakProvider,
    languageProvider: languageProvider,
    themeProvider: themeProvider,
  ));
}

class PolyLingoApp extends StatelessWidget {
  final StreakProvider streakProvider;
  final LanguageProvider languageProvider;
  final ThemeProvider themeProvider;
  
  const PolyLingoApp({
    super.key, 
    required this.streakProvider,
    required this.languageProvider,
    required this.themeProvider,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: languageProvider),
        ChangeNotifierProvider(create: (_) => WordProvider()),
        ChangeNotifierProvider.value(value: streakProvider),
        ChangeNotifierProvider.value(value: themeProvider),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          // Status bar stilini dinamik olarak ayarla
          SystemChrome.setSystemUIOverlayStyle(
            SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: themeProvider.isDarkMode 
                  ? Brightness.light 
                  : Brightness.dark,
            ),
          );
          
          return MaterialApp(
            title: 'PolyLingo',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeProvider.materialThemeMode,
            home: const SplashPage(),
            builder: (context, child) {
              // Hata yakalama
              ErrorWidget.builder = (FlutterErrorDetails details) {
                return Material(
                  child: Container(
                    color: Colors.red,
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'Hata: ${details.exception}',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                );
              };
              return child ?? const SizedBox();
            },
          );
        },
      ),
    );
  }
}
