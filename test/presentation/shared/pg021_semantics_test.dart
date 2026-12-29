import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show SemanticsFlag;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:louvorja_piano_mobile/core/services/now_playing.dart';
import 'package:louvorja_piano_mobile/presentation/shared/widgets/main_navigation.dart';
import 'package:louvorja_piano_mobile/presentation/shared/widgets/mini_player_bar.dart';

class _FakePlayer extends HymnPlayerLike {
  final _playing = ValueNotifier<bool>(false);

  @override
  bool get isPlaying => _playing.value;

  @override
  ValueListenable<bool> get playingListenable => _playing;

  @override
  Future<void> pause() async => _playing.value = false;

  @override
  Future<void> resume() async => _playing.value = true;

  @override
  Future<void> stop() async => _playing.value = false;
}

void main() {
  testWidgets('miniplayer expõe botão para abrir o player', (tester) async {
    final notifier = NowPlayingNotifier();
    final player = _FakePlayer();
    notifier.start(title: 'Hino A', album: 'Album', hymnId: 1);
    player._playing.value = true;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MiniPlayerBar(notifier: notifier, player: player),
        ),
      ),
    );
    await tester.pump();

    final handle = tester.ensureSemantics();
    try {
      final node = tester.getSemantics(
        find.byKey(const Key('miniplayer-tap-area')),
      );
      expect(node.hasFlag(SemanticsFlag.isButton), isTrue);
      expect(node.label, isNotEmpty);
      expect(find.text('Hino A'), findsOneWidget);
    } finally {
      handle.dispose();
    }
  });

  testWidgets('abas da navegação são botões selecionáveis', (tester) async {
    final router = GoRouter(
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) =>
              MainNavigation(navigationShell: navigationShell),
          branches: [
            for (var i = 0; i < 4; i++)
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: i == 0 ? '/' : '/t$i',
                    builder: (context, state) => Text('tab-$i'),
                  ),
                ],
              ),
          ],
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pump();

    final handle = tester.ensureSemantics();
    try {
      final home = tester.getSemantics(find.text('nav.home'));
      expect(home.hasFlag(SemanticsFlag.isButton), isTrue);
      expect(home.hasFlag(SemanticsFlag.isSelected), isTrue);

      final screens = tester.getSemantics(find.byKey(const Key('nav-screens')));
      expect(screens.hasFlag(SemanticsFlag.isButton), isTrue);
    } finally {
      handle.dispose();
    }
  });
}
