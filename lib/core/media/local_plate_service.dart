import 'dart:io';

import 'package:file_picker/file_picker.dart';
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
  /// Opens the OS image picker, copies the selected image into app-private
  /// local storage under `custom_nihss_plates/<slotName>.<ext>`, and returns
  /// the saved local file path (or `null` if canceled/unavailable).
  Future<String?> pickAndSavePlateImage(String slotName);

  /// Deletes a previously imported local plate image at [path] if it exists.
  Future<void> deleteLocalPlate(String? path);

  /// Opens an external HTTPS [url] in the device's default browser/viewer.
  /// Returns `true` if the OS accepted the launch request, else `false`.
  Future<bool> openExternalUrl(String url);
}

/// Real on-device implementation backed by `file_picker`, `path_provider`, and
/// `url_launcher`.
class DeviceLocalPlateService implements LocalPlateService {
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

  @override
  Future<String?> pickAndSavePlateImage(String slotName) async {
    PlatformFile? picked;
    try {
      picked = await FilePicker.pickFile(type: FileType.image);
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
      final supportDir = await getApplicationSupportDirectory();
      final platesDir = Directory(p.join(supportDir.path, _platesSubdir));
      if (!await platesDir.exists()) {
        await platesDir.create(recursive: true);
      }

      final safeSlot = _sanitizeSlotName(slotName);
      final ext = _resolveExtension(picked);
      final destPath = p.join(platesDir.path, '$safeSlot.$ext');

      // Remove any stale files for the same slot with a different extension.
      await for (final entity in platesDir.list()) {
        if (entity is File) {
          final base = p.basenameWithoutExtension(entity.path);
          if (base == safeSlot && entity.path != destPath) {
            try {
              await entity.delete();
            } on FileSystemException {
              // Ignore cleanup failures for stale slot files.
            }
          }
        }
      }

      final destFile = File(destPath);
      await destFile.writeAsBytes(bytes, flush: true);

      // Evict any cached FileImage at this path so UI refreshes immediately.
      await _evictImageCache(destFile);
      return destFile.path;
    } on MissingPluginException {
      return null;
    } on UnsupportedError {
      return null;
    } on FileSystemException {
      return null;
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
    final trimmed = path?.trim();
    if (trimmed == null || trimmed.isEmpty) return;

    final file = File(trimmed);
    await _evictImageCache(file);
    try {
      if (await file.exists()) {
        await file.delete();
      }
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
  }) : nextPickedPathsBySlot = nextPickedPathsBySlot ?? <String, String?>{};

  String? nextPickedPath;
  final Map<String, String?> nextPickedPathsBySlot;
  bool launchResult;

  final List<String> pickedSlots = <String>[];
  final List<String?> deletedPaths = <String?>[];
  final List<String> openedUrls = <String>[];

  @override
  Future<String?> pickAndSavePlateImage(String slotName) async {
    pickedSlots.add(slotName);
    if (nextPickedPathsBySlot.containsKey(slotName)) {
      return nextPickedPathsBySlot[slotName];
    }
    return nextPickedPath;
  }

  @override
  Future<void> deleteLocalPlate(String? path) async {
    deletedPaths.add(path);
  }

  @override
  Future<bool> openExternalUrl(String url) async {
    openedUrls.add(url);
    return launchResult;
  }
}
