library;

import 'dart:async';

import '../../domain/entities/hymn.dart';
import 'download_url_builder.dart';
import 'offline_music_port.dart';
import 'playback_resolver.dart';
import 'stream_cache_service.dart';

/// Hino pronto para tocar: detalhe (letra e fundos) e fonte do áudio.
typedef HymnPlaybackSource = ({Hymn detail, String source, bool isLocal});

/// Fonte de um hino com o arquivo local em primeiro lugar.
abstract final class HymnPlayback {
  /// Baixado: toca do aparelho, mesmo que o detalhe não carregue (usa
  /// [fallback]). Não baixado: toca pela rede e já baixa para a próxima vez.
  /// null = o hino não tem áudio.
  static Future<HymnPlaybackSource?> resolve({
    required int musicId,
    required Future<Hymn> Function() fetchDetail,
    required Hymn fallback,
    required OfflineMusicPort offline,
    int? albumId,
    String? albumName,
    Future<bool> Function()? wifiCheck,
  }) async {
    final local = await PlaybackResolver.localFor(
      musicId: musicId,
      offline: offline,
    );
    if (local != null) {
      var detail = fallback;
      try {
        detail = await fetchDetail().timeout(const Duration(seconds: 4));
      } catch (_) {
        // Sem rede: o áudio baixado toca do mesmo jeito.
      }
      return (detail: detail, source: local, isLocal: true);
    }

    final detail = await fetchDetail();
    final path = detail.urlMusic ?? '';
    if (path.isEmpty) return null;
    final source = DownloadUrlBuilder.build(path);
    unawaited(
      StreamCacheService(offline: offline, wifiCheck: wifiCheck).onRemotePlay(
        musicId: musicId,
        url: source,
        title: detail.title ?? fallback.title ?? 'Hino #$musicId',
        number: (detail.number ?? fallback.number)?.toString(),
        albumId: albumId,
        albumName: albumName,
      ),
    );
    return (detail: detail, source: source, isLocal: false);
  }
}
