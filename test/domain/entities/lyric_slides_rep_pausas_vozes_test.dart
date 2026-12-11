import 'package:flutter_test/flutter_test.dart';
import 'package:louvorja_piano_mobile/domain/entities/lyric_slides.dart';

/// SPEC v1.0.0 — RF-1 (repetição alternante), RF-2 (pausas), RF-3 (vozes).
/// Paridade com piano-app/piano-web (feedback Filipe Fujihira).
void main() {
  Map<String, dynamic> e(
    int order,
    String lyric, {
    String? time,
    bool show = true,
    String? aux,
  }) => {
    'order': order,
    'lyric': lyric,
    'show_slide': show ? 1 : 0,
    'time': time ?? '00:10',
    'instrumental_time': time ?? '00:10',
    'aux_lyric': aux,
  };

  group('RF-1 isRepeated (alternante Delphi)', () {
    test('A,A,B,B,B -> [F,T,F,T,F] (capa sempre F)', () {
      final s = LyricSlides.fromApi(
        musicName: 'M',
        raw: [e(1, 'Sou de Jesus'), e(2, 'Sou de Jesus'), e(3, 'A'), e(4, 'A'), e(5, 'A')],
      );
      expect(s.slides.map((x) => x.isRepeated).toList(),
          [false, false, true, false, true, false]);
    });

    test('comparação com trim; pausa não marca repetição', () {
      final s = LyricSlides.fromApi(
        musicName: 'M',
        raw: [e(1, 'Refrão'), e(2, ' Refrão '), e(3, ''), e(4, 'B')],
      );
      expect(s.slides[1].isRepeated, false);
      expect(s.slides[2].isRepeated, true); // trim
      expect(s.slides[3].isPause, true);
      expect(s.slides[3].isRepeated, false); // pausa nunca repetida
    });
  });

  group('RF-2 pausas', () {
    test('vazio com time>0 vira pausa; ghost 00:00:00 descartado', () {
      final s = LyricSlides.fromApi(
        musicName: 'M',
        raw: [e(1, 'uma', time: '00:10'), e(2, '', time: '00:20'), e(3, '', time: '00:00:00')],
      );
      // capa + 'uma' + pausa
      expect(s.slides.length, 3);
      expect(s.slides[2].isPause, true);
      expect(s.slides[2].text, '');
    });

    test('vazio sem time descartado; show_slide=0 descartado', () {
      final s = LyricSlides.fromApi(
        musicName: 'M',
        raw: [e(1, '', time: ''), e(2, 'x', show: false), e(3, 'ok')],
      );
      expect(s.slides.length, 2); // capa + 'ok'
      expect(s.slides[1].text, 'ok');
    });
  });

  group('RF-3 auxLyric (vozes)', () {
    test('aux_lyric preservado; null mantido', () {
      final s = LyricSlides.fromApi(
        musicName: 'M',
        raw: [e(1, 'Sou de Jesus', aux: 'HOMENS:'), e(2, 'Outra')],
      );
      expect(s.slides[1].auxLyric, 'HOMENS:');
      expect(s.slides[2].auxLyric, isNull);
    });
  });
}
