import 'dart:async';

import 'package:flutter/material.dart';

/// Barra de volume (0–100) de todos os players, locais e remotos.
///
/// O som muda durante o arraste: envia no máximo um valor a cada
/// [_sendInterval], nunca dois ao mesmo tempo, e o último sempre chega. A
/// barra segue o dedo e, ao soltar, espera o destino confirmar o valor em vez
/// de voltar ao antigo.
class VolumeSlider extends StatefulWidget {
  const VolumeSlider({
    super.key,
    required this.value,
    required this.onSend,
    this.sliderKey,
    this.axis = Axis.horizontal,
  });

  /// Volume confirmado pelo player ou pelo aparelho controlado.
  final int value;
  final Future<void> Function(int volume) onSend;
  final Key? sliderKey;
  final Axis axis;

  @override
  State<VolumeSlider> createState() => _VolumeSliderState();
}

class _VolumeSliderState extends State<VolumeSlider> {
  static const _sendInterval = Duration(milliseconds: 100);
  static const _echoLimit = Duration(seconds: 2);

  /// Valor do dedo, mostrado até o destino confirmar.
  int? _local;
  bool _dragging = false;

  int? _pending;
  int? _lastSent;
  bool _sending = false;
  Timer? _cooldown;
  Timer? _echoTimeout;

  /// Valores deste arraste: o eco de um deles não é mudança de fora.
  final _sentValues = <int>{};

  int get _shown => _local ?? widget.value.clamp(0, 100);

  @override
  void didUpdateWidget(VolumeSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_dragging || _local == null || oldWidget.value == widget.value) return;
    // Confirmado, ou mudado por outro caminho (mudo, o próprio computador).
    if (widget.value == _local || !_sentValues.contains(widget.value)) {
      _release();
    }
  }

  @override
  void dispose() {
    _echoTimeout?.cancel();
    _cooldown?.cancel();
    _cooldown = null;
    // Fechar a barra logo após soltar não perde o último valor.
    unawaited(_flush());
    super.dispose();
  }

  void _release() {
    _echoTimeout?.cancel();
    _echoTimeout = null;
    _local = null;
    _lastSent = null;
    _sentValues.clear();
  }

  void _start(double _) {
    _release();
    _dragging = true;
  }

  void _change(double raw) {
    final next = raw.round();
    if (next != _shown) setState(() => _local = next);
    _pending = next;
    unawaited(_flush());
  }

  void _end(double raw) {
    _dragging = false;
    setState(() => _local = raw.round());
    _pending = _local;
    _cooldown?.cancel();
    _cooldown = null;
    unawaited(_flush());
    _echoTimeout?.cancel();
    _echoTimeout = Timer(_echoLimit, () => setState(_release));
  }

  Future<void> _flush() async {
    final next = _pending;
    if (next == null || _sending || _cooldown != null) return;
    _pending = null;
    if (next == _lastSent) return;
    _lastSent = next;
    _sentValues.add(next);
    _sending = true;
    if (mounted) {
      _cooldown = Timer(_sendInterval, () {
        _cooldown = null;
        unawaited(_flush());
      });
    }
    try {
      await widget.onSend(next);
    } finally {
      _sending = false;
      if (!mounted || !_dragging) {
        _cooldown?.cancel();
        _cooldown = null;
      }
      unawaited(_flush());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final slider = SliderTheme(
      // Margem menor nas pontas: mais curso para o mesmo espaço.
      data: SliderTheme.of(context).copyWith(
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
      ),
      child: Slider(
        key: widget.sliderKey,
        value: _shown.toDouble(),
        max: 100,
        semanticFormatterCallback: (value) => '${value.round()}%',
        onChangeStart: _start,
        onChanged: _change,
        onChangeEnd: _end,
      ),
    );
    final label = Text(
      '$_shown%',
      maxLines: 1,
      textAlign: TextAlign.center,
      style: theme.textTheme.labelSmall,
    );
    if (widget.axis == Axis.vertical) {
      return Column(
        children: [
          Padding(padding: const EdgeInsets.only(top: 6), child: label),
          Expanded(child: RotatedBox(quarterTurns: 3, child: slider)),
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: SizedBox(height: 48, child: slider)),
        // Largura fixa: a barra não muda de tamanho entre 9% e 100%.
        SizedBox(width: 40, child: label),
      ],
    );
  }
}
