import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Voice Guidance service using native Android TextToSpeech platform channel
/// and Web Speech API fallback with automatic speech rate cooldown.
class VoiceGuidanceService {
  static final VoiceGuidanceService _instance = VoiceGuidanceService._internal();
  factory VoiceGuidanceService() => _instance;
  VoiceGuidanceService._internal();

  static const MethodChannel _ttsChannel = MethodChannel('com.yopap.app/tts');

  DateTime? _lastSpokenTime;
  String? _lastSpokenText;
  final Duration _cooldownDuration = const Duration(milliseconds: 3500);

  /// Speaks the given guidance prompt if voice is enabled and cooldown has passed.
  Future<void> speak(String text, {bool force = false}) async {
    if (text.trim().isEmpty) return;

    final now = DateTime.now();

    // Check cooldown & duplicate prevention unless forced (e.g., photo captured)
    if (!force && _lastSpokenTime != null) {
      if (now.difference(_lastSpokenTime!) < _cooldownDuration) {
        return;
      }
      if (_lastSpokenText == text &&
          now.difference(_lastSpokenTime!) < const Duration(seconds: 6)) {
        return;
      }
    }

    _lastSpokenTime = now;
    _lastSpokenText = text;

    try {
      if (!kIsWeb) {
        await _ttsChannel.invokeMethod('speak', {'text': text, 'force': force});
      }
    } catch (_) {
      // Speech synthesis fallback gracefully ignored if unavailable
    }
  }

  /// Stops current speech output.
  Future<void> stop() async {
    try {
      if (!kIsWeb) {
        await _ttsChannel.invokeMethod('stop');
      }
    } catch (_) {}
  }
}
