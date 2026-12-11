/// Fundos musicais padrões do sistema: mesma lista e mesmo caminho da API
/// do app desktop (`modulos/fundos-musicais/*.mp3`).
library;

class FundoDefault {
  const FundoDefault(this.id, this.title, this.fileName);

  final String id;
  final String title;
  final String fileName;

  /// Caminho relativo na API de arquivos (igual ao desktop).
  String get remotePath => '$fundosRemoteBase/$fileName';
}

const String fundosRemoteBase = 'modulos/fundos-musicais';

const List<FundoDefault> fundosDefaults = [
  FundoDefault('eu-me-rendo', 'Eu Me Rendo', '01-eu-me-rendo.mp3'),
  FundoDefault('apelo-2', 'Apelo 2', '02-apelo-2.mp3'),
  FundoDefault('apelo', 'Apelo', '03-apelo.mp3'),
  FundoDefault('apelo-oracao', 'Apelo Oração', '04-apelo-oracao.mp3'),
  FundoDefault(
    'colocando-insignias',
    'Colocando Insígnias',
    '05-colocando-insignias.mp3',
  ),
  FundoDefault('comecando-aqui', 'Começando Aqui', '06-comecando-aqui.mp3'),
  FundoDefault(
    'condecoracao-honra-bravura',
    'Condecoração Honra Bravura',
    '07-condecoracao-honra-bravura.mp3',
  ),
  FundoDefault('ele-e-arrais', 'Ele É Arrais', '08-ele-e-arrais.mp3'),
  FundoDefault('emocao-leve', 'Emoção Leve', '09-emocao-leve.mp3'),
  FundoDefault(
    'emocionante-crescente',
    'Emocionante Crescente',
    '10-emocionante-crescente.mp3',
  ),
  FundoDefault(
    'fogo-do-conselho',
    'Fogo do Conselho',
    '11-fogo-do-conselho.mp3',
  ),
  FundoDefault('instrumental', 'Instrumental', '12-instrumental.mp3'),
  FundoDefault('oceans', 'Oceans', '13-oceans.mp3'),
  FundoDefault('sons-do-ceu', 'Sons do Céu', '14-sons-do-ceu.mp3'),
  FundoDefault(
    'tudo-e-no-seu-tempo',
    'Tudo É no Seu Tempo',
    '15-tudo-e-no-seu-tempo.mp3',
  ),
];

/// Nome legível a partir do arquivo (igual ao desktop, sem renomear o arquivo).
String fundoLabelFromFileName(String fileName) {
  final base = fileName.replaceFirst(RegExp(r'\.[^.]+$'), '');
  final spaced = base
      .replaceAll(RegExp(r'[-_]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (spaced.isEmpty) return base.isEmpty ? fileName : base;
  return spaced.replaceAllMapped(
    RegExp(r'(^|\s)(\S)'),
    (m) => '${m[1]}${m[2]!.toUpperCase()}',
  );
}

/// Extensões de áudio que o player do celular toca.
const List<String> fundosAudioExtensions = [
  'mp3',
  'm4a',
  'aac',
  'wav',
  'ogg',
  'flac',
];
