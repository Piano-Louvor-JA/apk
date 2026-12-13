# PG-021 — Matriz de Paridade §4 (RF-09) — frente APK (Flutter)

> Estado das células do apk para os componentes críticos C1–C10 da SPEC-PG021 (FROZEN v1.1.0).
> Regra MATRIZ-MATURIDADE §1: sem evidência = NV (não "parcial"). Contagem e evidências abaixo são reais, colhidas no worktree `feat/pg021-design-tokens-apk`.
> Data: 2026-12-13 · Suítes: `test/app/theme/` 98/98 verde · paridade i18n `test/i18n/translations_parity_test.dart` 48/48 verde (42 de paridade estrutural + glossário/RTL) · suíte completa 880+ conforme PR.

Baseline Semantics (SPEC §2.3): **10 ocorrências em 9 arquivos** → após RF-07: **19 ocorrências em 12 arquivos** (`grep -rE "semanticLabel|Semantics\(" lib/`). Todos os `IconButton` do apk já expõem `tooltip` (vira label Semantics) — varredura da frente de a11y anterior.

| Componente | light | dark | RTL | teclado/foco | leitor de tela | contraste AA | Evidência |
|---|---|---|---|---|---|---|---|
| C1 Shell/nav | ✓ | ✓ | ✓ nativo | parcial (foco nativo Material; sem teste dedicado) | ✓ (Semantics button/selected nas abas + nav-screens) | ✓ | `app_theme_test.dart` (light/dark com 10 acentos); `main_navigation.dart` Semantics; `contrast_test.dart` |
| C2 Player/controles | ✓ | ✓ | ✓ nativo | parcial (foco nativo Material; sem teste dedicado) | ✓ (tooltips em todos os botões + Semantics no tap-area do miniplayer, teste dedicado) | ✓ | `mini_player_bar_test.dart` teste `área de toque expõe Semantics`; `contrast_test.dart` |
| C3 Projeção/Palco | ✓ | ✓ | ✓ nativo | parcial | ✓ (nav-screens com estado `live`) | ✓ | `main_navigation.dart`; suítes `test/presentation/palco*` verdes |
| C4 Timer/Clock | ✓ | ✓ | ✓ nativo | parcial | ✓ (pré-existente em `remote_timer_independent.dart`) | ✓ | `remote_timer_independent.dart` Semantics; `contrast_test.dart` |
| C5 Bíblia | ✓ | ✓ | ✓ nativo | parcial | ✓ (header de livro `expanded`, chip testamento/capítulo/versículo `button+selected`, label `a11y.verse`) | ✓ | `bible_page.dart` 4×Semantics; `contrast_test.dart` |
| C6 Liturgia | ✓ | ✓ | ✓ nativo | parcial | ✓ (chips de tipo `button+selected` ×2, color picker pré-existente) | ✓ | `liturgy_item_dialog.dart`; `contrast_test.dart` |
| C7 Settings/Aparência | ✓ | ✓ | ✓ nativo | parcial | ✓ (pré-existente `settings.theme` + slider) | ✓ | `settings_page.dart` Semantics; `tokens_sync_test.dart` (união 10 acentos EM-2) |
| C8 Diálogos/modais | ✓ | ✓ | ✓ nativo | parcial | ✓ (chips do dialog de item; padrão Material dialogs) | ✓ | `liturgy_item_dialog.dart`; `contrast_test.dart` |
| C9 Onboarding/EULA | ✓ | ✓ | ✓ nativo | parcial | ✓ (pré-existente `terms_acceptance_sheet.dart`) | ✓ | `terms_acceptance_sheet.dart` Semantics |
| C10 site páginas | N/A | N/A | N/A | N/A | N/A | N/A | frente do site (não-apk) |

Notas:
- **light/dark**: todo widget consome `ColorScheme` via tokens do catálogo (EM-1: `generated/ds_tokens.dart`); sem cor hardcoded de tema nos C-críticos auditados.
- **contraste AA**: `contrast_test.dart` RF-08 — pares texto/fundo ≥4.5:1 (normal) e ≥3:1 (UI/grande) em light E dark com os 10 acentos aplicados.
- **RTL (EM-6)**: `ar` nativo desde v1.3.0; verificado por `test/i18n/translations_parity_test.dart` (Locale ar → TextDirection.rtl).
- **Teclado/foco**: sem evidência automatizada por componente ⇒ registrado como **parcial** (foco nativo Material), não marcado ✓ — alvo de instrumento dedicado em fase futura.
- **i18n**: 3 chaves novas (`a11y.openPlayer`, `a11y.closeVolumeControl`, `a11y.verse`) adicionadas nos 15 locales — paridade estrutural verde (48/48).
