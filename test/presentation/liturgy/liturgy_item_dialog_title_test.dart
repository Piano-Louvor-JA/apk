import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:louvorja_piano_mobile/domain/entities/liturgy_item.dart';
import 'package:louvorja_piano_mobile/presentation/liturgy/widgets/liturgy_item_dialog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    // Keys de tradução cruas (sem bundle no teste) esticam os Rows do dialog —
    // overflow de layout é ruído AQUI, não comportamento sob teste.
    final original = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exceptionAsString().contains('RenderFlex overflowed')) return;
      original?.call(details);
    };
  });

  Future<void> pumpDialog(
    WidgetTester tester, {
    LiturgyItem? existing,
    required ValueChanged<LiturgyItem> onSubmit,
  }) async {
    await tester.binding.setSurfaceSize(const Size(1080, 1920));
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaleFactor: 0.5),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (ctx) => Center(
              child: ElevatedButton(
                onPressed: () => showLiturgyItemDialog(
                  ctx,
                  existing: existing,
                  onSubmit: onSubmit,
                ),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pump(const Duration(milliseconds: 600));
  }

  testWidgets('editar permite apagar observações sem perder o item', (
    tester,
  ) async {
    LiturgyItem? saved;
    const existing = LiturgyItem(
      id: 'nota',
      type: LiturgyItemType.annotation,
      name: 'Aviso',
      notes: 'Lembrete anterior',
    );
    await pumpDialog(tester, existing: existing, onSubmit: (i) => saved = i);
    await tester.enterText(
      find.byWidgetPredicate(
        (w) => w is TextField && w.controller?.text == 'Lembrete anterior',
      ),
      '',
    );
    tester.testTextInput.hide();
    await tester.ensureVisible(find.byType(FilledButton).last);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byType(FilledButton).last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(saved, isNotNull);
    expect(saved!.notes ?? '', isEmpty);
  });

  testWidgets('editar preserva dados e segundos do contrato desktop', (
    tester,
  ) async {
    LiturgyItem? saved;
    const existing = LiturgyItem(
      id: 'desktop',
      type: LiturgyItemType.music,
      name: 'Hino',
      musicId: 42,
      done: true,
      durationMs: 183000,
      musicMode: 'instrumental',
      filePaths: ['a.png', 'b.png'],
      startTime: '09:00',
      endTime: '10:00',
    );
    await pumpDialog(tester, existing: existing, onSubmit: (i) => saved = i);
    await tester.ensureVisible(find.byType(FilledButton).last);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byType(FilledButton).last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(saved?.done, isTrue);
    expect(saved?.durationMs, 183000);
    expect(saved?.musicMode, 'instrumental');
    expect(saved?.filePaths, ['a.png', 'b.png']);
    expect(saved?.startTime, '09:00');
  });

  testWidgets(
    'edição de música importada: subtitle vazio + name preenchido → save usa name',
    (tester) async {
      LiturgyItem? saved;
      const existing = LiturgyItem(
        id: '1',
        type: LiturgyItemType.music,
        name: 'Hino Importado',
        subtitle: '',
        musicId: 42,
      );
      await pumpDialog(tester, existing: existing, onSubmit: (i) => saved = i);

      await tester.ensureVisible(find.byType(FilledButton).last);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byType(FilledButton).last, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 300));

      expect(saved, isNotNull);
      expect(saved!.name, 'Hino Importado');
    },
  );

  testWidgets(
    'edição com name vazio e subtitle preenchido → cascata subtitle → name (app a60ddfd)',
    (tester) async {
      LiturgyItem? saved;
      const existing = LiturgyItem(
        id: '2',
        type: LiturgyItemType.music,
        name: '',
        subtitle: 'Título do .slja',
        musicId: 43,
      );
      await pumpDialog(tester, existing: existing, onSubmit: (i) => saved = i);

      await tester.ensureVisible(find.byType(FilledButton).last);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byType(FilledButton).last, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 300));

      expect(saved, isNotNull);
      expect(saved!.name, 'Título do .slja');
    },
  );

  testWidgets('chips de tipo do item são botões selecionáveis', (tester) async {
    const existing = LiturgyItem(
      id: 'musica',
      type: LiturgyItemType.music,
      name: 'Hino',
      musicId: 1,
    );
    await pumpDialog(tester, existing: existing, onSubmit: (_) {});
    final handle = tester.ensureSemantics();
    try {
      final chip = find.text('liturgy.types.music');
      expect(chip, findsWidgets);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              w.properties.button == true &&
              w.properties.selected == true,
        ),
        findsWidgets,
      );
    } finally {
      handle.dispose();
    }
  });
}
