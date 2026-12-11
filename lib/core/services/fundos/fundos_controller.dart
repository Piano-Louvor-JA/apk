/// Estado e player dos Fundos musicais no próprio celular (sem controle
/// remoto). Mesma experiência do módulo do desktop: padrões baixados da
/// API, fundos do usuário importados, tocar todos, aleatório, repetir,
/// posição e volume. Vive fora da tela para a música seguir tocando.
library;

import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../hymn_audio_player.dart';
import 'fundos_manifest.dart';
import 'fundos_storage.dart';
import 'fundos_storage_factory.dart';

enum FundoScope { system, user }

class FundoItem {
  const FundoItem({
    required this.scope,
    required this.fileName,
    required this.title,
  });

  final FundoScope scope;
  final String fileName;
  final String title;

  String get id => '${scope.name}:$fileName';
}

enum FundoDownloadStatus { idle, queued, downloading }

class FundoPending {
  const FundoPending(this.item, this.status);

  final FundoDefault item;
  final FundoDownloadStatus status;
}

class FundosController extends ChangeNotifier {
  FundosController({
    required FundosStorage? storage,
    HymnAudioPlayer Function()? playerFactory,
    Random? random,
  }) : _storage = storage,
       _playerFactory = playerFactory ?? createPlayer,
       _random = random ?? Random();

  static FundosController? _instance;

  /// Instância do app: o player continua ao sair da tela.
  static FundosController get instance =>
      _instance ??= FundosController(storage: createFundosStorage());

  final FundosStorage? _storage;
  final HymnAudioPlayer Function() _playerFactory;
  final Random _random;
  HymnAudioPlayer? _player;
  final List<StreamSubscription<dynamic>> _subs = [];

  bool get isSupported => _storage != null;

  // Listas.
  List<FundoItem> system = const [];
  List<FundoItem> user = const [];
  Map<String, String> labels = const {};
  bool loaded = false;

  // Downloads.
  final List<String> _queue = [];
  String? _downloadingId;
  bool _cancelQueue = false;
  String downloadError = '';

  // Player.
  String? activeId;
  bool playing = false;
  Duration position = Duration.zero;
  Duration duration = Duration.zero;
  int volume = 100;
  bool muted = false;
  String? loopId;
  FundoScope? playlist;
  bool shuffled = false;
  List<String> _playQueue = const [];
  String error = '';

  bool get hasSession => activeId != null;
  bool get hasQueue => _queue.isNotEmpty || _downloadingId != null;

  FundoItem? get activeItem {
    for (final item in [...system, ...user]) {
      if (item.id == activeId) return item;
    }
    return null;
  }

  String get title => activeItem?.title ?? '';

  /// Padrões que faltam baixar, com o status na fila.
  List<FundoPending> get pending {
    final have = system.map((e) => e.fileName).toSet();
    return [
      for (final d in fundosDefaults)
        if (!have.contains(d.fileName))
          FundoPending(
            d,
            d.id == _downloadingId
                ? FundoDownloadStatus.downloading
                : _queue.contains(d.id)
                ? FundoDownloadStatus.queued
                : FundoDownloadStatus.idle,
          ),
    ];
  }

  String labelOf(FundoScope scope, String fileName) {
    final custom = labels[fileName]?.trim() ?? '';
    if (custom.isNotEmpty) return custom;
    if (scope == FundoScope.system) {
      for (final d in fundosDefaults) {
        if (d.fileName == fileName) return d.title;
      }
    }
    return fundoLabelFromFileName(fileName);
  }

  Future<void> load() async {
    final storage = _storage;
    if (storage == null) return;
    final have = await storage.listSystem();
    final userFiles = await storage.listUser();
    labels = await storage.loadLabels();
    system = [
      for (final d in fundosDefaults)
        if (have.contains(d.fileName))
          FundoItem(
            scope: FundoScope.system,
            fileName: d.fileName,
            title: labelOf(FundoScope.system, d.fileName),
          ),
    ];
    user = [
      for (final f in userFiles)
        FundoItem(
          scope: FundoScope.user,
          fileName: f,
          title: labelOf(FundoScope.user, f),
        ),
    ];
    loaded = true;
    notifyListeners();
  }

  // ── Player ────────────────────────────────────────────────────────────

  HymnAudioPlayer _ensurePlayer() {
    final existing = _player;
    if (existing != null) return existing;
    final player = _playerFactory();
    _player = player;
    _subs.addAll([
      player.playingStream.listen((value) {
        playing = value;
        notifyListeners();
      }),
      player.positionStream.listen((value) {
        position = value;
        notifyListeners();
      }),
      player.durationStream.listen((value) {
        duration = value;
        notifyListeners();
      }),
      player.completionStream.listen((_) => unawaited(_onCompleted())),
    ]);
    unawaited(player.setVolume(muted ? 0 : volume / 100));
    return player;
  }

  Future<String?> _pathOf(FundoItem item) async {
    final storage = _storage;
    if (storage == null) return null;
    return item.scope == FundoScope.system
        ? storage.systemPath(item.fileName)
        : storage.userPath(item.fileName);
  }

  Future<void> _start(FundoItem item) async {
    final path = await _pathOf(item);
    if (path == null) return;
    error = '';
    activeId = item.id;
    position = Duration.zero;
    duration = Duration.zero;
    notifyListeners();
    try {
      await _ensurePlayer().playUrl(path);
    } catch (e) {
      error = '$e';
      playing = false;
      notifyListeners();
    }
  }

  /// Toca/pausa uma faixa da lista (fora de "tocar todos").
  Future<void> toggle(FundoItem item) async {
    if (activeId == item.id) {
      await togglePause();
      return;
    }
    playlist = null;
    shuffled = false;
    _playQueue = const [];
    await _start(item);
  }

  Future<void> togglePause() async {
    final player = _player;
    if (player == null || activeId == null) return;
    if (playing) {
      await player.pause();
    } else {
      await player.resume();
    }
  }

  Future<void> playAll(FundoScope scope, {bool shuffle = false}) async {
    final items = scope == FundoScope.system ? system : user;
    if (items.isEmpty) return;
    final ids = items.map((e) => e.id).toList();
    if (shuffle) ids.shuffle(_random);
    playlist = scope;
    shuffled = shuffle;
    _playQueue = ids;
    await _start(items.firstWhere((e) => e.id == ids.first));
  }

  Future<void> stop() async {
    await _player?.stop();
    activeId = null;
    playing = false;
    position = Duration.zero;
    duration = Duration.zero;
    playlist = null;
    shuffled = false;
    _playQueue = const [];
    notifyListeners();
  }

  Future<void> seek(Duration value) async {
    position = value;
    notifyListeners();
    await _player?.seek(value);
  }

  Future<void> setVolume(int value) async {
    volume = value.clamp(0, 100);
    muted = false;
    notifyListeners();
    await _player?.setVolume(volume / 100);
  }

  Future<void> toggleMute() async {
    muted = !muted;
    notifyListeners();
    await _player?.setVolume(muted ? 0 : volume / 100);
  }

  void toggleLoop(FundoItem item) {
    loopId = loopId == item.id ? null : item.id;
    notifyListeners();
  }

  Future<void> _onCompleted() async {
    final current = activeItem;
    if (current == null) return;
    if (loopId == current.id) {
      await _start(current);
      return;
    }
    final index = _playQueue.indexOf(current.id);
    if (index >= 0 && index + 1 < _playQueue.length) {
      final nextId = _playQueue[index + 1];
      for (final item in [...system, ...user]) {
        if (item.id == nextId) {
          await _start(item);
          return;
        }
      }
    }
    // Fim da faixa ou da lista: player parado, sessão encerrada.
    activeId = null;
    playing = false;
    position = Duration.zero;
    playlist = null;
    shuffled = false;
    _playQueue = const [];
    notifyListeners();
  }

  // ── Downloads ─────────────────────────────────────────────────────────

  void download(String defaultId) {
    if (_storage == null) return;
    if (_queue.contains(defaultId) || _downloadingId == defaultId) return;
    if (!pending.any((p) => p.item.id == defaultId)) return;
    _queue.add(defaultId);
    downloadError = '';
    notifyListeners();
    unawaited(_pump());
  }

  void downloadAll() {
    for (final p in pending) {
      if (p.status == FundoDownloadStatus.idle) _queue.add(p.item.id);
    }
    downloadError = '';
    notifyListeners();
    unawaited(_pump());
  }

  /// Esvazia a fila; o arquivo em andamento é interrompido e descartado.
  void cancelDownloads() {
    _queue.clear();
    if (_downloadingId != null) _cancelQueue = true;
    notifyListeners();
  }

  Future<void> _pump() async {
    final storage = _storage;
    if (storage == null || _downloadingId != null) return;
    while (_queue.isNotEmpty) {
      final id = _queue.removeAt(0);
      final item = fundosDefaults.firstWhere((d) => d.id == id);
      _downloadingId = id;
      _cancelQueue = false;
      notifyListeners();
      try {
        await storage.downloadSystem(item, isCancelled: () => _cancelQueue);
      } on FundosDownloadCancelled {
        // Cancelado pelo usuário: sem aviso.
      } catch (_) {
        downloadError = item.title;
      }
      _downloadingId = null;
      _cancelQueue = false;
      await load();
    }
  }

  // ── Arquivos do usuário e nomes ───────────────────────────────────────

  Future<void> importFile(String sourcePath, String fileName) async {
    final storage = _storage;
    if (storage == null) return;
    await storage.importUser(sourcePath, fileName);
    await load();
  }

  Future<void> rename(FundoItem item, String label) async {
    final storage = _storage;
    if (storage == null) return;
    final next = Map<String, String>.from(labels);
    final clean = label.trim();
    if (clean.isEmpty) {
      next.remove(item.fileName);
    } else {
      next[item.fileName] = clean.length > 120
          ? clean.substring(0, 120)
          : clean;
    }
    await storage.saveLabels(next);
    await load();
  }

  Future<void> delete(FundoItem item) async {
    final storage = _storage;
    if (storage == null) return;
    if (activeId == item.id) await stop();
    if (item.scope == FundoScope.system) {
      await storage.deleteSystem(item.fileName);
    } else {
      await storage.deleteUser(item.fileName);
      if (labels.containsKey(item.fileName)) {
        final next = Map<String, String>.from(labels)..remove(item.fileName);
        await storage.saveLabels(next);
      }
    }
    if (loopId == item.id) loopId = null;
    await load();
  }

  @override
  void dispose() {
    for (final sub in _subs) {
      unawaited(sub.cancel());
    }
    _player?.dispose();
    super.dispose();
  }
}
