// coverage:ignore-file
/// Implementação em disco (Android/iOS) dos fundos musicais.
library;

import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

import '../../network/api_dio.dart';
import '../download_url_builder.dart';
import 'fundos_manifest.dart';
import 'fundos_storage.dart';

class FundosStorageIo implements FundosStorage {
  FundosStorageIo({Dio? dio, Future<Directory> Function()? root})
    : _dio = dio ?? createApiDio(),
      _root = root ?? getApplicationDocumentsDirectory;

  final Dio _dio;
  final Future<Directory> Function() _root;

  Future<Directory> _dir(String name) async {
    final base = await _root();
    final dir = Directory('${base.path}/fundos-musicais/$name');
    if (!dir.existsSync()) await dir.create(recursive: true);
    return dir;
  }

  Future<File> _labelsFile() async {
    final base = await _root();
    final dir = Directory('${base.path}/fundos-musicais');
    if (!dir.existsSync()) await dir.create(recursive: true);
    return File('${dir.path}/labels.json');
  }

  static String _safe(String name) =>
      name.split(RegExp(r'[\\/]')).last.replaceAll(RegExp(r'[:*?"<>|]'), '_');

  Future<List<String>> _files(String name) async {
    final dir = await _dir(name);
    return dir
        .listSync()
        .whereType<File>()
        .map((f) => f.uri.pathSegments.last)
        .where((n) => !n.endsWith('.part') && n != 'labels.json')
        .toList();
  }

  @override
  Future<Set<String>> listSystem() async => (await _files('sistema')).toSet();

  @override
  Future<List<String>> listUser() async {
    final files = await _files('usuario');
    files.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return files;
  }

  @override
  Future<String> systemPath(String fileName) async =>
      '${(await _dir('sistema')).path}/${_safe(fileName)}';

  @override
  Future<String> userPath(String fileName) async =>
      '${(await _dir('usuario')).path}/${_safe(fileName)}';

  @override
  Future<void> downloadSystem(
    FundoDefault item, {
    bool Function()? isCancelled,
  }) async {
    final dest = await systemPath(item.fileName);
    if (File(dest).existsSync()) return;
    final part = '$dest.part';
    final token = CancelToken();
    try {
      await _dio.download(
        DownloadUrlBuilder.build(item.remotePath),
        part,
        cancelToken: token,
        onReceiveProgress: (_, _) {
          if (isCancelled?.call() == true) token.cancel();
        },
      );
      if (isCancelled?.call() == true) throw const FundosDownloadCancelled();
      await File(part).rename(dest);
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) throw const FundosDownloadCancelled();
      rethrow;
    } finally {
      final leftover = File(part);
      if (leftover.existsSync()) await leftover.delete();
    }
  }

  @override
  Future<String> importUser(String sourcePath, String fileName) async {
    final dir = await _dir('usuario');
    final clean = _safe(fileName);
    final dot = clean.lastIndexOf('.');
    final stem = dot > 0 ? clean.substring(0, dot) : clean;
    final ext = dot > 0 ? clean.substring(dot) : '';
    var name = clean;
    var n = 2;
    // Nome repetido ganha sufixo, sem sobrescrever o que já existe.
    while (File('${dir.path}/$name').existsSync()) {
      name = '$stem ($n)$ext';
      n++;
    }
    await File(sourcePath).copy('${dir.path}/$name');
    return name;
  }

  @override
  Future<void> deleteSystem(String fileName) async {
    final file = File(await systemPath(fileName));
    if (file.existsSync()) await file.delete();
  }

  @override
  Future<void> deleteUser(String fileName) async {
    final file = File(await userPath(fileName));
    if (file.existsSync()) await file.delete();
  }

  @override
  Future<Map<String, String>> loadLabels() async {
    final file = await _labelsFile();
    if (!file.existsSync()) return {};
    try {
      final data = jsonDecode(await file.readAsString());
      if (data is! Map) return {};
      return {
        for (final e in data.entries)
          if (e.key is String && e.value is String && '${e.value}'.trim() != '')
            e.key as String: (e.value as String).trim(),
      };
    } catch (_) {
      return {};
    }
  }

  @override
  Future<void> saveLabels(Map<String, String> labels) async {
    final file = await _labelsFile();
    await file.writeAsString(jsonEncode(labels));
  }
}

FundosStorage? createFundosStorage() => FundosStorageIo();
