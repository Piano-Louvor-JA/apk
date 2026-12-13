// PG-021 RF-07 — Semantics ampliado: sliders da customização de palco
// precisam de rótulo para TalkBack (antes mudos). O slider continua sendo
// o widget interativo; o Semantics pai fornece o label.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:louvorja_piano_mobile/core/services/dlna/stage_slide_painter.dart';
import 'package:louvorja_piano_mobile/presentation/hymns/stage_customization_sheet.dart';

StageSettings _initial() => StageSettings(
      backgroundColor: const Color(0xFF0A0E1A),
      fontSize: 96,
      textAlign: 'center',
      textVerticalAlign: 'middle',
    );

Future<void> _pumpSheet(
  WidgetTester tester, {
  StageModule module = StageModule.hymns,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: StageCustomizationSheet(
          module: module,
          initial: _initial(),
          onApply: (_) {},
        ),
      ),
    ),
  );
  await tester.pump();
}

Finder _labeled(String label) => find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.label == label,
    );

void main() {
  testWidgets('slider de tamanho de fonte tem rótulo Semantics (RF-07)',
      (tester) async {
    await _pumpSheet(tester);
    final label = _labeled('Tamanho da fonte');
    await tester.scrollUntilVisible(
      label,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    expect(label, findsOneWidget);
    // O slider interativo continua presente dentro do Semantics rotulado.
    expect(
      find.ancestor(of: find.byType(Slider), matching: label),
      findsWidgets,
    );
  });

  testWidgets('módulo Bíblia: slider próprio com rótulo (RF-07)',
      (tester) async {
    await _pumpSheet(tester, module: StageModule.bible);
    final label = _labeled('Tamanho da fonte (Bíblia)');
    await tester.scrollUntilVisible(
      label,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    expect(label, findsOneWidget);
  });
}
