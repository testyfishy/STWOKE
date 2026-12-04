import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../legal/legal_documents.dart';

/// Color-vision accessibility palette modes paired with distinct icons and borders.
enum ColorBlindMode {
  standard(
    storageKey: 'standard',
    label: 'Standard',
    shortLabel: 'Standard',
    description: 'Clinical teal, green, amber, and red accents.',
  ),
  protanopiaDeuteranopia(
    storageKey: 'protanopia_deuteranopia',
    label: 'Red-Green (Protan / Deutan)',
    shortLabel: 'Red-Green',
    description: 'Okabe-Ito blue, vermilion-orange, gold, and magenta.',
  ),
  tritanopia(
    storageKey: 'tritanopia',
    label: 'Blue-Yellow (Tritan)',
    shortLabel: 'Blue-Yellow',
    description: 'Crimson, cyan-teal, rose-magenta, and coral distinctions.',
  );

  const ColorBlindMode({
    required this.storageKey,
    required this.label,
    required this.shortLabel,
    required this.description,
  });

  final String storageKey;
  final String label;
  final String shortLabel;
  final String description;

  static ColorBlindMode fromStorageKey(String? key) {
    for (final mode in values) {
      if (mode.storageKey == key) return mode;
    }
    return ColorBlindMode.standard;
  }
}

/// Customizable swipe gesture actions on Home Active Case cards.
enum SwipeCaseAction {
  pin(
    storageKey: 'pin',
    label: 'Pin / Unpin to Top',
    shortLabel: 'Pin',
  ),
  archive(
    storageKey: 'archive',
    label: 'Archive & Scrub Times',
    shortLabel: 'Archive',
  ),
  scrubTimestamps(
    storageKey: 'scrubTimestamps',
    label: 'Scrub Clock Times (Zero-PHI)',
    shortLabel: 'Scrub Times',
  ),
  delete(
    storageKey: 'delete',
    label: 'Delete Case',
    shortLabel: 'Delete',
  ),
  none(
    storageKey: 'none',
    label: 'Disabled (None)',
    shortLabel: 'None',
  );

  const SwipeCaseAction({
    required this.storageKey,
    required this.label,
    required this.shortLabel,
  });

  final String storageKey;
  final String label;
  final String shortLabel;

  static SwipeCaseAction fromStorageKey(
    String? key, {
    SwipeCaseAction fallback = SwipeCaseAction.none,
  }) {
    for (final action in values) {
      if (action.storageKey == key) return action;
    }
    return fallback;
  }
}

class PrivacySettings {
  const PrivacySettings({
    this.hcpAttested = false,
    this.acceptedTosVersion,
    this.autoScrubHours = 24,
    this.autoPurgeDays = 0,
    this.use24HourClock = true,
    this.themeMode = ThemeMode.dark,
    this.highContrastMode = false,
    this.colorBlindMode = ColorBlindMode.standard,
    this.textScaleFactor = 1.0,
    this.enablePediatricSection = true,
    this.customSceneImagePath,
    this.customNamingImagePath,
    this.swipeRightAction = SwipeCaseAction.pin,
    this.swipeLeftAction = SwipeCaseAction.archive,
  });

  /// Supported discrete text-scaling presets for bedside legibility.
  static const List<double> supportedTextScales = [0.9, 1.0, 1.15, 1.3];

  static double normalizeTextScale(double value) {
    double closest = 1.0;
    double minDiff = double.infinity;
    for (final preset in supportedTextScales) {
      final diff = (value - preset).abs();
      if (diff < minDiff) {
        minDiff = diff;
        closest = preset;
      }
    }
    return closest;
  }

  final bool hcpAttested;

  /// Accepted Terms of Service & Clinical Disclaimer version (e.g., `'1.0'`).
  final String? acceptedTosVersion;

  /// True only when the clinician has attested HCP status AND affirmatively
  /// accepted the current [kCurrentTosVersion].
  bool get hasAcceptedCurrentTos =>
      hcpAttested && acceptedTosVersion == kCurrentTosVersion;

  /// Hours after last update before exact clock timestamps are automatically
  /// converted to relative intervals + categorical windows. 0 = manual only.
  final int autoScrubHours;

  /// Days after last update before archived cases are automatically purged.
  /// 0 = never auto-delete.
  final int autoPurgeDays;

  final bool use24HourClock;
  final ThemeMode themeMode;

  /// Enables WCAG AAA high-contrast colors and crisp high-visibility borders.
  final bool highContrastMode;

  /// Adapts semantic clinical colors for color-vision deficiency.
  final ColorBlindMode colorBlindMode;

  /// Linear text scale factor applied app-wide (0.9, 1.0, 1.15, or 1.3).
  final double textScaleFactor;

  /// Allows adult-only clinicians to completely hide Pediatric Stroke entry points.
  final bool enablePediatricSection;

  /// Optional 100% local on-device file path for clinician-imported NIHSS Item 9 Scene plate.
  final String? customSceneImagePath;

  /// Optional 100% local on-device file path for clinician-imported NIHSS Item 9 Naming plate.
  final String? customNamingImagePath;

  /// Action triggered when deliberately swiping right on an Active Case card.
  final SwipeCaseAction swipeRightAction;

  /// Action triggered when deliberately swiping left on an Active Case card.
  final SwipeCaseAction swipeLeftAction;

  PrivacySettings copyWith({
    bool? hcpAttested,
    String? acceptedTosVersion,
    bool clearAcceptedTosVersion = false,
    int? autoScrubHours,
    int? autoPurgeDays,
    bool? use24HourClock,
    ThemeMode? themeMode,
    bool? highContrastMode,
    ColorBlindMode? colorBlindMode,
    double? textScaleFactor,
    bool? enablePediatricSection,
    String? customSceneImagePath,
    bool clearCustomSceneImagePath = false,
    String? customNamingImagePath,
    bool clearCustomNamingImagePath = false,
    SwipeCaseAction? swipeRightAction,
    SwipeCaseAction? swipeLeftAction,
  }) {
    return PrivacySettings(
      hcpAttested: hcpAttested ?? this.hcpAttested,
      acceptedTosVersion: clearAcceptedTosVersion
          ? null
          : (acceptedTosVersion ?? this.acceptedTosVersion),
      autoScrubHours: autoScrubHours ?? this.autoScrubHours,
      autoPurgeDays: autoPurgeDays ?? this.autoPurgeDays,
      use24HourClock: use24HourClock ?? this.use24HourClock,
      themeMode: themeMode ?? this.themeMode,
      highContrastMode: highContrastMode ?? this.highContrastMode,
      colorBlindMode: colorBlindMode ?? this.colorBlindMode,
      textScaleFactor: textScaleFactor != null
          ? normalizeTextScale(textScaleFactor)
          : this.textScaleFactor,
      enablePediatricSection:
          enablePediatricSection ?? this.enablePediatricSection,
      customSceneImagePath: clearCustomSceneImagePath
          ? null
          : (customSceneImagePath ?? this.customSceneImagePath),
      customNamingImagePath: clearCustomNamingImagePath
          ? null
          : (customNamingImagePath ?? this.customNamingImagePath),
      swipeRightAction: swipeRightAction ?? this.swipeRightAction,
      swipeLeftAction: swipeLeftAction ?? this.swipeLeftAction,
    );
  }
}

class PrivacySettingsStore {
  PrivacySettingsStore(this._prefs);

  final SharedPreferences _prefs;

  static const _kHcpAttested = 'stwoke_hcp_attested';
  static const _kAcceptedTosVersion = 'stwoke_accepted_tos_version';
  static const _kAutoScrubHours = 'stwoke_auto_scrub_hours';
  static const _kAutoPurgeDays = 'stwoke_auto_purge_days';
  static const _kUse24hClock = 'stwoke_use_24h_clock';
  static const _kThemeMode = 'stwoke_theme_mode';
  static const _kHighContrastMode = 'stwoke_high_contrast_mode';
  static const _kColorBlindMode = 'stwoke_color_blind_mode';
  static const _kTextScaleFactor = 'stwoke_text_scale_factor';
  static const _kEnablePediatricSection = 'stwoke_enable_pediatric_section';
  static const _kCustomSceneImagePath = 'stwoke_custom_scene_image_path';
  static const _kCustomNamingImagePath = 'stwoke_custom_naming_image_path';
  static const _kSwipeRightAction = 'stwoke_swipe_right_action';
  static const _kSwipeLeftAction = 'stwoke_swipe_left_action';

  static String? _nonEmptyOrNull(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  PrivacySettings load() {
    final themeStr = _prefs.getString(_kThemeMode) ?? 'dark';
    final theme = switch (themeStr) {
      'light' => ThemeMode.light,
      'system' => ThemeMode.system,
      _ => ThemeMode.dark,
    };
    final rawScale = _prefs.getDouble(_kTextScaleFactor) ?? 1.0;

    return PrivacySettings(
      hcpAttested: _prefs.getBool(_kHcpAttested) ?? false,
      acceptedTosVersion: _prefs.getString(_kAcceptedTosVersion),
      autoScrubHours: _prefs.getInt(_kAutoScrubHours) ?? 24,
      autoPurgeDays: _prefs.getInt(_kAutoPurgeDays) ?? 0,
      use24HourClock: _prefs.getBool(_kUse24hClock) ?? true,
      themeMode: theme,
      highContrastMode: _prefs.getBool(_kHighContrastMode) ?? false,
      colorBlindMode: ColorBlindMode.fromStorageKey(
        _prefs.getString(_kColorBlindMode),
      ),
      textScaleFactor: PrivacySettings.normalizeTextScale(rawScale),
      enablePediatricSection: _prefs.getBool(_kEnablePediatricSection) ?? true,
      customSceneImagePath: _nonEmptyOrNull(
        _prefs.getString(_kCustomSceneImagePath),
      ),
      customNamingImagePath: _nonEmptyOrNull(
        _prefs.getString(_kCustomNamingImagePath),
      ),
      swipeRightAction: SwipeCaseAction.fromStorageKey(
        _prefs.getString(_kSwipeRightAction),
        fallback: SwipeCaseAction.pin,
      ),
      swipeLeftAction: SwipeCaseAction.fromStorageKey(
        _prefs.getString(_kSwipeLeftAction),
        fallback: SwipeCaseAction.archive,
      ),
    );
  }

  Future<void> save(PrivacySettings settings) async {
    await _prefs.setBool(_kHcpAttested, settings.hcpAttested);
    if (settings.acceptedTosVersion != null) {
      await _prefs.setString(_kAcceptedTosVersion, settings.acceptedTosVersion!);
    } else {
      await _prefs.remove(_kAcceptedTosVersion);
    }
    await _prefs.setInt(_kAutoScrubHours, settings.autoScrubHours);
    await _prefs.setInt(_kAutoPurgeDays, settings.autoPurgeDays);
    await _prefs.setBool(_kUse24hClock, settings.use24HourClock);
    final themeStr = switch (settings.themeMode) {
      ThemeMode.light => 'light',
      ThemeMode.system => 'system',
      ThemeMode.dark => 'dark',
    };
    await _prefs.setString(_kThemeMode, themeStr);
    await _prefs.setBool(_kHighContrastMode, settings.highContrastMode);
    await _prefs.setString(_kColorBlindMode, settings.colorBlindMode.storageKey);
    await _prefs.setDouble(_kTextScaleFactor, settings.textScaleFactor);
    await _prefs.setBool(
      _kEnablePediatricSection,
      settings.enablePediatricSection,
    );
    final scenePath = _nonEmptyOrNull(settings.customSceneImagePath);
    if (scenePath != null) {
      await _prefs.setString(_kCustomSceneImagePath, scenePath);
    } else {
      await _prefs.remove(_kCustomSceneImagePath);
    }
    final namingPath = _nonEmptyOrNull(settings.customNamingImagePath);
    if (namingPath != null) {
      await _prefs.setString(_kCustomNamingImagePath, namingPath);
    } else {
      await _prefs.remove(_kCustomNamingImagePath);
    }
    await _prefs.setString(
      _kSwipeRightAction,
      settings.swipeRightAction.storageKey,
    );
    await _prefs.setString(
      _kSwipeLeftAction,
      settings.swipeLeftAction.storageKey,
    );
  }
}
