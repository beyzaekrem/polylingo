import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/language_provider.dart';
import '../providers/streak_provider.dart';
import '../providers/theme_provider.dart';
import '../providers/word_provider.dart';
import '../services/auth_service.dart';
import '../services/sync_service.dart';
import '../theme/app_theme.dart';
import 'auth_page.dart';
import 'welcome_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final AuthService _authService = AuthService();
  bool _isSyncing = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ayarlar'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Account Section
          _buildSectionTitle('Hesap'),
          _buildAccountCard(),
          const SizedBox(height: 24),

          // Goals Section
          _buildSectionTitle('Günlük Hedefler'),
          _buildGoalsCard(),
          const SizedBox(height: 24),

          // Theme Section
          _buildSectionTitle('Görünüm'),
          _buildThemeCard(),
          const SizedBox(height: 24),

          // Sync Section
          _buildSectionTitle('Senkronizasyon'),
          _buildSyncCard(),
          const SizedBox(height: 24),

          // About Section
          _buildSectionTitle('Hakkında'),
          _buildAboutCard(),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }

  Widget _buildAccountCard() {
    final isSignedIn = _authService.isSignedIn;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: isSignedIn
                        ? AppTheme.successColor.withValues(alpha: 0.1)
                        : AppTheme.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Icon(
                    isSignedIn ? Icons.person : Icons.person_outline,
                    color: isSignedIn ? AppTheme.successColor : AppTheme.primaryColor,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isSignedIn
                            ? (_authService.displayName ?? 'Kullanıcı')
                            : 'Giriş Yapılmadı',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      if (isSignedIn && _authService.userEmail != null)
                        Text(
                          _authService.userEmail!,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (isSignedIn) ...[
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _signOut,
                  icon: const Icon(Icons.logout),
                  label: const Text('Çıkış Yap'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.errorColor,
                    side: const BorderSide(color: AppTheme.errorColor),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: TextButton.icon(
                  onPressed: _deleteAccount,
                  icon: const Icon(Icons.delete_forever, size: 18),
                  label: const Text('Hesabı Sil'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red.shade700,
                  ),
                ),
              ),
            ] else
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _showAuthPage,
                  icon: const Icon(Icons.login),
                  label: const Text('Giriş Yap / Kayıt Ol'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildGoalsCard() {
    return Consumer<StreakProvider>(
      builder: (context, provider, _) {
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildGoalRow(
                  icon: Icons.book,
                  label: 'Günlük Kelime Hedefi',
                  value: provider.dailyWordGoal,
                  onChanged: (value) {
                    provider.setDailyGoals(words: value);
                  },
                ),
                const Divider(height: 24),
                _buildGoalRow(
                  icon: Icons.timer,
                  label: 'Günlük Dakika Hedefi',
                  value: provider.dailyMinuteGoal,
                  onChanged: (value) {
                    provider.setDailyGoals(minutes: value);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildThemeCard() {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, _) {
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildThemeOption(
                  icon: Icons.brightness_auto,
                  label: 'Sistem',
                  subtitle: 'Cihaz ayarlarını takip et',
                  isSelected: themeProvider.themeMode == AppThemeMode.system,
                  onTap: () => themeProvider.setThemeMode(AppThemeMode.system),
                ),
                const Divider(height: 24),
                _buildThemeOption(
                  icon: Icons.light_mode,
                  label: 'Açık Tema',
                  subtitle: 'Her zaman açık mod',
                  isSelected: themeProvider.themeMode == AppThemeMode.light,
                  onTap: () => themeProvider.setThemeMode(AppThemeMode.light),
                ),
                const Divider(height: 24),
                _buildThemeOption(
                  icon: Icons.dark_mode,
                  label: 'Karanlık Tema',
                  subtitle: 'Her zaman karanlık mod',
                  isSelected: themeProvider.themeMode == AppThemeMode.dark,
                  onTap: () => themeProvider.setThemeMode(AppThemeMode.dark),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildThemeOption({
    required IconData icon,
    required String label,
    required String subtitle,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.primaryColor.withValues(alpha: 0.1)
                    : Colors.grey.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: isSelected ? AppTheme.primaryColor : Colors.grey,
                size: 22,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      color: isSelected ? AppTheme.primaryColor : null,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            if (isSelected)
              const Icon(
                Icons.check_circle,
                color: AppTheme.primaryColor,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildGoalRow({
    required IconData icon,
    required String label,
    required int value,
    required ValueChanged<int> onChanged,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: AppTheme.primaryColor, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(label, style: Theme.of(context).textTheme.bodyLarge),
        ),
        Row(
          children: [
            IconButton(
              onPressed: value > 1 ? () => onChanged(value - 1) : null,
              icon: const Icon(Icons.remove_circle_outline),
              color: AppTheme.primaryColor,
            ),
            Container(
              width: 40,
              alignment: Alignment.center,
              child: Text(
                '$value',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ),
            IconButton(
              onPressed: () => onChanged(value + 1),
              icon: const Icon(Icons.add_circle_outline),
              color: AppTheme.primaryColor,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSyncCard() {
    final isSignedIn = _authService.isSignedIn;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.secondaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.cloud_sync,
                  color: isSignedIn ? AppTheme.secondaryColor : AppTheme.textSecondary,
                ),
              ),
              title: const Text('Bulut Senkronizasyonu'),
              subtitle: Text(
                isSignedIn
                    ? 'Verileriniz bulutta yedeklenir'
                    : 'Giriş yaparak etkinleştirin',
              ),
              trailing: isSignedIn
                  ? _isSyncing
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : IconButton(
                          onPressed: _syncNow,
                          icon: const Icon(Icons.sync),
                          color: AppTheme.primaryColor,
                        )
                  : null,
            ),
            if (isSignedIn) ...[
              const Divider(),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _isSyncing ? null : _syncNow,
                  icon: const Icon(Icons.cloud_upload),
                  label: const Text('Şimdi Senkronize Et'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAboutCard() {
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Versiyon'),
            trailing: const Text('1.0.0'),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.code),
            title: const Text('Geliştirici'),
            trailing: const Text('PolyLingo Team'),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.favorite_outline, color: Colors.red),
            title: const Text('Çoklu Dil Öğrenenlere Sevgilerle ❤️'),
          ),
        ],
      ),
    );
  }

  Future<void> _showAuthPage() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const AuthPage()),
    );

    if (result == true && mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Giriş başarılı! 🎉'),
          backgroundColor: AppTheme.successColor,
        ),
      );
    }
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Çıkış Yap'),
        content: const Text('Çıkış yapmak istediğinize emin misiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
            ),
            child: const Text('Çıkış Yap'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    // Loading göster
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    try {
      // Önce verileri Firebase'e kaydet (5 saniye timeout)
      if (_authService.isSignedIn) {
        try {
          final syncService = SyncService();
          final languageProvider = context.read<LanguageProvider>();
          final streakProvider = context.read<StreakProvider>();
          final wordProvider = context.read<WordProvider>();

          await syncService.syncToCloud(
            words: wordProvider.words,
            languages: languageProvider.userLanguages,
            currentStreak: streakProvider.currentStreak,
            longestStreak: streakProvider.longestStreak,
            totalWordsLearned: streakProvider.totalWordsLearned,
            totalMinutesStudied: streakProvider.totalMinutesStudied,
          ).timeout(
            const Duration(seconds: 5),
            onTimeout: () {
              debugPrint('Senkronizasyon zaman aşımı - çıkışa devam ediliyor');
            },
          );
        } catch (e) {
          debugPrint('Çıkış öncesi senkronizasyon hatası: $e');
          // Senkronizasyon hatası olsa bile çıkışa devam et
        }
      }

      // Firebase'den çıkış yap
      await _authService.signOut();

      if (!mounted) return;

      // Yerel verileri temizle
      try {
        final streakProvider = context.read<StreakProvider>();
        await streakProvider.reset();
      } catch (e) {
        debugPrint('Streak reset hatası: $e');
      }

      try {
        final languageProvider = context.read<LanguageProvider>();
        await languageProvider.clearLanguages();
      } catch (e) {
        debugPrint('Language clear hatası: $e');
      }

      try {
        final wordProvider = context.read<WordProvider>();
        wordProvider.clearWords();
      } catch (e) {
        debugPrint('Word clear hatası: $e');
      }

      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('hasCompletedOnboarding');
      } catch (e) {
        debugPrint('Prefs clear hatası: $e');
      }

      if (!mounted) return;

      // Loading'i kapat
      Navigator.of(context).pop();

      // Karşılama sayfasına yönlendir
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const WelcomePage()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      
      // Loading'i kapat
      Navigator.of(context).pop();
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Çıkış hatası: $e'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }

  Future<void> _deleteAccount() async {
    // İlk onay
    final firstConfirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red.shade700),
            const SizedBox(width: 8),
            const Text('Hesabı Sil'),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bu işlem geri alınamaz!',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 12),
            Text('Hesabınızı sildiğinizde:'),
            SizedBox(height: 8),
            Text('• Tüm kelimeleriniz silinecek'),
            Text('• İlerleme verileriniz silinecek'),
            Text('• Hesabınız kalıcı olarak kaldırılacak'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
            ),
            child: const Text('Devam Et'),
          ),
        ],
      ),
    );

    if (firstConfirm != true || !mounted) return;

    // İkinci onay (şifre ile)
    final passwordController = TextEditingController();
    final secondConfirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Şifrenizi Girin'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Hesabınızı silmek için şifrenizi girin:'),
            const SizedBox(height: 16),
            TextField(
              controller: passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Şifre',
                prefixIcon: Icon(Icons.lock_outline),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
            ),
            child: const Text('Hesabı Sil'),
          ),
        ],
      ),
    );

    if (secondConfirm != true || !mounted) return;

    // Loading göster
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    try {
      // Şifreyi doğrula (yeniden giriş yap)
      await _authService.signInWithEmail(
        email: _authService.userEmail!,
        password: passwordController.text,
      );

      // Firebase'den verileri sil
      await SyncService().deleteAllUserData();

      // Firebase Auth'dan hesabı sil
      await _authService.deleteAccount();

      if (!mounted) return;

      // Loading'i kapat
      Navigator.of(context).pop();

      // Yerel verileri temizle
      final streakProvider = context.read<StreakProvider>();
      await streakProvider.reset();

      final languageProvider = context.read<LanguageProvider>();
      await languageProvider.clearLanguages();

      final wordProvider = context.read<WordProvider>();
      wordProvider.clearWords();

      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      if (!mounted) return;

      // Başarı mesajı göster ve karşılama sayfasına yönlendir
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Hesabınız başarıyla silindi'),
          backgroundColor: AppTheme.successColor,
        ),
      );

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const WelcomePage()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;

      // Loading'i kapat
      Navigator.of(context).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Hata: ${e.toString()}'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }

  Future<void> _syncNow() async {
    setState(() => _isSyncing = true);

    try {
      final syncService = SyncService();
      final languageProvider = context.read<LanguageProvider>();
      final streakProvider = context.read<StreakProvider>();
      final wordProvider = context.read<WordProvider>();

      await syncService.syncToCloud(
        words: wordProvider.words,
        languages: languageProvider.userLanguages,
        currentStreak: streakProvider.currentStreak,
        longestStreak: streakProvider.longestStreak,
        totalWordsLearned: streakProvider.totalWordsLearned,
        totalMinutesStudied: streakProvider.totalMinutesStudied,
      ).timeout(const Duration(seconds: 10));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Senkronizasyon tamamlandı ✓'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        String errorMessage = 'Senkronizasyon hatası';
        if (e.toString().contains('timeout') || e.toString().contains('TimeoutException')) {
          errorMessage = 'Bağlantı zaman aşımı - internet bağlantınızı kontrol edin';
        } else if (e.toString().contains('offline') || e.toString().contains('unavailable')) {
          errorMessage = 'Çevrimdışısınız - internet bağlantınızı kontrol edin';
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }
}
