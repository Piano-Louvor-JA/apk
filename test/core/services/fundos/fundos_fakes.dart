import 'dart:async';
import 'dart:io';

import 'package:louvorja_piano_mobile/core/services/fundos/fundos_manifest.dart';
import 'package:louvorja_piano_mobile/core/services/fundos/fundos_storage.dart';
import 'package:louvorja_piano_mobile/core/services/hymn_audio_player.dart';

class FakeFundosStorage implements FundosStorage {
  FakeFundosStorage({Set<String>? system, List<String>? user})
    : systemFiles = system ?? {},
      userFiles = user ?? [];

  final Set<String> systemFiles;
  final List<String> userFiles;
  Map<String, String> labels = {};
  final List<String> downloads = [];
  final Set<String> failing = {};

  /// Download só termina quando o teste completa.
  Completer<void>? gate;

  @override
  Future<Set<String>> listSystem() async => {...systemFiles};

  @override
  Future<List<String>> listUser() async => [...userFiles]..sort();

  @override
  Future<String> systemPath(String fileName) async => '/s/$fileName';

  @override
  Future<String> userPath(String fileName) async => '/u/$fileName';

  @override
  Future<void> downloadSystem(
    FundoDefault item, {
    bool Function()? isCancelled,
  }) async {
    downloads.add(item.id);
    final wait = gate;
    if (wait != null) await wait.future;
    if (isCancelled?.call() == true) throw const FundosDownloadCancelled();
    if (failing.contains(item.id)) throw const HttpException('500');
    systemFiles.add(item.fileName);
  }

  @override
  Future<String> importUser(String sourcePath, String fileName) async {
    userFiles.add(fileName);
    return fileName;
  }

  @override
  Future<void> deleteSystem(String fileName) async =>
      systemFiles.remove(fileName);

  @override
  Future<void> deleteUser(String fileName) async => userFiles.remove(fileName);

  @override
  Future<Map<String, String>> loadLabels() async => {...labels};

  @override
  Future<void> saveLabels(Map<String, String> next) async => labels = {...next};
}

class FakeFundosPlayer implements HymnAudioPlayer {
  final played = <String>[];
  final volumes = <double>[];
  final _playing = StreamController<bool>.broadcast(sync: true);
  final _done = StreamController<void>.broadcast(sync: true);
  final _pos = StreamController<Duration>.broadcast(sync: true);
  final _dur = StreamController<Duration>.broadcast(sync: true);
  bool _isPlaying = false;
  String? _url;
  Duration? seeked;

  void finish() => _done.add(null);
  void emitPosition(Duration d) => _pos.add(d);
  void emitDuration(Duration d) => _dur.add(d);

  void _set(bool value) {
    _isPlaying = value;
    _playing.add(value);
  }

  @override
  String? get currentUrl => _url;
  @override
  bool get isPlaying => _isPlaying;
  @override
  Stream<bool> get playingStream => _playing.stream;
  @override
  Stream<void> get completionStream => _done.stream;
  @override
  Stream<Duration> get positionStream => _pos.stream;
  @override
  Stream<Duration> get durationStream => _dur.stream;
  @override
  Future<void> seek(Duration position) async => seeked = position;
  @override
  Future<void> setVolume(double v) async => volumes.add(v);
  @override
  Future<void> toggleUrl(String url) => playUrl(url);
  @override
  Future<void> playUrl(String url) async {
    played.add(url);
    _url = url;
    _set(true);
  }

  @override
  Future<void> pause() async => _set(false);
  @override
  Future<void> resume() async => _set(true);
  @override
  Future<void> stop() async {
    _url = null;
    _set(false);
  }

  @override
  void dispose() {}
}
