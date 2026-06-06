import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/app_providers.dart';
import '../theme/app_theme.dart';

/// Floating voice button overlay — shown on AI Assistant tab.
/// TODO: Integrate speech_to_text plugin:
///   1. Add speech_to_text: ^6.x to pubspec.yaml
///   2. Replace _toggleListening with real SpeechToText().listen()
///   3. Pass transcript to chatProvider.sendMessage()
class VoiceButton extends ConsumerStatefulWidget {
  final void Function(String transcript) onTranscript;
  const VoiceButton({super.key, required this.onTranscript});

  @override
  ConsumerState<VoiceButton> createState() => _VoiceButtonState();
}

class _VoiceButtonState extends ConsumerState<VoiceButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _rippleCtrl;
  late Animation<double> _rippleAnim;

  @override
  void initState() {
    super.initState();
    _rippleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
    _rippleAnim = CurvedAnimation(parent: _rippleCtrl, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _rippleCtrl.dispose();
    super.dispose();
  }

  void _toggleListening() {
    final isListening = ref.read(isListeningProvider);
    HapticFeedback.mediumImpact();

    if (isListening) {
      // Stop listening
      ref.read(isListeningProvider.notifier).state = false;
      final transcript = ref.read(voiceTranscriptProvider);
      if (transcript.isNotEmpty) {
        widget.onTranscript(transcript);
        ref.read(voiceTranscriptProvider.notifier).state = '';
      }
    } else {
      // Start mock listening
      // TODO: Replace with real speech_to_text.listen()
      ref.read(isListeningProvider.notifier).state = true;
      _simulateSpeechRecognition();
    }
  }

  Future<void> _simulateSpeechRecognition() async {
    // Simulate voice input — cycles through example phrases
    final phrases = [
      'What expires this month?',
      'Show my insurance documents',
      'What documents are missing?',
      'Give me a vault summary',
    ];
    final idx = DateTime.now().second % phrases.length;

    // Simulate recognition delay
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;

    // Show transcript updating live (simulated)
    final phrase = phrases[idx];
    for (int i = 1; i <= phrase.length; i++) {
      if (!mounted) return;
      final isStillListening = ref.read(isListeningProvider);
      if (!isStillListening) return;
      ref.read(voiceTranscriptProvider.notifier).state =
          phrase.substring(0, i);
      await Future.delayed(const Duration(milliseconds: 40));
    }
    await Future.delayed(const Duration(milliseconds: 400));

    if (mounted && ref.read(isListeningProvider)) {
      ref.read(isListeningProvider.notifier).state = false;
      widget.onTranscript(phrase);
      ref.read(voiceTranscriptProvider.notifier).state = '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isListening = ref.watch(isListeningProvider);
    final transcript = ref.watch(voiceTranscriptProvider);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Live transcript bubble
        if (isListening && transcript.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(AppRadius.xl),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Text(
              transcript,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

        // Ripple + mic button
        GestureDetector(
          onTap: _toggleListening,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (isListening)
                AnimatedBuilder(
                  animation: _rippleAnim,
                  builder: (_, __) => Container(
                    width: 72 + _rippleAnim.value * 20,
                    height: 72 + _rippleAnim.value * 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.danger
                            .withValues(alpha: 0.4 * (1 - _rippleAnim.value)),
                        width: 2,
                      ),
                    ),
                  ),
                ),
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: isListening
                        ? [AppColors.danger, const Color(0xFF8B0000)]
                        : [AppColors.primary, AppColors.primaryDark],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (isListening ? AppColors.danger : AppColors.primary)
                          .withValues(alpha: 0.4),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Icon(
                  isListening ? Icons.stop_rounded : Icons.mic,
                  color: Colors.white,
                  size: 26,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          isListening ? 'Listening…' : 'Tap to speak',
          style: TextStyle(
            fontSize: 11,
            color: isListening ? AppColors.danger : AppColors.textTertiary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
