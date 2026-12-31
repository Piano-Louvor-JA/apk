import 'package:flutter_test/flutter_test.dart';
import 'package:louvorja_piano_mobile/app/media_sources.dart';
import 'package:louvorja_piano_mobile/core/services/fundos/fundos_controller.dart';
import 'package:louvorja_piano_mobile/core/services/remote/remote_protocol.dart';
import 'package:louvorja_piano_mobile/core/services/remote/remote_session.dart';

import '../core/services/fundos/fundos_fakes.dart';

class _Session extends RemoteSession {
  final sent = <RemoteAction>[];
  @override
  Future<void> send(RemoteCommand command) async => sent.add(command.action);
}

RemotePlayerState _state({
  String? title,
  bool playing = false,
  Duration duration = Duration.zero,
  RemoteFundosState? fundos,
  RemoteSabbathState? sabbath,
}) => RemotePlayerState(
  title: title,
  playing: playing,
  position: Duration.zero,
  duration: duration,
  slideIndex: 0,
  slideCount: 0,
  volume: 80,
  canPrevious: false,
  canNext: true,
  fundosModule: fundos,
  sabbathModule: sabbath,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('player do computador: pausa e para pelo celular', () {
    final session = _Session();
    final source = RemotePlayerMediaSource(session);
    expect(source.info, isNull);

    session.debugEmitStateForTest(
      _state(
        title: 'Digno',
        playing: true,
        duration: const Duration(minutes: 5),
      ),
    );
    final info = source.info!;
    expect(info.title, 'Digno');
    expect(info.playing, isTrue);
    expect(info.remote, isTrue);
    expect(info.canPrevious, isFalse);
    expect(info.canNext, isTrue);

    source
      ..pause()
      ..stop();
    expect(session.sent, [RemoteAction.pause, RemoteAction.stop]);
  });

  test('imagem ou texto aberto no computador não vira notificação', () {
    final session = _Session();
    session.debugEmitStateForTest(_state(title: 'Avisos', playing: true));
    expect(RemotePlayerMediaSource(session).info, isNull);
  });

  test('fundo do computador: o alternador só vai quando muda o estado', () {
    final session = _Session();
    final source = RemoteFundosMediaSource(session);
    session.debugEmitStateForTest(
      _state(
        fundos: const RemoteFundosState(
          system: [],
          user: [],
          activeId: 'a',
          title: 'Piano suave',
          playing: true,
        ),
      ),
    );
    expect(source.info!.title, 'Piano suave');
    source.play();
    expect(session.sent, isEmpty);
    source.pause();
    expect(session.sent, [RemoteAction.fundosPause]);
  });

  test('Escola Sabatina: progresso vem do tempo que falta', () {
    final session = _Session();
    session.debugEmitStateForTest(
      _state(
        sabbath: const RemoteSabbathState(
          status: 'running',
          durationMs: 60000,
          remainingMs: 45000,
        ),
      ),
    );
    final info = RemoteSabbathMediaSource(session).info!;
    expect(info.playing, isTrue);
    expect(info.position, const Duration(seconds: 15));
  });

  test('Fundos do celular: aparece tocando e some ao parar', () async {
    final player = FakeFundosPlayer();
    final controller = FundosController(
      storage: FakeFundosStorage(user: ['ceu.mp3']),
      playerFactory: () => player,
    );
    final source = FundosMediaSource(controller);
    await controller.load();
    expect(source.info, isNull);

    await controller.toggle(controller.user.single);
    expect(source.info!.playing, isTrue);
    source.pause();
    await pumpEventQueue();
    expect(source.info!.playing, isFalse);
    source.stop();
    await pumpEventQueue();
    expect(source.info, isNull);
  });
}
