import 'dart:io' as io;

import 'package:file/file.dart' as f;
import 'package:file/local.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:louvorja_piano_mobile/core/services/media_image_cache.dart';

class _Folder implements FileSystem {
  _Folder(this.path);
  final String path;

  @override
  Future<f.File> createFile(String name) async =>
      const LocalFileSystem().directory(path).childFile(name);
}

/// Responde como a API: 200 com `no-cache`, ou seja, já vencido.
class _Server extends FileService {
  int requests = 0;
  String extension = '.jpg';

  @override
  Future<FileServiceResponse> get(
    String url, {
    Map<String, String>? headers,
  }) async {
    requests++;
    return _Response(extension);
  }
}

class _Response implements FileServiceResponse {
  _Response(this.fileExtension);

  @override
  final String fileExtension;
  @override
  int get statusCode => 200;
  @override
  int get contentLength => 3;
  @override
  String get eTag => 'v1';
  @override
  DateTime get validTill => DateTime.now();
  @override
  Stream<List<int>> get content => Stream.value([1, 2, 3]);
}

void main() {
  const url = 'https://files.louvorja.com.br/covers/2027.jpg';
  late io.Directory folder;
  late _Server server;

  CacheManager open() => MediaImageCache.create(
    fileSystem: _Folder(folder.path),
    fileService: server,
    repo: JsonCacheInfoRepository.withFile(io.File('${folder.path}/db.json')),
  );

  setUp(() {
    folder = io.Directory.systemTemp.createTempSync('capas');
    server = _Server();
  });
  tearDown(() => folder.deleteSync(recursive: true));

  Future<void> show(CacheManager cache) =>
      cache.getFileStream(url, key: MediaImageCache.keyFor(url)).drain<void>();

  test('capa baixada não volta a consultar o servidor', () async {
    final cache = open();
    await show(cache);
    await show(cache);
    await show(cache);
    expect(server.requests, 1);
  });

  test('capa apagada do aparelho é baixada de novo', () async {
    final cache = open();
    final key = MediaImageCache.keyFor(url);
    await show(cache);
    await (await cache.getFileFromCache(key))!.file.delete();
    await show(cache);
    expect(server.requests, 2);
  });

  test('página de erro com status 200 não é guardada como capa', () async {
    final cache = open();
    server.extension = '.html';
    await expectLater(show(cache), throwsA(anything));
    server.extension = '.jpg';
    await show(cache);
    expect(server.requests, 2);
  });

  test('imagem pessoal e da rede local seguem no cache padrão', () {
    expect(MediaImageCache.isCatalog(url), isTrue);
    expect(
      MediaImageCache.isCatalog('https://api.example.com/file/custom/1.jpg'),
      isFalse,
    );
    expect(MediaImageCache.isCatalog('http://192.168.0.10/a.jpg'), isFalse);
    expect(MediaImageCache.keyFor(url), 'covers/2027.jpg');
  });
}
