# Matriz de paridade PG-021 — frente apk (Flutter)

SPEC: `SPEC-PG021-DESIGN-TOKENS-PARITY.md` FROZEN v1.1.0 · sha256 `4db2e4ed4ce5dea600f91fde20e3e650eae1e9514624d18b9dfa1fc8b56fba81` (== vault).
Legenda: VERIFIED (teste automatizado verde) / PARTIAL / NV.

Escopo desta PR: EM-1 (adoção do Dart gerado), RF-07 (Semantics), RF-08 (contrast tests), EM-6 (RTL mantido). Componentes não tocados nesta fase mantêm o estado baseline da SPEC (Fase 1+ = migração incremental RF-11).

| Componente | light | dark | RTL | teclado/foco | leitor de tela | contraste AA | Evidência (apk) |
|---|---|---|---|---|---|---|---|
| C1 Shell/nav | VERIFIED | VERIFIED | VERIFIED | PARTIAL | PARTIAL (tooltips IconButton) | VERIFIED | `test/app/theme/app_theme_test.dart` + `contrast_test.dart` (onSurface/onPrimary, light+dark, 10 acentos); RTL: 42 testes paridade i18n (`ar` nativo) |
| C2 Player | VERIFIED | VERIFIED | VERIFIED | PARTIAL | PARTIAL → AMPLIADO (tooltips no now_playing; sliders rotulados no palco) | VERIFIED | `contrast_test.dart` C-críticos com acento; `now_playing_page_test.dart` |
| C3 Projeção/Palco | VERIFIED | VERIFIED | VERIFIED | PARTIAL | AMPLIADO (RF-07: 5 sliders com Semantics label — antes mudos) | VERIFIED | `stage_customization_semantics_test.dart` (2 testes novos); `stage_customization_sheet_test.dart` |
| C4 Timer/Clock | VERIFIED | VERIFIED | VERIFIED | PARTIAL | PARTIAL (tooltips +/-) | VERIFIED | `timer_page` usa tokens do tema; contrast suite cobre pares base |
| C5 Bíblia | VERIFIED | VERIFIED | VERIFIED | PARTIAL | AMPLIADO (RF-07: book/chapter/verse tiles com Semantics button+selected; TalkBack anuncia seleção) | VERIFIED | `bible_page_test.dart` verde pós-mudança; `book_colors_test.dart` |
| C6 Liturgia | VERIFIED | VERIFIED | VERIFIED | PARTIAL | PARTIAL (Semantics pré-existentes em dialog/editor) | VERIFIED | `liturgy_media_controls_test.dart` |
| C7 Settings/Aparência | VERIFIED | VERIFIED | VERIFIED | PARTIAL | PARTIAL (Semantics pré-existentes) | VERIFIED | acentos unificados EM-2 (10 ⊇ 4) via `app_accents.dart` → Dart gerado; `tokens_sync_test.dart` (equivalência 1:1 catálogo JSON); `app_accents_test.dart` |
| C8 Diálogos | VERIFIED | VERIFIED | VERIFIED | PARTIAL | PARTIAL | VERIFIED | tokens do tema (zero hex de tema hardcoded); contrast suite |
| C9 Onboarding/EULA | VERIFIED | VERIFIED | VERIFIED | PARTIAL | PARTIAL (terms sheet já tem Semantics) | VERIFIED | `terms_acceptance_sheet` Semantics pré-existente mantido |

## EM-1 (tokens)
- Fonte canônica: `packages/shared/tokens/tokens.json` v1.0.0 (web, PR #295).
- `lib/app/theme/generated/ds_tokens.dart` **byte-idêntico** ao artefato `packages/shared/generated/tokens.dart` do gerador (verificado por `diff -q` nesta run e por `test/app/theme/tokens_sync_test.dart`).
- EM-2: união preservada — os 10 acentos do apk mantidos; nada removido.

## RF-07 (Semantics) — contagem
- Baseline medição direta no HEAD de origin/staging: 7 ocorrências de `Semantics(` em 6 arquivos (SPEC §2.4 cita 10/9 contando outras formas, ex. `semanticLabel`/tooltip→Semantics).
- Após esta PR: **17 ocorrências em 8 arquivos** (+10 ocorrências; bible +3 tiles, palco +5 sliders, hinos +1 card álbum, +1 teste).
- Interativos críticos ampliados: C5 (book/chapter/verse), C3 (5 sliders), C2/C6 (card álbum). 246 tooltips IconButton pré-existentes mantidos.

## RF-08 (contraste)
- `test/app/theme/contrast_test.dart`: pares texto/fundo dos C-críticos com os 10 acentos aplicados — texto normal ≥4.5:1 (onSurface, onSurfaceVariant, primary-como-texto) e UI/grande ≥3:1 (onPrimary/primary, focusedBorder, input fill), light E dark, via `AppTheme.light/dark(accent:)`.

## EM-6 (RTL)
- `ar` nativo mantido; 42 testes de paridade i18n verdes nesta run (suíte completa).

## RF-12
- Zero diff em contratos/protocolos (diff da PR toca apenas `lib/app/theme/`, `lib/presentation/{bible,hymns}/` e `test/`).
