import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

/// Platform bridge for 1-tap `CODE STROKE` home/lock-screen widgets and
/// `stwoke://new-code-stroke` deep links across Android and iOS.
///
/// Uses a zero-dependency native [MethodChannel] (`com.stwoke.stwoke/quick_launch`)
/// so Android AppWidgetProvider and iOS WidgetKit/SceneDelegate can stamp the
/// exact millisecond the clinician tapped the widget and hand it straight to
/// Flutter without adding any third-party packages.
class QuickLaunchService {
  QuickLaunchService({
    MethodChannel? channel,
    DateTime Function()? clock,
  })  : _channel = channel ?? const MethodChannel(channelName),
        _clock = clock ?? DateTime.now;

  static const String channelName = 'com.stwoke.stwoke/quick_launch';
  static const String getInitialTriggerMethod = 'getInitialCodeStrokeTrigger';
  static const String onTriggerMethod = 'onCodeStrokeTrigger';

  static const String deepLinkScheme = 'stwoke';
  static const String deepLinkHost = 'new-code-stroke';
  static const String deepLinkUri = '$deepLinkScheme://$deepLinkHost';

  final MethodChannel _channel;
  final DateTime Function() _clock;
  final StreamController<DateTime> _triggerController =
      StreamController<DateTime>.broadcast();

  bool _listening = false;
  bool _disposed = false;

  /// Emits the exact tap timestamp whenever native delivers a warm-launch
  /// `onCodeStrokeTrigger` call.
  Stream<DateTime> get onTrigger => _triggerController.stream;

  /// Registers the MethodChannel handler for warm-launch widget / deep-link
  /// triggers from Android (`onNewIntent`) and iOS (`openURLContexts` / `open url`).
  void startListening() {
    if (_listening || _disposed || kIsWeb) return;
    _listening = true;
    _channel.setMethodCallHandler(_handleNativeCall);
  }

  /// Queries native once on cold start for a pending `CODE STROKE` trigger
  /// timestamp (in epoch milliseconds). Returns `null` for normal launches.
  Future<DateTime?> getInitialTrigger() async {
    if (_disposed || kIsWeb) return null;
    try {
      final raw = await _channel.invokeMethod<dynamic>(getInitialTriggerMethod);
      return parseTriggerTimestamp(raw, fallbackToNow: false);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Parses an epoch-millisecond payload (int, num, Map, or ISO string) into a
  /// local [DateTime]. When [fallbackToNow] is true, an omitted or non-positive
  /// value falls back to the current clock time.
  DateTime? parseTriggerTimestamp(
    dynamic raw, {
    required bool fallbackToNow,
  }) {
    if (raw == null) {
      return fallbackToNow ? _clock() : null;
    }
    if (raw is int) {
      if (raw > 0) return DateTime.fromMillisecondsSinceEpoch(raw);
      return fallbackToNow ? _clock() : null;
    }
    if (raw is num) {
      final ms = raw.toInt();
      if (ms > 0) return DateTime.fromMillisecondsSinceEpoch(ms);
      return fallbackToNow ? _clock() : null;
    }
    if (raw is Map) {
      final nested = raw['pagedAtEpochMs'] ?? raw['epochMs'] ?? raw['timestamp'];
      if (nested != null) {
        return parseTriggerTimestamp(nested, fallbackToNow: fallbackToNow);
      }
      final triggered = raw['triggered'] == true;
      return (triggered || fallbackToNow) ? _clock() : null;
    }
    if (raw is String) {
      final asInt = int.tryParse(raw.trim());
      if (asInt != null && asInt > 0) {
        return DateTime.fromMillisecondsSinceEpoch(asInt);
      }
      final asDate = DateTime.tryParse(raw.trim());
      if (asDate != null) return asDate;
    }
    return fallbackToNow ? _clock() : null;
  }

  Future<dynamic> _handleNativeCall(MethodCall call) async {
    if (_disposed) return null;
    if (call.method == onTriggerMethod) {
      final stamped = parseTriggerTimestamp(
        call.arguments,
        fallbackToNow: true,
      );
      if (stamped != null && !_triggerController.isClosed) {
        _triggerController.add(stamped);
      }
      return true;
    }
    return null;
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    if (_listening && !kIsWeb) {
      _channel.setMethodCallHandler(null);
      _listening = false;
    }
    _triggerController.close();
  }
}
