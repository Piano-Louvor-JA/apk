library;

import 'package:louvorja_piano_mobile/core/utils/scripture_format.dart';
import 'package:louvorja_piano_mobile/domain/entities/bible_book.dart';
import 'package:louvorja_piano_mobile/domain/entities/bible_version.dart';

/// Regras do catálogo da Bíblia (paridade com `bible-catalog.ts` do desktop).
abstract final class BibleCatalog {
  static const _bookBase = 2000;
  static const _versionBase = 200;
  static const _bookStride = 100;
  static const _maxVersion = 213;

  /// Idioma das Bíblias para o idioma do app; os demais usam as em português.
  static String languageOf(String languageCode) =>
      const {'en', 'es'}.contains(languageCode) ? languageCode : 'pt';

  /// Versão dona do livro, ou null quando ele é o comum às versões antigas.
  static int? _versionIdForBook(int bookId) {
    final offset = bookId - _bookBase;
    if (offset < 0) return null;
    final versionId = _versionBase + offset ~/ _bookStride;
    return versionId > _maxVersion ? null : versionId;
  }

  /// O catálogo traz os livros de todas as versões do idioma; devolve só os da
  /// versão pedida.
  static List<BibleBook> booksForVersion(List<BibleBook> books, int versionId) {
    final owner = versionId >= _versionBase ? versionId : null;
    return books.where((b) => _versionIdForBook(b.id) == owner).toList();
  }

  static int? defaultVersionId(List<BibleVersion> versions) =>
      ScriptureFormat.pickDefaultVersionId([
        for (final v in versions)
          BibleVersionDef(id: v.id, abbreviation: v.abbreviation, name: v.name),
      ], null);
}
