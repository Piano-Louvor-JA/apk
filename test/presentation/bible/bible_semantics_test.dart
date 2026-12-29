import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show SemanticsFlag;
import 'package:flutter_test/flutter_test.dart';
import 'package:louvorja_piano_mobile/data/datasources/local/catalog_cache.dart';
import 'package:louvorja_piano_mobile/data/repositories/bible_repository_impl.dart';
import 'package:louvorja_piano_mobile/domain/entities/album_category.dart';
import 'package:louvorja_piano_mobile/domain/entities/bible_book.dart';
import 'package:louvorja_piano_mobile/domain/entities/bible_version.dart';
import 'package:louvorja_piano_mobile/domain/entities/hymn.dart';
import 'package:louvorja_piano_mobile/domain/repositories/louvorja_api_client.dart';
import 'package:louvorja_piano_mobile/presentation/bible/bible_page.dart';
import 'package:louvorja_piano_mobile/presentation/bible/bloc/bible_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockApi implements LouvorjaApiClient {
  @override
  String languagePrefix = 'pt';

  @override
  Future<List<BibleBook>> fetchBibleBooks() async => const [
    BibleBook(
      id: 1,
      name: 'Gênesis',
      abbreviation: 'Gn',
      chapters: 50,
      bookNumber: 1,
    ),
  ];

  @override
  Future<List<BibleVersion>> fetchBibleVersions() async => const [
    BibleVersion(id: 1, abbreviation: 'ARA', name: 'ARA'),
  ];

  @override
  Future<Map<String, String>> fetchBibleChapter(int v, int b, int c) async => {
    '1': 'No princípio',
    '2': 'E a terra',
  };

  @override
  Future<List<AlbumCategory>> fetchCategories() async => const [];
  @override
  Future<List<Hymn>> fetchAlbumHymns(int albumId) async => const [];
  @override
  Future<Hymn> fetchMusic(int musicId) async => Hymn(id: musicId);
  @override
  Future<List<Hymn>> fetchHymnal() async => const [];
  @override
  Future<List<Hymn>> fetchHymnal1996() async => const [];
  @override
  Future<List<Hymn>> fetchMusicIndex() async => const [];
  @override
  String resolveMediaUrl(String relativePath) => '';
}

class _Translations extends AssetLoader {
  const _Translations();
  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async =>
      (jsonDecode(File('assets/translations/pt-BR.json').readAsStringSync())
              as Map)
          .cast<String, dynamic>();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('livro, capítulo e versículo são botões selecionáveis', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final bloc = BibleBloc(BibleRepositoryImpl(_MockApi(), CatalogCache.noop()))
      ..add(BibleBootstrap());

    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const [Locale('pt', 'BR')],
        path: 'assets/translations',
        assetLoader: const _Translations(),
        startLocale: const Locale('pt', 'BR'),
        saveLocale: false,
        child: Builder(
          builder: (context) => MaterialApp(
            localizationsDelegates: context.localizationDelegates,
            supportedLocales: context.supportedLocales,
            locale: context.locale,
            home: BiblePage(testBloc: bloc),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 400));

    final handle = tester.ensureSemantics();
    try {
      final bookFinder = find.bySemanticsLabel('Gênesis');
      expect(bookFinder, findsOneWidget);
      final book = tester.getSemantics(bookFinder);
      expect(book.hasFlag(SemanticsFlag.isButton), isTrue);
      expect(book.hasFlag(SemanticsFlag.isSelected), isTrue);

      await tester.tap(find.text('Gn'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final chapter = tester.getSemantics(find.text('1').first);
      expect(chapter.hasFlag(SemanticsFlag.isButton), isTrue);

      expect(find.text('No princípio'), findsOneWidget);
      final verse = tester.getSemantics(find.text('No princípio'));
      expect(verse.hasFlag(SemanticsFlag.isButton), isTrue);
      expect(
        verse.label,
        contains('No princípio'),
        reason: 'o leitor de tela deve anunciar o texto do versículo',
      );
    } finally {
      handle.dispose();
    }
  });
}
