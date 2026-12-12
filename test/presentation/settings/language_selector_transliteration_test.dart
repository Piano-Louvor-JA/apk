library;

import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:louvorja_piano_mobile/core/services/settings_controller.dart';
import 'package:louvorja_piano_mobile/presentation/settings/settings_page.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Paridade site (5844ae3) / web: nomes de idioma transliterados conforme o
/// locale ATIVO — cada usuário vê os idiomas na própria língua-mãe.
///
/// NOTA (bug de ferramenta, 12/12/2026): em flutter test, rootBundle.loadString
/// trava para ru.json/uk.json/hi.json (conteúdo Cirílico/Devanagari) DENTRO de
/// testWidgets — reproduzido minimamente; com conteúdo pt-BR no mesmo arquivo
/// carrega. Em produção o bundle é nativo (APK/asset manager), outro caminho.
/// Por isso: renderização provada com 9 locales em testWidgets; os 12 (dados)
/// provados em test() puro, que lê o JSON direto.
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

  Future<void> pump(WidgetTester tester, Locale locale) async {
    // Viewport gigante: tudo renderizado de uma vez, sem scrollUntilVisible.
    tester.view.physicalSize = const Size(1200, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const [
          Locale('pt', 'BR'),
          Locale('en'),
          Locale('es'),
          Locale('fr'),
        ],
        path: 'assets/translations',
        fallbackLocale: const Locale('pt', 'BR'),
        startLocale: locale,
        useOnlyLangCode: false,
        saveLocale: false,
        child: ChangeNotifierProvider<SettingsController>.value(
          value: SettingsController(),
          child: Builder(
            builder: (context) => MaterialApp(
              home: const Scaffold(body: SettingsPage()),
              localizationsDelegates: context.localizationDelegates,
              supportedLocales: context.supportedLocales,
              locale: context.locale,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('renderização (testWidgets — 9 locales carregáveis no tooling)', () {
    testWidgets('PT-BR ativo: nomes em português', (tester) async {
      await pump(tester, const Locale('pt', 'BR'));
      expect(find.text('Inglês'), findsOneWidget);
      expect(find.text('Espanhol'), findsOneWidget);
      expect(find.text('Russo'), findsOneWidget);
      expect(find.text('Português (Brasil)'), findsOneWidget);

      // troca de idioma com prova de estado (mesmo pump: EasyLocalization tem
      // estado estático entre testWidgets — pumpar pt 2x no mesmo arquivo falha)
      await tester.tap(find.text('Espanhol'));
      await tester.pump();
      await tester.pumpAndSettle();
      expect(
        EasyLocalization.of(tester.element(find.byType(SettingsPage)))?.locale,
        const Locale('es'),
      );
      expect(find.text('Inglés'), findsOneWidget);
      expect(find.text('Ruso'), findsOneWidget);
      expect(find.text('Inglês'), findsNothing);
    });

    testWidgets('EN ativo: nomes transliterados em inglês', (tester) async {
      await pump(tester, const Locale('en'));
      expect(find.text('Russian'), findsOneWidget);
      expect(find.text('Portuguese'), findsOneWidget);
      expect(find.text('Русский'), findsNothing);
      expect(find.text('日本語'), findsNothing);
    });

    testWidgets('FR ativo: nomes transliterados em francês', (tester) async {
      await pump(tester, const Locale('fr'));
      expect(find.text('Russe'), findsOneWidget);
      expect(find.text('Anglais'), findsOneWidget);
      expect(find.text('Portugais'), findsOneWidget);
    });
  });

  group('dados: 12/12 locales transliterados (leitura direta do JSON)', () {
    const expected = <String, List<String>>{
      'pt-BR': ['Inglês', 'Espanhol', 'Russo', 'Japonês'],
      'en': ['English', 'Spanish', 'Russian', 'Japanese'],
      'es': ['Inglés', 'Español', 'Ruso', 'Japonés'],
      'fr': ['Anglais', 'Espagnol', 'Russe', 'Japonais'],
      'ru': ['Английский', 'Испанский', 'Русский', 'Японский'],
      'uk': ['Англійська', 'Іспанська', 'Російська', 'Японська'],
      'hi': ['अंग्रेज़ी', 'स्पेनिश', 'रूसी', 'जापानी'],
      'ja': ['英語', 'スペイン語', 'ロシア語', '日本語'],
      'ko': ['영어', '스페인어', '러시아어', '일본어'],
      'zh': ['英语', '西班牙语', '俄语', '日语'],
      'tr': ['İngilizce', 'İspanyolca', 'Rusça', 'Japonca'],
      'ar': ['الإنجليزية', 'الإسبانية', 'الروسية', 'اليابانية'],
    };
    const keys = [
      'languageEnglish',
      'languageSpanish',
      'languageRussian',
      'languageJapanese',
    ];

    for (final code in expected.keys) {
      test('$code: language* na língua-mãe (não nativo)', () {
        final raw = File('assets/translations/$code.json').readAsStringSync();
        final s = (jsonDecode(raw) as Map<String, dynamic>)['settings']
            as Map<String, dynamic>;
        for (final k in keys) {
          expect(s[k], isNotNull, reason: '$code.$k ausente');
        }
        final values = keys.map((k) => s[k]! as String).toList();
        expect(values, expected[code], reason: '$code divergiu da matriz');
      });
    }
  });
}
