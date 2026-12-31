library;

import 'package:dio/dio.dart';
import 'package:louvorja_piano_mobile/core/network/api_dio.dart';
import 'package:path_provider/path_provider.dart';

import '../../data/repositories/music_offline_repository_native.dart';
import 'offline_music_port.dart';

class OfflineMusicService implements OfflineMusicPort, OfflineLibraryPort {
  /// Um índice só para o app: cada tela com o seu gravava por cima do que as
  /// outras tinham baixado.
  static final _repositories = <String, MusicOfflineRepository>{};

  @override
  bool get isSupported => true;

  Future<MusicOfflineRepository> _repositoryForApp() async {
    final documents = await getApplicationDocumentsDirectory();
    final root = '${documents.path}/music-offline';
    return _repositories.putIfAbsent(
      root,
      () => MusicOfflineRepository(createApiDio(), root),
    );
  }

  @override
  Future<String?> localPathFor(
    int musicId, {
    bool instrumental = false,
  }) async => (await _repositoryForApp()).localPathFor(
    musicId,
    instrumental: instrumental,
  );

  @override
  Future<List<OfflineListedTrack>> listDownloaded({int? albumId}) async {
    final tracks = await (await _repositoryForApp()).listDownloaded(
      albumId: albumId,
    );
    return tracks
        .map(
          (t) => OfflineListedTrack(
            musicId: t.musicId,
            path: t.path,
            title: t.title,
            number: t.number,
            albumId: t.albumId,
            albumName: t.albumName,
          ),
        )
        .toList();
  }

  @override
  Future<void> saveMetadata({
    required int musicId,
    required String title,
    String? number,
    int? albumId,
    String? albumName,
    bool instrumental = false,
  }) async {
    await (await _repositoryForApp()).saveMetadata(
      OfflineTrackMeta(
        musicId: musicId,
        title: title,
        number: number,
        albumId: albumId,
        albumName: albumName,
        instrumental: instrumental,
      ),
    );
  }

  @override
  Future<void> remove(int musicId, {bool instrumental = false}) async =>
      (await _repositoryForApp()).remove(musicId, instrumental: instrumental);

  @override
  Future<String> download({
    required int musicId,
    required String url,
    bool instrumental = false,
    ProgressCallback? onReceiveProgress,
  }) async => (await _repositoryForApp()).download(
    musicId: musicId,
    url: url,
    instrumental: instrumental,
    onReceiveProgress: onReceiveProgress,
  );
}

OfflineMusicService createOfflineMusicService() => OfflineMusicService();
