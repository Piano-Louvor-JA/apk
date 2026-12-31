import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';

import 'media_session.dart';

/// O que uma fonte está tocando, como aparece na notificação do celular.
@immutable
class MediaInfo {
  const MediaInfo({
    required this.title,
    required this.origin,
    required this.playing,
    this.artUrl,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.canPrevious = false,
    this.canNext = false,
    this.canStop = true,
    this.canSeek = false,
    this.remote = false,
  });

  final String title;

  /// De onde vem o som (álbum, Fundos, Controle Remoto…).
  final String origin;
  final bool playing;
  final String? artUrl;
  final Duration position;
  final Duration duration;
  final bool canPrevious;
  final bool canNext;
  final bool canStop;
  final bool canSeek;

  /// Toca em outro aparelho: a conexão precisa ficar viva com a tela apagada.
  final bool remote;
}

/// Algo que toca, neste aparelho ou no computador controlado.
abstract class MediaSource {
  /// Mídia aberta agora; null = nada a mostrar.
  MediaInfo? get info;

  /// Avisa [onChange] a cada mudança (inclusive de posição).
  void attach(VoidCallback onChange);
  void detach();

  void play();
  void pause();
  void stop() {}
  void previous() {}
  void next() {}
  void seek(Duration position) {}
}

/// Notificação única de mídia: escolhe a fonte que aparece e encaminha os
/// botões para ela.
///
/// Aparece a que começou a tocar por último; se ela pausar ou fechar, outra
/// que ainda toca assume. Uma mídia só entra depois de ter tocado.
class MediaNotification {
  MediaNotification({DateTime Function()? now}) : _now = now ?? DateTime.now;

  static final instance = MediaNotification();

  /// O sistema avança o progresso sozinho: só corrige acima desta diferença.
  static const _maxDrift = Duration(milliseconds: 1500);

  final DateTime Function() _now;
  List<MediaSource> _sources = const [];
  final _played = <MediaSource>{};
  final _playing = <MediaSource>{};
  MediaSource? _current;

  bool _shown = false;
  Object? _sentMetadata;
  Object? _sentState;
  Duration _sentPosition = Duration.zero;
  DateTime? _sentAt;

  bool get isRunning => _sources.isNotEmpty;

  @visibleForTesting
  MediaSource? get current => _current;

  /// Idempotente — chamar uma vez no início do app.
  void start(List<MediaSource> sources) {
    if (isRunning) return;
    _sources = [...sources];
    MediaSession.onPlayPause = (play) =>
        play ? _current?.play() : _current?.pause();
    MediaSession.onPrev = () => _current?.previous();
    MediaSession.onNext = () => _current?.next();
    MediaSession.onStop = () => _current?.stop();
    MediaSession.onSeek = (position) => _current?.seek(position);
    MediaSession.onDismiss = _dismiss;
    MediaSession.init().then((_) => refresh());
    for (final source in _sources) {
      source.attach(refresh);
    }
  }

  void stop() {
    for (final source in _sources) {
      source.detach();
    }
    _sources = const [];
    _played.clear();
    _playing.clear();
    _current = null;
    _hide();
    MediaSession.onPlayPause = null;
    MediaSession.onPrev = null;
    MediaSession.onNext = null;
    MediaSession.onStop = null;
    MediaSession.onSeek = null;
    MediaSession.onDismiss = null;
  }

  void refresh() {
    if (!isRunning) return;
    MediaSource? started;
    final infos = <MediaSource, MediaInfo>{};
    for (final source in _sources) {
      final info = source.info;
      if (info == null) {
        _played.remove(source);
        _playing.remove(source);
        continue;
      }
      infos[source] = info;
      if (!info.playing) {
        _playing.remove(source);
      } else if (_playing.add(source)) {
        _played.add(source);
        started = source;
      }
    }

    if (started != null) {
      _current = started;
    } else if (!_playing.contains(_current)) {
      _current =
          _playing.firstOrNull ??
          (_played.contains(_current) ? _current : _played.firstOrNull);
    }

    final info = infos[_current];
    if (info == null) {
      _hide();
    } else {
      _publish(info);
    }
  }

  void _publish(MediaInfo info) {
    final metadata = (_current, info.title, info.origin, info.artUrl, info.duration);
    if (metadata != _sentMetadata) {
      _sentMetadata = metadata;
      _sentState = null;
      MediaSession.setMetadata(
        title: info.title,
        album: info.origin,
        artUrl: info.artUrl,
        durationMs: info.duration.inMilliseconds,
        labels: {
          'previous': 'remote.previous'.tr(),
          'play': 'remote.play'.tr(),
          'pause': 'remote.pause'.tr(),
          'next': 'remote.next'.tr(),
          'stop': 'remote.stop'.tr(),
        },
      );
    }

    final state = (
      info.playing,
      info.canPrevious,
      info.canNext,
      info.canStop,
      info.canSeek,
      info.remote,
    );
    if (state != _sentState || _drift(info) > _maxDrift) {
      _sentState = state;
      _sentPosition = info.position;
      _sentAt = _now();
      MediaSession.setPlaybackState(
        isPlaying: info.playing,
        positionMs: info.position.inMilliseconds,
        canPrevious: info.canPrevious,
        canNext: info.canNext,
        canStop: info.canStop,
        canSeek: info.canSeek,
        remote: info.remote,
      );
    }

    if (!_shown) {
      _shown = true;
      MediaSession.startService();
    }
  }

  Duration _drift(MediaInfo info) {
    final at = _sentAt;
    if (at == null) return Duration.zero;
    final expected = info.playing
        ? _sentPosition + _now().difference(at)
        : _sentPosition;
    return (info.position - expected).abs();
  }

  void _hide() {
    _sentMetadata = null;
    _sentState = null;
    if (!_shown) return;
    _shown = false;
    MediaSession.stopService();
    MediaSession.hide();
  }

  /// Notificação pausada dispensada: some sem fechar a mídia e volta quando
  /// ela tocar de novo.
  void _dismiss() {
    final source = _current;
    if (source == null || _playing.contains(source)) return;
    _played.remove(source);
    _current = null;
    refresh();
  }
}
