/// Cores do design system LouvorJA PIANO.
///
/// PG-021 (EM-1): fonte canônica é o catálogo JSON
/// `pianolouvorja/web packages/shared/tokens/tokens.json` (v1.0.0), gerado
/// para Dart em `generated/ds_tokens.dart` (DsColors). Estas classes são a
/// API pública do apk e delegam ao artefato gerado — equivalência 1:1
/// garantida por `test/app/theme/tokens_sync_test.dart`.
library;

import 'package:flutter/material.dart';

import 'generated/ds_tokens.dart' as ds;

/// Cores de marca (fixas, não mudam com tema).
abstract final class AppBrandColors {
  /// Azul de ação / destaque.
  static const Color primary = ds.DsColors.brand_primary;

  /// Texto de marca em dark mode.
  static const Color primarySoft = ds.DsColors.brand_primary_soft;

  /// Verde-água secundário.
  static const Color secondary = ds.DsColors.brand_secondary;

  /// Variante de azul.
  static const Color brandBlueAlt = ds.DsColors.brand_brand_blue_alt;

  /// Amarelo do logo oficial.
  static const Color brandYellow = ds.DsColors.brand_brand_yellow;
}

/// Cores do tema "Ethereal Lumens" (dark, padrão).
abstract final class EtherealLumensColors {
  static const Color background = ds.DsColors.dark_background;
  static const Color surface = ds.DsColors.dark_surface;
  static const Color surfaceElevated = ds.DsColors.dark_surface_elevated;
  static const Color surfaceCard = ds.DsColors.dark_surface_card;
  static const Color surfaceContainer = ds.DsColors.dark_surface_container;
  static const Color surfaceContainerHigh =
      ds.DsColors.dark_surface_container_high;
  static const Color surfaceVariant = ds.DsColors.dark_surface_variant;
  static const Color onSurface = ds.DsColors.dark_on_surface;
  static const Color onSurfaceVariant = ds.DsColors.dark_on_surface_variant;
  static const Color onPrimary = ds.DsColors.dark_on_primary;
  static const Color outline = Color(0x0DFFFFFF); // rgba(255,255,255,0.05)
  static const Color outlineStrong = Color(
    0x1AFFFFFF,
  ); // rgba(255,255,255,0.10)
  static const Color tertiary = Color(0xFFFFB77B);
}

/// Cores do tema "Luminous Clarity" (light).
abstract final class LuminousClarityColors {
  static const Color background = ds.DsColors.light_background;
  static const Color surface = ds.DsColors.light_surface;
  static const Color surfaceElevated = ds.DsColors.light_surface_elevated;
  static const Color surfaceCard = ds.DsColors.light_surface_card;
  static const Color surfaceContainer = ds.DsColors.light_surface_container;
  static const Color surfaceContainerHigh =
      ds.DsColors.light_surface_container_high;
  static const Color surfaceVariant = ds.DsColors.light_surface_variant;
  static const Color onSurface = ds.DsColors.light_on_surface;
  static const Color onSurfaceVariant = ds.DsColors.light_on_surface_variant;
  static const Color onPrimary = ds.DsColors.light_on_primary;
  static const Color outline = Color(0x0F000000); // rgba(0,0,0,0.06)
  static const Color outlineStrong = Color(0x1A000000); // rgba(0,0,0,0.10)
  static const Color primarySoft = Color(0xFF0061A4);
  static const Color secondary = Color(0xFF008F8B);
  static const Color tertiary = Color(0xFF6D3900);
}
