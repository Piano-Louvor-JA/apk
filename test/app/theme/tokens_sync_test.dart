library;

import 'package:flutter_test/flutter_test.dart';
import 'package:louvorja_piano_mobile/app/theme/app_accents.dart';
import 'package:louvorja_piano_mobile/app/theme/app_colors.dart';
import 'package:louvorja_piano_mobile/app/theme/generated/ds_tokens.dart';

void main() {
  group('PG-021 EM-1: adoção do Dart gerado (catálogo canônico)', () {
    test('AppAccents.all é equivalente 1:1 a DsAccents.all (EM-2: união)', () {
      expect(AppAccents.all.length, DsAccents.all.length,
          reason: 'apk deve manter os 10 acentos do catálogo (união)');
      for (var i = 0; i < DsAccents.all.length; i++) {
        final app = AppAccents.all[i];
        final gen = DsAccents.all[i];
        expect(app.id, gen.id, reason: 'índice $i diverge no id');
        expect(app.label, gen.label, reason: 'acento ${gen.id} diverge no label');
        expect(app.primary, gen.primary,
            reason: 'acento ${gen.id} diverge no primary');
        expect(app.soft, gen.soft, reason: 'acento ${gen.id} diverge no soft');
      }
    });

    test('AppAccents.defaultAccent == DsAccents.defaultAccent', () {
      expect(AppAccents.defaultAccent.id, DsAccents.defaultAccent.id);
    });

    test('cores de marca coincidem com o catálogo', () {
      expect(AppBrandColors.primary, DsColors.brand_primary);
      expect(AppBrandColors.primarySoft, DsColors.brand_primary_soft);
      expect(AppBrandColors.secondary, DsColors.brand_secondary);
      expect(AppBrandColors.brandBlueAlt, DsColors.brand_brand_blue_alt);
      expect(AppBrandColors.brandYellow, DsColors.brand_brand_yellow);
    });

    test('cores do tema dark coincidem com o catálogo', () {
      expect(EtherealLumensColors.background, DsColors.dark_background);
      expect(EtherealLumensColors.surface, DsColors.dark_surface);
      expect(EtherealLumensColors.surfaceElevated, DsColors.dark_surface_elevated);
      expect(EtherealLumensColors.surfaceCard, DsColors.dark_surface_card);
      expect(EtherealLumensColors.surfaceContainer, DsColors.dark_surface_container);
      expect(
          EtherealLumensColors.surfaceContainerHigh, DsColors.dark_surface_container_high);
      expect(EtherealLumensColors.surfaceVariant, DsColors.dark_surface_variant);
      expect(EtherealLumensColors.onSurface, DsColors.dark_on_surface);
      expect(
          EtherealLumensColors.onSurfaceVariant, DsColors.dark_on_surface_variant);
      expect(EtherealLumensColors.onPrimary, DsColors.dark_on_primary);
    });

    test('cores do tema light coincidem com o catálogo', () {
      expect(LuminousClarityColors.background, DsColors.light_background);
      expect(LuminousClarityColors.surface, DsColors.light_surface);
      expect(LuminousClarityColors.surfaceElevated, DsColors.light_surface_elevated);
      expect(LuminousClarityColors.surfaceCard, DsColors.light_surface_card);
      expect(
          LuminousClarityColors.surfaceContainer, DsColors.light_surface_container);
      expect(LuminousClarityColors.surfaceContainerHigh,
          DsColors.light_surface_container_high);
      expect(LuminousClarityColors.surfaceVariant, DsColors.light_surface_variant);
      expect(LuminousClarityColors.onSurface, DsColors.light_on_surface);
      expect(LuminousClarityColors.onSurfaceVariant, DsColors.light_on_surface_variant);
      expect(LuminousClarityColors.onPrimary, DsColors.light_on_primary);
    });

    test('versão do catálogo propagada', () {
      expect(DsMeta.catalogVersion, isNotEmpty);
    });
  });
}
