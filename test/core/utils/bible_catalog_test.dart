import 'package:flutter_test/flutter_test.dart';
import 'package:louvorja_piano_mobile/core/utils/bible_catalog.dart';
import 'package:louvorja_piano_mobile/domain/entities/bible_book.dart';
import 'package:louvorja_piano_mobile/domain/entities/bible_version.dart';
import 'package:louvorja_piano_mobile/domain/repositories/bible_repository.dart';
import 'package:louvorja_piano_mobile/presentation/bible/bloc/bible_bloc.dart';

/// Como o catálogo em inglês da API: ids 200+ para a WEBP e 2100+ para a KJV.
class _EnglishBible implements BibleRepository {
  @override
  Future<List<BibleBook>> getBooks() async => [
    for (final base in [200, 2100])
      for (final (i, name) in ['Genesis', 'Exodus'].indexed)
        BibleBook(
          id: base + i,
          name: name,
          abbreviation: name.substring(0, 3),
          chapters: 40,
          bookNumber: i + 1,
        ),
  ];

  @override
  Future<List<BibleVersion>> getVersions() async => const [
    BibleVersion(id: 100, name: 'World English Bible', abbreviation: 'WEBP'),
    BibleVersion(id: 201, name: 'King James Version', abbreviation: 'KJV'),
  ];

  @override
  Future<Map<String, String>> getChapter(int v, int b, int c) async => {
    '1': '$v/$b/$c',
  };
}

void main() {
  test('inglês e espanhol têm Bíblia própria; os demais usam português', () {
    expect(BibleCatalog.languageOf('en'), 'en');
    expect(BibleCatalog.languageOf('es'), 'es');
    expect(BibleCatalog.languageOf('fr'), 'pt');
  });

  test('livros não se repetem e trocar de versão mantém o livro', () async {
    final bloc = BibleBloc(_EnglishBible());
    addTearDown(bloc.close);
    Future<BibleLoaded> send(BibleEvent event) {
      final next = bloc.stream.firstWhere((s) => s is BibleLoaded);
      bloc.add(event);
      return next.then((s) => s as BibleLoaded);
    }

    expect((await send(BibleBootstrap())).books.map((b) => b.id), [200, 201]);
    await send(const BibleSelectBook(201));

    final kjv = await send(const BibleSelectVersion(201));
    expect(kjv.books.map((b) => b.id), [2100, 2101]);
    expect(kjv.selectedBook?.name, 'Exodus');
    expect(kjv.verses['1'], '201/2101/1');

    // Item da liturgia salvo com o livro de outra versão.
    expect((await send(const BibleSelectBook(200))).selectedBookId, 2100);
  });
}
