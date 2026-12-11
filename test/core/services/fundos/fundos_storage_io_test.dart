import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:louvorja_piano_mobile/core/services/fundos/fundos_manifest.dart';
import 'package:louvorja_piano_mobile/core/services/fundos/fundos_storage_io.dart';

/// Offline-first: nomes e arquivos sobrevivem a fechar e abrir o app.
void main() {
  late Directory root;
  FundosStorageIo make() => FundosStorageIo(root: () async => root);

  setUp(() => root = Directory.systemTemp.createTempSync('fundos-'));
  tearDown(() => root.deleteSync(recursive: true));

  test(
    'nomes personalizados: salvar e ler de novo em outra instância',
    () async {
      await make().saveLabels({'a.mp3': 'Ofertório'});
      expect(await make().loadLabels(), {'a.mp3': 'Ofertório'});
    },
  );

  test('labels corrompido vira vazio', () async {
    final s = make();
    await s.saveLabels({});
    File('${root.path}/fundos-musicais/labels.json').writeAsStringSync('{x');
    expect(await s.loadLabels(), isEmpty);
  });

  test('importar copia, não sobrescreve nome repetido e apaga', () async {
    final src = File('${root.path}/origem.mp3')..writeAsStringSync('abc');
    final s = make();
    expect(await s.importUser(src.path, 'Fundo.mp3'), 'Fundo.mp3');
    expect(await s.importUser(src.path, 'Fundo.mp3'), 'Fundo (2).mp3');
    expect(await make().listUser(), ['Fundo (2).mp3', 'Fundo.mp3']);
    expect(await s.userPath('../x/Fundo.mp3'), endsWith('/usuario/Fundo.mp3'));
    await s.deleteUser('Fundo.mp3');
    expect(await s.listUser(), ['Fundo (2).mp3']);
  });

  test('padrão já baixado não baixa de novo; apagar remove', () async {
    final s = make();
    final item = fundosDefaults.first;
    File(await s.systemPath(item.fileName)).writeAsStringSync('mp3');
    File('${await s.systemPath('x.mp3')}.part').writeAsStringSync('meio');
    await s.downloadSystem(item);
    expect(await s.listSystem(), {item.fileName});
    await s.deleteSystem(item.fileName);
    expect(await s.listSystem(), isEmpty);
  });

  test('nome legível do arquivo', () {
    expect(fundoLabelFromFileName('meu-fundo_bonito.m4a'), 'Meu Fundo Bonito');
    expect(fundoLabelFromFileName('.mp3'), '.mp3');
    expect(
      fundosDefaults.first.remotePath,
      'modulos/fundos-musicais/01-eu-me-rendo.mp3',
    );
  });
}
