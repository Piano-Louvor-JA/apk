library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:louvorja_piano_mobile/app/theme/app_accents.dart';
import 'package:louvorja_piano_mobile/app/theme/app_colors.dart';
import 'package:louvorja_piano_mobile/app/theme/generated/ds_tokens.dart'
    hide AccentColor;

void main() {
  group('PG-021 EM-1: tokens do APK contra o catálogo canônico', () {
    test('AppAccents.all permanece List<AccentColor> com 10 itens', () {
      expect(AppAccents.all, isA<List<AccentColor>>());
      expect(AppAccents.all.length, 10);
    });

    test('acentos coincidem com os hex atuais do APK e com o Dart gerado', () {
      const expected = <String, (int, int)>{
        'azure': (0xFF5B9BD5, 0xFFB4D4F0),
        'sky': (0xFF5BA4C9, 0xFFB5D8E8),
        'teal': (0xFF4DB6AC, 0xFFB2DFDB),
        'emerald': (0xFF6BAA7A, 0xFFB8D9C0),
        'apricot': (0xFFE0A84A, 0xFFF0D9A8),
        'orange': (0xFFE0895A, 0xFFF0C4A8),
        'coral': (0xFFD4847A, 0xFFF0C0B8),
        'rose': (0xFFC97B8F, 0xFFE8C4CE),
        'violet': (0xFF8B7BB8, 0xFFCDC4E0),
        'slate': (0xFF7A8FA3, 0xFFC5D0DA),
      };

      expect(AppAccents.all.map((a) => a.id).toList(), expected.keys.toList());
      expect(DsAccents.all.length, expected.length);

      for (var i = 0; i < AppAccents.all.length; i++) {
        final app = AppAccents.all[i];
        final generated = DsAccents.all[i];
        final hex = expected[app.id]!;
        expect(app.primary, Color(hex.$1), reason: '${app.id} primary');
        expect(app.soft, Color(hex.$2), reason: '${app.id} soft');
        expect(generated.id, app.id);
        expect(generated.primary, app.primary);
        expect(generated.soft, app.soft);
      }
      expect(AppAccents.defaultAccent.id, 'orange');
      expect(DsAccents.defaultAccent.id, 'orange');
    });

    test('cores de marca e temas coincidem com hex atuais e Dart gerado', () {
      expect(AppBrandColors.primary, const Color(0xFF2196F3));
      expect(AppBrandColors.primarySoft, const Color(0xFF9ECAFF));
      expect(AppBrandColors.secondary, const Color(0xFF78D6D2));
      expect(AppBrandColors.brandBlueAlt, const Color(0xFF0097D7));
      expect(AppBrandColors.brandYellow, const Color(0xFFF8C800));
      expect(AppBrandColors.primary, DsColors.brand_primary);
      expect(AppBrandColors.primarySoft, DsColors.brand_primary_soft);
      expect(AppBrandColors.secondary, DsColors.brand_secondary);
      expect(AppBrandColors.brandBlueAlt, DsColors.brand_brand_blue_alt);
      expect(AppBrandColors.brandYellow, DsColors.brand_brand_yellow);

      expect(EtherealLumensColors.background, const Color(0xFF131313));
      expect(EtherealLumensColors.surfaceCard, const Color(0xFF242424));
      expect(EtherealLumensColors.onSurface, const Color(0xFFE5E2E1));
      expect(EtherealLumensColors.background, DsColors.dark_background);
      expect(EtherealLumensColors.surface, DsColors.dark_surface);
      expect(
        EtherealLumensColors.surfaceElevated,
        DsColors.dark_surface_elevated,
      );
      expect(EtherealLumensColors.surfaceCard, DsColors.dark_surface_card);
      expect(
        EtherealLumensColors.surfaceContainer,
        DsColors.dark_surface_container,
      );
      expect(
        EtherealLumensColors.surfaceContainerHigh,
        DsColors.dark_surface_container_high,
      );
      expect(
        EtherealLumensColors.surfaceVariant,
        DsColors.dark_surface_variant,
      );
      expect(EtherealLumensColors.onSurface, DsColors.dark_on_surface);
      expect(
        EtherealLumensColors.onSurfaceVariant,
        DsColors.dark_on_surface_variant,
      );
      expect(EtherealLumensColors.onPrimary, DsColors.dark_on_primary);

      expect(LuminousClarityColors.background, const Color(0xFFF8F9FF));
      expect(LuminousClarityColors.onSurface, const Color(0xFF191C20));
      expect(LuminousClarityColors.background, DsColors.light_background);
      expect(LuminousClarityColors.surface, DsColors.light_surface);
      expect(
        LuminousClarityColors.surfaceElevated,
        DsColors.light_surface_elevated,
      );
      expect(LuminousClarityColors.surfaceCard, DsColors.light_surface_card);
      expect(
        LuminousClarityColors.surfaceContainer,
        DsColors.light_surface_container,
      );
      expect(
        LuminousClarityColors.surfaceContainerHigh,
        DsColors.light_surface_container_high,
      );
      expect(
        LuminousClarityColors.surfaceVariant,
        DsColors.light_surface_variant,
      );
      expect(LuminousClarityColors.onSurface, DsColors.light_on_surface);
      expect(
        LuminousClarityColors.onSurfaceVariant,
        DsColors.light_on_surface_variant,
      );
      expect(LuminousClarityColors.onPrimary, DsColors.light_on_primary);
    });

    test('versão do catálogo gerado é 1.0.0', () {
      expect(DsMeta.catalogVersion, '1.0.0');
    });
  });
}
