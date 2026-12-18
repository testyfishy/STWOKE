import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart'
    show MissingPluginException, PlatformException;
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

/// Slot identifiers for locally imported custom NIHSS Item 9 visual plates.
const String kCustomScenePlateSlot = 'scene';
const String kCustomNamingPlateSlot = 'naming';

/// Local on-device custom NIHSS visual plate storage & external URL launcher.
///
/// All custom images remain strictly inside app-private local storage on this
/// device (zero cloud sync, zero PHI, zero Android storage/internet permissions).
abstract class LocalPlateService {
  /// Monotonic revision counter bumped whenever a plate is saved or deleted,
  /// enabling UI layers to bust image caches deterministically.
  int get cacheRevision;

  /// Opens the OS image picker, copies the selected image into app-private
  /// local storage under `custom_nihss_plates/<slotName>_<nonce>.<ext>`, and
  /// returns the saved local file path (or `null` if canceled/unavailable).
  Future<String?> pickAndSavePlateImage(String slotName);

  /// Asynchronously checks whether a saved local plate file exists on disk
  /// without blocking UI `build()` frames (returns `false` on Web or invalid paths).
  Future<bool> plateExists(String? path);

  /// Deletes a previously imported local plate image at [path] if it exists
  /// inside the app-private `custom_nihss_plates` directory.
  Future<void> deleteLocalPlate(String? path);

  /// Opens an external HTTPS [url] in the device's default browser/viewer.
  /// Returns `true` if the OS accepted the launch request, else `false`.
  Future<bool> openExternalUrl(String url);
}

/// Real on-device implementation backed by `file_picker`, `path_provider`, and
/// `url_launcher`.
class DeviceLocalPlateService implements LocalPlateService {
  DeviceLocalPlateService({
    Future<Directory> Function()? supportDirProvider,
    Future<PlatformFile?> Function()? filePickerOverride,
    DateTime Function()? clock,
  })  : _supportDirProvider =
            supportDirProvider ?? getApplicationSupportDirectory,
        _pickFile = filePickerOverride,
        _clock = clock ?? DateTime.now;

  static const String _platesSubdir = 'custom_nihss_plates';
  static const Set<String> _allowedExtensions = {
    'png',
    'jpg',
    'jpeg',
    'webp',
    'gif',
    'bmp',
    'heic',
  };

  final Future<Directory> Function() _supportDirProvider;
  final Future<PlatformFile?> Function()? _pickFile;
  final DateTime Function() _clock;
  int _cacheRevision = 0;

  @override
  int get cacheRevision => _cacheRevision;

  @override
  Future<String?> pickAndSavePlateImage(String slotName) async {
    if (kIsWeb) return null;

    PlatformFile? picked;
    try {
      picked = _pickFile != null
          ? await _pickFile()
          : await FilePicker.pickFile(type: FileType.image);
    } on MissingPluginException {
      return null;
    } on UnsupportedError {
      return null;
    } on PlatformException {
      return null;
    }

    if (picked == null) return null;

    final bytes = await _readPickedBytes(picked);
    if (bytes == null || bytes.isEmpty) return null;

    try {
      final supportDir = await _supportDirProvider();
      final platesDir = Directory(p.join(supportDir.path, _platesSubdir));
      if (!await platesDir.exists()) {
        await platesDir.create(recursive: true);
      }

      final safeSlot = _sanitizeSlotName(slotName);
      final ext = _resolveExtension(picked);
      _cacheRevision += 1;
      final nonce = _clock().millisecondsSinceEpoch;
      final destPath = p.join(
        platesDir.path,
        '${safeSlot}_${nonce}_$_cacheRevision.$ext',
      );

      final destFile = File(destPath);
      await destFile.writeAsBytes(bytes, flush: true);

      // Clean up previous files for the same slot (both legacy `<slot>.<ext>`
      // and prior `<slot>_<nonce>.<ext>` revisions) AFTER writing the new file.
      await for (final entity in platesDir.list()) {
        if (entity is File && entity.path != destFile.path) {
          final base = p.basenameWithoutExtension(entity.path);
          if (base == safeSlot || base.startsWith('${safeSlot}_')) {
            await _evictImageCache(entity);
            try {
              await entity.delete();
            } on FileSystemException {
              // Ignore cleanup failures for stale slot files.
            }
          }
        }
      }

      // Evict any cached FileImage at this path so UI refreshes immediately.
      await _evictImageCache(destFile);
      return destFile.path;
    } on MissingPluginException {
      return null;
    } on UnsupportedError {
      return null;
    } on PlatformException {
      return null;
    } on FileSystemException {
      return null;
    }
  }

  @override
  Future<bool> plateExists(String? path) async {
    if (kIsWeb) return false;
    final trimmed = path?.trim();
    if (trimmed == null || trimmed.isEmpty) return false;
    try {
      return await File(trimmed).exists();
    } on FileSystemException {
      return false;
    } on UnsupportedError {
      return false;
    }
  }

  Future<List<int>?> _readPickedBytes(PlatformFile picked) async {
    try {
      return await picked.readAsBytes();
    } catch (_) {
      final sourcePath = picked.path;
      if (sourcePath == null || sourcePath.isEmpty) return null;
      try {
        final file = File(sourcePath);
        if (await file.exists()) {
          return await file.readAsBytes();
        }
      } on FileSystemException {
        return null;
      }
      return null;
    }
  }

  String _sanitizeSlotName(String raw) {
    final cleaned = raw.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '');
    return cleaned.isEmpty ? 'plate' : cleaned;
  }

  String _resolveExtension(PlatformFile picked) {
    final rawExt = (picked.extension ?? '').trim().toLowerCase();
    if (_allowedExtensions.contains(rawExt)) {
      return rawExt;
    }
    return 'png';
  }

  Future<void> _evictImageCache(File file) async {
    try {
      await FileImage(file).evict();
    } catch (_) {
      // Ignore if PaintingBinding is not initialized in pure unit tests.
    }
  }

  @override
  Future<void> deleteLocalPlate(String? path) async {
    if (kIsWeb) return;
    final trimmed = path?.trim();
    if (trimmed == null || trimmed.isEmpty) return;

    try {
      final supportDir = await _supportDirProvider();
      final platesDirPath = p.normalize(p.join(supportDir.path, _platesSubdir));
      final candidatePath = p.normalize(trimmed);
      if (!p.isWithin(platesDirPath, candidatePath)) {
        // Refuse to delete arbitrary files outside custom_nihss_plates/.
        return;
      }

      final file = File(candidatePath);
      await _evictImageCache(file);
      if (await file.exists()) {
        await file.delete();
        _cacheRevision += 1;
      }
    } on MissingPluginException {
      // Ignore if path_provider is unavailable.
    } on UnsupportedError {
      // Ignore on unsupported platforms.
    } on PlatformException {
      // Ignore transient platform errors.
    } on FileSystemException {
      // Ignore deletion errors if already removed or inaccessible.
    }
  }

  @override
  Future<bool> openExternalUrl(String url) async {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
      return false;
    }
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on MissingPluginException {
      return false;
    } on UnsupportedError {
      return false;
    } on PlatformException {
      return false;
    }
  }
}

/// Deterministic mockable implementation for unit and widget tests.
class FakeLocalPlateService implements LocalPlateService {
  FakeLocalPlateService({
    this.nextPickedPath,
    Map<String, String?>? nextPickedPathsBySlot,
    this.launchResult = true,
    Set<String>? existingPaths,
  })  : nextPickedPathsBySlot = nextPickedPathsBySlot ?? <String, String?>{},
        existingPaths = existingPaths ?? <String>{};

  String? nextPickedPath;
  final Map<String, String?> nextPickedPathsBySlot;
  bool launchResult;
  final Set<String> existingPaths;

  final List<String> pickedSlots = <String>[];
  final List<String?> deletedPaths = <String?>[];
  final List<String> openedUrls = <String>[];

  int _cacheRevision = 0;

  @override
  int get cacheRevision => _cacheRevision;

  @override
  Future<String?> pickAndSavePlateImage(String slotName) async {
    pickedSlots.add(slotName);
    final result = nextPickedPathsBySlot.containsKey(slotName)
        ? nextPickedPathsBySlot[slotName]
        : nextPickedPath;
    if (result != null) {
      _cacheRevision += 1;
      existingPaths.add(result);
    }
    return result;
  }

  @override
  Future<bool> plateExists(String? path) async {
    final trimmed = path?.trim();
    if (trimmed == null || trimmed.isEmpty) return false;
    if (existingPaths.contains(trimmed)) return true;
    if (kIsWeb) return false;
    try {
      return await File(trimmed).exists();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> deleteLocalPlate(String? path) async {
    deletedPaths.add(path);
    if (path != null) {
      existingPaths.remove(path);
      _cacheRevision += 1;
    }
  }

  @override
  Future<bool> openExternalUrl(String url) async {
    openedUrls.add(url);
    return launchResult;
  }
}
