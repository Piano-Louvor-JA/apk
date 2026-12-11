import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:louvorja_piano_mobile/core/services/fundos/fundos_controller.dart';
import 'package:louvorja_piano_mobile/presentation/fundos/fundos_musicais_page.dart';

import '../../core/services/fundos/fundos_fakes.dart';

/// Tela de Fundos musicais do próprio app (sem controle remoto).
void main() {
  late FakeFundosStorage storage;
  late FakeFundosPlayer player;
  late FundosController c;

  setUp(() {
    storage = FakeFundosStorage(
      system: {'03-apelo.mp3', '01-eu-me-rendo.mp3'},
      user: ['meu-fundo.mp3'],
    );
    player = FakeFundosPlayer();
    c = FundosController(storage: storage, playerFactory: () => player);
  });

  void tall(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> pump(
    WidgetTester tester, {
    FundosController? controller,
    FundoFilePicker? pick,
  }) async {
    tall(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: FundosMusicaisPage(controller: controller ?? c, pickFile: pick),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('padrões abertos; abrir os do usuário recolhe os padrões', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('Eu Me Rendo'), findsOneWidget);
    expect(find.byKey(const Key('fundos-downloads')), findsOneWidget);
    expect(find.text('Meu Fundo'), findsNothing);
    await tester.tap(find.byKey(const Key('fundos-user-header')));
    await tester.pumpAndSettle();
    expect(find.text('Meu Fundo'), findsOneWidget);
    expect(find.text('Eu Me Rendo'), findsNothing);
    await tester.tap(find.byKey(const Key('fundos-user-header')));
    await tester.pumpAndSettle();
    expect(find.text('Meu Fundo'), findsNothing);
  });

  testWidgets('tocar mostra o player; pausar, parar, repetir e mudo', (
    tester,
  ) async {
    await pump(tester);
    expect(find.byKey(const Key('fundos-player')), findsNothing);
    await tester.tap(find.byKey(const Key('fundo-play-system:03-apelo.mp3')));
    await tester.pumpAndSettle();
    expect(player.played, ['/s/03-apelo.mp3']);
    expect(find.byKey(const Key('fundos-player')), findsOneWidget);
    player.emitDuration(const Duration(minutes: 1));
    await tester.pump();
    await tester.drag(
      find.byKey(const Key('fundos-seek')),
      const Offset(300, 0),
    );
    await tester.pumpAndSettle();
    expect(player.seeked, isNotNull);
    await tester.tap(find.byKey(const Key('fundos-pause')));
    await tester.pump();
    expect(c.playing, isFalse);
    await tester.tap(find.byKey(const Key('fundo-loop-system:03-apelo.mp3')));
    await tester.pump();
    expect(c.loopId, 'system:03-apelo.mp3');
    await tester.tap(find.byKey(const Key('fundos-mute')));
    await tester.pump();
    expect(c.muted, isTrue);
    await tester.drag(
      find.byKey(const Key('fundos-volume')),
      const Offset(-200, 0),
    );
    await tester.pump();
    expect(c.volume, lessThan(100));
    await tester.tap(find.byKey(const Key('fundos-stop')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fundos-player')), findsNothing);
  });

  testWidgets('tocar todos e aleatório', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('fundos-system-all')));
    await tester.pump();
    expect(c.playlist, FundoScope.system);
    await tester.tap(find.byKey(const Key('fundos-system-shuffle')));
    await tester.pump();
    expect(c.shuffled, isTrue);
  });

  testWidgets('baixar um, baixar todos e cancelar a fila', (tester) async {
    storage.gate = Completer<void>();
    await pump(tester);
    await tester.tap(find.byKey(const Key('fundo-download-apelo-2')));
    await tester.pump();
    expect(find.text('fundos.downloading'), findsOneWidget);
    await tester.tap(find.byKey(const Key('fundos-download-all')));
    await tester.pump();
    expect(find.text('fundos.queued'), findsNWidgets(12));
    await tester.tap(find.byKey(const Key('fundos-download-cancel')));
    storage.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fundos-download-cancel')), findsNothing);
    expect(storage.downloads, ['apelo-2']);
  });

  testWidgets('erro de download e de reprodução aparecem', (tester) async {
    storage.failing.add('apelo-2');
    await pump(tester);
    await tester.tap(find.byKey(const Key('fundo-download-apelo-2')));
    await tester.pumpAndSettle();
    expect(find.text('fundos.downloadError'), findsOneWidget);
    c.error = 'x';
    c.notifyListeners();
    await tester.pump();
    expect(find.text('fundos.playError'), findsOneWidget);
  });

  testWidgets('importar áudio abre os do usuário; arquivo inválido avisa', (
    tester,
  ) async {
    var next = ('/tmp/a.mp3', 'Novo fundo.mp3');
    await pump(tester, pick: () async => next);
    await tester.tap(find.byKey(const Key('fundos-import')));
    await tester.pumpAndSettle();
    expect(storage.userFiles, contains('Novo fundo.mp3'));
    expect(find.text('Novo Fundo'), findsOneWidget);
    next = ('/tmp/a.pdf', 'doc.pdf');
    await tester.tap(find.byKey(const Key('fundos-import-inline')));
    await tester.pumpAndSettle();
    expect(find.text('fundos.invalidFile'), findsOneWidget);
    expect(storage.userFiles, isNot(contains('doc.pdf')));
  });

  testWidgets('importar cancelado não faz nada', (tester) async {
    await pump(tester, pick: () async => null);
    await tester.tap(find.byKey(const Key('fundos-import')));
    await tester.pumpAndSettle();
    expect(storage.userFiles, ['meu-fundo.mp3']);
  });

  testWidgets('renomear e apagar pelo menu da faixa', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('fundo-menu-system:03-apelo.mp3')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('fundo-menu-rename')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('fundos-rename-field')),
      'Apelo final',
    );
    await tester.tap(find.byKey(const Key('fundos-rename-save')));
    await tester.pumpAndSettle();
    expect(find.text('Apelo final'), findsOneWidget);

    await tester.tap(find.byKey(const Key('fundo-menu-system:03-apelo.mp3')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('fundo-menu-rename')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('common.cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Apelo final'), findsOneWidget);

    await tester.tap(find.byKey(const Key('fundo-menu-system:03-apelo.mp3')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('fundo-menu-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('common.cancel'));
    await tester.pumpAndSettle();
    expect(storage.systemFiles, contains('03-apelo.mp3'));

    await tester.tap(find.byKey(const Key('fundo-menu-system:03-apelo.mp3')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('fundo-menu-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('fundos-delete-confirm')));
    await tester.pumpAndSettle();
    expect(storage.systemFiles, isNot(contains('03-apelo.mp3')));
    expect(find.byKey(const Key('fundo-download-apelo')), findsOneWidget);
  });

  testWidgets('apagar fundo do usuário usa a mensagem própria', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('fundos-user-header')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('fundo-menu-user:meu-fundo.mp3')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('fundo-menu-delete')));
    await tester.pumpAndSettle();
    expect(find.text('fundos.deleteUserMessage'), findsOneWidget);
  });

  testWidgets('listas vazias e sem padrões a baixar', (tester) async {
    storage = FakeFundosStorage(user: []);
    c = FundosController(storage: storage, playerFactory: () => player);
    await pump(tester);
    expect(find.text('fundos.emptySystem'), findsOneWidget);
    await tester.tap(find.byKey(const Key('fundos-user-header')));
    await tester.pumpAndSettle();
    expect(find.text('fundos.emptyUser'), findsOneWidget);
    final all = tester.widget<ButtonStyleButton>(
      find.byKey(const Key('fundos-user-all')),
    );
    expect(all.onPressed, isNull);
  });

  testWidgets('web: módulo indisponível', (tester) async {
    await pump(
      tester,
      controller: FundosController(storage: null, playerFactory: () => player),
    );
    expect(find.text('fundos.unsupported'), findsOneWidget);
    expect(find.byKey(const Key('fundos-import')), findsNothing);
  });
}
