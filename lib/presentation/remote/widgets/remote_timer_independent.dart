// Projeção independente dos temporizadores no Controle Remoto.
// Espelha o botão "Projeção independente" do desktop (relógio, cronômetro e
// contagem regressiva): Sobrepor ou Compartilhar, formato no palco no
// Compartilhar e destinos em monitores, conexões OBS e TVs do Palco.
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import 'package:louvorja_piano_mobile/app/theme/app_spacing.dart';
import 'package:louvorja_piano_mobile/core/services/remote/remote_protocol.dart';
import 'package:louvorja_piano_mobile/core/services/remote/remote_session.dart';

typedef TimerIndependentSelector =
    RemoteTimerIndependent? Function(RemotePlayerState state);

/// Botão que abre a folha; fica destacado enquanto algum destino está no ar.
class RemoteTimerIndependentButton extends StatelessWidget {
  const RemoteTimerIndependentButton({
    super.key,
    required this.independent,
    required this.onPressed,
  });

  final RemoteTimerIndependent independent;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final live = independent.live;
    return IconButton.outlined(
      tooltip: 'remote.video.independent'.tr(),
      onPressed: onPressed,
      style: live
          ? IconButton.styleFrom(
              foregroundColor: theme.colorScheme.primary,
              side: BorderSide(color: theme.colorScheme.primary),
              backgroundColor: theme.colorScheme.primary.withValues(
                alpha: 0.12,
              ),
            )
          : null,
      icon: const Icon(TablerIcons.screenShare),
    );
  }
}

/// Folha da projeção independente de um temporizador.
class RemoteTimerIndependentSheet extends StatelessWidget {
  const RemoteTimerIndependentSheet({
    super.key,
    required this.initial,
    required this.select,
    required this.onMode,
    required this.onLayout,
    required this.onTarget,
    required this.onStop,
    this.states,
    this.texts = 'remote.timerIndependent',
  });

  /// Grupo das dicas: `remote.timerIndependent` ou `remote.annotationIndependent`.
  final String texts;
  final RemoteTimerIndependent initial;
  final TimerIndependentSelector select;
  final Stream<RemotePlayerState>? states;
  final ValueChanged<String> onMode;
  final ValueChanged<String> onLayout;
  final void Function(String id, bool enabled) onTarget;
  final VoidCallback onStop;

  Widget _tile(BuildContext context, RemoteVideoTarget target, IconData icon) {
    final theme = Theme.of(context);
    final details = [
      if (target.detail != null && target.detail!.isNotEmpty) target.detail!,
      if (!target.enabled) 'remote.video.enableInScreens'.tr(),
    ];
    return CheckboxListTile(
      key: Key('remote-timer-independent-${target.id}'),
      value: target.selected,
      secondary: Icon(icon),
      title: Row(
        children: [
          Flexible(child: Text(target.label)),
          if (target.onAir) ...[
            const SizedBox(width: AppSpacing.s2),
            Text(
              'remote.video.onAir'.tr(),
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
      subtitle: details.isEmpty ? null : Text(details.join(' · ')),
      onChanged: target.enabled
          ? (value) => onTarget(target.id, value == true)
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: StreamBuilder<RemotePlayerState>(
        stream: states ?? RemoteSession.instance.states,
        builder: (context, snapshot) {
          final data = snapshot.data;
          final independent = (data != null ? select(data) : null) ?? initial;
          final share = independent.mode == 'share';
          return ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2),
            children: [
              ListTile(
                title: Text(
                  'remote.video.independent'.tr(),
                  style: theme.textTheme.titleMedium,
                ),
                subtitle: Text(
                  share ? '$texts.hintShare'.tr() : '$texts.hint'.tr(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
                child: SegmentedButton<String>(
                  key: const Key('remote-timer-independent-mode'),
                  segments: [
                    ButtonSegment(
                      value: 'overlay',
                      icon: const Icon(TablerIcons.screenShare, size: 18),
                      label: Text('remote.video.mode_overlay'.tr()),
                    ),
                    ButtonSegment(
                      value: 'share',
                      icon: const Icon(TablerIcons.layoutColumns, size: 18),
                      label: Text('remote.video.mode_share'.tr()),
                    ),
                  ],
                  selected: {independent.mode},
                  showSelectedIcon: false,
                  onSelectionChanged: (value) => onMode(value.first),
                ),
              ),
              if (share) ...[
                ListTile(
                  dense: true,
                  title: Text(
                    'remote.timerIndependent.layoutTitle'.tr(),
                    style: theme.textTheme.labelLarge,
                  ),
                  subtitle: Text('$texts.layoutHint'.tr()),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s4,
                  ),
                  child: GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: AppSpacing.s2,
                    crossAxisSpacing: AppSpacing.s2,
                    childAspectRatio: 1.05,
                    children: [
                      for (final layout in independent.layouts)
                        ShareLayoutTile(
                          key: Key('remote-timer-layout-$layout'),
                          layout: layout,
                          selected: independent.layout == layout,
                          onTap: () => onLayout(layout),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.s2),
              if (independent.monitors.isEmpty)
                ListTile(title: Text('remote.video.noScreens'.tr())),
              for (final monitor in independent.monitors)
                _tile(context, monitor, TablerIcons.deviceDesktop),
              ListTile(
                dense: true,
                title: Text(
                  'remote.video.remoteConnections'.tr(),
                  style: theme.textTheme.labelLarge,
                ),
              ),
              if (independent.remotes.isEmpty)
                ListTile(title: Text('remote.video.noRemotes'.tr())),
              for (final remote in independent.remotes)
                _tile(
                  context,
                  remote,
                  remote.id.startsWith('obs:')
                      ? TablerIcons.broadcast
                      : TablerIcons.deviceTv,
                ),
              if (independent.live)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.s4),
                  child: OutlinedButton.icon(
                    key: const Key('remote-timer-independent-stop'),
                    onPressed: onStop,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.colorScheme.error,
                    ),
                    icon: const Icon(TablerIcons.playerStop, size: 18),
                    label: Text('remote.timerIndependent.stop'.tr()),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Retângulos (frações da tela 16:9) do conteúdo e do temporizador por formato.
({Rect content, Rect timer}) shareLayoutRects(String layout) {
  const full = Rect.fromLTWH(0.1, 0.12, 0.8, 0.76);
  switch (layout) {
    case 'split':
      return (
        content: const Rect.fromLTWH(0.06, 0.12, 0.4, 0.76),
        timer: const Rect.fromLTWH(0.5, 0, 0.5, 1),
      );
    case 'footer':
      return (content: full, timer: const Rect.fromLTWH(0, 0.8, 1, 0.2));
    case 'header':
      return (content: full, timer: const Rect.fromLTWH(0, 0, 1, 0.2));
    case 'bottom-center':
      return (content: full, timer: const Rect.fromLTWH(0.3, 0.76, 0.4, 0.2));
    case 'top-center':
      return (content: full, timer: const Rect.fromLTWH(0.3, 0.04, 0.4, 0.2));
    case 'corner-tl':
      return (content: full, timer: const Rect.fromLTWH(0.03, 0.04, 0.28, 0.2));
    case 'corner-tr':
      return (content: full, timer: const Rect.fromLTWH(0.69, 0.04, 0.28, 0.2));
    case 'corner-bl':
      return (content: full, timer: const Rect.fromLTWH(0.03, 0.76, 0.28, 0.2));
    case 'corner-br':
    default:
      return (content: full, timer: const Rect.fromLTWH(0.69, 0.76, 0.28, 0.2));
  }
}

/// Miniatura do palco com o lugar do temporizador, como no desktop.
class ShareLayoutTile extends StatelessWidget {
  const ShareLayoutTile({
    super.key,
    required this.layout,
    required this.selected,
    required this.onTap,
  });

  final String layout;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final rects = shareLayoutRects(layout);
    return Semantics(
      selected: selected,
      button: true,
      label: 'remote.timerIndependent.layout_$layout'.tr(),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.s1),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
            color: selected ? scheme.primary.withValues(alpha: 0.08) : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: LayoutBuilder(
                  builder: (context, box) {
                    Widget block(Rect r, Color color) => Positioned(
                      left: r.left * box.maxWidth,
                      top: r.top * box.maxHeight,
                      width: r.width * box.maxWidth,
                      height: r.height * box.maxHeight,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    );
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: ColoredBox(
                        color: const Color(0xFF16141A),
                        child: Stack(
                          children: [
                            block(rects.content, const Color(0xFF2C2836)),
                            block(
                              rects.timer,
                              scheme.primary.withValues(
                                alpha: selected ? 0.95 : 0.7,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.s1),
              Expanded(
                child: Text(
                  'remote.timerIndependent.layout_$layout'.tr(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: selected ? scheme.primary : null,
                    fontWeight: selected ? FontWeight.w700 : null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Folha da projeção independente de uma anotação (item de anotação da
/// liturgia ou texto dos anúncios). [itemId] é `liturgy:<índice>` ou
/// `announcement:<id>`; o desktop troca o conteúdo ao projetar.
Future<void> openAnnotationIndependent(
  BuildContext context, {
  required String itemId,
  required RemoteAnnotationIndependent initial,
  required Future<void> Function(RemoteCommand command) send,
  Stream<RemotePlayerState>? states,
}) {
  Future<void> command(
    RemoteAction action, {
    String? mode,
    String? layout,
    String? targetId,
    bool? enabled,
  }) => send(
    RemoteCommand(
      id: 'an${DateTime.now().microsecondsSinceEpoch}',
      action: action,
      itemId: itemId,
      mode: mode,
      layout: layout,
      targetId: targetId,
      enabled: enabled,
    ),
  );
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      builder: (_, controller) => PrimaryScrollController(
        controller: controller,
        child: RemoteTimerIndependentSheet(
          texts: 'remote.annotationIndependent',
          initial: initial.forItem(itemId),
          states: states,
          select: (state) => state.annotationIndependent?.forItem(itemId),
          onMode: (mode) =>
              command(RemoteAction.annotationSetIndependentMode, mode: mode),
          onLayout: (layout) => command(
            RemoteAction.annotationSetIndependentLayout,
            layout: layout,
          ),
          onTarget: (id, enabled) => command(
            RemoteAction.annotationSetIndependentTarget,
            targetId: id,
            enabled: enabled,
          ),
          onStop: () => command(RemoteAction.annotationStopIndependent),
        ),
      ),
    ),
  );
}
