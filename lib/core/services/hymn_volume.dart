import 'package:flutter/foundation.dart';

import 'dlna/stage_session.dart';
import 'palco/palco_controller.dart' show PalcoAudioRoute;

/// Volume (0–1) escolhido pelo usuário para os hinos neste aparelho.
///
/// Trocar de faixa, retomar ou mudar a saída de áudio silencia e libera o
/// player: liberar volta para este valor, nunca direto para 100%.
final hymnVolume = ValueNotifier<double>(1);

/// Volume a aplicar no player local: mudo quando só a TV toca o áudio.
double get effectiveHymnVolume {
  final stage = StageSession.instance;
  return stage.isPalcoMode && stage.audioRoute == PalcoAudioRoute.tv
      ? 0
      : hymnVolume.value;
}
