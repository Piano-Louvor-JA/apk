/// Arquivos dos fundos musicais no celular: padrões baixados da API e
/// fundos importados pelo usuário, cada um na sua pasta, mais os nomes
/// personalizados. Offline-first: tudo fica nos documentos do app.
library;

import 'fundos_manifest.dart';

abstract class FundosStorage {
  /// Arquivos padrões já baixados (nomes de arquivo).
  Future<Set<String>> listSystem();

  /// Fundos do usuário (nomes de arquivo), em ordem alfabética.
  Future<List<String>> listUser();

  Future<String> systemPath(String fileName);
  Future<String> userPath(String fileName);

  /// Baixa um padrão; `isCancelled` interrompe e não deixa arquivo pela metade.
  Future<void> downloadSystem(
    FundoDefault item, {
    bool Function()? isCancelled,
  });

  /// Copia o arquivo escolhido para a pasta do usuário; devolve o nome final.
  Future<String> importUser(String sourcePath, String fileName);

  Future<void> deleteSystem(String fileName);
  Future<void> deleteUser(String fileName);

  Future<Map<String, String>> loadLabels();
  Future<void> saveLabels(Map<String, String> labels);
}

class FundosDownloadCancelled implements Exception {
  const FundosDownloadCancelled();
}
