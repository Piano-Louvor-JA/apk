// Hinos na notificação de mídia (SPEC media-service, apk#132).
//
// O player é a fonte da verdade: notificação, tela de bloqueio e PiP leem o
// mesmo estado. Os controles agem direto no singleton, sem depender da página
// viva — ela pode ter sido fechada com a música tocando.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:louvorja_piano_mobile/core/constants/api_config.dart';
import 'package:louvorja_piano_mobile/core/utils/media_image_url.dart';

import 'dlna/stage_session.dart';
import 'hymn_audio_player.dart';
import 'hymn_volume.dart';
import 'media_notification.dart';
import 'now_playing.dart';
import 'playlist_player.dart';

/// Controles da página do hino enquanto ela está aberta: anterior/próxima
/// trocam o slide e tocar/pausar respeita o modo da página.
class HymnPageControls {
  const HymnPageControls({
    required this.playPause,
    required this.previous,
    required this.next,
  });

  final void Function(bool play) playPause;
  final VoidCallback previous;
  final VoidCallback next;
}

class HymnMediaSource extends MediaSource {
  HymnMediaSource({HymnAudioPlayer? player})
    : _player = player ?? HymnAudioPlayer.instance;

  static const _skip = Duration(seconds: 15);

  /// Página do hino aberta (null = controles globais).
  static HymnPageControls? page;

  /// Parar do miniplayer, que também encerra a projeção.
  static Future<void> Function()? onStop;

  final HymnAudioPlayer _player;
  final _subs = <StreamSubscription<void>>[];
  VoidCallback? _onChange;
  NowPlayingTrack? _track;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _playing = false;

  @override
  void attach(VoidCallback onChange) {
    _onChange = onChange;
    _playing = _player.isPlaying;
    _track = nowPlaying.track;
    _subs.addAll([
      _player.playingStream.listen((playing) {
        _playing = playing;
        onChange();
      }),
      _player.positionStream.listen((position) {
        _position = position;
        onChange();
      }),
      _player.durationStream.listen((duration) {
        _duration = duration;
        onChange();
      }),
      _player.completionStream.listen((_) {
        _playing = false;
        _position = Duration.zero;
        onChange();
      }),
    ]);
    nowPlaying.addListener(_trackChanged);
  }

  @override
  void detach() {
    for (final sub in _subs) {
      sub.cancel();
    }
    _subs.clear();
    nowPlaying.removeListener(_trackChanged);
    _onChange = null;
  }

  void _trackChanged() {
    final track = nowPlaying.track;
    if (track?.hymnId != _track?.hymnId ||
        track?.audioSource != _track?.audioSource) {
      _position = Duration.zero;
      _duration = Duration.zero;
    }
    _track = track;
    _onChange?.call();
  }

  /// Sem faixa, o player pode estar com a Liturgia: não é um hino.
  @override
  MediaInfo? get info {
    final track = _track;
    if (track == null) return null;
    final queue = PlaylistPlayer.instance;
    final inQueue = page == null && queue.active;
    return MediaInfo(
      title: track.title,
      origin: track.album,
      artUrl: _artUrl(track.detail?.imageUrl ?? track.albumCoverUrl),
      playing: _playing,
      position: _position,
      duration: _duration > Duration.zero
          ? _duration
          : Duration(milliseconds: track.durationMs ?? 0),
      canPrevious: !inQueue || queue.canPrevious,
      canNext: !inQueue || queue.canNext,
      canSeek: true,
    );
  }

  static String? _artUrl(String? raw) =>
      raw == null || raw.isEmpty || raw.startsWith('asset:')
      ? null
      : MediaImageUrl.resolve(raw, ApiConfig.urlFiles);

  @override
  void play() {
    final controls = page;
    if (controls != null) return controls.playPause(true);
    unawaited(_resume());
  }

  @override
  void pause() {
    final controls = page;
    if (controls != null) return controls.playPause(false);
    unawaited(_player.pause());
    StageSession.instance.pauseHymnAudio();
  }

  /// Retoma como o botão da tela (#125): sem recarregar a faixa e mudo no
  /// celular quando o Palco toca o áudio na TV.
  Future<void> _resume() async {
    try {
      await _player.setVolume(effectiveHymnVolume);
      await _player.resume();
      StageSession.instance.resumeHymnAudio();
    } catch (e) {
      debugPrint('MediaNotification: retomar o hino falhou: $e');
    }
  }

  @override
  void stop() {
    final miniPlayerStop = onStop;
    if (miniPlayerStop != null) {
      unawaited(miniPlayerStop());
      return;
    }
    unawaited(_player.stop());
    nowPlaying.stop();
    StageSession.instance.stopHymnAudio();
  }

  @override
  void previous() => _step(
    page: page?.previous,
    queue: PlaylistPlayer.instance.previous,
    skip: -_skip,
  );

  @override
  void next() =>
      _step(page: page?.next, queue: PlaylistPlayer.instance.next, skip: _skip);

  /// Slide com a página aberta, faixa na playlist, senão ±15 s.
  void _step({
    required VoidCallback? page,
    required Future<void> Function() queue,
    required Duration skip,
  }) {
    if (page != null) return page();
    if (PlaylistPlayer.instance.active) {
      unawaited(queue());
    } else {
      seek(_position + skip);
    }
  }

  @override
  void seek(Duration position) {
    final target = position < Duration.zero ? Duration.zero : position;
    _position = target;
    unawaited(_player.seek(target));
    StageSession.instance.seekHymnAudio(target);
    _onChange?.call();
  }
}
