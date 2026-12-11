/// Fundos musicais do desktop conectado: os fundos já baixados e o player do
/// módulo. Nada é copiado para o celular.
class RemoteFundoItem {
  const RemoteFundoItem({required this.id, required this.title});

  /// `system:<arquivo>` ou `user:<arquivo>`.
  final String id;
  final String title;
}

/// Fundo padrão que falta no desktop: `downloading`, `queued` ou `idle`.
class RemoteFundoPending {
  const RemoteFundoPending({
    required this.id,
    required this.title,
    this.status = 'idle',
  });

  final String id;
  final String title;
  final String status;
}

class RemoteFundosState {
  const RemoteFundosState({
    required this.system,
    required this.user,
    this.pendingDefaults = 0,
    this.activeId,
    this.title = '',
    this.playing = false,
    this.playlist,
    this.shuffled = false,
    this.loopId,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.volume = 85,
    this.muted = false,
    this.error = '',
    this.canDownload = false,
    this.pending = const [],
    this.downloadError = '',
  });

  /// O desktop baixa os padrões pelo celular (desktops antigos não dizem).
  final bool canDownload;
  final List<RemoteFundoPending> pending;
  final String downloadError;

  bool get hasQueue => pending.any((item) => item.status == 'queued');

  final List<RemoteFundoItem> system;
  final List<RemoteFundoItem> user;

  /// Fundos padrões ainda não baixados no desktop.
  final int pendingDefaults;
  final String? activeId;
  final String title;
  final bool playing;

  /// Tocando todos: `system` ou `user`.
  final String? playlist;
  final bool shuffled;
  final String? loopId;
  final Duration position;
  final Duration duration;
  final int volume;
  final bool muted;
  final String error;

  bool get hasSession => activeId != null;

  static RemoteFundosState? parse(Object? raw) {
    if (raw is! Map) return null;
    List<RemoteFundoItem> items(Object? list) => list is List
        ? [
            for (final item in list)
              if (item is Map && item['id'] is String)
                RemoteFundoItem(
                  id: item['id'] as String,
                  title: item['title'] is String
                      ? item['title'] as String
                      : item['id'] as String,
                ),
          ]
        : const [];
    int intOf(Object? value, [int fallback = 0]) =>
        value is num ? value.toInt() : fallback;
    String? stringOf(Object? value) =>
        value is String && value.isNotEmpty ? value : null;
    final playlist = raw['playlist'];
    return RemoteFundosState(
      system: items(raw['system']),
      user: items(raw['user']),
      pendingDefaults: intOf(raw['pendingDefaults']),
      activeId: stringOf(raw['activeId']),
      title: stringOf(raw['title']) ?? '',
      playing: raw['playing'] == true,
      playlist: playlist == 'system' || playlist == 'user'
          ? playlist as String
          : null,
      shuffled: raw['shuffled'] == true,
      loopId: stringOf(raw['loopId']),
      position: Duration(milliseconds: intOf(raw['positionMs'])),
      duration: Duration(milliseconds: intOf(raw['durationMs'])),
      volume: intOf(raw['volume'], 85).clamp(0, 100),
      muted: raw['muted'] == true,
      error: stringOf(raw['error']) ?? '',
      canDownload: raw['canDownload'] == true,
      pending: raw['pending'] is List
          ? [
              for (final item in raw['pending'] as List)
                if (item is Map && item['id'] is String)
                  RemoteFundoPending(
                    id: item['id'] as String,
                    title: stringOf(item['title']) ?? item['id'] as String,
                    status:
                        item['status'] == 'downloading' ||
                            item['status'] == 'queued'
                        ? item['status'] as String
                        : 'idle',
                  ),
            ]
          : const [],
      downloadError: stringOf(raw['downloadError']) ?? '',
    );
  }
}
