import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:louvorja_piano_mobile/core/services/fundos/fundos_controller.dart';

import 'fundos_fakes.dart';

/// Fundos musicais no próprio celular (paridade com o módulo do desktop).
void main() {
  late FakeFundosStorage storage;
  late FakeFundosPlayer player;
  late FundosController c;

  FundosController make() => FundosController(
    storage: storage,
    playerFactory: () => player,
    random: Random(1),
  );

  setUp(() {
    storage = FakeFundosStorage(
      system: {'03-apelo.mp3', '01-eu-me-rendo.mp3'},
      user: ['meu-fundo_bonito.m4a'],
    );
    player = FakeFundosPlayer();
    c = make();
  });

  test(
    'lista na ordem do manifesto, nome legível e o que falta baixar',
    () async {
      storage.labels = {'03-apelo.mp3': 'Apelo final'};
      await c.load();
      expect(c.system.map((e) => e.title), ['Eu Me Rendo', 'Apelo final']);
      expect(c.user.single.title, 'Meu Fundo Bonito');
      expect(c.user.single.id, 'user:meu-fundo_bonito.m4a');
      expect(c.pending, hasLength(13));
      expect(c.pending.first.item.id, 'apelo-2');
    },
  );

  test('tocar, pausar, retomar e parar uma faixa', () async {
    await c.load();
    final apelo = c.system[1];
    await c.toggle(apelo);
    expect(player.played, ['/s/03-apelo.mp3']);
    expect(c.activeId, apelo.id);
    expect(c.playing, isTrue);
    expect(c.title, 'Apelo');
    await c.toggle(apelo);
    expect(c.playing, isFalse);
    await c.togglePause();
    expect(c.playing, isTrue);
    player.emitDuration(const Duration(minutes: 2));
    player.emitPosition(const Duration(seconds: 5));
    expect(c.duration, const Duration(minutes: 2));
    expect(c.position, const Duration(seconds: 5));
    await c.seek(const Duration(seconds: 30));
    expect(player.seeked, const Duration(seconds: 30));
    await c.stop();
    expect(c.hasSession, isFalse);
    expect(c.playing, isFalse);
  });

  test('fim da faixa sozinha encerra a sessão', () async {
    await c.load();
    await c.toggle(c.system.first);
    player.finish();
    await pumpEventQueue();
    expect(c.hasSession, isFalse);
  });

  test('tocar todos segue a lista e para no fim', () async {
    await c.load();
    await c.playAll(FundoScope.system);
    expect(c.playlist, FundoScope.system);
    expect(c.shuffled, isFalse);
    expect(player.played.last, '/s/01-eu-me-rendo.mp3');
    player.finish();
    await pumpEventQueue();
    expect(player.played.last, '/s/03-apelo.mp3');
    player.finish();
    await pumpEventQueue();
    expect(c.hasSession, isFalse);
    expect(c.playlist, isNull);
  });

  test('aleatório marca a lista; tocar uma faixa sai do tocar todos', () async {
    await c.load();
    await c.playAll(FundoScope.system, shuffle: true);
    expect(c.shuffled, isTrue);
    expect(player.played, hasLength(1));
    await c.toggle(c.user.single);
    expect(c.playlist, isNull);
    expect(c.shuffled, isFalse);
    await c.playAll(FundoScope.user);
    expect(player.played.last, '/u/meu-fundo_bonito.m4a');
  });

  test('tocar todos sem faixas não faz nada', () async {
    storage.userFiles.clear();
    await c.load();
    await c.playAll(FundoScope.user);
    expect(player.played, isEmpty);
  });

  test('repetir toca a mesma faixa de novo ao terminar', () async {
    await c.load();
    final item = c.system.first;
    c.toggleLoop(item);
    expect(c.loopId, item.id);
    await c.toggle(item);
    player.finish();
    await pumpEventQueue();
    expect(player.played, ['/s/01-eu-me-rendo.mp3', '/s/01-eu-me-rendo.mp3']);
    c.toggleLoop(item);
    expect(c.loopId, isNull);
  });

  test('volume e mudo vão para o player', () async {
    await c.load();
    await c.toggle(c.system.first);
    await c.setVolume(40);
    expect(player.volumes.last, 0.4);
    await c.toggleMute();
    expect(c.muted, isTrue);
    expect(player.volumes.last, 0);
    await c.toggleMute();
    expect(player.volumes.last, 0.4);
    await c.setVolume(150);
    expect(c.volume, 100);
  });

  test('erro ao tocar aparece e não deixa tocando', () async {
    final broken = _BrokenPlayer();
    c = FundosController(storage: storage, playerFactory: () => broken);
    await c.load();
    await c.toggle(c.system.first);
    expect(c.error, isNotEmpty);
    expect(c.playing, isFalse);
  });

  test('fila de downloads: um por vez, status e lista atualizada', () async {
    await c.load();
    storage.gate = Completer<void>();
    c.download('apelo-2');
    c.download('apelo-2');
    c.download('nao-existe');
    await pumpEventQueue();
    expect(c.pending.first.status, FundoDownloadStatus.downloading);
    c.download('apelo-oracao');
    expect(
      c.pending.firstWhere((p) => p.item.id == 'apelo-oracao').status,
      FundoDownloadStatus.queued,
    );
    expect(c.hasQueue, isTrue);
    storage.gate!.complete();
    await pumpEventQueue();
    expect(storage.downloads, ['apelo-2', 'apelo-oracao']);
    expect(c.system.map((e) => e.fileName), contains('02-apelo-2.mp3'));
    expect(c.pending, hasLength(11));
    expect(c.hasQueue, isFalse);
  });

  test('baixar todos e cancelar a fila interrompe o atual', () async {
    await c.load();
    storage.gate = Completer<void>();
    c.downloadAll();
    await pumpEventQueue();
    expect(
      c.pending.where((p) => p.status == FundoDownloadStatus.queued),
      hasLength(12),
    );
    c.cancelDownloads();
    storage.gate!.complete();
    await pumpEventQueue();
    expect(storage.downloads, hasLength(1));
    expect(c.pending, hasLength(13));
    expect(c.downloadError, isEmpty);
    expect(c.hasQueue, isFalse);
  });

  test('falha no download avisa o nome e segue a fila', () async {
    await c.load();
    storage.failing.add('apelo-2');
    c.download('apelo-2');
    c.download('apelo-oracao');
    await pumpEventQueue();
    expect(c.downloadError, 'Apelo 2');
    expect(c.system.map((e) => e.fileName), contains('04-apelo-oracao.mp3'));
  });

  test(
    'importar, renomear, voltar ao nome e apagar o fundo do usuário',
    () async {
      await c.load();
      await c.importFile('/tmp/x.mp3', 'Hino de fundo.mp3');
      expect(c.user.map((e) => e.title), contains('Hino De Fundo'));
      final item = c.user.firstWhere((e) => e.fileName == 'Hino de fundo.mp3');
      await c.rename(item, '  Ofertório  ');
      expect(storage.labels, {'Hino de fundo.mp3': 'Ofertório'});
      expect(c.user.firstWhere((e) => e.id == item.id).title, 'Ofertório');
      await c.rename(item, 'x' * 200);
      expect(storage.labels['Hino de fundo.mp3'], hasLength(120));
      await c.rename(item, '   ');
      expect(storage.labels, isEmpty);
      await c.rename(item, 'Ofertório');
      await c.toggle(item);
      c.toggleLoop(item);
      await c.delete(item);
      expect(c.user.map((e) => e.id), isNot(contains(item.id)));
      expect(storage.labels, isEmpty);
      expect(c.hasSession, isFalse);
      expect(c.loopId, isNull);
    },
  );

  test('apagar padrão volta para a lista de baixar', () async {
    await c.load();
    await c.delete(c.system.first);
    expect(c.pending.first.item.id, 'eu-me-rendo');
    expect(c.system, hasLength(1));
  });

  test('sem armazenamento (web) tudo vira no-op', () async {
    final none = FundosController(storage: null, playerFactory: () => player);
    expect(none.isSupported, isFalse);
    await none.load();
    none.download('apelo');
    await none.importFile('/a', 'a.mp3');
    expect(none.loaded, isFalse);
    expect(player.played, isEmpty);
  });
}

class _BrokenPlayer extends FakeFundosPlayer {
  @override
  Future<void> playUrl(String url) async => throw StateError('codec');
}
