import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart'
    show MissingPluginException, PlatformException;
import 'package:flutter_tts/flutter_tts.dart';

/// Offline on-device bedside text-to-speech service for Spanish NIHSS prompts.
///
/// Strictly local OS speech synthesis (no network calls, no PHI).
abstract class BedsideTtsService {
  Future<void> speakSpanish(String text);
  Future<void> stop();
  Future<void> dispose();
}

/// Real on-device TTS implementation backed by [FlutterTts].
class FlutterBedsideTtsService implements BedsideTtsService {
  FlutterBedsideTtsService({FlutterTts? tts}) : _tts = tts ?? FlutterTts();

  static const List<String> _spanishLocaleFallbackOrder = [
    'es-US',
    'es-MX',
    'es-ES',
  ];

  static const double _bedsideSpeechRate = 0.46;
  static const double _bedsideVolume = 1.0;

  final FlutterTts _tts;
  bool _configured = false;
  bool _disposed = false;

  Future<void> _ensureConfigured() async {
    if (_configured || _disposed) return;

    await _runSafely(() async {
      // On iOS, configure AVAudioSession playback so prompts speak aloud
      // even when the hardware silent/ringer switch is muted during call.
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        await _runSafely(() => _tts.setSharedInstance(true));
        await _runSafely(
          () => _tts.setIosAudioCategory(
            IosTextToSpeechAudioCategory.playback,
            [
              IosTextToSpeechAudioCategoryOptions.mixWithOthers,
              IosTextToSpeechAudioCategoryOptions.duckOthers,
            ],
            IosTextToSpeechAudioMode.voicePrompt,
          ),
        );
      }

      var selectedLocale = _spanishLocaleFallbackOrder.first;
      for (final locale in _spanishLocaleFallbackOrder) {
        final available = await _isLocaleAvailable(locale);
        if (available) {
          selectedLocale = locale;
          break;
        }
      }

      await _tts.setLanguage(selectedLocale);
      await _tts.setSpeechRate(_bedsideSpeechRate);
      await _tts.setVolume(_bedsideVolume);
      await _tts.setPitch(1.0);
    });

    _configured = true;
  }

  Future<bool> _isLocaleAvailable(String locale) async {
    try {
      final result = await _tts.isLanguageAvailable(locale);
      return result == true || result == 1;
    } on MissingPluginException {
      return false;
    } on UnsupportedError {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> _runSafely(Future<dynamic> Function() action) async {
    try {
      await action();
    } on MissingPluginException {
      // Unsupported platform or test environment without native plugin bindings.
    } on UnsupportedError {
      // Unsupported platform call.
    } on PlatformException {
      // Native TTS engine temporarily unavailable or missing locale pack.
    }
  }

  @override
  Future<void> speakSpanish(String text) async {
    if (_disposed) return;
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    await _ensureConfigured();
    await _runSafely(() => _tts.stop());
    await _runSafely(() => _tts.speak(trimmed));
  }

  @override
  Future<void> stop() async {
    if (_disposed) return;
    await _runSafely(() => _tts.stop());
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _runSafely(() => _tts.stop());
  }
}

/// No-op TTS service for unit/widget tests that records all spoken phrases.
class NoopBedsideTtsService implements BedsideTtsService {
  final List<String> spokenPhrases = <String>[];
  int stopCount = 0;
  bool isDisposed = false;

  @override
  Future<void> speakSpanish(String text) async {
    spokenPhrases.add(text);
  }

  @override
  Future<void> stop() async {
    stopCount += 1;
  }

  @override
  Future<void> dispose() async {
    isDisposed = true;
  }
}
