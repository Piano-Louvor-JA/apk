library;

import 'package:flutter_test/flutter_test.dart';
import 'package:louvorja_piano_mobile/app/theme/contrast.dart';
import 'package:flutter/material.dart';
import 'package:louvorja_piano_mobile/app/theme/app_accents.dart';
import 'package:louvorja_piano_mobile/app/theme/app_theme.dart';

void main() {
  group('Contrast.ensureReadableOnLight', () {
    test('primary #2196F3 (2.97:1) e escurecido ate >= 4.5:1', () {
      const primary = Color(0xFF2196F3);
      final fixed = ensureReadableOnLight(primary);
      // O resultado deve ter contraste >= 4.5 com a surface clara F8F9FF
      expect(fixed, isNot(equals(primary)));
    });

    test('cor ja acessivel (#0061A4) permanece inalterada', () {
      const ok = Color(0xFF0061A4);
      expect(ensureReadableOnLight(ok), equals(ok));
    });

    test('resultado sempre atinge 4.5:1 sobre F8F9FF', () {
      for (final c in [
        const Color(0xFF2196F3),
        const Color(0xFF5B9BD5),
        const Color(0xFF4DB6AC),
        const Color(0xFFE0A84A),
      ]) {
        final fixed = ensureReadableOnLight(c);
        final ratio = contrastRatio(fixed, const Color(0xFFF8F9FF));
        expect(
          ratio,
          greaterThanOrEqualTo(4.5),
          reason: 'cor ${c.toARGB32().toRadixString(16)} ficou $ratio',
        );
      }
    });

    test('nao distorce demais: continua na mesma matiz', () {
      const primary = Color(0xFF2196F3);
      final fixed = ensureReadableOnLight(primary);
      final h1 = HSVColor.fromColor(primary).hue;
      final h2 = HSVColor.fromColor(fixed).hue;
      expect((h1 - h2).abs(), lessThan(15));
    });
  });

  /// PG-021 RF-08: pares texto/fundo dos C-críticos (texto normal >= 4.5:1,
  /// UI/grande >= 3:1) em light E dark, com TODOS os 10 acentos aplicados.
  group('PG-021 RF-08: contraste dos C-críticos com acento aplicado', () {
    test('DARK: onSurface/surface e onSurface/surfaceCard >= 4.5:1', () {
      for (final accent in AppAccents.all) {
        final scheme = AppTheme.dark(accent: accent).colorScheme;
        expect(
          contrastRatio(scheme.onSurface, scheme.surface),
          greaterThanOrEqualTo(4.5),
          reason: 'accent ${accent.id} onSurface/surface < 4.5',
        );
        expect(
          contrastRatio(scheme.onSurface, scheme.surfaceContainer),
          greaterThanOrEqualTo(4.5),
          reason: 'accent ${accent.id} onSurface/surfaceCard < 4.5',
        );
      }
    });

    test('DARK: onSurfaceVariant/surfaceCard >= 4.5:1', () {
      for (final accent in AppAccents.all) {
        final scheme = AppTheme.dark(accent: accent).colorScheme;
        expect(
          contrastRatio(scheme.onSurfaceVariant, scheme.surfaceContainer),
          greaterThanOrEqualTo(4.5),
          reason: 'accent ${accent.id} onSurfaceVariant/surfaceCard < 4.5',
        );
      }
    });

    test('DARK: accent (primary) como texto sobre surface >= 4.5:1', () {
      for (final accent in AppAccents.all) {
        final scheme = AppTheme.dark(accent: accent).colorScheme;
        expect(
          contrastRatio(scheme.primary, scheme.surface),
          greaterThanOrEqualTo(4.5),
          reason: 'accent ${accent.id} primary/surface < 4.5 (texto em acento)',
        );
      }
    });

    test('DARK: onPrimary sobre primary (botao preenchido, UI) >= 3:1', () {
      for (final accent in AppAccents.all) {
        final scheme = AppTheme.dark(accent: accent).colorScheme;
        expect(
          contrastRatio(scheme.onPrimary, scheme.primary),
          greaterThanOrEqualTo(3),
          reason: 'accent ${accent.id} onPrimary/primary < 3 (UI)',
        );
      }
    });

    test('DARK: focusedBorder (primary) sobre input fill >= 3:1 (UI)', () {
      for (final accent in AppAccents.all) {
        final theme = AppTheme.dark(accent: accent);
        final scheme = theme.colorScheme;
        expect(
          contrastRatio(scheme.primary, scheme.surfaceContainerLow),
          greaterThanOrEqualTo(3),
          reason: 'accent ${accent.id} primary/inputFill < 3 (UI)',
        );
      }
    });

    test('LIGHT: onSurface/surface e onSurface/surfaceCard >= 4.5:1', () {
      for (final accent in AppAccents.all) {
        final scheme = AppTheme.light(accent: accent).colorScheme;
        expect(
          contrastRatio(scheme.onSurface, scheme.surface),
          greaterThanOrEqualTo(4.5),
          reason: 'accent ${accent.id} onSurface/surface < 4.5',
        );
        expect(
          contrastRatio(scheme.onSurface, scheme.surfaceContainer),
          greaterThanOrEqualTo(4.5),
          reason: 'accent ${accent.id} onSurface/surfaceCard < 4.5',
        );
      }
    });

    test('LIGHT: onSurfaceVariant/surfaceCard >= 4.5:1', () {
      for (final accent in AppAccents.all) {
        final scheme = AppTheme.light(accent: accent).colorScheme;
        expect(
          contrastRatio(scheme.onSurfaceVariant, scheme.surfaceContainer),
          greaterThanOrEqualTo(4.5),
          reason: 'accent ${accent.id} onSurfaceVariant/surfaceCard < 4.5',
        );
      }
    });

    test('LIGHT: primary escurecido como texto sobre surface >= 4.5:1', () {
      for (final accent in AppAccents.all) {
        final scheme = AppTheme.light(accent: accent).colorScheme;
        expect(
          contrastRatio(scheme.primary, scheme.surface),
          greaterThanOrEqualTo(4.5),
          reason: 'accent ${accent.id} primary/surface < 4.5 (texto em acento)',
        );
      }
    });

    test('LIGHT: onPrimary sobre primary (botao preenchido, UI) >= 3:1', () {
      for (final accent in AppAccents.all) {
        final scheme = AppTheme.light(accent: accent).colorScheme;
        expect(
          contrastRatio(scheme.onPrimary, scheme.primary),
          greaterThanOrEqualTo(3),
          reason: 'accent ${accent.id} onPrimary/primary < 3 (UI)',
        );
      }
    });

    test('LIGHT: focusedBorder (primary) sobre input fill >= 3:1 (UI)', () {
      for (final accent in AppAccents.all) {
        final theme = AppTheme.light(accent: accent);
        final scheme = theme.colorScheme;
        expect(
          contrastRatio(scheme.primary, scheme.surfaceContainerLow),
          greaterThanOrEqualTo(3),
          reason: 'accent ${accent.id} primary/inputFill < 3 (UI)',
        );
      }
    });
  });
}
