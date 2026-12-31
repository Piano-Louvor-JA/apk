library;

import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:file/file.dart' as f;
import 'package:file/local.dart';
import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:flutter/widgets.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:path_provider/path_provider.dart';

import '../constants/api_config.dart';

/// Capas e fundos do catálogo: baixados uma vez, valem sempre.
///
/// O cache padrão obedece à validade do servidor, e a API responde
/// `no-cache`: cada capa exibida virava uma consulta, mesmo já baixada. Aqui o
/// arquivo local basta, e a rede só entra quando ele não existe.
abstract final class MediaImageCache {
  static const _name = 'media-images';

  static CacheManager? _manager;

  /// null = cache padrão (web, onde o navegador já cuida disso).
  static CacheManager? managerFor(String url) => kIsWeb || !isCatalog(url)
      ? null
      : _manager ??= create(
          fileSystem: _SupportFileSystem(_name),
          fileService: HttpFileService(),
        );

  /// Imagem de coletânea pessoal pode ser trocada pelo dono, e a da rede local
  /// vem de outro aparelho: essas seguem no cache padrão.
  static bool isCatalog(String url) {
    final uri = Uri.tryParse(url);
    return uri != null &&
        uri.scheme == 'https' &&
        !uri.pathSegments.contains('custom');
  }

  /// A mesma capa vinda do servidor reserva usa o mesmo arquivo.
  static String keyFor(String url) {
    for (final base in [
      ...ApiConfig.filesUrls(),
      'https://files.louvorja.com.br',
    ]) {
      final prefix = '${base.replaceFirst(RegExp(r'/+$'), '')}/';
      if (url.startsWith(prefix)) return url.substring(prefix.length);
    }
    return url;
  }

  @visibleForTesting
  static CacheManager create({
    required FileSystem fileSystem,
    required FileService fileService,
    CacheInfoRepository? repo,
  }) {
    final service = _KeepForeverService(fileService);
    // O pacote apaga o que passa destes limites; folgados, só evitam crescer
    // sem fim.
    const stalePeriod = Duration(days: 3650);
    const maxObjects = 5000;
    return CacheManager(
      repo == null
          ? Config(
              _name,
              stalePeriod: stalePeriod,
              maxNrOfCacheObjects: maxObjects,
              fileSystem: fileSystem,
              fileService: service,
            )
          : Config(
              _name,
              stalePeriod: stalePeriod,
              maxNrOfCacheObjects: maxObjects,
              fileSystem: fileSystem,
              fileService: service,
              repo: repo,
            ),
    );
  }

  static ImageProvider provider(String url) {
    final manager = managerFor(url);
    return manager == null
        ? NetworkImage(url)
        : CachedNetworkImageProvider(
            url,
            cacheManager: manager,
            cacheKey: keyFor(url),
          );
  }
}

/// [CachedNetworkImage] que usa o arquivo local antes da rede.
class MediaImage extends StatelessWidget {
  const MediaImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit,
    this.placeholder,
    this.errorWidget,
  });

  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit? fit;
  final PlaceholderWidgetBuilder? placeholder;
  final LoadingErrorWidgetBuilder? errorWidget;

  @override
  Widget build(BuildContext context) {
    final manager = MediaImageCache.managerFor(imageUrl);
    return CachedNetworkImage(
      imageUrl: imageUrl,
      cacheManager: manager,
      cacheKey: manager == null ? null : MediaImageCache.keyFor(imageUrl),
      width: width,
      height: height,
      fit: fit,
      placeholder: placeholder,
      errorWidget: errorWidget,
    );
  }
}

/// Pasta de dados do app: a de cache pode ser apagada pelo sistema.
class _SupportFileSystem implements FileSystem {
  _SupportFileSystem(this._name);

  final String _name;

  @override
  Future<f.File> createFile(String name) async {
    final base = await getApplicationSupportDirectory();
    final directory = const LocalFileSystem()
        .directory(base.path)
        .childDirectory(_name);
    await directory.create(recursive: true);
    return directory.childFile(name);
  }
}

class _KeepForeverService extends FileService {
  _KeepForeverService(this._inner);

  final FileService _inner;

  @override
  Future<FileServiceResponse> get(
    String url, {
    Map<String, String>? headers,
  }) async => _KeepForeverResponse(await _inner.get(url, headers: headers));
}

class _KeepForeverResponse implements FileServiceResponse {
  _KeepForeverResponse(this._inner);

  final FileServiceResponse _inner;

  /// Página de login de Wi-Fi ou de erro com status 200 não é imagem: guardada
  /// para sempre, a capa nunca mais apareceria.
  bool get _isPage =>
      const {'.html', '.htm', '.json', '.txt'}.contains(_inner.fileExtension);

  @override
  int get statusCode =>
      _inner.statusCode == 200 && _isPage ? 415 : _inner.statusCode;

  @override
  DateTime get validTill => DateTime.now().add(const Duration(days: 36500));

  @override
  Stream<List<int>> get content => _inner.content;

  @override
  int? get contentLength => _inner.contentLength;

  @override
  String? get eTag => _inner.eTag;

  @override
  String get fileExtension => _inner.fileExtension;
}
