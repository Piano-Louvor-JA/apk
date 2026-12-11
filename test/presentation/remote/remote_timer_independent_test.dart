import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:louvorja_piano_mobile/core/services/remote/remote_protocol.dart';
import 'package:louvorja_piano_mobile/presentation/remote/remote_module_panels.dart';
import 'package:louvorja_piano_mobile/presentation/remote/widgets/remote_timer_independent.dart';

/// Projeção independente dos temporizadores no Controle Remoto (paridade com
/// o botão do desktop): modo, formato no palco, destinos e encerrar.
RemoteTimerIndependent _independent({
  String mode = 'overlay',
  String layout = 'split',
  bool live = false,
  bool monitorOnAir = false,
}) => RemoteTimerIndependent(
  mode: mode,
  layout: layout,
  layouts: kRemoteShareLayouts,
  live: live,
  monitors: [
    RemoteVideoTarget(
      id: 'monitor:2',
      label: 'Monitor 2',
      detail: '1280 × 720',
      selected: monitorOnAir,
      onAir: monitorOnAir,
    ),
    const RemoteVideoTarget(
      id: 'monitor:3',
      label: 'Monitor 3',
      selected: false,
      enabled: false,
    ),
  ],
  remotes: const [
    RemoteVideoTarget(id: 'obs:0', label: 'OBS', detail: 'OBS', selected: false),
    RemoteVideoTarget(
      id: 'tv:u1',
      label: 'TV Sala',
      detail: 'Palco 1',
      selected: false,
    ),
  ],
);

RemotePlayerState _state({
  RemoteTimerIndependent? timer,
  RemoteTimerIndependent? countdown,
  RemoteTimerIndependent? clock,
}) => RemotePlayerState(
  playing: false,
  position: Duration.zero,
  duration: Duration.zero,
  slideIndex: 0,
  slideCount: 0,
  volume: 80,
  canPrevious: false,
  canNext: false,
  timerModule: RemoteTimerState(
    status: 'idle',
    accumulatedMs: 0,
    isProjecting: false,
    independent: timer,
  ),
  countdownModule: RemoteCountdownState(
    status: 'idle',
    durationMs: 300000,
    accumulatedMs: 0,
    finished: false,
    isProjecting: false,
    independent: countdown,
  ),
  clockModule: RemoteClockState(
    style: 'digital',
    showSeconds: true,
    format24h: true,
    isProjecting: false,
    independent: clock,
  ),
);

void main() {
  final sent = <RemoteCommand>[];

  Future<void> fakeSend(
    RemoteAction action, {
    int? numberMin,
    int? numberMax,
    String? namesText,
    int? index,
    int? volume,
    int? versionId,
    int? bookId,
    int? chapter,
    int? verse,
    int? durationMs,
    String? name,
    String? style,
    bool? showSeconds,
    bool? format24h,
    int? musicId,
    String? mode,
    String? query,
    String? targetId,
    bool? enabled,
    String? layout,
  }) async {
    sent.add(
      RemoteCommand(
        id: 't',
        action: action,
        mode: mode,
        targetId: targetId,
        enabled: enabled,
        layout: layout,
      ),
    );
  }

  setUp(sent.clear);

  Widget wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

  Future<void> openCard(WidgetTester tester, String title) async {
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
  }

  testWidgets('desktop antigo: cards sem o botão de projeção independente', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(RemoteTimePanel(send: fakeSend, state: _state())),
    );
    await openCard(tester, 'remote.timer.title');
    expect(find.byKey(const Key('remote-timer-independent')), findsNothing);
  });

  testWidgets('cronômetro: Sobrepor e marcar monitor envia os comandos', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        RemoteTimePanel(
          send: fakeSend,
          state: _state(timer: _independent()),
        ),
      ),
    );
    await openCard(tester, 'remote.timer.title');
    await tester.tap(find.byKey(const Key('remote-timer-independent')));
    await tester.pumpAndSettle();

    // Sobrepor: sem a grade de formatos.
    expect(find.byKey(const Key('remote-timer-layout-split')), findsNothing);
    expect(find.text('remote.timerIndependent.hint'), findsOneWidget);
    // Monitor desligado em "Telas" vem desativado.
    final disabled = tester.widget<CheckboxListTile>(
      find.byKey(const Key('remote-timer-independent-monitor:3')),
    );
    expect(disabled.onChanged, isNull);

    await tester.tap(find.byKey(const Key('remote-timer-independent-monitor:2')));
    await tester.pump();
    expect(sent.last.action, RemoteAction.timerSetIndependentTarget);
    expect(sent.last.targetId, 'monitor:2');
    expect(sent.last.enabled, isTrue);

    await tester.tap(find.text('remote.video.mode_share'));
    await tester.pump();
    expect(sent.last.action, RemoteAction.timerSetIndependentMode);
    expect(sent.last.mode, 'share');

    await tester.tap(find.byKey(const Key('remote-timer-independent-tv:u1')));
    await tester.pump();
    expect(sent.last.targetId, 'tv:u1');
  });

  testWidgets('contagem: Compartilhar mostra os 9 formatos e escolhe um', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        RemoteTimePanel(
          send: fakeSend,
          state: _state(
            countdown: _independent(
              mode: 'share',
              layout: 'footer',
              live: true,
              monitorOnAir: true,
            ),
          ),
        ),
      ),
    );
    await openCard(tester, 'remote.countdown.title');
    await tester.tap(find.byKey(const Key('remote-countdown-independent')));
    await tester.pumpAndSettle();

    for (final layout in kRemoteShareLayouts) {
      expect(find.byKey(Key('remote-timer-layout-$layout')), findsOneWidget);
    }
    final selected = tester.widget<Semantics>(
      find
          .descendant(
            of: find.byKey(const Key('remote-timer-layout-footer')),
            matching: find.byType(Semantics),
          )
          .first,
    );
    expect(selected.properties.selected, isTrue);

    await tester.ensureVisible(
      find.byKey(const Key('remote-timer-layout-corner-br')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('remote-timer-layout-corner-br')));
    await tester.pump();
    expect(sent.last.action, RemoteAction.countdownSetIndependentLayout);
    expect(sent.last.layout, 'corner-br');

    await tester.scrollUntilVisible(
      find.byKey(const Key('remote-timer-independent-monitor:2')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('remote.video.onAir'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const Key('remote-timer-independent-stop')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byKey(const Key('remote-timer-independent-stop')));
    await tester.pump();
    expect(sent.last.action, RemoteAction.countdownStopIndependent);
  });

  testWidgets('relógio: botão destacado no ar e folha acompanha o estado', (
    tester,
  ) async {
    final states = StreamController<RemotePlayerState>.broadcast();
    addTearDown(states.close);
    await tester.pumpWidget(
      wrap(
        Builder(
          builder: (context) => Column(
            children: [
              Expanded(
                child: RemoteTimePanel(
                  send: fakeSend,
                  state: _state(clock: _independent(live: true)),
                ),
              ),
              TextButton(
                key: const Key('open-sheet'),
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  builder: (_) => RemoteTimerIndependentSheet(
                    initial: _independent(),
                    states: states.stream,
                    select: (s) => s.clockModule?.independent,
                    onMode: (_) {},
                    onLayout: (_) {},
                    onTarget: (_, _) {},
                    onStop: () {},
                  ),
                ),
                child: const Text('abrir'),
              ),
            ],
          ),
        ),
      ),
    );
    await openCard(tester, 'remote.clock.title');
    final button = tester.widget<IconButton>(
      find.descendant(
        of: find.byKey(const Key('remote-clock-independent')),
        matching: find.byType(IconButton),
      ),
    );
    expect(button.style, isNotNull);

    await tester.tap(find.byKey(const Key('open-sheet')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('remote-timer-layout-split')), findsNothing);
    states.add(_state(clock: _independent(mode: 'share')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('remote-timer-layout-split')), findsOneWidget);
  });

  test('formato no palco: temporizador no lugar certo da miniatura', () {
    expect(shareLayoutRects('split').timer, const Rect.fromLTWH(0.5, 0, 0.5, 1));
    expect(shareLayoutRects('footer').timer.top, 0.8);
    expect(shareLayoutRects('header').timer.top, 0);
    expect(shareLayoutRects('bottom-center').timer.left, 0.3);
    expect(shareLayoutRects('top-center').timer.top, 0.04);
    expect(shareLayoutRects('corner-tl').timer.left, 0.03);
    expect(shareLayoutRects('corner-tr').timer.left, 0.69);
    expect(shareLayoutRects('corner-bl').timer.top, 0.76);
    expect(shareLayoutRects('corner-br').timer, shareLayoutRects('outro').timer);
  });
}
