import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import 'package:louvorja_piano_mobile/core/services/remote/remote_protocol.dart';
import 'package:louvorja_piano_mobile/presentation/remote/remote_fundos_panel.dart';
import 'package:louvorja_piano_mobile/presentation/remote/remote_module_panels.dart';

/// Fundos musicais do desktop no Controle Remoto (paridade com o módulo).
const _state = RemoteFundosState(
  system: [
    RemoteFundoItem(id: 'system:03-apelo.mp3', title: 'Apelo'),
    RemoteFundoItem(id: 'system:01-eu-me-rendo.mp3', title: 'Eu Me Rendo'),
  ],
  user: [],
  pendingDefaults: 13,
  activeId: 'system:03-apelo.mp3',
  title: 'Apelo',
  playing: true,
  playlist: 'system',
  loopId: 'system:01-eu-me-rendo.mp3',
  position: Duration(seconds: 12),
  duration: Duration(minutes: 1),
  volume: 60,
);

RemotePlayerState _player(RemoteFundosState? fundos) => RemotePlayerState(
  playing: false,
  position: Duration.zero,
  duration: Duration.zero,
  slideIndex: 0,
  slideCount: 0,
  volume: 80,
  canPrevious: false,
  canNext: false,
  fundosModule: fundos,
);

void main() {
  late List<RemoteCommand> sent;
  setUp(() => sent = []);

  /// Tela alta: a grade do Mais e a lista ficam visíveis inteiras.
  void tall(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> pump(WidgetTester tester, RemoteFundosState? state) =>
      tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RemoteFundosPanel(
              state: state,
              send: (cmd) async => sent.add(cmd),
            ),
          ),
        ),
      );

  test('lê o estado e os comandos levam o fundo, o volume e a posição', () {
    final state =
        RemoteProtocol.parse(
              jsonEncode({
                'v': 1,
                'type': 'state',
                'player': {'playing': false, 'positionMs': 0, 'durationMs': 0},
                'fundos': {
                  'system': [
                    {'id': 'system:03-apelo.mp3', 'title': 'Apelo'},
                    {'title': 'sem id'},
                  ],
                  'user': [
                    {'id': 'user:a.mp3'},
                  ],
                  'pendingDefaults': 13,
                  'activeId': 'user:a.mp3',
                  'playing': true,
                  'playlist': 'outro',
                  'positionMs': 1500,
                  'durationMs': 60000,
                  'volume': 140,
                },
              }),
            )
            as RemotePlayerState;
    final fundos = state.fundosModule!;
    expect(fundos.system.map((i) => i.id), ['system:03-apelo.mp3']);
    expect(fundos.user.single.title, 'user:a.mp3');
    expect(fundos.hasSession, isTrue);
    expect(fundos.playlist, isNull);
    expect(fundos.position, const Duration(milliseconds: 1500));
    expect(fundos.volume, 100);

    final seek =
        jsonDecode(
              RemoteCommand(
                id: '1',
                action: RemoteAction.fundosSeek,
                position: const Duration(seconds: 3),
              ).encode(),
            )
            as Map<String, dynamic>;
    expect(seek['action'], 'fundos.seek');
    expect(seek['positionMs'], 3000);
    final volume =
        jsonDecode(
              RemoteCommand(
                id: '2',
                action: RemoteAction.fundosSetVolume,
                volume: 40,
              ).encode(),
            )
            as Map<String, dynamic>;
    expect(volume['value'], 40);
  });

  testWidgets('desktop antigo: aviso para atualizar e sem card no Mais', (
    tester,
  ) async {
    await pump(tester, null);
    expect(find.text('remote.fundos.unavailable'), findsOneWidget);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: RemoteMorePanel(state: _player(null))),
      ),
    );
    expect(find.byKey(const Key('remote-more-fundos')), findsNothing);
  });

  testWidgets('card no Mais abre o painel', (tester) async {
    tall(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RemoteMorePanel(
            state: _player(_state),
            send:
                (
                  action, {
                  numberMin,
                  numberMax,
                  namesText,
                  index,
                  volume,
                  versionId,
                  bookId,
                  chapter,
                  verse,
                  durationMs,
                  name,
                  style,
                  showSeconds,
                  format24h,
                  musicId,
                  mode,
                  query,
                  targetId,
                  enabled,
                  layout,
                }) async {},
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('remote-more-fundos')));
    await tester.pumpAndSettle();
    expect(find.byType(RemoteFundosPanel), findsOneWidget);
  });

  testWidgets('lista, player e comandos', (tester) async {
    tall(tester);
    await pump(tester, _state);
    expect(sent.single.action, RemoteAction.fundosRefresh);
    expect(find.byKey(const Key('remote-fundos-player')), findsOneWidget);
    expect(find.text('remote.fundos.pending'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('remote-fundo-play-system:03-apelo.mp3')),
        matching: find.byIcon(TablerIcons.playerPause),
      ),
      findsOneWidget,
    );
    final loop = tester.widget<IconButton>(
      find.byKey(const Key('remote-fundo-loop-system:01-eu-me-rendo.mp3')),
    );
    expect(loop.isSelected, isTrue);

    await tester.tap(
      find.byKey(const Key('remote-fundo-play-system:01-eu-me-rendo.mp3')),
    );
    expect(sent.last.action, RemoteAction.fundosToggle);
    expect(sent.last.targetId, 'system:01-eu-me-rendo.mp3');
    await tester.tap(
      find.byKey(const Key('remote-fundo-loop-system:03-apelo.mp3')),
    );
    expect(sent.last.action, RemoteAction.fundosToggleLoop);
    await tester.tap(find.byKey(const Key('remote-fundos-system-shuffle')));
    expect(sent.last.action, RemoteAction.fundosPlayAll);
    expect(sent.last.mode, 'system');
    expect(sent.last.enabled, isTrue);
    await tester.tap(find.byKey(const Key('remote-fundos-pause')));
    expect(sent.last.action, RemoteAction.fundosPause);
    await tester.tap(find.byKey(const Key('remote-fundos-stop')));
    expect(sent.last.action, RemoteAction.fundosStop);
    await tester.tap(find.byKey(const Key('remote-fundos-mute')));
    expect(sent.last.action, RemoteAction.fundosToggleMute);

    await tester.drag(
      find.byKey(const Key('remote-fundos-seek')),
      const Offset(200, 0),
    );
    await tester.pumpAndSettle();
    expect(sent.last.action, RemoteAction.fundosSeek);
    expect(sent.last.position, isNotNull);
    await tester.drag(
      find.byKey(const Key('remote-fundos-volume')),
      const Offset(-300, 0),
    );
    await tester.pumpAndSettle();
    expect(sent.last.action, RemoteAction.fundosSetVolume);
    expect(sent.last.volume, lessThan(60));
  });

  testWidgets(
    'baixar: atual baixando, outros na fila, baixar um, todos e cancelar',
    (tester) async {
      tall(tester);
      await pump(
        tester,
        const RemoteFundosState(
          system: [],
          user: [],
          pendingDefaults: 3,
          canDownload: true,
          downloadError: 'Falha ao baixar Apelo 2',
          pending: [
            RemoteFundoPending(
              id: 'system:01.mp3',
              title: 'Eu Me Rendo',
              status: 'downloading',
            ),
            RemoteFundoPending(
              id: 'system:02.mp3',
              title: 'Apelo 2',
              status: 'queued',
            ),
            RemoteFundoPending(id: 'system:04.mp3', title: 'Apelo Oração'),
          ],
        ),
      );
      expect(find.text('remote.fundos.pending'), findsOneWidget);
      expect(find.text('remote.fundos.downloading'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.text('remote.fundos.queued'), findsOneWidget);
      expect(find.text('Falha ao baixar Apelo 2'), findsOneWidget);
      expect(
        find.byKey(const Key('remote-fundo-download-system:01.mp3')),
        findsNothing,
      );

      await tester.tap(
        find.byKey(const Key('remote-fundo-download-system:04.mp3')),
      );
      expect(sent.last.action, RemoteAction.fundosDownload);
      expect(sent.last.targetId, 'system:04.mp3');
      await tester.tap(find.byKey(const Key('remote-fundos-download-all')));
      expect(sent.last.action, RemoteAction.fundosDownloadAll);
      await tester.tap(find.byKey(const Key('remote-fundos-download-cancel')));
      expect(sent.last.action, RemoteAction.fundosCancelDownloads);
    },
  );

  testWidgets('desktop sem baixar pelo remoto: só o aviso', (tester) async {
    tall(tester);
    await pump(
      tester,
      const RemoteFundosState(
        system: [],
        user: [],
        pendingDefaults: 2,
        pending: [
          RemoteFundoPending(id: 'system:01.mp3', title: 'Eu Me Rendo'),
        ],
      ),
    );
    expect(find.byKey(const Key('remote-fundos-downloads')), findsNothing);
    expect(find.text('remote.fundos.pending'), findsOneWidget);
  });

  test('lê os pendentes; status desconhecido vira idle', () {
    final state = RemoteFundosState.parse({
      'system': [],
      'user': [],
      'canDownload': true,
      'pending': [
        {
          'id': 'system:01.mp3',
          'title': 'Eu Me Rendo',
          'status': 'downloading',
        },
        {'id': 'system:02.mp3', 'status': 'outro'},
        {'title': 'sem id'},
      ],
    })!;
    expect(state.canDownload, isTrue);
    expect(state.pending.map((p) => p.status), ['downloading', 'idle']);
    expect(state.pending.last.title, 'system:02.mp3');
    expect(state.hasQueue, isFalse);
  });

  testWidgets(
    'sanfona: abrir uma seção recolhe a outra; lista rola por dentro',
    (tester) async {
      await pump(tester, _state);
      expect(
        find.byKey(const Key('remote-fundos-system-list')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('remote-fundos-user-list')), findsNothing);
      expect(find.byIcon(TablerIcons.chevronUp), findsOneWidget);

      await tester.tap(find.byKey(const Key('remote-fundos-user-header')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('remote-fundos-system-list')), findsNothing);
      expect(find.byKey(const Key('remote-fundos-user-list')), findsOneWidget);
      expect(find.text('remote.fundos.emptyUser'), findsOneWidget);
      final userAll = tester.widget<ButtonStyleButton>(
        find.byKey(const Key('remote-fundos-user-all')),
      );
      expect(userAll.onPressed, isNull);
      // Os dois títulos continuam na tela.
      expect(
        find.byKey(const Key('remote-fundos-system-header')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('remote-fundos-user-header')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('remote-fundos-user-list')), findsNothing);
      expect(find.byIcon(TablerIcons.chevronUp), findsNothing);
    },
  );
}
