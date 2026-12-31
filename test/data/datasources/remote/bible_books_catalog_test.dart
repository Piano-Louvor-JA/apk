import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:louvorja_piano_mobile/data/datasources/remote/louvorja_api_impl.dart';
import 'package:louvorja_piano_mobile/domain/entities/bible_book.dart';

/// Resposta real da API para `{idioma}_bible_book` e `{idioma}_bible_version`.
final Map<String, dynamic> _catalog =
    jsonDecode(File('test/fixtures/bible/books_pt_es.json').readAsStringSync())
        as Map<String, dynamic>;

/// Capítulos por livro no cânon de 66 livros.
const _canon = [
  50, 40, 27, 36, 34, 24, 21, 4, 31, 24, 22, 25, 29, 36, 10, 13, 10, 42, //
  150, 31, 12, 8, 66, 52, 5, 48, 12, 14, 3, 9, 1, 4, 7, 3, 3, 3, 2, 14, 4,
  28, 16, 24, 21, 28, 16, 16, 13, 6, 6, 4, 4, 5, 3, 6, 4, 3, 1, 13, 5, 5, 3,
  5, 1, 1, 1, 22,
];

class _CatalogAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final rows = _catalog[options.uri.pathSegments.last];
    return ResponseBody(
      Stream.value(Uint8List.fromList(utf8.encode(jsonEncode(rows)))),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }
}

void main() {
  // pt e es têm catálogo próprio; os outros idiomas usam o português.
  const languages = [
    'pt', 'es', 'en', 'fr', 'ru', 'uk', 'it', 'nl', 'pl', 'tr', 'ja', 'ko', //
    'zh', 'ar', 'hi',
  ];

  for (final language in languages) {
    final source = language == 'es' ? 'es' : 'pt';
    test(
      '$language: 66 livros completos e na ordem (catálogo $source)',
      () async {
        final api = LouvorjaApiImpl.single(
          baseUrl: 'https://api.example.com/json_db',
          filesUrl: 'https://api.example.com/file',
          apiToken: 'token',
          languagePrefix: language,
        );
        api.dio.httpClientAdapter = _CatalogAdapter();

        final books = await api.fetchBibleBooks();
        final versions = await api.fetchBibleVersions();
        List<int> ids(String kind) => [
          for (final row in _catalog['${source}_bible_$kind'] as List)
            double.parse('${row['id_bible_$kind']}').toInt(),
        ];

        expect(books.map((b) => b.bookNumber), List.generate(66, (i) => i + 1));
        expect(books.map((b) => b.chapters), _canon);
        expect(books.map((b) => b.id), ids('book'));
        expect(books.map((b) => b.name.trim()).toSet(), hasLength(66));
        expect(books.every((b) => b.name.isNotEmpty), isTrue);
        expect(books.every((b) => b.abbreviation.isNotEmpty), isTrue);
        expect(
          books.where((b) => b.testament == BibleTestament.ot),
          hasLength(39),
        );
        expect(versions.map((v) => v.id), ids('version'));
        expect(versions.map((v) => v.id), isNot(contains(0)));
        expect(versions.every((v) => v.languageId == source), isTrue);
      },
    );
  }
}
