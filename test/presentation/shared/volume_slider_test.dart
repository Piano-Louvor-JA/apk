import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:louvorja_piano_mobile/core/services/hymn_volume.dart';
import 'package:louvorja_piano_mobile/presentation/shared/widgets/volume_slider.dart';

void main() {
  const key = Key('volume');
  late List<int> sent;
  Completer<void>? gate;

  setUp(() {
    sent = [];
    gate = null;
  });

  Future<void> pump(WidgetTester tester, int value) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 300,
            child: VolumeSlider(
              sliderKey: key,
              value: value,
              onSend: (v) async {
                sent.add(v);
                await gate?.future;
              },
            ),
          ),
        ),
      ),
    ),
  );

  double shown(WidgetTester tester) =>
      tester.widget<Slider>(find.byKey(key)).value;

  Future<TestGesture> drag(WidgetTester tester) async {
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(key)),
    );
    for (var i = 0; i < 20; i++) {
      await gesture.moveBy(const Offset(4, 0));
      await tester.pump(const Duration(milliseconds: 20));
    }
    return gesture;
  }

  testWidgets('o volume muda durante o arraste, sem inundar a conexão', (
    tester,
  ) async {
    await pump(tester, 20);
    final gesture = await drag(tester);

    // 20 passos em 400 ms: um envio a cada 100 ms.
    expect(sent.length, inInclusiveRange(3, 6));
    await gesture.up();
    await tester.pump();
    expect(sent.last, shown(tester));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('ao soltar, não volta ao valor antigo enquanto espera o eco', (
    tester,
  ) async {
    await pump(tester, 20);
    final gesture = await drag(tester);
    await gesture.up();
    await tester.pump();
    final chosen = sent.last;
    expect(chosen, greaterThan(20));

    // Eco atrasado de um valor do meio do arraste: ignora.
    await pump(tester, sent.first);
    expect(shown(tester), chosen);
    // Confirmado, volta a seguir o destino.
    await pump(tester, chosen);
    await pump(tester, 33);
    expect(shown(tester), 33);
  });

  testWidgets('sem confirmação, mostra o valor real depois do limite', (
    tester,
  ) async {
    await pump(tester, 20);
    final gesture = await drag(tester);
    await gesture.up();
    await tester.pump(const Duration(seconds: 3));
    expect(shown(tester), 20);
  });

  testWidgets('mudo acionado logo após soltar aparece na hora', (tester) async {
    await pump(tester, 20);
    final gesture = await drag(tester);
    await gesture.up();
    await tester.pump();
    await pump(tester, 0);
    expect(shown(tester), 0);
  });

  testWidgets('conexão lenta: um envio por vez e o último valor chega', (
    tester,
  ) async {
    gate = Completer<void>();
    await pump(tester, 20);
    final gesture = await drag(tester);
    await gesture.up();
    await tester.pump();
    expect(sent, hasLength(1));

    final chosen = shown(tester);
    final slow = gate!;
    gate = null;
    slow.complete();
    await tester.pump();
    expect(sent, hasLength(2));
    expect(sent.last, chosen);
    await tester.pumpWidget(const SizedBox());
  });

  test('retomar o hino usa o volume escolhido, não 100%', () {
    addTearDown(() => hymnVolume.value = 1);
    hymnVolume.value = 0.4;
    expect(effectiveHymnVolume, 0.4);
  });
}
