import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:path/path.dart' as p;
import 'package:stwoke/core/media/local_plate_service.dart';
import 'package:stwoke/core/speech/bedside_tts_service.dart';

final class _FakePlatformFile extends PlatformFile {
  _FakePlatformFile({
    required this.name,
    required List<int> bytes,
  }) : _bytes = Uint8List.fromList(bytes);

  @override
  final String name;

  final Uint8List _bytes;

  @override
  Uri get uri => Uri.parse('memory:///$name');

  @override
  int? lengthSync() => _bytes.length;

  @override
  Future<int?> length() async => _bytes.length;

  @override
  Future<Uint8List> readAsBytes() async => _bytes;

  @override
  Stream<Uint8List> readAsByteStream() => Stream<Uint8List>.value(_bytes);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeFlutterTts extends FlutterTts {
  _FakeFlutterTts({
    this.languagesCompleter,
    this.throwOnGetLanguages = false,
  });

  final Completer<List<dynamic>>? languagesCompleter;
  bool throwOnGetLanguages;
  int getLanguagesCalls = 0;
  final List<String> setLanguages = <String>[];
  final List<String> spokenTexts = <String>[];
  VoidCallback? _completionCb;

  @override
  void setCompletionHandler(VoidCallback callback) {
    _completionCb = callback;
  }

  @override
  void setCancelHandler(VoidCallback callback) {}

  @override
  void setErrorHandler(ErrorHandler handler) {}

  @override
  Future<dynamic> setSpeechRate(double rate) async => 1;

  @override
  Future<dynamic> setVolume(double volume) async => 1;

  @override
  Future<dynamic> setPitch(double pitch) async => 1;

  @override
  Future<dynamic> get getLanguages async {
    getLanguagesCalls += 1;
    if (throwOnGetLanguages) {
      throw PlatformException(code: 'tts_busy');
    }
    if (languagesCompleter != null) {
      return languagesCompleter!.future;
    }
    return <String>['es-MX', 'en-US'];
  }

  @override
  Future<dynamic> isLanguageAvailable(String language) async => false;

  @override
  Future<dynamic> setLanguage(String language) async {
    setLanguages.add(language);
    return 1;
  }

  @override
  Future<dynamic> stop() async => 1;

  @override
  Future<dynamic> speak(String text, {bool focus = false}) async {
    spokenTexts.add(text);
    return 1;
  }

  void fireComplete() => _completionCb?.call();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('DeviceLocalPlateService hardening (P1-3)', () {
    test('catches PlatformException from supportDirProvider and returns null cleanly', () async {
      final service = DeviceLocalPlateService(
        supportDirProvider: () async => throw PlatformException(code: 'io_err'),
        filePickerOverride: () async => _FakePlatformFile(
          name: 'scene.png',
          bytes: [1, 2, 3, 4],
        ),
      );
      expect(await service.pickAndSavePlateImage('scene'), isNull);
    });

    test('produces unique cache-busting paths on replace, bumps revision, and restricts deleteLocalPlate to custom_nihss_plates', () async {
      final tempDir = await Directory.systemTemp.createTemp('stwoke_plate_test_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      var tick = 1700000000000;
      final service = DeviceLocalPlateService(
        supportDirProvider: () async => tempDir,
        clock: () => DateTime.fromMillisecondsSinceEpoch(tick += 1000),
        filePickerOverride: () async => _FakePlatformFile(
          name: 'plate.png',
          bytes: [0x89, 0x50, 0x4E, 0x47],
        ),
      );

      final path1 = await service.pickAndSavePlateImage('scene');
      expect(path1, isNotNull);
      expect(await service.plateExists(path1), isTrue);
      expect(service.cacheRevision, 1);

      final path2 = await service.pickAndSavePlateImage('scene');
      expect(path2, isNotNull);
      expect(path2, isNot(equals(path1)));
      expect(service.cacheRevision, 2);
      // Old file cleaned up, new file present
      expect(await service.plateExists(path1), isFalse);
      expect(await service.plateExists(path2), isTrue);

      // Path outside custom_nihss_plates MUST NOT be deleted
      final outsideFile = File(p.join(tempDir.path, 'do_not_delete.txt'));
      await outsideFile.writeAsString('keep');
      await service.deleteLocalPlate(outsideFile.path);
      expect(await outsideFile.exists(), isTrue);

      // File inside custom_nihss_plates IS deleted
      await service.deleteLocalPlate(path2);
      expect(await service.plateExists(path2), isFalse);
      expect(service.cacheRevision, 3);
    });
  });

  group('FlutterBedsideTtsService hardening (P1-4)', () {
    test('deduplicates concurrent cold-start getLanguages calls and emits onSpeechComplete', () async {
      final completer = Completer<List<dynamic>>();
      final fakeTts = _FakeFlutterTts(languagesCompleter: completer);
      final service = FlutterBedsideTtsService(tts: fakeTts);
      addTearDown(service.dispose);

      var completions = 0;
      final sub = service.onSpeechComplete.listen((_) => completions += 1);
      addTearDown(sub.cancel);

      final f1 = service.speak('Hola', localeCandidates: ['es-US', 'es-MX']);
      final f2 = service.speak('Adiós', localeCandidates: ['es-US', 'es-MX']);

      // Complete device languages load -> both concurrent callers share 1 load & resolve es-MX
      completer.complete(['es-MX', 'en-US']);
      await Future.wait([f1, f2]);

      expect(fakeTts.getLanguagesCalls, 1);
      expect(fakeTts.setLanguages, isNotEmpty);
      expect(fakeTts.setLanguages, everyElement('es-MX'));
      expect(fakeTts.spokenTexts, ['Hola', 'Adiós']);

      fakeTts.fireComplete();
      await Future<void>.delayed(Duration.zero);
      expect(completions, 1);
    });

    test('retries getLanguages after transient PlatformException instead of permanently caching fallback', () async {
      final fakeTts = _FakeFlutterTts(throwOnGetLanguages: true);
      final service = FlutterBedsideTtsService(tts: fakeTts);
      addTearDown(service.dispose);

      // First call hits transient error -> uses fallback es-US temporarily
      await service.speak('Primero', localeCandidates: ['es-US', 'es-MX']);
      expect(fakeTts.setLanguages.last, 'es-US');

      // Second call succeeds -> discovers es-MX on device!
      fakeTts.throwOnGetLanguages = false;
      await service.speak('Segundo', localeCandidates: ['es-US', 'es-MX']);
      expect(fakeTts.setLanguages.last, 'es-MX');
      expect(fakeTts.getLanguagesCalls, 2);
    });
  });
}
