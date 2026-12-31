// Fundos musicais no próprio celular: baixar os padrões, importar fundos do
// usuário, renomear, apagar e tocar (tocar todos, aleatório, repetir,
// posição e volume). Mesmo layout em acordeão do Controle Remoto.
import 'package:louvorja_piano_mobile/presentation/shared/widgets/volume_slider.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../../app/theme/app_spacing.dart';
import '../../core/services/fundos/fundos_controller.dart';
import '../../core/services/fundos/fundos_manifest.dart';

/// Escolhe um arquivo de áudio; devolve (caminho, nome) ou null.
typedef FundoFilePicker = Future<(String, String)?> Function();

Future<(String, String)?> _pickAudio() async {
  final file = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: fundosAudioExtensions,
  );
  final path = file?.path;
  if (file == null || path == null) return null;
  return (path, file.name);
}

class FundosMusicaisPage extends StatefulWidget {
  const FundosMusicaisPage({super.key, this.controller, this.pickFile});

  final FundosController? controller;
  final FundoFilePicker? pickFile;

  @override
  State<FundosMusicaisPage> createState() => _FundosMusicaisPageState();
}

class _FundosMusicaisPageState extends State<FundosMusicaisPage> {
  late final FundosController _c =
      widget.controller ?? FundosController.instance;

  /// Posição enquanto o dedo arrasta a barra.
  double? _dragMs;

  /// Seção aberta; abrir uma recolhe a outra.
  FundoScope? _open = FundoScope.system;

  @override
  void initState() {
    super.initState();
    _c.load();
  }

  void _toggleSection(FundoScope scope) =>
      setState(() => _open = _open == scope ? null : scope);

  static String _clock(Duration value) {
    final minutes = value.inMinutes;
    final seconds = value.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  Future<void> _import() async {
    final picked = await (widget.pickFile ?? _pickAudio)();
    if (picked == null) return;
    final ext = picked.$2.split('.').last.toLowerCase();
    if (!fundosAudioExtensions.contains(ext)) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('fundos.invalidFile'.tr())));
      return;
    }
    await _c.importFile(picked.$1, picked.$2);
    if (mounted) setState(() => _open = FundoScope.user);
  }

  Future<void> _rename(FundoItem item) async {
    final text = TextEditingController(text: item.title);
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('fundos.rename'.tr()),
        content: TextField(
          key: const Key('fundos-rename-field'),
          controller: text,
          autofocus: true,
          maxLength: 120,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('common.cancel'.tr()),
          ),
          FilledButton(
            key: const Key('fundos-rename-save'),
            onPressed: () => Navigator.pop(context, text.text),
            child: Text('common.save'.tr()),
          ),
        ],
      ),
    );
    if (value != null) await _c.rename(item, value);
  }

  Future<void> _delete(FundoItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('fundos.deleteTitle'.tr()),
        content: Text(
          (item.scope == FundoScope.system
                  ? 'fundos.deleteSystemMessage'
                  : 'fundos.deleteUserMessage')
              .tr(namedArgs: {'name': item.title}),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('common.cancel'.tr()),
          ),
          FilledButton(
            key: const Key('fundos-delete-confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: Text('common.delete'.tr()),
          ),
        ],
      ),
    );
    if (ok == true) await _c.delete(item);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('fundos.title'.tr()),
        actions: [
          if (_c.isSupported)
            IconButton(
              key: const Key('fundos-import'),
              tooltip: 'fundos.import'.tr(),
              icon: const Icon(TablerIcons.fileImport),
              onPressed: _import,
            ),
        ],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _c,
          builder: (context, _) => _body(context),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    if (!_c.isSupported) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s4),
          child: Text('fundos.unsupported'.tr(), textAlign: TextAlign.center),
        ),
      );
    }
    final pending = _c.pending;
    final system = _section(
      context,
      scope: FundoScope.system,
      icon: TablerIcons.buildingBroadcastTower,
      title: 'fundos.system',
      items: _c.system,
      empty: 'fundos.emptySystem',
      extra: pending.isNotEmpty ? _downloads(context, pending) : null,
    );
    final user = _section(
      context,
      scope: FundoScope.user,
      icon: TablerIcons.userHeart,
      title: 'fundos.user',
      items: _c.user,
      empty: 'fundos.emptyUser',
      extra: Padding(
        padding: const EdgeInsets.all(AppSpacing.s3),
        child: OutlinedButton.icon(
          key: const Key('fundos-import-inline'),
          icon: const Icon(TablerIcons.fileImport, size: 18),
          label: Text('fundos.import'.tr()),
          onPressed: _import,
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_c.hasSession) ...[
            _player(context),
            const SizedBox(height: AppSpacing.s3),
          ],
          if (_c.error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s3),
              child: Text(
                'fundos.playError'.tr(),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          // A seção aberta ocupa o espaço livre e rola por dentro: o título
          // das duas fica sempre na tela.
          if (_open == FundoScope.system) Expanded(child: system) else system,
          const SizedBox(height: AppSpacing.s3),
          if (_open == FundoScope.user) Expanded(child: user) else user,
        ],
      ),
    );
  }

  Widget _player(BuildContext context) {
    final theme = Theme.of(context);
    final totalMs = _c.duration.inMilliseconds.toDouble();
    final positionMs = (_dragMs ?? _c.position.inMilliseconds.toDouble()).clamp(
      0.0,
      totalMs > 0 ? totalMs : 0.0,
    );
    return Card(
      key: const Key('fundos-player'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _c.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
            Slider(
              key: const Key('fundos-seek'),
              value: positionMs,
              max: totalMs > 0 ? totalMs : 1,
              onChanged: totalMs > 0
                  ? (value) => setState(() => _dragMs = value)
                  : null,
              onChangeEnd: totalMs > 0
                  ? (value) {
                      setState(() => _dragMs = null);
                      _c.seek(Duration(milliseconds: value.round()));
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
                Text(_clock(_c.duration), style: theme.textTheme.labelSmall),
              ],
            ),
            Row(
              children: [
                IconButton.filled(
                  key: const Key('fundos-pause'),
                  tooltip: (_c.playing ? 'fundos.pause' : 'fundos.play').tr(),
                  icon: Icon(
                    _c.playing
                        ? TablerIcons.playerPause
                        : TablerIcons.playerPlay,
                  ),
                  onPressed: _c.togglePause,
                ),
                IconButton(
                  key: const Key('fundos-stop'),
                  tooltip: 'fundos.stop'.tr(),
                  icon: const Icon(TablerIcons.playerStop),
                  onPressed: _c.stop,
                ),
              ],
            ),
            // Linha própria: a barra precisa de largura para ser precisa.
            Row(
              children: [
                IconButton(
                  key: const Key('fundos-mute'),
                  tooltip: (_c.muted ? 'fundos.unmute' : 'fundos.mute').tr(),
                  icon: Icon(
                    _c.muted ? TablerIcons.volumeOff : TablerIcons.volume,
                  ),
                  onPressed: _c.toggleMute,
                ),
                Expanded(
                  child: VolumeSlider(
                    sliderKey: const Key('fundos-volume'),
                    value: _c.volume,
                    onSend: _c.setVolume,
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
    BuildContext context, {
    required FundoScope scope,
    required IconData icon,
    required String title,
    required List<FundoItem> items,
    required String empty,
    Widget? extra,
  }) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final open = _open == scope;
    final allOn = _c.playlist == scope && !_c.shuffled;
    final shuffleOn = _c.playlist == scope && _c.shuffled;
    final name = scope.name;
    ButtonStyle? on(bool active) => active
        ? OutlinedButton.styleFrom(
            foregroundColor: primary,
            backgroundColor: primary.withValues(alpha: 0.12),
            side: BorderSide(color: primary),
          )
        : null;
    return Card(
      key: Key('fundos-$name'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              key: Key('fundos-$name-header'),
              leading: Icon(icon, color: primary),
              title: Text(title.tr(), style: theme.textTheme.titleSmall),
              trailing: Icon(
                open ? TablerIcons.chevronUp : TablerIcons.chevronDown,
                color: primary,
                semanticLabel: (open ? 'fundos.collapse' : 'fundos.expand')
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
                      key: Key('fundos-$name-all'),
                      style: on(allOn),
                      icon: const Icon(TablerIcons.playerPlay, size: 18),
                      label: Text('fundos.playAll'.tr()),
                      onPressed: items.isEmpty ? null : () => _c.playAll(scope),
                    ),
                    OutlinedButton.icon(
                      key: Key('fundos-$name-shuffle'),
                      style: on(shuffleOn),
                      icon: const Icon(TablerIcons.arrowsShuffle, size: 18),
                      label: Text('fundos.shuffle'.tr()),
                      onPressed: items.isEmpty
                          ? null
                          : () => _c.playAll(scope, shuffle: true),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s2),
              Expanded(
                child: Scrollbar(
                  child: ListView(
                    key: Key('fundos-$name-list'),
                    children: [
                      if (items.isEmpty && _c.loaded)
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.s3),
                          child: Text(
                            empty.tr(),
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      for (final item in items) _track(context, item),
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

  /// Padrões que faltam no celular: baixar um, baixar todos, cancelar a fila.
  Widget _downloads(BuildContext context, List<FundoPending> pending) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final allQueued = pending.every(
      (p) => p.status != FundoDownloadStatus.idle,
    );
    return DecoratedBox(
      key: const Key('fundos-downloads'),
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
                'fundos.downloadTitle'.tr(),
                style: theme.textTheme.titleSmall,
              ),
              subtitle: Text(
                'fundos.pending'.tr(namedArgs: {'count': '${pending.length}'}),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
              child: Wrap(
                spacing: AppSpacing.s2,
                children: [
                  OutlinedButton.icon(
                    key: const Key('fundos-download-all'),
                    icon: const Icon(TablerIcons.cloudDownload, size: 18),
                    label: Text('fundos.downloadAll'.tr()),
                    onPressed: allQueued ? null : _c.downloadAll,
                  ),
                  if (_c.hasQueue)
                    OutlinedButton.icon(
                      key: const Key('fundos-download-cancel'),
                      icon: const Icon(TablerIcons.x, size: 18),
                      label: Text('fundos.cancelQueue'.tr()),
                      onPressed: _c.cancelDownloads,
                    ),
                ],
              ),
            ),
            if (_c.downloadError.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s3,
                  AppSpacing.s2,
                  AppSpacing.s3,
                  0,
                ),
                child: Text(
                  'fundos.downloadError'.tr(
                    namedArgs: {'name': _c.downloadError},
                  ),
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            for (final p in pending)
              ListTile(
                key: Key('fundo-pending-${p.item.id}'),
                title: Text(
                  p.item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: switch (p.status) {
                  FundoDownloadStatus.downloading => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('fundos.downloading'.tr()),
                      const SizedBox(height: 4),
                      const LinearProgressIndicator(),
                    ],
                  ),
                  FundoDownloadStatus.queued => Text('fundos.queued'.tr()),
                  FundoDownloadStatus.idle => null,
                },
                trailing: p.status == FundoDownloadStatus.idle
                    ? IconButton(
                        key: Key('fundo-download-${p.item.id}'),
                        tooltip: 'fundos.download'.tr(),
                        icon: Icon(TablerIcons.download, color: primary),
                        onPressed: () => _c.download(p.item.id),
                      )
                    : null,
              ),
          ],
        ),
      ),
    );
  }

  Widget _track(BuildContext context, FundoItem item) {
    final primary = Theme.of(context).colorScheme.primary;
    final active = _c.activeId == item.id;
    final playing = active && _c.playing;
    final looping = _c.loopId == item.id;
    return ListTile(
      key: Key('fundo-${item.id}'),
      selected: active,
      contentPadding: const EdgeInsets.only(left: AppSpacing.s4),
      title: Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            key: Key('fundo-loop-${item.id}'),
            tooltip: 'fundos.loop'.tr(),
            isSelected: looping,
            icon: Icon(TablerIcons.repeat, color: looping ? primary : null),
            onPressed: () => _c.toggleLoop(item),
          ),
          IconButton(
            key: Key('fundo-play-${item.id}'),
            tooltip: (playing ? 'fundos.pause' : 'fundos.play').tr(),
            icon: Icon(
              playing ? TablerIcons.playerPause : TablerIcons.playerPlay,
              color: primary,
            ),
            onPressed: () => _c.toggle(item),
          ),
          PopupMenuButton<String>(
            key: Key('fundo-menu-${item.id}'),
            icon: const Icon(TablerIcons.dotsVertical),
            onSelected: (value) {
              if (value == 'rename') _rename(item);
              if (value == 'delete') _delete(item);
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                key: const Key('fundo-menu-rename'),
                value: 'rename',
                child: Text('fundos.rename'.tr()),
              ),
              PopupMenuItem(
                key: const Key('fundo-menu-delete'),
                value: 'delete',
                child: Text('common.delete'.tr()),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
