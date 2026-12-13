library;

import 'package:flutter/foundation.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:louvorja_piano_mobile/domain/entities/hymn.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show SemanticsFlag;
import 'package:flutter_test/flutter_test.dart';
import 'package:louvorja_piano_mobile/core/services/now_playing.dart';
import 'package:louvorja_piano_mobile/presentation/shared/widgets/mini_player_bar.dart';

class _FakePlayer extends HymnPlayerLike {
  final _playing = ValueNotifier<bool>(false);
  bool stopped = false;

  @override
  bool get isPlaying => _playing.value;

  @override
  ValueListenable<bool> get playingListenable => _playing;

  @override
  Future<void> pause() async => _playing.value = false;

  @override
  Future<void> resume() async => _playing.value = true;

  @override
  Future<void> stop() async {
    stopped = true;
    _playing.value = false;
  }
}

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('prévia mantém fundo absoluto do catálogo', (tester) async {
    final notifier = NowPlayingNotifier();
    final player = _FakePlayer();
    notifier.start(
      title: 'Tu És Digno',
      album: 'Hinário',
      hymnId: 2318,
      detail: const Hymn(
        id: 2318,
        title: 'Tu És Digno',
        imageUrl: 'https://files.louvorja.com.br/images/hasd_599.jpg',
      ),
    );
    await tester.pumpWidget(
      _wrap(MiniPlayerBar(notifier: notifier, player: player)),
    );
    await tester.pump();
    expect(
      tester
          .widget<CachedNetworkImage>(find.byType(CachedNetworkImage).first)
          .imageUrl,
      'https://files.louvorja.com.br/images/hasd_599.jpg',
    );
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('oculto quando nada tocando', (tester) async {
    final notifier = NowPlayingNotifier();
    final player = _FakePlayer();

    await tester.pumpWidget(
      _wrap(MiniPlayerBar(notifier: notifier, player: player)),
    );

    expect(find.byType(MiniPlayerBar), findsOneWidget);
    expect(find.text('Hino'), findsNothing);
  });

  testWidgets('mostra titulo e album quando ha faixa ativa', (tester) async {
    final notifier = NowPlayingNotifier();
    final player = _FakePlayer();
    notifier.start(title: 'Chegado à Cruz', album: 'Hinário', hymnId: 10);
    player._playing.value = true;

    await tester.pumpWidget(
      _wrap(MiniPlayerBar(notifier: notifier, player: player)),
    );

    expect(find.text('Chegado à Cruz'), findsOneWidget);
    expect(find.text('Hinário'), findsOneWidget);
  });

  testWidgets('pause alterna para play e volta', (tester) async {
    final notifier = NowPlayingNotifier();
    final player = _FakePlayer();
    notifier.start(title: 'Hino A', album: 'Album', hymnId: 1);
    player._playing.value = true;

    await tester.pumpWidget(
      _wrap(MiniPlayerBar(notifier: notifier, player: player)),
    );
    await tester.tap(find.byKey(const Key('miniplayer-toggle')));
    await tester.pump();
    expect(player.isPlaying, isFalse);

    await tester.tap(find.byKey(const Key('miniplayer-toggle')));
    await tester.pump();
    expect(player.isPlaying, isTrue);
  });

  testWidgets('stop limpa o now playing', (tester) async {
    final notifier = NowPlayingNotifier();
    final player = _FakePlayer();
    notifier.start(title: 'Hino A', album: 'Album', hymnId: 1);
    player._playing.value = true;

    await tester.pumpWidget(
      _wrap(MiniPlayerBar(notifier: notifier, player: player)),
    );
    await tester.tap(find.byKey(const Key('miniplayer-stop')));
    await tester.pump();

    expect(player.stopped, isTrue);
    expect(notifier.hasTrack, isFalse);
  });

  testWidgets('tap na barra chama onOpenPlayer', (tester) async {
    final notifier = NowPlayingNotifier();
    final player = _FakePlayer();
    var opened = false;
    notifier.start(title: 'Hino A', album: 'Album', hymnId: 1);
    player._playing.value = true;

    await tester.pumpWidget(
      _wrap(
        MiniPlayerBar(
          notifier: notifier,
          player: player,
          onOpenPlayer: () => opened = true,
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('miniplayer-tap-area')));
    await tester.pump();

    expect(opened, isTrue);
  });

  // PG-021 RF-07: interativos críticos do player (C2) expõem Semantics.
  testWidgets('área de toque expõe Semantics de botão p/ leitor de tela',
      (tester) async {
    final notifier = NowPlayingNotifier();
    final player = _FakePlayer();
    notifier.start(title: 'Hino A', album: 'Album', hymnId: 1);
    player._playing.value = true;

    await tester.pumpWidget(
      _wrap(MiniPlayerBar(notifier: notifier, player: player)),
    );
    await tester.pump();

    final node = tester.getSemantics(find.byKey(const Key('miniplayer-tap-area')));
    expect(
      node.getSemanticsData().label,
      contains('openPlayer'),
      reason: 'tap-area deve ter label a11y.openPlayer (leitor de tela)',
    );
    expect(node.getSemanticsData().hasFlag(SemanticsFlag.isButton), isTrue);
  });
}
