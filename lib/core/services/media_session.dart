library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Canal com os controles de mídia do sistema (notificação, tela de bloqueio,
/// PiP). Quem decide o que mostrar é o `MediaNotification`.
///
/// Android: MediaSessionCompat + NotificationCompat.MediaStyle.
/// Web/iOS: falha silenciosa (sem equivalente neste canal).
abstract final class MediaSession {
  static const _ch = MethodChannel('app.louvorja/media');
  static bool _active = false;

  /// Callbacks vindos da notificação/PiP/lock screen.
  static void Function(bool play)? onPlayPause;
  static void Function()? onPrev;
  static void Function()? onNext;
  static void Function()? onStop;
  static void Function(Duration position)? onSeek;

  /// Notificação pausada dispensada com o dedo.
  static void Function()? onDismiss;

  static Future<void> init() async {
    _ch.setMethodCallHandler(_handle);
    try {
      await _ch.invokeMethod<void>('init');
      _active = true;
    } catch (_) {
      _active = false;
    }
  }

  static Future<void> _send(String method, [Map<String, Object?>? args]) async {
    if (!_active) return;
    try {
      await _ch.invokeMethod<void>(method, args);
    } catch (_) {}
  }

  static Future<void> setMetadata({
    required String title,
    required String album,
    String? artUrl,
    int durationMs = 0,
    Map<String, String> labels = const {},
  }) => _send('setMetadata', {
    'title': title,
    'album': album,
    'artUrl': artUrl,
    'durationMs': durationMs,
    'labels': labels,
  });

  static Future<void> setPlaybackState({
    required bool isPlaying,
    int positionMs = 0,
    bool canPrevious = true,
    bool canNext = true,
    bool canStop = true,
    bool canSeek = true,
    bool remote = false,
  }) => _send('setPlaybackState', {
    'isPlaying': isPlaying,
    'positionMs': positionMs,
    'canPrevious': canPrevious,
    'canNext': canNext,
    'canStop': canStop,
    'canSeek': canSeek,
    'remote': remote,
  });

  /// Serviço que mantém o app vivo em segundo plano: sem ele, alguns
  /// aparelhos congelam o processo e nenhum botão responde.
  static Future<void> startService() => _send('startMediaService');
  static Future<void> stopService() => _send('stopMediaService');

  static Future<void> hide() => _send('hide');

  static Future<void> release() async {
    try {
      await _ch.invokeMethod<void>('release');
    } catch (_) {}
    _ch.setMethodCallHandler(null);
    _active = false;
  }

  static Future<dynamic> _handle(MethodCall call) async {
    debugPrint('MediaSession: ${call.method} ${call.arguments ?? ''}');
    switch (call.method) {
      case 'onPlayPause':
        onPlayPause?.call(call.arguments as bool? ?? true);
      case 'onPrev':
        onPrev?.call();
      case 'onNext':
        onNext?.call();
      case 'onStop':
        onStop?.call();
      case 'onSeek':
        onSeek?.call(
          Duration(milliseconds: (call.arguments as num? ?? 0).toInt()),
        );
      case 'onDismiss':
        onDismiss?.call();
    }
  }
}
