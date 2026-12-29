import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:louvorja_piano_mobile/core/services/dlna/stage_slide_painter.dart';
import 'package:louvorja_piano_mobile/presentation/hymns/stage_customization_sheet.dart';
// ignore: depend_on_referenced_packages
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

class _FakePathProvider extends PathProviderPlatform {
  final String basePath;
  _FakePathProvider(this.basePath);

  @override
  Future<String?> getApplicationDocumentsPath() async => basePath;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory docs;

  setUp(() async {
    docs = await Directory.systemTemp.createTemp('stage_a11y');
    PathProviderPlatform.instance = _FakePathProvider(docs.path);
  });

  tearDown(() async {
    if (await docs.exists()) await docs.delete(recursive: true);
  });

  testWidgets('sliders do palco expõem rótulo de acessibilidade', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StageCustomizationSheet(
            module: StageModule.bible,
            initial: const StageSettings(),
            onApply: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    final handle = tester.ensureSemantics();
    try {
      const labels = [
        'stage.a11yFontSize',
        'stage.a11yBibleFontSize',
        'stage.a11yShadowIntensity',
        'stage.a11yShadowSpread',
        'stage.a11yBoxOpacity',
      ];
      for (final label in labels) {
        expect(
          find.bySemanticsLabel(label),
          findsOneWidget,
          reason: 'faltou Semantics $label',
        );
      }
    } finally {
      handle.dispose();
    }
  });
}
