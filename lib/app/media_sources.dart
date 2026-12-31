import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:louvorja_piano_mobile/core/services/fundos/fundos_controller.dart';
import 'package:louvorja_piano_mobile/core/services/media_notification.dart';
import 'package:louvorja_piano_mobile/core/services/media_state_mirror.dart';
import 'package:louvorja_piano_mobile/core/services/remote/remote_protocol.dart';
import 'package:louvorja_piano_mobile/core/services/remote/remote_session.dart';
import 'package:louvorja_piano_mobile/presentation/liturgy/player/local_liturgy_player.dart';
import 'package:louvorja_piano_mobile/presentation/liturgy/player/local_liturgy_session.dart';

/// Tudo que pode aparecer na notificação de mídia do celular.
List<MediaSource> appMediaSources() => [
  HymnMediaSource(),
  FundosMediaSource(FundosController.instance),
  LiturgyMediaSource(localLiturgyPlayer),
  RemotePlayerMediaSource(RemoteSession.instance),
  RemoteFundosMediaSource(RemoteSession.instance),
  RemoteSabbathMediaSource(RemoteSession.instance),
  RemoteRandomMediaSource(RemoteSession.instance),
];

/// Fundos Musicais tocando neste aparelho.
class FundosMediaSource extends MediaSource {
  FundosMediaSource(this._controller);

  final FundosController _controller;
  VoidCallback? _onChange;

  @override
  void attach(VoidCallback onChange) =>
      _controller.addListener(_onChange = onChange);

  @override
  void detach() {
    final onChange = _onChange;
    if (onChange != null) _controller.removeListener(onChange);
    _onChange = null;
  }

  @override
  MediaInfo? get info => !_controller.hasSession
      ? null
      : MediaInfo(
          title: _controller.title,
          origin: 'fundos.title'.tr(),
          playing: _controller.playing,
          position: _controller.position,
          duration: _controller.duration,
          canSeek: _controller.duration > Duration.zero,
        );

  @override
  void play() {
    if (!_controller.playing) unawaited(_controller.togglePause());
  }

  @override
  void pause() {
    if (_controller.playing) unawaited(_controller.togglePause());
  }

  @override
  void stop() => unawaited(_controller.stop());

  @override
  void seek(Duration position) => unawaited(_controller.seek(position));
}

RemoteCommand _command(RemoteAction action, {Duration? position}) =>
    RemoteCommand(
      id: 'mn${DateTime.now().microsecondsSinceEpoch}',
      action: action,
      position: position,
    );

/// O player aberto: imagens, PDF e textos não têm duração e não aparecem.
MediaInfo? _playerInfo(
  RemotePlayerState state, {
  required String origin,
  required bool remote,
}) {
  final timed = state.duration > Duration.zero;
  if (!state.hasOpenMedia || !timed) return null;
  return MediaInfo(
    title: state.title ?? origin,
    origin: origin,
    playing: state.playing,
    position: state.position,
    duration: state.duration,
    canPrevious: state.canPrevious,
    canNext: state.canNext,
    canSeek: true,
    remote: remote,
  );
}

/// Áudio e vídeo da Liturgia tocando neste aparelho.
class LiturgyMediaSource extends MediaSource {
  LiturgyMediaSource(this._player);

  final LocalLiturgyPlayer _player;
  StreamSubscription<void>? _sub;

  @override
  void attach(VoidCallback onChange) =>
      _sub = _player.stream.listen((_) => onChange());

  @override
  void detach() => _sub?.cancel();

  @override
  MediaInfo? get info =>
      _playerInfo(_player.state, origin: 'liturgy.title'.tr(), remote: false);

  @override
  void play() => _player.send(_command(RemoteAction.play));
  @override
  void pause() => _player.send(_command(RemoteAction.pause));
  @override
  void stop() => _player.send(_command(RemoteAction.stop));
  @override
  void seek(Duration position) =>
      _player.send(_command(RemoteAction.seek, position: position));
}

/// Base do que toca no computador controlado.
abstract class _RemoteMediaSource extends MediaSource {
  _RemoteMediaSource(this._session);

  final RemoteSession _session;
  final _subs = <StreamSubscription<void>>[];

  @override
  void attach(VoidCallback onChange) => _subs.addAll([
    _session.states.listen((_) => onChange()),
    _session.status.listen((_) => onChange()),
  ]);

  @override
  void detach() {
    for (final sub in _subs) {
      sub.cancel();
    }
    _subs.clear();
  }

  /// Uma queda breve não apaga a notificação: a sessão limpa o estado quando
  /// desiste de reconectar.
  @override
  MediaInfo? get info {
    final state = _session.lastState;
    if (state == null ||
        _session.currentStatus == RemoteSessionStatus.listening) {
      return null;
    }
    return infoOf(state);
  }

  MediaInfo? infoOf(RemotePlayerState state);

  static String get origin => 'remote.title'.tr();

  void send(RemoteAction action, {Duration? position}) =>
      unawaited(_session.send(_command(action, position: position)));
}

class RemotePlayerMediaSource extends _RemoteMediaSource {
  RemotePlayerMediaSource(super.session);

  @override
  MediaInfo? infoOf(RemotePlayerState state) =>
      _playerInfo(state, origin: _RemoteMediaSource.origin, remote: true);

  @override
  void play() => send(RemoteAction.play);
  @override
  void pause() => send(RemoteAction.pause);
  @override
  void stop() => send(RemoteAction.stop);
  @override
  void previous() => send(RemoteAction.previous);
  @override
  void next() => send(RemoteAction.next);
  @override
  void seek(Duration position) => send(RemoteAction.seek, position: position);
}

class RemoteFundosMediaSource extends _RemoteMediaSource {
  RemoteFundosMediaSource(super.session);

  RemoteFundosState? get _state => _session.lastState?.fundosModule;

  @override
  MediaInfo? infoOf(RemotePlayerState state) {
    final fundos = state.fundosModule;
    if (fundos == null || !fundos.hasSession) return null;
    return MediaInfo(
      title: fundos.title,
      origin: '${'fundos.title'.tr()} · ${_RemoteMediaSource.origin}',
      playing: fundos.playing,
      position: fundos.position,
      duration: fundos.duration,
      canSeek: fundos.duration > Duration.zero,
      remote: true,
    );
  }

  /// O comando do desktop alterna: só envia quando muda alguma coisa.
  @override
  void play() {
    if (_state?.playing == false) send(RemoteAction.fundosPause);
  }

  @override
  void pause() {
    if (_state?.playing == true) send(RemoteAction.fundosPause);
  }

  @override
  void stop() => send(RemoteAction.fundosStop);
  @override
  void seek(Duration position) =>
      send(RemoteAction.fundosSeek, position: position);
}

class RemoteSabbathMediaSource extends _RemoteMediaSource {
  RemoteSabbathMediaSource(super.session);

  @override
  MediaInfo? infoOf(RemotePlayerState state) {
    final sabbath = state.sabbathModule;
    if (sabbath == null || sabbath.idle || sabbath.finished) return null;
    final duration = Duration(milliseconds: sabbath.durationMs);
    return MediaInfo(
      title: 'remote.sabbath.title'.tr(),
      origin: _RemoteMediaSource.origin,
      playing: sabbath.running,
      position: duration - Duration(milliseconds: sabbath.remainingMs),
      duration: duration,
      remote: true,
    );
  }

  @override
  void play() => send(RemoteAction.sabbathStart);
  @override
  void pause() => send(RemoteAction.sabbathPause);
  @override
  void stop() => send(RemoteAction.sabbathStop);
}

/// Áudio do sorteio: só existe enquanto toca, e o desktop só o alterna.
class RemoteRandomMediaSource extends _RemoteMediaSource {
  RemoteRandomMediaSource(super.session);

  bool get _playing => _session.lastState?.randomModule?.audioPlaying ?? false;

  @override
  MediaInfo? infoOf(RemotePlayerState state) {
    if (state.randomModule?.audioPlaying != true) return null;
    return MediaInfo(
      title: 'remote.random.audioTitle'.tr(),
      origin: _RemoteMediaSource.origin,
      playing: true,
      canStop: false,
      remote: true,
    );
  }

  @override
  void play() {
    if (!_playing) send(RemoteAction.randomToggleAudio);
  }

  @override
  void pause() {
    if (_playing) send(RemoteAction.randomToggleAudio);
  }
}
