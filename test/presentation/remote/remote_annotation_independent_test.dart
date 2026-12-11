import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:louvorja_piano_mobile/core/services/remote/remote_protocol.dart';
import 'package:louvorja_piano_mobile/presentation/liturgy/liturgy_page.dart';
import 'package:louvorja_piano_mobile/presentation/remote/remote_announcements_panel.dart';
import 'package:louvorja_piano_mobile/presentation/remote/widgets/remote_timer_independent.dart';

/// Projeção independente das anotações no Controle Remoto (paridade com o
/// botão do desktop nos itens de anotação da liturgia e nos textos dos anúncios).
RemoteAnnotationIndependent _annotation({String? itemId, bool onAir = false}) =>
    RemoteAnnotationIndependent(
      itemId: itemId,
      independent: RemoteTimerIndependent(
        mode: 'overlay',
        layout: 'split',
        layouts: kRemoteShareLayouts,
        live: onAir,
        monitors: [
          RemoteVideoTarget(
            id: 'monitor:2',
            label: 'Monitor 2',
            selected: onAir,
            onAir: onAir,
          ),
        ],
        remotes: const [
          RemoteVideoTarget(id: 'tv:u1', label: 'TV Sala', selected: false),
        ],
      ),
    );

const _announcements = RemoteAnnouncementsState(
  activeListId: 'l1',
  lists: [
    RemoteAnnouncementList(
      id: 'l1',
      name: 'Avulsa',
      items: [
        RemoteAnnouncement(
          id: 'a1',
          title: 'Reunião',
          kind: 'text',
          text: 'Sábado',
        ),
        RemoteAnnouncement(
          id: 'i1',
          title: 'Fotos',
          kind: 'images',
          fileCount: 2,
        ),
      ],
    ),
  ],
);

RemotePlayerState _liturgy(RemoteAnnotationIndependent? annotation) =>
    RemotePlayerState(
      playing: false,
      position: Duration.zero,
      duration: Duration.zero,
      slideIndex: 0,
      slideCount: 0,
      volume: 60,
      canPrevious: false,
      canNext: false,
      liturgyCanOpen: true,
      liturgyItems: const [
        RemoteLiturgyItem(index: 0, type: 'music', title: 'Hino', done: false),
        RemoteLiturgyItem(
          index: 1,
          type: 'annotation',
          title: 'Avisos',
          done: false,
        ),
      ],
      annotationIndependent: annotation,
    );

void main() {
  test('lê a anotação no ar; outro item vê os destinos livres', () {
    final state =
        RemoteProtocol.parse(
              jsonEncode({
                'v': 1,
                'type': 'state',
                'player': {'playing': false, 'positionMs': 0, 'durationMs': 0},
                'annotation': {
                  'itemId': 'liturgy:1',
                  'independent': {
                    'mode': 'share',
                    'layout': 'footer',
                    'live': true,
                    'monitors': [
                      {
                        'id': 'monitor:2',
                        'label': 'Monitor 2',
                        'selected': true,
                        'onAir': true,
                        'enabled': true,
                      },
                    ],
                    'remotes': [],
                  },
                },
              }),
            )
            as RemotePlayerState;
    final annotation = state.annotationIndependent!;
    expect(annotation.itemId, 'liturgy:1');
    expect(annotation.forItem('liturgy:1').live, isTrue);
    final other = annotation.forItem('announcement:a1');
    expect(other.live, isFalse);
    expect(other.layout, 'footer');
    expect(other.monitors.single.selected, isFalse);
    expect(other.monitors.single.enabled, isTrue);

    final encoded =
        jsonDecode(
              RemoteCommand(
                id: '1',
                action: RemoteAction.annotationSetIndependentTarget,
                itemId: 'liturgy:1',
                targetId: 'monitor:2',
                enabled: true,
              ).encode(),
            )
            as Map<String, dynamic>;
    expect(encoded['action'], 'annotation.setIndependentTarget');
    expect(encoded['itemId'], 'liturgy:1');
  });

  test('desktop antigo: sem anotação no estado', () {
    final state =
        RemoteProtocol.parse(
              jsonEncode({
                'v': 1,
                'type': 'state',
                'player': {'playing': false, 'positionMs': 0, 'durationMs': 0},
              }),
            )
            as RemotePlayerState;
    expect(state.annotationIndependent, isNull);
  });

  testWidgets(
    'anúncios: só textos têm o botão e ele projeta o item escolhido',
    (tester) async {
      final sent = <RemoteCommand>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RemoteAnnouncementsPanel(
              state: _announcements,
              annotation: _annotation(),
              send: (cmd) async => sent.add(cmd),
            ),
          ),
        ),
      );
      expect(
        find.byKey(const Key('announcement-independent-i1')),
        findsNothing,
      );
      await tester.tap(find.byKey(const Key('announcement-independent-a1')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('remote-timer-independent-monitor:2')),
      );
      await tester.pump();
      expect(sent.last.action, RemoteAction.annotationSetIndependentTarget);
      expect(sent.last.itemId, 'announcement:a1');
      expect(sent.last.targetId, 'monitor:2');
      expect(sent.last.enabled, isTrue);
      expect(find.text('remote.annotationIndependent.hint'), findsOneWidget);
    },
  );

  testWidgets('anúncios: desktop antigo não mostra o botão', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: RemoteAnnouncementsPanel(state: _announcements)),
      ),
    );
    expect(find.byKey(const Key('announcement-independent-a1')), findsNothing);
  });

  testWidgets(
    'liturgia: botão só na anotação, destacado quando ela está no ar',
    (tester) async {
      final sent = <RemoteCommand>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RemoteLiturgyMirror(
              state: _liturgy(_annotation(itemId: 'liturgy:1', onAir: true)),
              send: (cmd) async => sent.add(cmd),
            ),
          ),
        ),
      );
      expect(
        find.byKey(const Key('mirror-liturgy-independent-0')),
        findsNothing,
      );
      final button = tester.widget<IconButton>(
        find.descendant(
          of: find.byKey(const Key('mirror-liturgy-independent-1')),
          matching: find.byType(IconButton),
        ),
      );
      expect(button.style, isNotNull);

      await tester.tap(find.byKey(const Key('mirror-liturgy-independent-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('remote.video.mode_share'));
      await tester.pump();
      expect(sent.last.action, RemoteAction.annotationSetIndependentMode);
      expect(sent.last.itemId, 'liturgy:1');
      expect(sent.last.mode, 'share');

      await tester.scrollUntilVisible(
        find.byKey(const Key('remote-timer-independent-stop')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.byKey(const Key('remote-timer-independent-stop')));
      await tester.pump();
      expect(sent.last.action, RemoteAction.annotationStopIndependent);
      expect(sent.last.itemId, 'liturgy:1');
    },
  );

  testWidgets('liturgia: desktop antigo sem o botão', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RemoteLiturgyMirror(state: _liturgy(null), send: (_) async {}),
        ),
      ),
    );
    expect(find.byKey(const Key('mirror-liturgy-independent-1')), findsNothing);
    expect(find.byType(RemoteTimerIndependentButton), findsNothing);
  });
}
