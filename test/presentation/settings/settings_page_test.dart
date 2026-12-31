library;

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:louvorja_piano_mobile/core/services/settings_controller.dart';
import 'package:louvorja_piano_mobile/presentation/settings/settings_page.dart';
import 'package:louvorja_piano_mobile/presentation/settings/widgets/language_select.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _subject(SettingsController controller) {
  return ChangeNotifierProvider<SettingsController>.value(
    value: controller,
    child: const MaterialApp(home: SettingsPage()),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    const channel = MethodChannel('dev.fluttercommunity.plus/package_info');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          channel,
          (_) async => <String, dynamic>{
            'appName': 'LouvorJA PIANO',
            'packageName': 'com.louvorja.piano.mobile',
            'version': '0.1.0-alpha',
            'buildNumber': '1',
            'buildSignature': '',
            'installerStore': null,
          },
        );
  });

  testWidgets('Android mostra o botão; iPhone/iPad remete à App Store', (
    tester,
  ) async {
    await tester.pumpWidget(_subject(SettingsController()));
    await tester.pumpAndSettle();
    expect(find.text('Verificar atualização'), findsOneWidget);

    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_subject(SettingsController()));
    await tester.pumpAndSettle();
    expect(
      find.text('No iPhone e no iPad, as atualizações chegam pela App Store.'),
      findsOneWidget,
    );
    expect(find.text('Verificar atualização'), findsNothing);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('renderiza todas as configurações', (tester) async {
    await tester.pumpWidget(_subject(SettingsController()));
    await tester.pumpAndSettle();

    expect(find.byType(SettingsPage), findsOneWidget);
    expect(find.byType(Slider), findsNWidgets(2));
    expect(find.byKey(const Key('theme-dark')), findsOneWidget);
  });

  testWidgets('controles de tema acionam callbacks reais', (tester) async {
    final controller = SettingsController();
    await tester.pumpWidget(_subject(controller));
    await tester.pumpAndSettle();

    // IconButton dark
    await tester.tap(find.byKey(const Key('theme-dark')));
    await tester.pump();
    expect(controller.themeMode, ThemeMode.dark);

    // IconButton light
    await tester.tap(find.byKey(const Key('theme-light')));
    await tester.pump();
    expect(controller.themeMode, ThemeMode.light);

    // Slider orbital -> arrastar para o centro (system = 50)
    final slider = find.byKey(const Key('theme-orbital-slider'));
    await tester.drag(slider, const Offset(50, 0));
    await tester.pump();
    expect(controller.themeMode, ThemeMode.system);
  });

  test('cada idioma aparece uma vez e tem tradução no app', () {
    final codes = [
      for (final (locale, _) in LanguageSelect.languages) locale.languageCode,
    ];
    expect(codes.toSet(), hasLength(codes.length));

    final files = Directory('assets/translations')
        .listSync()
        .where((f) => f.path.endsWith('.json'))
        .map((f) => f.uri.pathSegments.last.split(RegExp('[-.]')).first)
        .toSet();
    expect(codes.toSet(), files);
  });

  testWidgets('select de idioma troca para o idioma escolhido', (tester) async {
    Locale? chosen;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LanguageSelect(
            locale: const Locale('pt', 'BR'),
            onChanged: (value) => chosen = value,
          ),
        ),
      ),
    );
    await tester.tap(find.byType(LanguageSelect));
    await tester.pumpAndSettle();
    final polish = find.text('settings.languagePolish');
    await tester.scrollUntilVisible(
      polish,
      80,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(polish);
    await tester.pumpAndSettle();

    // Antes, o primeiro "Polski" da lista mudava o app para hindi.
    expect(chosen, const Locale('pl'));
  });

  testWidgets('acento, interação e glass acionam callbacks reais', (
    tester,
  ) async {
    final controller = SettingsController();
    await tester.pumpWidget(_subject(controller));
    await tester.pumpAndSettle();

    final azure = find.byKey(const Key('accent-azure'));
    await tester.ensureVisible(azure);
    await tester.tap(azure);
    await tester.pump();
    expect(controller.accent, AccentKey.azure);

    final soft = find.byKey(const Key('interaction-soft'));
    await tester.ensureVisible(soft);
    await tester.tap(soft);
    await tester.pump();
    expect(controller.interaction, InteractionKey.soft);

    final glass = find.byKey(const Key('glass-intensity'));
    await tester.ensureVisible(glass);
    await tester.drag(glass, const Offset(80, 0));
    expect(controller.glassIntensity, isNot(60));
  });
}
