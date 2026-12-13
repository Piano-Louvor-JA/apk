/// Acentos de cor selecionáveis pelo usuário.
///
/// PG-021 (EM-1): fonte canônica é o catálogo JSON
/// `pianolouvorja/web packages/shared/tokens/tokens.json` (v1.0.0), gerado
/// para Dart em `generated/ds_tokens.dart`. Esta classe é a API pública do
/// apk e delega ao artefato gerado — equivalência 1:1 garantida por
/// `test/app/theme/tokens_sync_test.dart`.
///
/// Acertos unificados = união (EM-2): o apk mantém os 10 acentos
/// (⊇ 4 do web/app); nada é removido.
library;

import 'generated/ds_tokens.dart' as ds;

/// Representa um acento de cor (alias do tipo canônico gerado).
typedef AccentColor = ds.AccentColor;

/// Todos os acentos disponíveis.
abstract final class AppAccents {
  static const AccentColor defaultAccent = ds.DsAccents.defaultAccent;

  static const AccentColor azure = ds.DsAccents.azure;
  static const AccentColor sky = ds.DsAccents.sky;
  static const AccentColor teal = ds.DsAccents.teal;
  static const AccentColor emerald = ds.DsAccents.emerald;
  static const AccentColor apricot = ds.DsAccents.apricot;
  static const AccentColor orange = ds.DsAccents.orange;
  static const AccentColor coral = ds.DsAccents.coral;
  static const AccentColor rose = ds.DsAccents.rose;
  static const AccentColor violet = ds.DsAccents.violet;
  static const AccentColor slate = ds.DsAccents.slate;

  /// Lista de todos os acentos na ordem exata do catálogo canônico.
  static const List<AccentColor> all = ds.DsAccents.all;

  /// Busca acento por ID.
  static AccentColor byId(String id) => ds.DsAccents.byId(id);
}
