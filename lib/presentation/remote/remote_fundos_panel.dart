// Fundos musicais do desktop no Controle Remoto: toca os fundos já baixados
// no computador com o player do módulo (padrões e do usuário, tocar todos,
// aleatório, repetir, posição e volume). Baixar, importar, renomear e apagar
// continuam no desktop.
import 'package:louvorja_piano_mobile/presentation/shared/widgets/volume_slider.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../../app/theme/app_spacing.dart';
import '../../core/services/remote/remote_protocol.dart';
import '../../core/services/remote/remote_session.dart';

class RemoteFundosPanel extends StatefulWidget {
  const RemoteFundosPanel({super.key, this.state, this.send});

  final RemoteFundosState? state;
  final Future<void> Function(RemoteCommand command)? send;

  @override
  State<RemoteFundosPanel> createState() => _RemoteFundosPanelState();
}

class _RemoteFundosPanelState extends State<RemoteFundosPanel> {
  /// Posição enquanto o dedo arrasta a barra (o estado do desktop não pula).
  double? _dragMs;

  /// Seção aberta (`system` ou `user`); abrir uma recolhe a outra.
  String? _open = 'system';

  void _toggleSection(String scope) =>
      setState(() => _open = _open == scope ? null : scope);

  @override
  void initState() {
    super.initState();
    // Lista fresca: fundos baixados ou renomeados no desktop.
    _send(RemoteAction.fundosRefresh);
  }

  Future<void> _send(
    RemoteAction action, {
    String? targetId,
    String? mode,
    bool? enabled,
    int? volume,
    Duration? position,
  }) => (widget.send ?? RemoteSession.instance.send)(
    RemoteCommand(
      id: 'fm${DateTime.now().microsecondsSinceEpoch}',
      action: action,
      targetId: targetId,
      mode: mode,
      enabled: enabled,
      volume: volume,
      position: position,
    ),
  );

  static String _clock(Duration value) {
    final minutes = value.inMinutes;
    final seconds = value.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final model = widget.state;
    if (model == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s4),
          child: Text(
            'remote.fundos.unavailable'.tr(),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    final system = _section(
      context,
      model,
      scope: 'system',
      icon: TablerIcons.buildingBroadcastTower,
      title: 'remote.fundos.system',
      items: model.system,
      empty: 'remote.fundos.emptySystem',
      // Desktop antigo: só avisa; o novo mostra a lista para baixar.
      footer: model.pendingDefaults > 0 && !model.canDownload
          ? 'remote.fundos.pending'.tr(
              namedArgs: {'count': '${model.pendingDefaults}'},
            )
          : null,
      extra: model.canDownload && model.pending.isNotEmpty
          ? _downloads(context, model)
          : null,
    );
    final user = _section(
      context,
      model,
      scope: 'user',
      icon: TablerIcons.userHeart,
      title: 'remote.fundos.user',
      items: model.user,
      empty: 'remote.fundos.emptyUser',
    );
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (model.hasSession) ...[
            _player(context, model),
            const SizedBox(height: AppSpacing.s3),
          ],
          if (model.error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s3),
              child: Text(
                model.error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          // A seção aberta ocupa o espaço livre e rola por dentro: o título
          // das duas fica sempre na tela.
          if (_open == 'system') Expanded(child: system) else system,
          const SizedBox(height: AppSpacing.s3),
          if (_open == 'user') Expanded(child: user) else user,
        ],
      ),
    );
  }

  Widget _player(BuildContext context, RemoteFundosState model) {
    final theme = Theme.of(context);
    final totalMs = model.duration.inMilliseconds.toDouble();
    final positionMs = (_dragMs ?? model.position.inMilliseconds.toDouble())
        .clamp(0.0, totalMs > 0 ? totalMs : 0.0);
    return Card(
      key: const Key('remote-fundos-player'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              model.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
            Slider(
              key: const Key('remote-fundos-seek'),
              value: positionMs,
              max: totalMs > 0 ? totalMs : 1,
              onChanged: totalMs > 0
                  ? (value) => setState(() => _dragMs = value)
                  : null,
              onChangeEnd: totalMs > 0
                  ? (value) {
                      setState(() => _dragMs = null);
                      _send(
                        RemoteAction.fundosSeek,
                        position: Duration(milliseconds: value.round()),
                      );
                    }
                  : null,
            ),
            Row(
              children: [
                Text(
                  _clock(Duration(milliseconds: positionMs.round())),
                  style: theme.textTheme.labelSmall,
                ),
                const Spacer(),
                Text(_clock(model.duration), style: theme.textTheme.labelSmall),
              ],
            ),
            Row(
              children: [
                IconButton.filled(
                  key: const Key('remote-fundos-pause'),
                  tooltip: (model.playing ? 'remote.pause' : 'remote.play')
                      .tr(),
                  icon: Icon(
                    model.playing
                        ? TablerIcons.playerPause
                        : TablerIcons.playerPlay,
                  ),
                  onPressed: () => _send(RemoteAction.fundosPause),
                ),
                IconButton(
                  key: const Key('remote-fundos-stop'),
                  tooltip: 'remote.stop'.tr(),
                  icon: const Icon(TablerIcons.playerStop),
                  onPressed: () => _send(RemoteAction.fundosStop),
                ),
              ],
            ),
            // Linha própria: a barra precisa de largura para ser precisa.
            Row(
              children: [
                IconButton(
                  key: const Key('remote-fundos-mute'),
                  tooltip: (model.muted ? 'remote.unmute' : 'remote.mute').tr(),
                  icon: Icon(
                    model.muted ? TablerIcons.volumeOff : TablerIcons.volume,
                  ),
                  onPressed: () => _send(RemoteAction.fundosToggleMute),
                ),
                Expanded(
                  child: VolumeSlider(
                    sliderKey: const Key('remote-fundos-volume'),
                    value: model.volume,
                    onSend: (value) =>
                        _send(RemoteAction.fundosSetVolume, volume: value),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(
    BuildContext context,
    RemoteFundosState model, {
    required String scope,
    required IconData icon,
    required String title,
    required List<RemoteFundoItem> items,
    required String empty,
    String? footer,
    Widget? extra,
  }) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final open = _open == scope;
    final allOn = model.playlist == scope && !model.shuffled;
    final shuffleOn = model.playlist == scope && model.shuffled;
    ButtonStyle? on(bool active) => active
        ? OutlinedButton.styleFrom(
            foregroundColor: primary,
            backgroundColor: primary.withValues(alpha: 0.12),
            side: BorderSide(color: primary),
          )
        : null;
    return Card(
      key: Key('remote-fundos-$scope'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              key: Key('remote-fundos-$scope-header'),
              leading: Icon(icon, color: primary),
              title: Text(title.tr(), style: theme.textTheme.titleSmall),
              trailing: Icon(
                open ? TablerIcons.chevronUp : TablerIcons.chevronDown,
                color: primary,
                semanticLabel:
                    (open ? 'remote.fundos.collapse' : 'remote.fundos.expand')
                        .tr(),
              ),
              onTap: () => _toggleSection(scope),
            ),
            if (open) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
                child: Wrap(
                  spacing: AppSpacing.s2,
                  children: [
                    OutlinedButton.icon(
                      key: Key('remote-fundos-$scope-all'),
                      style: on(allOn),
                      icon: const Icon(TablerIcons.playerPlay, size: 18),
                      label: Text('remote.fundos.playAll'.tr()),
                      onPressed: items.isEmpty
                          ? null
                          : () => _send(
                              RemoteAction.fundosPlayAll,
                              mode: scope,
                              enabled: false,
                            ),
                    ),
                    OutlinedButton.icon(
                      key: Key('remote-fundos-$scope-shuffle'),
                      style: on(shuffleOn),
                      icon: const Icon(TablerIcons.arrowsShuffle, size: 18),
                      label: Text('remote.fundos.shuffle'.tr()),
                      onPressed: items.isEmpty
                          ? null
                          : () => _send(
                              RemoteAction.fundosPlayAll,
                              mode: scope,
                              enabled: true,
                            ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s2),
              Expanded(
                child: Scrollbar(
                  child: ListView(
                    key: Key('remote-fundos-$scope-list'),
                    children: [
                      if (items.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.s3),
                          child: Text(
                            empty.tr(),
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      for (final item in items) _track(context, model, item),
                      if (footer != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.s3,
                            AppSpacing.s2,
                            AppSpacing.s3,
                            0,
                          ),
                          child: Text(footer, style: theme.textTheme.bodySmall),
                        ),
                      ?extra,
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Padrões que faltam no desktop: baixar um, baixar todos, cancelar a fila.
  Widget _downloads(BuildContext context, RemoteFundosState model) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final allQueued = model.pending.every((item) => item.status != 'idle');
    return DecoratedBox(
      key: const Key('remote-fundos-downloads'),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: theme.dividerColor)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              leading: Icon(TablerIcons.cloudDownload, color: primary),
              title: Text(
                'remote.fundos.downloadTitle'.tr(),
                style: theme.textTheme.titleSmall,
              ),
              subtitle: Text(
                'remote.fundos.pending'.tr(
                  namedArgs: {'count': '${model.pending.length}'},
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
              child: Wrap(
                spacing: AppSpacing.s2,
                children: [
                  OutlinedButton.icon(
                    key: const Key('remote-fundos-download-all'),
                    icon: const Icon(TablerIcons.cloudDownload, size: 18),
                    label: Text('remote.fundos.downloadAll'.tr()),
                    onPressed: allQueued
                        ? null
                        : () => _send(RemoteAction.fundosDownloadAll),
                  ),
                  if (model.hasQueue)
                    OutlinedButton.icon(
                      key: const Key('remote-fundos-download-cancel'),
                      icon: const Icon(TablerIcons.x, size: 18),
                      label: Text('remote.fundos.cancelQueue'.tr()),
                      onPressed: () =>
                          _send(RemoteAction.fundosCancelDownloads),
                    ),
                ],
              ),
            ),
            if (model.downloadError.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s3,
                  AppSpacing.s2,
                  AppSpacing.s3,
                  0,
                ),
                child: Text(
                  model.downloadError,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            for (final item in model.pending)
              ListTile(
                key: Key('remote-fundo-pending-${item.id}'),
                title: Text(
                  item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: switch (item.status) {
                  'downloading' => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('remote.fundos.downloading'.tr()),
                      const SizedBox(height: 4),
                      const LinearProgressIndicator(),
                    ],
                  ),
                  'queued' => Text('remote.fundos.queued'.tr()),
                  _ => null,
                },
                trailing: item.status == 'idle'
                    ? IconButton(
                        key: Key('remote-fundo-download-${item.id}'),
                        tooltip: 'remote.fundos.download'.tr(),
                        icon: Icon(TablerIcons.download, color: primary),
                        onPressed: () => _send(
                          RemoteAction.fundosDownload,
                          targetId: item.id,
                        ),
                      )
                    : null,
              ),
          ],
        ),
      ),
    );
  }

  Widget _track(
    BuildContext context,
    RemoteFundosState model,
    RemoteFundoItem item,
  ) {
    final primary = Theme.of(context).colorScheme.primary;
    final active = model.activeId == item.id;
    final playing = active && model.playing;
    final looping = model.loopId == item.id;
    return ListTile(
      key: Key('remote-fundo-${item.id}'),
      selected: active,
      title: Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            key: Key('remote-fundo-loop-${item.id}'),
            tooltip: 'remote.fundos.loop'.tr(),
            isSelected: looping,
            icon: Icon(TablerIcons.repeat, color: looping ? primary : null),
            onPressed: () =>
                _send(RemoteAction.fundosToggleLoop, targetId: item.id),
          ),
          IconButton(
            key: Key('remote-fundo-play-${item.id}'),
            tooltip: (playing ? 'remote.pause' : 'remote.play').tr(),
            icon: Icon(
              playing ? TablerIcons.playerPause : TablerIcons.playerPlay,
              color: primary,
            ),
            onPressed: () =>
                _send(RemoteAction.fundosToggle, targetId: item.id),
          ),
        ],
      ),
    );
  }
}
