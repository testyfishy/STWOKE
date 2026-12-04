import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart'
    show MissingPluginException, PlatformException;
import 'package:flutter_tts/flutter_tts.dart';

/// Default locale fallback chain for Spanish bedside NIHSS prompts.
const List<String> kSpanishTtsLocaleCandidates = [
  'es-US',
  'es-MX',
  'es-ES',
  'es',
];

/// Offline on-device bedside text-to-speech service for multilingual NIHSS prompts.
///
/// Strictly local OS speech synthesis (no network calls, no PHI).
abstract class BedsideTtsService {
  Future<void> speak(
    String text, {
    required List<String> localeCandidates,
  });

  /// Backwards-compatible Spanish convenience method.
  Future<void> speakSpanish(String text);

  Future<void> stop();
  Future<void> dispose();
}

/// Real on-device TTS implementation backed by [FlutterTts].
class FlutterBedsideTtsService implements BedsideTtsService {
  FlutterBedsideTtsService({FlutterTts? tts}) : _tts = tts ?? FlutterTts();

  static const double _bedsideSpeechRate = 0.46;
  static const double _bedsideVolume = 1.0;

  final FlutterTts _tts;
  bool _audioConfigured = false;
  bool _languagesLoaded = false;
  bool _disposed = false;
  String? _activeLocale;
  final Map<String, String> _deviceLanguagesByNormalized = <String, String>{};
  final Map<String, String> _resolvedLocaleCache = <String, String>{};

  Future<void> _ensureAudioConfigured() async {
    if (_audioConfigured || _disposed) return;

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

      await _tts.setSpeechRate(_bedsideSpeechRate);
      await _tts.setVolume(_bedsideVolume);
      await _tts.setPitch(1.0);
    });

    _audioConfigured = true;
  }

  Future<void> _loadDeviceLanguagesOnce() async {
    if (_languagesLoaded || _disposed) return;
    _languagesLoaded = true;

    try {
      final raw = await _tts.getLanguages;
      if (raw is Iterable) {
        for (final entry in raw) {
          final tag = entry?.toString().trim();
          if (tag == null || tag.isEmpty) continue;
          _deviceLanguagesByNormalized[_normalizeLocaleTag(tag)] = tag;
        }
      }
    } on MissingPluginException {
      // Unsupported platform or test environment without native plugin bindings.
    } on UnsupportedError {
      // Unsupported platform call.
    } on PlatformException {
      // Native TTS engine temporarily unavailable.
    }
  }

  static String _normalizeLocaleTag(String tag) =>
      tag.trim().replaceAll('_', '-').toLowerCase();

  Future<String> _resolveLocale(List<String> localeCandidates) async {
    final cacheKey = localeCandidates.join('|');
    final cached = _resolvedLocaleCache[cacheKey];
    if (cached != null) return cached;

    await _loadDeviceLanguagesOnce();

    String? matched;
    for (final candidate in localeCandidates) {
      final normalized = _normalizeLocaleTag(candidate);
      final exactDeviceTag = _deviceLanguagesByNormalized[normalized];
      if (exactDeviceTag != null) {
        matched = exactDeviceTag;
        break;
      }

      // If candidate is a base language (e.g. 'hi', 'pl', 'ar'), match any installed regional variant.
      if (!normalized.contains('-')) {
        final prefix = '$normalized-';
        for (final entry in _deviceLanguagesByNormalized.entries) {
          if (entry.key.startsWith(prefix)) {
            matched = entry.value;
            break;
          }
        }
        if (matched != null) break;
      }

      if (await _isLocaleAvailable(candidate)) {
        matched = candidate;
        break;
      }
    }

    final resolved = matched ?? localeCandidates.first;
    _resolvedLocaleCache[cacheKey] = resolved;
    return resolved;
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
  Future<void> speak(
    String text, {
    required List<String> localeCandidates,
  }) async {
    if (_disposed) return;
    final trimmed = text.trim();
    if (trimmed.isEmpty || localeCandidates.isEmpty) return;

    await _ensureAudioConfigured();
    final selectedLocale = await _resolveLocale(localeCandidates);
    if (_activeLocale != selectedLocale) {
      await _runSafely(() => _tts.setLanguage(selectedLocale));
      _activeLocale = selectedLocale;
    }
    await _runSafely(() => _tts.stop());
    await _runSafely(() => _tts.speak(trimmed));
  }

  @override
  Future<void> speakSpanish(String text) =>
      speak(text, localeCandidates: kSpanishTtsLocaleCandidates);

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

/// No-op TTS service for unit/widget tests that records all spoken phrases and locales.
class NoopBedsideTtsService implements BedsideTtsService {
  final List<String> spokenPhrases = <String>[];
  final List<({String text, List<String> locales})> spokenCalls =
      <({String text, List<String> locales})>[];
  int stopCount = 0;
  bool isDisposed = false;

  @override
  Future<void> speak(
    String text, {
    required List<String> localeCandidates,
  }) async {
    spokenPhrases.add(text);
    spokenCalls.add(
      (text: text, locales: List<String>.unmodifiable(localeCandidates)),
    );
  }

  @override
  Future<void> speakSpanish(String text) =>
      speak(text, localeCandidates: kSpanishTtsLocaleCandidates);

  @override
  Future<void> stop() async {
    stopCount += 1;
  }

  @override
  Future<void> dispose() async {
    isDisposed = true;
  }
}
