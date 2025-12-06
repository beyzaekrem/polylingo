import 'package:flutter/material.dart';
import '../services/tts_service.dart';
import '../theme/app_theme.dart';

class SpeakButton extends StatefulWidget {
  final String text;
  final String languageCode;
  final double size;
  final Color? color;

  const SpeakButton({
    super.key,
    required this.text,
    required this.languageCode,
    this.size = 40,
    this.color,
  });

  @override
  State<SpeakButton> createState() => _SpeakButtonState();
}

class _SpeakButtonState extends State<SpeakButton> with SingleTickerProviderStateMixin {
  final TTSService _ttsService = TTSService();
  bool _isSpeaking = false;
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.9).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _speak() async {
    setState(() => _isSpeaking = true);
    _animationController.forward();

    await _ttsService.speak(widget.text, languageCode: widget.languageCode);

    await Future.delayed(const Duration(milliseconds: 500));
    
    if (mounted) {
      setState(() => _isSpeaking = false);
      _animationController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? AppTheme.primaryColor;

    return ScaleTransition(
      scale: _scaleAnimation,
      child: GestureDetector(
        onTap: _isSpeaking ? null : _speak,
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            color: _isSpeaking ? color : color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(widget.size / 3),
          ),
          child: Icon(
            _isSpeaking ? Icons.volume_up : Icons.volume_up_outlined,
            color: _isSpeaking ? Colors.white : color,
            size: widget.size * 0.5,
          ),
        ),
      ),
    );
  }
}

// Kompakt versiyon
class SpeakIconButton extends StatelessWidget {
  final String text;
  final String languageCode;
  final Color? color;

  const SpeakIconButton({
    super.key,
    required this.text,
    required this.languageCode,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final ttsService = TTSService();
    
    return IconButton(
      onPressed: () => ttsService.speak(text, languageCode: languageCode),
      icon: Icon(
        Icons.volume_up_outlined,
        color: color ?? AppTheme.primaryColor,
      ),
      tooltip: 'Dinle',
    );
  }
}
