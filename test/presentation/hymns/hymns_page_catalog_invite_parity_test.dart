library;

import 'dart:convert';
import 'dart:io';
import 'dart:ui' show ImageFilter, TileMode;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:louvorja_piano_mobile/core/errors/louvorja_api_exception.dart';
import 'package:louvorja_piano_mobile/data/datasources/local/catalog_cache.dart';
import 'package:louvorja_piano_mobile/data/repositories/hymn_repository_impl.dart';
import 'package:louvorja_piano_mobile/domain/entities/album_category.dart';
import 'package:louvorja_piano_mobile/domain/entities/album.dart';
import 'package:louvorja_piano_mobile/domain/entities/bible_book.dart';
import 'package:louvorja_piano_mobile/domain/entities/bible_version.dart';
import 'package:louvorja_piano_mobile/domain/entities/hymn.dart';
import 'package:louvorja_piano_mobile/domain/repositories/louvorja_api_client.dart';
import 'package:louvorja_piano_mobile/presentation/hymns/bloc/hymns_bloc.dart';
import 'package:louvorja_piano_mobile/presentation/hymns/hymns_page.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

/// Testes de paridade de ESSÊNCIA do convite de catálogo — SPEC
/// SPEC-CATALOG-INVITE-PARITY v1.0.0 (D2, AC-A1 e AC-A2).
///
/// AC-A3 (CTA dispara HymnsSeePortugueseRequested e o convite some) já é
/// coberto em `hymns_page_catalog_invite_test.dart` ("botão Ver em
/// Português troca só o catálogo"). AC-A4 (404 → convite; erro de rede →
/// HymnsError) já é coberto em
/// `bloc/hymns_bloc_catalog_invite_test.dart`.

/// Loader inline do JSON real (padrão dos outros widget tests).
class _Translations extends AssetLoader {
  const _Translations();
  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async =>
      (jsonDecode(File('assets/translations/en.json').readAsStringSync())
              as Map)
          .cast<String, dynamic>();
}

/// 404 enquanto o prefixo != pt (idioma sem catálogo). Quando o bloc pede o
/// preview pt-BR (override do prefixo para 'pt'), entrega catálogo com capas
/// — a menos que [previewFails] esteja ligado (backdrop cai no mockup).
class _ApiInvitePreview implements LouvorjaApiClient {
  _ApiInvitePreview({this.previewFails = false});

  final bool previewFails;

  @override
  String languagePrefix = 'it';

  @override
  Future<List<AlbumCategory>> fetchCategories() async {
    if (languagePrefix != 'pt') {
      throw const LouvorjaApiException('errors.notFound', 'sem catalogo');
    }
    if (previewFails) {
      throw const LouvorjaApiException('errors.connection', 'sem preview');
    }
    return const [
      AlbumCategory(
        id: 1,
        name: 'Vozes',
        albums: [
          Album(id: 11, name: 'Athus', coverUrl: 'z/athus.jpg'),
          Album(id: 12, name: 'Arautos', coverUrl: 'z/arautos.jpg'),
          Album(id: 13, name: 'Sem capa'),
        ],
      ),
    ];
  }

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
  String resolveMediaUrl(String p) => p;
  @override
  Future<List<BibleBook>> fetchBibleBooks() async => const [];
  @override
  Future<List<BibleVersion>> fetchBibleVersions() async => const [];
  @override
  Future<Map<String, String>> fetchBibleChapter(int v, int b, int c) async =>
      {};
}

Future<void> _pump(WidgetTester tester, HymnsBloc bloc) async {
  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const [Locale('en')],
      path: 'assets/translations',
      assetLoader: const _Translations(),
      startLocale: const Locale('en'),
      saveLocale: false,
      child: Builder(
        builder: (context) => MaterialApp(
          localizationsDelegates: context.localizationDelegates,
          supportedLocales: context.supportedLocales,
          locale: context.locale,
          home: HymnsPage(testBloc: bloc),
        ),
      ),
    ),
  );
  // Sem pumpAndSettle: animações contínuas nunca assentam (pitfall da suite).
  await tester.pump(const Duration(seconds: 1));
  await tester.pump();
  await tester.pump();
}

void main() {
  // AC-A1: backdrop = preview real NÃO funcional: ImageFiltered blur 5 +
  // IgnorePointer + ExcludeSemantics, tudo sob a chave do convite.
  testWidgets(
    'AC-A1: convite com backdrop desfocado, nao interativo e oculto a '
    'leitores de tela',
    (tester) async {
      final repo = HymnRepositoryImpl(
        _ApiInvitePreview(),
        CatalogCache.noop(),
      );
      final bloc = HymnsBloc(repo);
      bloc.add(HymnsLoadRequested());

      await _pump(tester, bloc);

      final invite = find.byKey(const Key('hymns-catalog-invite'));
      expect(invite, findsOneWidget);

      // ImageFiltered com blur sigma 5 (ImageFilter.blur implementa ==).
      final blurFive = ImageFilter.blur(
        sigmaX: 5,
        sigmaY: 5,
        tileMode: TileMode.decal,
      );
      final blurred = find.descendant(
        of: invite,
        matching: find.byWidgetPredicate(
          (w) => w is ImageFiltered && w.imageFilter == blurFive,
        ),
      );
      expect(blurred, findsOneWidget);

      // Backdrop inteiro atrás de IgnorePointer(ignoring) + ExcludeSemantics.
      // (Há outros ExcludeSemantics na página — ex. badges — por isso o
      // ancestor-of: o que importa é o que envolve o backdrop blurado.)
      expect(
        find.ancestor(of: blurred, matching: find.byType(ExcludeSemantics)),
        findsWidgets,
      );
      expect(
        find.ancestor(
          of: blurred,
          matching: find.byWidgetPredicate(
            (w) => w is IgnorePointer && w.ignoring,
          ),
        ),
        findsWidgets,
      );
    },
  );

  // AC-A2: preview pt-BR não vazio → capas reais (CachedNetworkImage) no
  // backdrop; preview vazio/falho → mockup estático de 12 cards.
  testWidgets(
    'AC-A2: preview nao vazio renderiza capas reais no backdrop',
    (tester) async {
      final repo = HymnRepositoryImpl(
        _ApiInvitePreview(),
        CatalogCache.noop(),
      );
      final bloc = HymnsBloc(repo);
      bloc.add(HymnsLoadRequested());

      await _pump(tester, bloc);

      // Dois álbuns com coverUrl → duas CachedNetworkImage (a terceira capa
      // fica no placeholder gradiente, sem rede).
      expect(
        find.descendant(
          of: find.byKey(const Key('hymns-catalog-invite')),
          matching: find.byType(CachedNetworkImage),
        ),
        findsNWidgets(2),
      );
      // Nome do álbum real do preview visível atrás do convite.
      expect(find.text('Athus'), findsOneWidget);
      // Mockup NÃO é usado quando o preview carrega.
      expect(find.text('Hinários'), findsNothing);
    },
  );

  testWidgets(
    'AC-A2: preview vazio/falho cai no mockup estatico (sem capas)',
    (tester) async {
      final repo = HymnRepositoryImpl(
        _ApiInvitePreview(previewFails: true),
        CatalogCache.noop(),
      );
      final bloc = HymnsBloc(repo);
      bloc.add(HymnsLoadRequested());

      await _pump(tester, bloc);

      // Fallback: mockup estático — título "Hinários" + 12 capas gradientes,
      // nenhuma imagem de rede.
      expect(find.text('Hinários'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('hymns-catalog-invite')),
          matching: find.byType(CachedNetworkImage),
        ),
        findsNothing,
      );
      // ≥8 (não 12): ListView do mockup é lazy — só as linhas visíveis no
      // viewport de 600x800 do teste são construídas.
      expect(
        find.descendant(
          of: find.byKey(const Key('hymns-catalog-invite')),
          matching: find.byIcon(TablerIcons.music),
        ),
        findsAtLeastNWidgets(8),
      );
    },
  );
}
