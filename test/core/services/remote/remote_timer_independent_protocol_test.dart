import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:louvorja_piano_mobile/core/services/remote/remote_protocol.dart';

RemotePlayerState _parse(Map<String, dynamic> modules) =>
    RemoteProtocol.parse(
          jsonEncode({
            'v': 1,
            'type': 'state',
            'player': {
              'playing': false,
              'positionMs': 0,
              'durationMs': 0,
              'slideIndex': 0,
              'slideCount': 0,
              'volume': 80,
              'canPrevious': false,
              'canNext': false,
            },
            ...modules,
          }),
        )
        as RemotePlayerState;

Map<String, dynamic> _independent({
  String mode = 'share',
  String layout = 'corner-br',
  Object? layouts,
}) => {
  'mode': mode,
  'layout': layout,
  'layouts': ?layouts,
  'live': true,
  'armed': true,
  'monitors': [
    {
      'id': 'monitor:2',
      'label': 'Monitor 2',
      'detail': '1280 × 720',
      'selected': true,
      'onAir': true,
      'enabled': true,
    },
    {
      'id': 'monitor:3',
      'label': 'Monitor 3',
      'detail': '3840 × 2160',
      'selected': false,
      'onAir': false,
      'enabled': false,
    },
  ],
  'remotes': [
    {
      'id': 'obs:0',
      'label': 'OBS',
      'detail': 'OBS',
      'selected': false,
      'onAir': false,
      'enabled': true,
    },
    {
      'id': 'tv:u1',
      'label': 'TV Sala',
      'detail': 'Palco 1',
      'selected': true,
      'onAir': true,
      'enabled': true,
    },
  ],
};

void main() {
  test('lê a projeção independente do relógio, cronômetro e contagem', () {
    final state = _parse({
      'timer': {'status': 'idle', 'independent': _independent()},
      'countdown': {
        'status': 'idle',
        'durationMs': 300000,
        'independent': _independent(mode: 'overlay', layout: 'split'),
      },
      'clock': {
        'style': 'digital',
        'independent': _independent(layouts: ['footer', 'header']),
      },
    });

    final timer = state.timerModule!.independent!;
    expect(timer.mode, 'share');
    expect(timer.layout, 'corner-br');
    expect(timer.layouts, kRemoteShareLayouts);
    expect(timer.live, isTrue);
    expect(timer.monitors.map((m) => m.id), ['monitor:2', 'monitor:3']);
    expect(timer.monitors.first.onAir, isTrue);
    expect(timer.monitors.last.enabled, isFalse);
    expect(timer.remotes.map((r) => r.id), ['obs:0', 'tv:u1']);
    expect(timer.remotes.last.detail, 'Palco 1');

    expect(state.countdownModule!.independent!.mode, 'overlay');
    expect(state.clockModule!.independent!.layouts, ['footer', 'header']);
  });

  test('desktop antigo sem o recurso: independent fica nulo', () {
    final state = _parse({
      'timer': {'status': 'idle'},
      'countdown': {'status': 'idle', 'durationMs': 1000},
      'clock': {'style': 'digital'},
    });
    expect(state.timerModule!.independent, isNull);
    expect(state.countdownModule!.independent, isNull);
    expect(state.clockModule!.independent, isNull);
  });

  test('valores desconhecidos caem no padrão', () {
    final state = _parse({
      'clock': {
        'style': 'digital',
        'independent': _independent(
          mode: 'tela-cheia',
          layout: 'meio',
          layouts: ['meio', 7],
        ),
      },
    });
    final clock = state.clockModule!.independent!;
    expect(clock.mode, 'overlay');
    expect(clock.layout, 'split');
    expect(clock.layouts, kRemoteShareLayouts);
  });

  test('comando leva o formato e o destino', () {
    final encoded =
        jsonDecode(
              RemoteCommand(
                id: '1',
                action: RemoteAction.clockSetIndependentLayout,
                layout: 'footer',
              ).encode(),
            )
            as Map<String, dynamic>;
    expect(encoded['action'], 'clock.setIndependentLayout');
    expect(encoded['layout'], 'footer');

    final target =
        jsonDecode(
              RemoteCommand(
                id: '2',
                action: RemoteAction.countdownSetIndependentTarget,
                targetId: 'monitor:2',
                enabled: true,
              ).encode(),
            )
            as Map<String, dynamic>;
    expect(target['action'], 'countdown.setIndependentTarget');
    expect(target['targetId'], 'monitor:2');
    expect(target['enabled'], isTrue);
    expect(RemoteAction.timerStopIndependent.wire, 'timer.stopIndependent');
    expect(RemoteAction.timerSetIndependentMode.wire, 'timer.setIndependentMode');
  });
}
