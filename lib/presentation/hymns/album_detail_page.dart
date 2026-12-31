library;

import 'package:louvorja_piano_mobile/core/services/hymn_volume.dart';
import 'package:louvorja_piano_mobile/data/datasources/local/playlist_storage.dart';
import 'package:louvorja_piano_mobile/core/services/playlist_player.dart';
import 'dart:math';
import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import 'package:louvorja_piano_mobile/core/services/dlna/stage_session.dart';
import 'package:louvorja_piano_mobile/core/services/palco/palco_controller.dart'
    show PalcoAudioRoute;
import 'package:louvorja_piano_mobile/app/theme/app_spacing.dart';
import 'package:louvorja_piano_mobile/core/services/hymn_audio_player.dart';
import 'package:louvorja_piano_mobile/core/services/hymn_catalog_provider.dart';
import 'package:louvorja_piano_mobile/core/services/download_queue.dart';
import 'package:louvorja_piano_mobile/core/services/download_queue_storage_factory.dart';
import 'package:louvorja_piano_mobile/core/services/download_url_builder.dart';
import 'package:louvorja_piano_mobile/core/services/connectivity_service.dart';
import 'package:louvorja_piano_mobile/core/services/now_playing.dart';
import 'package:louvorja_piano_mobile/core/services/hymn_player_adapter.dart';
import 'package:louvorja_piano_mobile/presentation/hymns/now_playing_page.dart';
import 'package:louvorja_piano_mobile/core/services/offline_library_filter.dart';
import 'package:louvorja_piano_mobile/core/services/stream_cache_service.dart';
import 'package:louvorja_piano_mobile/core/services/offline_music_port.dart';
import 'package:louvorja_piano_mobile/core/services/playback_resolver.dart';
import 'package:louvorja_piano_mobile/core/services/offline_music_service.dart';
import 'package:louvorja_piano_mobile/data/datasources/local/catalog_cache.dart';
import 'package:louvorja_piano_mobile/data/datasources/remote/louvorja_api_impl.dart';
import 'package:louvorja_piano_mobile/data/repositories/hymn_repository_impl.dart';
import 'package:louvorja_piano_mobile/domain/entities/hymn.dart';
import 'package:louvorja_piano_mobile/domain/repositories/hymn_repository.dart';
import 'package:louvorja_piano_mobile/presentation/shared/widgets/hymn_list_tile.dart';
import 'package:louvorja_piano_mobile/core/constants/api_config.dart';
import 'bloc/hymns_bloc.dart';

// coverage:ignore-start
// Helper so chamado de dentro de blocos coverage:ignore (depende de plataforma)
String _languageCode(BuildContext context) {
  try {
    return context.locale.languageCode;
  } catch (_) {
    return 'pt';
  }
}
// coverage:ignore-end

class AlbumDetailPage extends StatefulWidget {
  final int albumId;

  /// Injeção opcional para testes; produção usa o singleton por plataforma.
  final HymnAudioPlayer? audioPlayer;

  /// Porta offline injetável para testes; produção usa a factory nativa.
  final OfflineMusicPort? offlineService;

  const AlbumDetailPage({
    super.key,
    required this.albumId,
    this.audioPlayer,
    this.offlineService,
  });

  @override
  State<AlbumDetailPage> createState() => _AlbumDetailPageState();
}

class _AlbumDetailPageState extends State<AlbumDetailPage>
    with WidgetsBindingObserver {
  Future<List<Hymn>>? _hymnsFuture;
  final _hymnNumberController = TextEditingController();
  final _hymnNumberFocusNode = FocusNode();
  bool _autoFocusRequested = false;
  bool _inputVisible = false;

  void _requestHymnNumberFocus() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_inputVisible || _hymnNumberFocusNode.hasFocus) return;
      final focused = FocusManager.instance.primaryFocus;
      // Bloqueia roubo de foco apenas se OUTRO campo editável está ativo
      // (RF-01/AC-4); FocusScope/auxiliares não são editáveis e não bloqueiam.
      if (focused != null &&
          focused != _hymnNumberFocusNode &&
          focused.context?.widget is EditableText) {
        return;
      }
      _autoFocusRequested = true;
      _hymnNumberFocusNode.requestFocus();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _requestHymnNumberFocus();
  }

  @override
  void deactivate() {
    super.deactivate();
    _requestHymnNumberFocus();
  }

  int? _loadingMusicId;
  int? _expandedHymnId;
  int? _playingHymnId;
  bool _playingInstrumental = false; // modo corrente (F3.3 UX toggle)
  StreamSubscription<bool>? _playingSubscription;
  final Set<int> _downloadedIds = {};
  final Set<int> _downloadingIds = {};
  bool _batchDownloading = false;
  String? _batchTrackTitle;
  int? _batchTrackIndex; // posição na fila (1-based)
  int? _batchTrackTotalCount; // tamanho do lote
  int _batchTrackReceived = 0;
  int _batchTrackTotal = 0;

  /// Fila de "Tocar tudo": hinos restantes do álbum na ordem da tracklist.
  /// Ao terminar uma faixa (completionStream), avança automaticamente.
  List<Hymn> _playbackQueue = [];
  StreamSubscription<void>? _completionSubscription;

  HymnAudioPlayer get _player => widget.audioPlayer ?? HymnAudioPlayer.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _hymnNumberFocusNode.addListener(_selectHymnNumberOnFocus);
    // Sincroniza o ícone quando a faixa termina, falha ou é pausada externamente.
    _playingSubscription = _player.playingStream.listen((playing) {
      if (!playing && mounted) {
        setState(() => _playingHymnId = null);
      }
    });
    // Tocar tudo: ao completar a faixa atual, pula para a próxima da fila.
    _completionSubscription = _player.completionStream.listen((_) {
      _playNextInQueue();
    });
  }

  void _selectHymnNumberOnFocus() {
    if (!_hymnNumberFocusNode.hasFocus || !_autoFocusRequested) return;
    _autoFocusRequested = false;
    final text = _hymnNumberController.text;
    _hymnNumberController.selection = TextSelection(
      baseOffset: 0,
      extentOffset: text.length,
    );
  }

  Future<void> _submitHymnNumber(List<Hymn> hymns) async {
    final number = int.tryParse(_hymnNumberController.text.trim());
    if (number == null) return;
    final hymn = hymns.where((item) => item.number == number).firstOrNull;
    if (hymn != null) await _togglePlay(hymn, instrumental: false);
  }

  /// Avança para a próxima faixa da fila (Tocar tudo). Fim da fila encerra
  /// o modo fila silenciosamente.
  Future<void> _playNextInQueue() async {
    if (!mounted || _playbackQueue.isEmpty) return;
    final next = _playbackQueue.first;
    _playbackQueue = _playbackQueue.sublist(1);
    await _togglePlay(next, instrumental: false);
  }

  /// Toca o álbum inteiro na ordem da tracklist (Tocar tudo).
  Future<void> _playAll(List<Hymn> hymns, {bool shuffled = false}) async {
    if (hymns.isEmpty) return;
    PlaylistPlayer.instance.stop();
    _playbackQueue = hymns.toList();
    if (shuffled) _playbackQueue.shuffle(Random());
    await _playNextInQueue();
  }

  /// "Adicionar à fila" (paridade desktop): soma as faixas do álbum ao fim
  /// do que está tocando (fila deste álbum ou playlist); sem fila, toca.
  Future<void> _appendToQueue(List<Hymn> hymns) async {
    if (hymns.isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    final appendedToPlaylist = PlaylistPlayer.instance.append([
      for (final h in hymns)
        PlaylistItem(
          musicId: h.id,
          albumId: widget.albumId,
          title: h.title ?? 'Hino #${h.id}',
        ),
    ]);
    if (!appendedToPlaylist) {
      final albumQueueActive =
          _playingHymnId != null || _playbackQueue.isNotEmpty;
      if (albumQueueActive) {
        _playbackQueue = [..._playbackQueue, ...hymns];
      } else {
        await _playAll(hymns);
        return;
      }
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text('albums.appendedQueue'.tr(args: ['${hymns.length}'])),
      ),
    );
  }

  // Bloco depende de HymnAudioPlayer.instance (plataforma)
  // coverage:ignore-start
  /// Linha tocada = hino selecionado no miniplayer (pausado); o play do
  /// miniplayer é quem começa a tocar.
  int? _selectedHymnId;

  Future<void> _selectHymn(Hymn hymn) async {
    // Player fechado (faixa limpa): o toque volta a mostrar o player,
    // mesmo que a linha ainda esteja marcada.
    final inPlayer = nowPlaying.track?.hymnId == hymn.id;
    if (inPlayer && (_selectedHymnId == hymn.id || _playingHymnId == hymn.id)) {
      // Já selecionado: o toque abre/fecha a letra, como antes.
      setState(
        () => _expandedHymnId = _expandedHymnId == hymn.id ? null : hymn.id,
      );
      return;
    }
    await _togglePlay(hymn, instrumental: false, autoplay: false);
  }

  Future<void> _togglePlay(
    Hymn hymn, {
    required bool instrumental,
    bool autoplay = true,
  }) async {
    final player = _player;

    // Retomar a faixa pausada não deve consultar a API nem recarregar a fonte.
    final track = nowPlaying.track;
    if (!autoplay && track?.hymnId == hymn.id) {
      if (mounted) setState(() => _selectedHymnId = hymn.id);
      return;
    }
    if (!player.isPlaying &&
        track?.hymnId == hymn.id &&
        track?.instrumental == instrumental &&
        track?.audioSource != null &&
        track?.audioSource == player.currentUrl) {
      try {
        final stage = StageSession.instance;
        await player.setVolume(
          effectiveHymnVolume,
        );
        await player.resume();
        if (stage.isPalcoMode && stage.audioRoute != PalcoAudioRoute.local) {
          stage.resumeHymnAudio();
        }
        nowPlaying.setPlaying(true);
        _playingInstrumental = instrumental;
        if (mounted) setState(() => _playingHymnId = hymn.id);
      } catch (error) {
        debugPrint('Falha ao retomar hino: $error');
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('errors.playback'.tr())));
        }
      }
      return;
    }

    // Mesmo hino em execução:
    // - mesmo modo -> pausa (toggle play/pause clássico)
    // - outro modo (cantado <-> playback) -> TROCA o modo sem pausar
    //   (UX 2026-08-18: clicar no playback quando já toca cantado volta
    //   pro playback e vice-versa — o usuário espera alternância).
    if (_playingHymnId == hymn.id) {
      if (_playingInstrumental != instrumental) {
        await player.stop();
        nowPlaying.stop();
        if (mounted) setState(() => _playingHymnId = null);
        // cai através pro fluxo normal iniciar o novo modo
      } else {
        await player.pause();
        StageSession.instance.pauseHymnAudio();
        nowPlaying.pause();
        if (mounted) setState(() => _playingHymnId = null);
        return;
      }
    }

    setState(() => _loadingMusicId = hymn.id);
    try {
      // Offline-first: faixa baixada toca do disco sem consultar a API
      // (funciona sem internet e economiza requests).
      final local = await PlaybackResolver.localFor(
        musicId: hymn.id,
        instrumental: instrumental,
        offline: _offline,
      );
      String source;
      Hymn? fullDetail;
      if (local != null) {
        source = local;
        // Faixa baixada: o áudio vem do disco, mas a letra e o fundo vêm do
        // detalhe (bundle/cache/API). Sem ele a prévia e a tela cheia ficam
        // só com o título e sem imagem. Falha/sem rede = segue como antes.
        try {
          fullDetail = await _repository()
              .getHymnDetails(hymn.id)
              .timeout(const Duration(seconds: 4));
        } catch (_) {}
      } else {
        final detail = await _repository().getHymnDetails(hymn.id);
        fullDetail = detail;
        final relativeUrl = instrumental
            ? detail.urlInstrumental
            : detail.urlMusic;
        if (relativeUrl == null || relativeUrl.isEmpty) {
          if (mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text('errors.notFound'.tr())));
          }
          return;
        }
        source = DownloadUrlBuilder.build(relativeUrl);
        // Download sob demanda (ouvir = baixar): em Wi-Fi, o play remoto
        // dispara em background o cache da faixa com metadados. Falha
        // silenciosa — reprodução nunca depende disto.
        unawaited(
          StreamCacheService(offline: _offline).onRemotePlay(
            musicId: hymn.id,
            url: source,
            title: hymn.title ?? 'Hino #${hymn.id}',
            number: hymn.number?.toString(),
            albumId: widget.albumId,
            albumName: hymnCatalogProvider.albumNameById(widget.albumId),
            instrumental: instrumental,
          ),
        );
      }
      // Atualiza o ícone imediatamente no clique. O evento onPlay do browser
      // pode chegar após alguns frames, mas a intenção do usuário é inequívoca.
      _playingInstrumental = instrumental;
      if (mounted) {
        setState(() {
          _selectedHymnId = hymn.id;
          if (autoplay) _playingHymnId = hymn.id;
        });
      }
      // F3.4: roteia áudio ao Palco também no play direto da lista
      // (antes só roteava abrindo o NowPlayingPage — bug 2026-08-18).
      if (autoplay && StageSession.instance.isOn) {
        StageSession.instance.playHymnAudio(
          source,
          title: hymn.title ?? '',
          subtitle: instrumental ? 'Instrumental' : null,
          cover: hymn.imageUrl,
        );
        if (StageSession.instance.audioRoute == PalcoAudioRoute.tv) {
          // F3.3e: mudo, não pausado — player local é o relógio dos slides.
          await player.setVolume(0);
        } else {
          await player.setVolume(hymnVolume.value);
        }
      }
      // Online usa detalhe completo; offline preserva fluxo sem API.
      final detailForReopen = fullDetail ?? hymn;
      nowPlaying.start(
        hymnId: hymn.id,
        title: hymn.title ?? '',
        album: hymnCatalogProvider.albumNameById(widget.albumId) ?? '',
        albumId: widget.albumId,
        durationMs: hymn.durationMs,
        detail: detailForReopen,
        instrumental: instrumental,
        albumCoverUrl: hymnCatalogProvider.albumCoverById(widget.albumId),
        audioSource: source,
        audioIsLocal: local != null,
      );
      if (!autoplay) {
        // Selecionado e pronto: o play do miniplayer começa a tocar.
        if (player.isPlaying) await player.pause();
        nowPlaying.setPlaying(false);
        return;
      }
      await player.playUrl(source);
    } catch (error, stackTrace) {
      // Não ocultar falha de streaming/local: logcat deve mostrar a causa
      // real (URL remota, ExoPlayer ou MP3 local) para diagnóstico.
      debugPrint('Falha ao tocar hino: $error\n$stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('errors.playback'.tr())));
      }
    } finally {
      if (mounted) setState(() => _loadingMusicId = null);
    }
  }

  bool _isThisPlaying(Hymn hymn) => _playingHymnId == hymn.id;

  /// Abre o player modo vídeo (slides sincronizados — paridade Electron).
  /// Busca o detail (lyric estruturado) e abre a tela cheia; o áudio
  /// inicia pela URL remota ou arquivo local (PlaybackResolver).
  Future<void> _openNowPlaying(Hymn hymn, {bool instrumental = false}) async {
    setState(() => _loadingMusicId = hymn.id);
    try {
      var detail = hymn;
      if (hymn.lyricRaw == null) {
        detail = await _repository().getHymnDetails(hymn.id);
      }

      // Fonte de áudio: local baixada > URL remota.
      final local = await PlaybackResolver.localFor(
        musicId: hymn.id,
        instrumental: instrumental,
        offline: _offline,
      );
      final relativeUrl = instrumental
          ? detail.urlInstrumental
          : detail.urlMusic;
      if (local == null && (relativeUrl == null || relativeUrl.isEmpty)) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('errors.notFound'.tr())));
        }
        return;
      }
      final source = local ?? DownloadUrlBuilder.build(relativeUrl!);
      if (local == null) {
        unawaited(
          StreamCacheService(offline: _offline).onRemotePlay(
            musicId: hymn.id,
            url: source,
            title: hymn.title ?? 'Hino #${hymn.id}',
            number: hymn.number?.toString(),
            albumId: widget.albumId,
            albumName: hymnCatalogProvider.albumNameById(widget.albumId),
            instrumental: instrumental,
          ),
        );
      }

      // Detail completo (lyricRaw) pro reabrir via mini player —
      // hymn do catálogo não tem letra (bug 2026-08-21).
      final detailFull = await _repository().getHymnDetails(hymn.id);
      nowPlaying.start(
        hymnId: hymn.id,
        title: hymn.title ?? '',
        album: hymnCatalogProvider.albumNameById(widget.albumId) ?? '',
        albumId: widget.albumId,
        durationMs: hymn.durationMs,
        detail: detailFull,
        instrumental: instrumental,
        albumCoverUrl: hymnCatalogProvider.albumCoverById(widget.albumId),
        audioSource: source,
        audioIsLocal: local != null,
      );
      await _player.playUrl(source);

      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => NowPlayingPage(
            detail: detail,
            instrumental: instrumental,
            // Cover do ALBUM pro now-playing do Palco (quadradinho na TV).
            albumCoverUrl: hymnCatalogProvider.albumCoverById(widget.albumId),
            player: HymnPlayerAdapter(_player),
            filesUrl: ApiConfig.urlFiles,
            audioSource: source, // F3.2: roteamento de áudio no Palco
            audioIsLocal: local != null,
            offlineService: _offline,
            catalogDurationMs: hymn.durationMs,
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('errors.connection'.tr())));
      }
    } finally {
      if (mounted) setState(() => _loadingMusicId = null);
    }
  }
  // coverage:ignore-end

  OfflineMusicPort get _offline =>
      widget.offlineService ?? createOfflineMusicService();

  Future<void> _downloadTrack(Hymn hymn) async {
    if (!_offline.isSupported) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Downloads disponíveis apenas no app.')),
      );
      return;
    }
    if (_downloadedIds.contains(hymn.id) || _downloadingIds.contains(hymn.id)) {
      return;
    }
    setState(() => _downloadingIds.add(hymn.id));
    try {
      final detail = await _repository().getHymnDetails(hymn.id);
      final url = detail.urlMusic ?? '';
      if (url.isNotEmpty) {
        await _offline.download(
          musicId: hymn.id,
          url: DownloadUrlBuilder.build(url),
        );
        final OfflineMusicPort offline = _offline;
        if (offline is OfflineLibraryPort) {
          await (offline as OfflineLibraryPort).saveMetadata(
            musicId: hymn.id,
            title: hymn.title ?? 'Hino #${hymn.id}',
            number: hymn.number?.toString(),
            albumId: widget.albumId,
            albumName: hymnCatalogProvider.albumNameById(widget.albumId),
          );
        }
      }
      if (mounted) {
        setState(() {
          _downloadedIds.add(hymn.id);
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao baixar "${hymn.title}".')),
        );
      }
    } finally {
      if (mounted) setState(() => _downloadingIds.remove(hymn.id));
    }
  }

  Future<void> _removeTrack(Hymn hymn) async {
    try {
      await _queue?.cancel(hymn.id);
      await _offline.remove(hymn.id);
      if (mounted) setState(() => _downloadedIds.remove(hymn.id));
    } catch (_) {}
  }

  DownloadQueue? _queue;

  /// Fila serial persistida: sobrevive ao fechamento do app (pendencias
  /// em disco) e mostra progresso por faixa (bytes recebidos/total).
  Future<void> _downloadAlbum(List<Hymn> hymns) async {
    if (!_offline.isSupported || _batchDownloading) return;
    final repo = _repository();
    final messenger = ScaffoldMessenger.of(context);
    final queue = _queue ??= DownloadQueue(
      offline: _offline,
      storage: createDownloadQueueStorage(),
    );

    setState(() {
      _batchDownloading = true;
    });

    // Resolve URLs primeiro (rate limit da API separado do download).
    final items = <DownloadQueueItem>[];
    for (final hymn in hymns) {
      if (_downloadedIds.contains(hymn.id)) continue;
      try {
        final detail = await repo.getHymnDetails(hymn.id);
        final url = detail.urlMusic ?? '';
        if (url.isNotEmpty) {
          items.add(
            DownloadQueueItem(
              musicId: hymn.id,
              title: hymn.title ?? '${hymn.id}',
              url: DownloadUrlBuilder.build(url),
            ),
          );
        }
      } catch (_) {
        // detalhe falhou: item nao entra na fila agora (proximo lote)
      }
    }

    final total = items.length;
    queue.notifier.addListener(_onQueueProgress);
    queue.enqueue(items);
    await queue.done;
    final failed = queue.failedCount;
    queue.notifier.removeListener(_onQueueProgress);

    if (!mounted) return;
    // Reflete no UI o que a fila concluiu (consulta o indice offline real,
    // nao o estado em memoria da fila).
    final doneIds = <int>{};
    for (final item in items) {
      if (await _offline.localPathFor(item.musicId) != null) {
        doneIds.add(item.musicId);
      }
    }
    setState(() {
      _batchDownloading = false;
      _downloadedIds.addAll(doneIds);
      _batchTrackTitle = null;
      _batchTrackReceived = 0;
      _batchTrackTotal = 0;
      _batchTrackIndex = null;
      _batchTrackTotalCount = null;
    });
    if (failed > 0) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'downloads.albumErrors'.tr(
              namedArgs: {'count': '$failed', 'total': '$total'},
            ),
          ),
        ),
      );
    }
  }

  void _onQueueProgress() {
    final p = _queue?.notifier.value;
    if (p == null || !mounted) return;
    setState(() {
      _batchTrackTitle = p.title;
      _batchTrackReceived = p.received;
      _batchTrackTotal = p.total;
      _batchTrackIndex = p.queueIndex;
      _batchTrackTotalCount = p.queueTotal;
    });
  }

  HymnRepository _repository() {
    try {
      return context.read<HymnsBloc>().repository;
    } catch (_) {
      final api = LouvorjaApiImpl(
        baseUrls: ApiConfig.databaseUrls(),
        filesUrls: ApiConfig.filesUrls(),
        apiToken: const String.fromEnvironment('API_TOKEN', defaultValue: ''),
        languagePrefix: _languageCode(context),
      );
      return HymnRepositoryImpl.withCommunity(api, CatalogCache.noop());
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _hymnsFuture ??= _loadHymns();
    _restoreDownloadedFlags();
  }

  /// Carrega do indice offline quais faixas deste album ja estao no disco.
  /// Nao confiar no estado em memoria: o usuario pode ter baixado em
  /// outra visita a pagina (ou noutra sessao do app).
  // coverage:ignore-start
  Future<void> _restoreDownloadedFlags() async {
    if (!_offline.isSupported) return;
    final future = _hymnsFuture;
    if (future == null) return;
    try {
      final hymns = await future;
      final downloaded = <int>{};
      for (final h in hymns) {
        if (await _offline.localPathFor(h.id) != null) {
          downloaded.add(h.id);
        }
      }
      if (mounted) setState(() => _downloadedIds.addAll(downloaded));
    } catch (_) {
      // indice offline inacessivel: mantem estado atual
    }
  }
  // coverage:ignore-end

  @override
  void dispose() {
    _playingSubscription?.cancel();
    _completionSubscription?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _hymnNumberFocusNode
      ..removeListener(_selectHymnNumberOnFocus)
      ..dispose();
    _hymnNumberController.dispose();
    super.dispose();
  }

  /// Conectividade real consultada apenas para feedback do empty-state.
  // coverage:ignore-start
  Future<bool> _isOffline() async {
    try {
      return !(await ConnectivityService().isConnected);
    } catch (_) {
      return false; // sem veredito: assume online (nao mente offline)
    }
  }
  // coverage:ignore-end

  Future<List<Hymn>> _loadHymns() async {
    // Offline-first: SEM REDE e com downloads, a lista é a BIBLIOTECA
    // BAIXADA (tocável do disco). ONLINE mostra o catálogo completo —
    // baixadas e não baixadas (bug: filtro rodava também online e
    // escondia faixas não baixadas).
    // Timeout curto: em ambiente sem path_provider (test harness) o
    // índice pode pendurar; catálogo segue como fonte.
    try {
      final offlineNow = await _isOffline().timeout(
        const Duration(seconds: 2),
        onTimeout: () => false, // sem veredito: assume online
      );
      if (offlineNow) {
        final localHymns = await OfflineLibraryFilter.hymnsForAlbum(
          albumId: widget.albumId,
          offline: _offline,
        ).timeout(const Duration(seconds: 2));
        if (localHymns != null && localHymns.isNotEmpty) return localHymns;
      }
    } catch (_) {
      // Índice offline inacessível: segue para as fontes de catálogo.
    }

    // Tenta ler o HymnsBloc da arvore (se HymnsPage proveu)
    try {
      if (!mounted) return const [];
      final bloc = context.read<HymnsBloc>();
      return await bloc.repository.getHymnsByAlbum(widget.albumId);
    } catch (_) {}

    // Fallback: cria repository localmente (nao testavel em unit test)
    // coverage:ignore-start
    final api = LouvorjaApiImpl(
      baseUrls: ApiConfig.databaseUrls(),
      filesUrls: ApiConfig.filesUrls(),
      apiToken: const String.fromEnvironment('API_TOKEN', defaultValue: ''),
    );

    HymnRepository repo;
    if (kIsWeb) {
      repo = HymnRepositoryImpl.withCommunity(api, CatalogCache.noop());
    } else {
      // Mobile: importa path_provider condicionalmente
      repo = HymnRepositoryImpl.withCommunity(api, CatalogCache.noop());
    }

    return repo.getHymnsByAlbum(widget.albumId);
    // coverage:ignore-end
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'common.back'.tr(),
          icon: const Icon(TablerIcons.arrowLeft),
          onPressed: () {
            if (context.canPop()) {
              // coverage:ignore-line
              context.pop();
            } else {
              context.go('/hymns');
            }
          },
        ),
        // coverage:ignore-start
        actions: [
          // Paridade desktop: aleatório, tocar e "Adicionar à fila".
          if (!_batchDownloading)
            FutureBuilder<List<Hymn>>(
              future: _hymnsFuture,
              builder: (context, snapshot) {
                final hymns = snapshot.data;
                final canPlay = hymns != null && hymns.isNotEmpty;
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      key: const Key('album-shuffle'),
                      tooltip: 'albums.shuffle'.tr(),
                      icon: const Icon(TablerIcons.arrowsShuffle),
                      onPressed: canPlay
                          ? () => _playAll(hymns, shuffled: true)
                          : null,
                    ),
                    IconButton(
                      key: const Key('album-play-all'),
                      tooltip: 'albums.playAll'.tr(),
                      icon: const Icon(TablerIcons.playerPlay),
                      onPressed: canPlay ? () => _playAll(hymns) : null,
                    ),
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: OutlinedButton.icon(
                        key: const Key('album-append-queue'),
                        onPressed: canPlay ? () => _appendToQueue(hymns) : null,
                        icon: const Icon(TablerIcons.playlistAdd, size: 18),
                        label: Text('albums.appendQueue'.tr()),
                      ),
                    ),
                  ],
                );
              },
            ),
          if (_batchDownloading)
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (_batchTrackTitle != null)
                      Text(
                        _batchTrackTitle!,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    // Contador de faixas ('12/75') — contexto do lote inteiro,
                    // não só da faixa corrente.
                    if (_batchTrackIndex != null &&
                        _batchTrackTotalCount != null)
                      Text(
                        '${_batchTrackIndex!}/${_batchTrackTotalCount!}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    // Barra dupla: micro = faixa corrente (bytes), macro = lote.
                    if (_batchTrackTotal > 0)
                      SizedBox(
                        width: 96,
                        child: LinearProgressIndicator(
                          value: _batchTrackReceived / _batchTrackTotal,
                          minHeight: 3,
                        ),
                      ),
                    if (_batchTrackIndex != null &&
                        _batchTrackTotalCount != null &&
                        _batchTrackTotalCount! > 0)
                      SizedBox(
                        width: 96,
                        child: LinearProgressIndicator(
                          value: _batchTrackIndex! / _batchTrackTotalCount!,
                          minHeight: 3,
                        ),
                      ),
                    if (_batchTrackTotal > 0)
                      Text(
                        '${(_batchTrackReceived / 1024 / 1024).toStringAsFixed(1)} / ${(_batchTrackTotal / 1024 / 1024).toStringAsFixed(1)} MB',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    else
                      Text(
                        'downloads.downloading'.tr(),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
            )
          else
            IconButton(
              tooltip: 'Baixar álbum',
              icon: const Icon(TablerIcons.download),
              onPressed: () {
                final future = _hymnsFuture;
                if (future == null) return;
                future.then((hymns) => _downloadAlbum(hymns));
              },
            ),
        ],
        // coverage:ignore-end
      ),
      body: FutureBuilder<List<Hymn>>(
        future: _hymnsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.s6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      TablerIcons.alertCircle,
                      size: 48,
                      color: theme.colorScheme.error,
                    ),
                    const SizedBox(height: AppSpacing.s4),
                    Text(
                      'errors.connection'.tr(),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge,
                    ),
                    const SizedBox(height: AppSpacing.s4),
                    FilledButton(
                      onPressed: () => context.pop(),
                      child: Text('common.retry'.tr()),
                    ),
                  ],
                ),
              ),
            );
          }

          final hymns = snapshot.data ?? const [];
          if (hymns.isEmpty) {
            return FutureBuilder<bool>(
              future: _isOffline(),
              builder: (context, netSnap) {
                final offline = netSnap.data ?? false;
                // Feedback honesto: distingue coletanea vazia de problema
                // de rede/cache. Nunca renderiza 'vazio' silenciosamente.
                final message = offline
                    ? 'downloads.offlineEmpty'.tr()
                    : 'common.empty'.tr();
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        offline ? TablerIcons.wifiOff : TablerIcons.playlist,
                        size: 48,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: AppSpacing.s2),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s4,
                        ),
                        child: Text(
                          message,
                          style: theme.textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          }

          _inputVisible = true;
          _requestHymnNumberFocus();
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.s4),
                child: TextField(
                  key: const Key('hymn-number-input'),
                  controller: _hymnNumberController,
                  focusNode: _hymnNumberFocusNode,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    hintText: 'Número do hino',
                    prefixIcon: const Icon(TablerIcons.search),
                    border: OutlineInputBorder(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(8),
                        bottomRight: Radius.circular(8),
                      ),
                    ),
                  ),
                  onSubmitted: (value) => _submitHymnNumber(hymns),
                ),
              ),

              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s4,
                  ),
                  itemCount: hymns.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final hymn = hymns[index];
                    final isExpanded = _expandedHymnId == hymn.id;
                    final isPlaying = _isThisPlaying(hymn);
                    final isLoading = _loadingMusicId == hymn.id;

                    // Linha da música carregada no miniplayer fica marcada.
                    final isSelected =
                        nowPlaying.track?.hymnId == hymn.id ||
                        _selectedHymnId == hymn.id;
                    return Column(
                      children: [
                        Container(
                          decoration: isSelected
                              ? BoxDecoration(
                                  color: theme.colorScheme.primary.withValues(
                                    alpha: 0.12,
                                  ),
                                  border: Border(
                                    left: BorderSide(
                                      color: theme.colorScheme.primary,
                                      width: 4,
                                    ),
                                  ),
                                  borderRadius: const BorderRadius.only(
                                    topRight: Radius.circular(8),
                                    bottomRight: Radius.circular(8),
                                  ),
                                )
                              : null,
                          // Camada transparente: o ListTile desenha o toque nela
                          // e não reclama do fundo colorido do Container.
                          child: Material(
                            type: MaterialType.transparency,
                            child: HymnListTile(
                              number:
                                  hymn.number?.toString().padLeft(3, '0') ??
                                  '---',
                              title: hymn.title ?? 'Sem titulo',
                              subtitle: hymn.formattedDuration.isEmpty
                                  ? null
                                  : hymn.formattedDuration,
                              trailing: isLoading
                                  ? const SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (hymn.hasInstrumental)
                                          IconButton(
                                            tooltip:
                                                isPlaying &&
                                                    _playingInstrumental
                                                ? 'Voltar ao cantado'
                                                : 'Playback instrumental',
                                            icon: Icon(
                                              TablerIcons.piano,
                                              color:
                                                  isPlaying &&
                                                      _playingInstrumental
                                                  ? theme.colorScheme.primary
                                                  : null,
                                            ),
                                            // coverage:ignore-line
                                            onPressed: () => _togglePlay(
                                              hymn,
                                              instrumental:
                                                  !(isPlaying &&
                                                      _playingInstrumental),
                                            ),
                                          ),
                                        // Modo vídeo (slides sincronizados)
                                        IconButton(
                                          tooltip: 'Modo vídeo',
                                          icon: const Icon(
                                            TablerIcons.slideshow,
                                            size: 20,
                                          ),
                                          onPressed: () =>
                                              _openNowPlaying(hymn),
                                        ),
                                        // coverage:ignore-start
                                        // Download por faixa (APK apenas)
                                        if (_downloadingIds.contains(hymn.id))
                                          const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        else if (_downloadedIds.contains(
                                          hymn.id,
                                        ))
                                          IconButton(
                                            tooltip: 'Remover download',
                                            icon: Icon(
                                              TablerIcons.checks,
                                              color: theme.colorScheme.primary,
                                            ),
                                            onPressed: () => _removeTrack(hymn),
                                          )
                                        else
                                          IconButton(
                                            tooltip: 'Baixar',
                                            icon: const Icon(
                                              TablerIcons.cloudDownload,
                                              size: 20,
                                            ),
                                            onPressed: () =>
                                                _downloadTrack(hymn),
                                          ),
                                        // coverage:ignore-end
                                      ],
                                    ),
                              // coverage:ignore-line
                              onTap: () => _selectHymn(hymn),
                            ),
                          ),
                        ),
                        // Letra expansivel
                        if (isExpanded &&
                            hymn.lyric != null &&
                            hymn.lyric!.isNotEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                            color: theme.colorScheme.surfaceContainer,
                            child: Text(
                              hymn.lyric!,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                height: 1.6,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
