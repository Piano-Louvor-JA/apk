library;

/// Um slide de letra — espelho do Media.js (Electron).
///
/// Cada estrofe tem timestamp de troca (modo cantado [time] e
/// instrumental [instrumentalTime]), imagem de fundo opcional e ordem.
/// Slide sem imagem herda a última definida (carry-over do Electron).
class LyricSlide {
  final String text;
  final Duration? time;
  final Duration? instrumentalTime;
  final String? imageUrl;
  final int order;

  /// RF-1 (SPEC v1.0.0): true quando a letra repete a anterior e o slide
  /// anterior NÃO era repetido (regra alternante do Delphi fmMusica.pas) —
  /// usado só para variar a cor do texto na projeção.
  final bool isRepeated;

  /// RF-2: linha vazia com timestamp real = pausa instrumental (mostra
  /// apenas o fundo, sem texto). Ghosts com time 00:00:00 são descartados.
  final bool isPause;

  /// RF-3: linha auxiliar da API (divisão de vozes: HOMENS:/MULHERES:...),
  /// exibida abaixo da letra na projeção.
  final String? auxLyric;

  const LyricSlide({
    required this.text,
    this.time,
    this.instrumentalTime,
    this.imageUrl,
    required this.order,
    this.isRepeated = false,
    this.isPause = false,
    this.auxLyric,
  });

  /// Slide-capa (índice 0): nome da música + imagem principal.
  /// Time 00:00:00 — igual Media.js.
  factory LyricSlide.cover({required String title, String? imageUrl}) =>
      LyricSlide(
        text: title,
        time: Duration.zero,
        instrumentalTime: Duration.zero,
        imageUrl: imageUrl,
        order: 0,
      );

  /// "00:00:08" ou "00:08" → Duration. Aceita null/vazio.
  ///
  /// A API pode entregar HH:MM:SS ou MM:SS dependendo do endpoint.
  static Duration? parseTime(dynamic raw) {
    if (raw is! String || raw.isEmpty) return null;
    // Numerico puro (segundos) — alguns endpoints devolvem assim.
    final asNum = num.tryParse(raw);
    if (asNum != null) return Duration(milliseconds: (asNum * 1000).round());
    final parts = raw.split(':');
    if (parts.length == 3) {
      final h = int.tryParse(parts[0]) ?? 0;
      final m = int.tryParse(parts[1]) ?? 0;
      final s = double.tryParse(parts[2]) ?? 0;
      return Duration(hours: h, minutes: m, milliseconds: (s * 1000).round());
    }
    if (parts.length == 2) {
      final m = int.tryParse(parts[0]) ?? 0;
      final s = double.tryParse(parts[1]) ?? 0;
      return Duration(minutes: m, milliseconds: (s * 1000).round());
    }
    return null;
  }
}

/// Lista de slides de uma música, montada como o Media.js:
///
/// 1. Capa (nome + url_image da música, time zero)
/// 2. lyric[] filtrado por show_slide == 1, ordenado por order
/// 3. Carry-over de imagem: slide sem url_image herda a anterior
class LyricSlides {
  final List<LyricSlide> slides;

  const LyricSlides(this.slides);

  static const empty = LyricSlides([]);

  /// Monta a partir do `lyric` bruto da API (endpoint music_{id}).
  factory LyricSlides.fromApi({
    required String musicName,
    String? coverUrl,
    required List raw,
  }) {
    final parsed = <LyricSlide>[];
    for (final entry in raw.whereType<Map>()) {
      final show = entry['show_slide'];
      final showOk = show == 1 || show == '1' || show == true || show == 'true';
      if (!showOk) continue;

      final text = (entry['lyric'] ?? '').toString().trim();

      // RF-2 (SPEC v1.0.0): linha vazia = pausa instrumental QUANDO tem
      // timestamp real (> 0). Ghosts time 00:00:00 (a API gera para linhas
      // sem time) continuam descartados como antes.
      final slideTime = LyricSlide.parseTime(entry['time']);
      if (text.isEmpty) {
        if (slideTime != null && slideTime > Duration.zero) {
          parsed.add(
            LyricSlide(
              text: '',
              time: slideTime,
              instrumentalTime: LyricSlide.parseTime(entry['instrumental_time']),
              order: int.tryParse(entry['order']?.toString() ?? '') ?? 0,
              isPause: true,
            ),
          );
        }
        continue;
      }

      parsed.add(
        LyricSlide(
          text: text,
          time: slideTime,
          instrumentalTime: LyricSlide.parseTime(entry['instrumental_time']),
          imageUrl: (entry['url_image'] ?? '').toString().isEmpty
              ? null
              : entry['url_image'].toString(),
          order: int.tryParse(entry['order']?.toString() ?? '') ?? 0,
          auxLyric: (entry['aux_lyric'] ?? '').toString().trim().isEmpty
              ? null
              : entry['aux_lyric'].toString().trim(),
        ),
      );
    }
    parsed.sort((a, b) => a.order.compareTo(b.order));

    // RF-1: destaque de repetição — regra alternante do Delphi
    // (fmMusica.pas:770): slide repete o anterior E o anterior não era
    // repetido. Pausa nunca é marcada como repetida.
    final withRepeat = <LyricSlide>[];
    for (var i = 0; i < parsed.length; i++) {
      final cur = parsed[i];
      var repeated = false;
      if (i > 0 && withRepeat.isNotEmpty) {
        final prev = withRepeat.last;
        repeated = !cur.isPause &&
            !prev.isPause &&
            !prev.isRepeated &&
            cur.text == prev.text;
      }
      withRepeat.add(
        LyricSlide(
          text: cur.text,
          time: cur.time,
          instrumentalTime: cur.instrumentalTime,
          imageUrl: cur.imageUrl,
          order: cur.order,
          isRepeated: repeated,
          isPause: cur.isPause,
          auxLyric: cur.auxLyric,
        ),
      );
    }

    // Carry-over de imagem (Electron): slide sem imagem herda a ultima.
    // Hinarios locais nao tem url_image nos slides — a capa do album
    // vira o BG de todos os slides (carry-over inicial).
    // Coletaneas com url_image proprio: vence o carry-over normalmente.
    String? lastImage = coverUrl; // capa do album como BG inicial
    final body = <LyricSlide>[];
    for (final s in withRepeat) {
      final img = s.imageUrl ?? lastImage;
      if (s.imageUrl != null) lastImage = s.imageUrl;
      body.add(
        LyricSlide(
          text: s.text,
          time: s.time,
          instrumentalTime: s.instrumentalTime,
          imageUrl: img,
          order: s.order,
          isRepeated: s.isRepeated,
          isPause: s.isPause,
          auxLyric: s.auxLyric,
        ),
      );
    }
    return LyricSlides([
      LyricSlide.cover(title: musicName, imageUrl: coverUrl),
      ...body,
    ]);
  }

  /// Índice do slide ativo em [position], pelo timestamp do modo.
  /// Sem times: 0 (troca manual).
  int indexAt(Duration position, {bool instrumental = false}) {
    int idx = 0;
    for (var i = 0; i < slides.length; i++) {
      final t = instrumental ? slides[i].instrumentalTime : slides[i].time;
      if (t != null && position >= t) idx = i;
    }
    return idx;
  }
}
