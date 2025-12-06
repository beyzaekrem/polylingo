import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/word.dart';
import '../providers/language_provider.dart';
import '../providers/word_provider.dart';
import '../theme/app_theme.dart';

class AddWordPage extends StatefulWidget {
  const AddWordPage({super.key});

  @override
  State<AddWordPage> createState() => _AddWordPageState();
}

class _AddWordPageState extends State<AddWordPage> {
  final _formKey = GlobalKey<FormState>();
  final _baseWordController = TextEditingController();
  final Map<String, TextEditingController> _translationControllers = {};
  String? _selectedCategory;

  @override
  void initState() {
    super.initState();
    // Her dil için controller oluştur
    final languages = context.read<LanguageProvider>().userLanguages;
    for (final lang in languages) {
      _translationControllers[lang.code] = TextEditingController();
    }
  }

  @override
  void dispose() {
    _baseWordController.dispose();
    for (final controller in _translationControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _saveWord() {
    if (!_formKey.currentState!.validate()) return;

    final translations = <String, String>{};
    for (final entry in _translationControllers.entries) {
      if (entry.value.text.isNotEmpty) {
        translations[entry.key] = entry.value.text.trim();
      }
    }

    if (translations.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('En az bir çeviri girmelisiniz'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    context.read<WordProvider>().createWord(
          baseWord: _baseWordController.text.trim(),
          translations: translations,
          category: _selectedCategory,
        );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Kelime başarıyla eklendi! ✨'),
        backgroundColor: AppTheme.successColor,
      ),
    );

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelime Ekle'),
        actions: [
          TextButton(
            onPressed: _saveWord,
            child: const Text(
              'Kaydet',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
      body: Consumer<LanguageProvider>(
        builder: (context, langProvider, _) {
          return Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Ana kelime (Türkçe)
                  Text(
                    'Türkçe Kelime',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _baseWordController,
                    decoration: InputDecoration(
                      hintText: 'Örn: Merhaba',
                      prefixIcon: const Padding(
                        padding: EdgeInsets.all(12),
                        child: Text('🇹🇷', style: TextStyle(fontSize: 20)),
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Türkçe kelime gerekli';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),

                  // Kategori seçimi
                  Text(
                    'Kategori (Opsiyonel)',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: WordCategory.all.map((category) {
                      final isSelected = _selectedCategory == category;
                      return FilterChip(
                        label: Text(category),
                        selected: isSelected,
                        onSelected: (selected) {
                          setState(() {
                            _selectedCategory = selected ? category : null;
                          });
                        },
                        selectedColor: AppTheme.primaryColor.withValues(alpha: 0.2),
                        checkmarkColor: AppTheme.primaryColor,
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),

                  // Çeviriler
                  Text(
                    'Çeviriler',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'En az bir dile çeviri ekleyin',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),

                  ...langProvider.userLanguages.map((language) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: TextFormField(
                        controller: _translationControllers[language.code],
                        decoration: InputDecoration(
                          labelText: language.name,
                          hintText: '${language.nativeName}\'da çevirisi',
                          prefixIcon: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(
                              language.flagEmoji,
                              style: const TextStyle(fontSize: 20),
                            ),
                          ),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: language.color.withValues(alpha: 0.3),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: language.color,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),

                  const SizedBox(height: 24),

                  // Kaydet butonu
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _saveWord,
                      icon: const Icon(Icons.add),
                      label: const Text('Kelimeyi Ekle'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
