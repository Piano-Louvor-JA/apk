---
status: frozen
version: 1.1.0
date: 2026-12-13
emitted: 2026-12-12
card: t_bed11404
pg: PG-021
milestone: M2
workstream: W08
repos: site, web, app, apk
depends: "PG-006 (✓ M0 — auditoria design system)"
approver: Rafael (via card t_c487c097)
amendment: "1 - condicoes do freeze M2 (2026-12-13, secao 11)"
formato: "SPEC irmã de [[SPEC-PG017-METRICS-CONTRACT]] (trilha de auditoria, estados verificáveis)"
---

# SPEC-PG021 — Design Tokens, Componentes e Paridade Visual (light/dark/RTL/a11y)

> **FROZEN v1.1.0 (13/12/2026) — freeze humano consolidado M2 aplicado com ajustes (ADJUST AND FREEZE; condições incorporadas como Emenda 1, §11 — resolvem D1–D7 e vinculam os builders).** Nada aqui foi implementado, deployado ou testado nesta emissão; builders despachados pelo gate. Merge/deploy = humano (Ezequias). Toda a evidência abaixo foi coletada em **auditoria read-only de checkouts locais** em 12/12/2026 — sem execução de testes, sem escrita em repo.

---

## 1. Contexto e mandato

- **PG-021 (M2/W08, P1)** — "Tokens/componentes e paridade visual". Gate do backlog (`05-BACKLOG.csv` linha 22): **"Light/dark/RTL, teclado, leitores de tela"**. Repos: site, web, app, apk. Dependência PG-006 (auditoria design system) ✓ satisfeita no M0 (`M0-BASELINE.md` §1).
- **Ação #10 do top-10 da [[MATRIZ-MATURIDADE]]** (§5): "Paridade design/i18n verificável (light/dark/RTL + a11y WCAG 2.2 AA + paridade de idiomas por release)" → **DES/I18N: ~8 células L2→L3**. Critério L3 do domínio DES (§3.5): *"paridade light/dark/RTL com acessibilidade verificada (contraste/teclado/leitores)"*.
- **Issues reais já mapeadas** ao PG-021 pela reconciliação ([[M1-PROJECTS-RECONCILIATION]]): `apk#118` (paridade tri-frente apk↔web↔app), `web#74` (A11y WCAG AA), `web#30/#31/#32` (tech debt UI: px fixos, fullscreen, settings). A SPEC nasce de dívida existente, não de wish list.
- **Desbloqueia cadeia downstream** (05-BACKLOG.csv): PG-024 (perfil/badges), PG-025 (comunidade por contrato), PG-028 (M4, paridade i18n/RTL — dependência direta), **PG-048 (P0 — menores/UGC)**, PG-049 (referências EGW). PG-021 é o único bloco técnico do top-10 da matriz.
- **Meta candidata de freeze** ([[07-ACCEPTANCE-GATES]]): WCAG 2.2 AA + paridade de fluxos críticos.

## 2. Baseline audit — estado atual (12/12/2026, read-only)

### 2.0 Checkouts auditados (git lido direto de `.git/`)

| Repo | Caminho local | Branch @ HEAD (leitura 12/12) | Observação |
|---|---|---|---|
| web | `/media/rafaelejosi/Dados/repos/pianolouvorja` | `feat/paridade-m1-media` @ `214b4c665c19df6399e71f751f2fc08118c6c0cd` ("chore: add pnpm workspace config for @louvorja/shared package") | origin `Piano-Louvor-JA/web.git`; package.json `v1.23.1` (branch de feature; release publicada é v1.30.0 — M0 §1.2) |
| app | `/media/rafaelejosi/Dados/repos/piano-app` | `fix/community-floating-player` @ `ee9c7a2bc5893385c03b83568d01f8c468557cf0` | remotes `web-origin`/`app-origin`; Electron; release v2.0.0 (M0) |
| apk | `/media/rafaelejosi/Dados/repos/pianolouvorja-flutter` | `feat/i18n-selector-transliteration` @ `7de7ae36becf1a2bfece2080c2d00742aab44b9b` | Flutter; release v1.3.0 = commit `832828243` (M0 §1.2) |
| site | `/media/rafaelejosi/Dados/repos/piano-site/logo-email-sig` | worktree (gitdir `/home/rafaelejosi/piano-site/.git/worktrees/logo-email-sig`) | conteúdo com mtime uniforme 2026-11-23 18:47; release v1.20.0 (M0) |

### 2.1 web (PWA Vue 3 + Vite; Vuetify 4; Tailwind 4)

- **Tokens centralizados** em `src/design-system/tokens/`: `blur.ts` (2304 B), `breakpoints.ts` (850 B, **exclusivo do web**), `colors.ts` (1291 B — paletas `dark`+`light`, Ethereal Lumens/Luminous Clarity, fonte citada: Stitch `docs/stitch/home/DESIGN.md` + `docs/prd/DESIGN_SYSTEM.md`), `radius.ts` (652 B), `spacing.ts` (393 B), `zIndex.ts` (170 B), `index.ts` (720 B). mtimes 2026-10-06 21:31.
- **Temas** em `src/design-system/themes/`: `ethereal.ts` (dark, mapeia paleta → CSS vars `--ds-*`), `luminous.ts` (light), `accents.ts` (1823 B — 4 acentos atuais: apricot `#E0A84A`, orange `#E0895A` (default), teal `#4DB6AC`, emerald `#6BAA7A` + `accentsLegacy` de 5 como backup), `interactions.ts` (878 B — 3 perfis de motion: dynamic/soft/mist), `themes.ts`, `index.ts`.
- **Aplicação de tema**: `src/design-system/composables/useThemeManager.ts` (238 linhas) — troca theme/accent/interaction/glass-intensity, `autoBrightness` com listener `prefers-color-scheme`, persistência via user-preferences (localStorage), injeta `--ds-*` + `dataset.theme/mode/accent/motion/glass` no `documentElement`. UI de troca: `src/modules/settings/components/ThemeOrbitalSwitcher.vue`.
- **Consumo**: `--ds-*` ≥ **699** ocorrências em `src/` (busca 12/12, truncada em 50 arquivos — lower bound).
- **A11y em código**: atributos `aria-*` ≥ **357** em `src/` (truncado em 50 arquivos — lower bound; concentrações: LiturgyItemDialog 34, LiturgyTimelineItem 22, TimerConfigDialog 20).
- **Cores hardcoded**: `#RRGGBB` ≥ **326** ocorrências em `src/modules/**/*.vue` (lower bound; `BibleBookGrid.vue` 66, `LiturgyTimelineItem.vue` 28, `LiturgyItemDialog.vue` 25) — coerente com `web#30/#31/#32`.
- **Vuetify**: uso restrito (`src/plugins/vuetify.ts`, 12 linhas — só `VSnackbar`, `defaultTheme: 'dark'`) → coexistência de 2 fontes de tema, risco baixo mas real (D-08).
- **i18n**: `src/locales/` = **3 idiomas** (pt-BR, en, es; mtimes 2026-10-06) — **sem ar** (RTL não testável hoje).
- **CI** (`.github/workflows/ci.yml`, 117 linhas): lint (biome) + typecheck (vue-tsc) + test (vitest) + build + regression-gate + quality-gate. **Sem job de a11y/lighthouse/contraste**. `e2e/` contém apenas `eula.spec.ts`. Storybook: branch `feat/storybook-fase1` existe (reflog), **sem `.storybook/` no HEAD**.

### 2.2 app (desktop Electron)

- **Tokens/themes espelham o web**: `src/design-system/tokens/colors.ts` e `themes/themes.ts` **conteúdo idêntico** ao web (leitura deduplicada 12/12); blur/radius/spacing/zIndex com mesmos tamanhos. **Sem `breakpoints.ts`** (janelas desktop); `tokens/index.ts` 587 B (≠ web 720 B).
- **Diferenciais do app**: `themes/accents.ts` (2822 B) acrescenta **acento personalizado do usuário** (`CustomAccentDefinition`, `isHexColor`, `deriveAccentSoft`, `buildCustomAccent`); `themes/interactions.ts` (1040 B) acrescenta perfil **`none` (0ms)**; `styles/screen-transitions.css` (6605 B, exclusivo); `tokens/__tests__/` (2026-11-30 — testes de tokens que o web **não** tem).
- **Storybook**: `.storybook/` (`main.ts` 115 B + `preview.ts` 185 B) configurado — **sem job de CI** que o execute (busca em workflows 12/12: 0 matches).
- **Consumo/a11y**: `--ds-*` ≥ **716**; `aria-*` ≥ **383** (lower bounds, truncado em 50 arquivos); `src/shared/components/UiZoomControls.vue` (zoom de UI — suporte a baixa visão).
- **i18n**: `src/locales/` = **15 idiomas** (ar, en, es, fr, hi, it, ja, ko, nl, pl, pt-BR, ru, tr, uk, zh; mtimes 2026-12-12 00:46) — **inclui ar**.
- **CI**: 19 workflows (ci.yml 18.198 B, perf-budgets.yml, test-coverage.yml etc.) — **sem a11y/lighthouse/storybook** (0 matches). Paridade app↔web verificada por CI na PR #661 (35 checks, M0 §1.2).

### 2.3 apk (Flutter mobile)

- **Tokens em Dart** em `lib/app/theme/` (8 arquivos, docstrings citam a fonte TS): `app_colors.dart` (3057 B — "tradução 1:1 dos tokens do design system TS", classes `EtherealLumensColors`/`LuminousClarityColors`), `app_theme.dart` (5780 B — Material 3, `dark()`+`light(accent)` com accent injetado no `ColorScheme.primary`; fonte documentada: `pianolouvorja/app/src/design-system/themes/ethereal.ts + luminous.ts`; tipografia `GoogleFonts.plusJakartaSans`), `app_accents.dart` (2629 B — **10 acentos**: azure, sky, teal, emerald, apricot, orange (default), coral, rose, violet, slate; comentário "ordem exata do Electron"), `app_radius/app_spacing/app_blur/app_animations.dart`, `contrast.dart` (2079 B — WCAG 2.1: `contrastRatio` + `ensureReadableOnLight` escurece até ≥4.5:1 sobre `#F8F9FF`).
- **Modos**: `lib/app/app.dart` — `MaterialApp(theme:, darkTheme:, themeMode:)` alimentado por settings do usuário; easy_localization; **RTL**: comentário "Locale('ar') → RTL nativo" (Directionality derivada do locale).
- **i18n**: `assets/translations/` = **15 JSON** (incl. `ar.json` 51.076 B, mtimes 2026-12-12). Release v1.3.0 = 12 locales + RTL nativo ar + **42 testes de paridade** (M0 §1.2, commit `832828243`).
- **Testes de tokens**: `test/app/theme/` = **8 arquivos** (accents, animations, blur, colors, radius, spacing, theme, contrast) — `contrast_test.dart` verifica AA 4.5:1 sobre `#F8F9FF` para 4 cores de accent. O **only** repo com teste de contraste automatizado (junto ao site via Lighthouse).
- **A11y**: `semanticLabel|Semantics(` = **10 ocorrências em 9 arquivos** de `lib/` — esparso; branch `feat/a11y-semantics` existe no repo (não no HEAD auditado).

### 2.4 site (Nuxt 3)

- **Tokens próprios em SCSS**: `app/assets/css/main.scss` (7276 B, 233 linhas, mtime 2026-11-23) — 3 camadas: (1) `--brand-*` fixa (7 vars, paleta de marca azul/amarelo), (2) `--site-*` tema dark default `#131313` (Ethereal) + override `html[data-theme='light']` `#F8F9FF` (Luminous) com ~20 vars cada, (3) aliases legados `--piano-*` (~465 usos em 26 arquivos, segundo comentário no próprio arquivo) + `--piano-radius-*` (8/12/20/9999px) + shadows. **Sem `--ds-*`** (0 ocorrências em `app/`). `assets/css/main.css` (1053 B) é legado mínimo.
- **Acento alinhado ao produto**: `--site-accent: #E0895A` + `--site-accent-text: #B45E2F` no light — comentário explícito "variação AA para TEXTO laranja em fundo claro" (decisão de contraste já embutida).
- **Tema**: `app/composables/useTheme.ts` (1073 B) — dark/light, localStorage `piano-theme`, `prefers-color-scheme`, `html[data-theme]`. Comentário do cabeçalho espelha os nomes dos temas do produto.
- **A11y automatizada (único repo)**: `lighthouserc.cjs` — categoria **accessibility minScore 0.9 (error)** + audits `color-contrast`, `html-has-lang`, `image-alt`, `link-name`, `tabindex` como **error**; URLs `/`, `/en`, `/es`; job CI `a11y-lighthouse` em `.github/workflows/ci-main.yml:243` (`npx @lhci/cli@0.15.x collect`, artifact `lighthouse-report`).
- **i18n**: `i18n/` = **6 idiomas** (pt-BR, en, es, fr, ru, uk) — sem RTL.
- **Tipografia**: body `Plus Jakarta Sans` — paridade de fato com web (`@fontsource-variable/plus-jakarta-sans`) e apk (`GoogleFonts.plusJakartaSans`). Sem escala tipográfica/spacing tokenizada (font-family hardcoded no body).

### 2.5 Síntese — paridade e divergências (cross-repo)

| ID | Achado | Evidência (path, 12/12) | Impacto na paridade |
|---|---|---|---|
| **D-01** | **Catálogo de acentos divergente**: web/app = 4 atuais (+5 legacy backup); apk = 10 (com azure/sky/coral/rose/violet/slate); app = +acento personalizado | `web|app/src/design-system/themes/accents.ts` vs `apk/lib/app/theme/app_accents.dart` | Usuário escolhe acento no app que não existe no web; comentário do apk "ordem exata do Electron" não bate com o accents.ts do app no HEAD auditado |
| **D-02** | **3 famílias de nomes de tokens** sem nomes canônicos compartilhados: `--ds-*` (web/app) · constantes Dart (apk) · `--site-*`/`--piano-*`/`--brand-*` (site) | §2.1–§2.4 | Tradução manual em cada frente; drift silencioso (D-01 é o exemplo vivo) |
| **D-03** | **Cobertura de idiomas assimétrica**: web 3 · app 15 · apk 15 · site 6; **ar (RTL) só app/apk** | `web/src/locales/`, `app/src/locales/`, `apk/assets/translations/`, `site/i18n/` | Paridade RTL não é testável no web/site hoje; depende de PG-028 (M4) para o lado de idiomas |
| **D-04** | `breakpoints.ts` existe só no web | `web/src/design-system/tokens/breakpoints.ts` | Sem equivalente documentado no app (janelas), apk (MediaQuery) e site (CSS) — mapear ou marcar N/A |
| **D-05** | Perfil de motion `none` (0ms) e acento custom só no app | `app/.../interactions.ts`, `accents.ts` | Paridade de motion/accent incompleta web↔app |
| **D-06** | **Gates de a11y assimétricos**: site = Lighthouse CI a11y error-level; apk = testes unitários de contraste AA (8 arquivos); **web/app = nenhum** gate automatizado de a11y/contraste | `site/lighthouserc.cjs` + `ci-main.yml:243`; `apk/test/app/theme/`; `web|.github/workflows/ci.yml` (sem job) | O gate do backlog ("teclado, leitores de tela") não é verificável hoje em 2 dos 4 repos |
| **D-07** | **Valores hardcoded**: web ≥326 hex em `modules/**/*.vue` (web#30/#31/#32); site ~465 usos de aliases `--piano-*` | §2.1, §2.4 | Migração incremental longa; priorizar componentes críticos (§4) |
| **D-08** | Dupla fonte de tema no web: Vuetify (`defaultTheme: 'dark'`) + `--ds-*` | `web/src/plugins/vuetify.ts` | Risco baixo (só VSnackbar), mas fonte de drift se o uso de Vuetify crescer |
| **D-09** | Contraste: apk verifica AA 4.1 (implementação WCAG 2.1) no light; site audita color-contrast (Lighthouse); **web/app sem verificação em código** | `apk/lib/app/theme/contrast.dart` + `contrast_test.dart`; `site/lighthouserc.cjs` | A meta WCAG 2.2 AA (07-ACCEPTANCE) não tem instrumento em 2 dos 4 repos |
| **D-10** | Leitores de tela: web/app têm `aria-*` em massa (≥357/≥383); apk `Semantics` esparso (10 ocorrências/9 arquivos); site cobre parte via audits Lighthouse | §2.1–§2.4 | Gate "leitores de tela" exige instrumento novo em web/app e aumento no apk |
| **D-11** | Fonte tipográfica já é par: Plus Jakarta Sans nos 4 (web @fontsource, app idem, apk GoogleFonts, site CSS) | `web/package.json`, `apk/app_theme.dart`, `site/main.scss` | Pontapé de paridade tipográfica pronto; falta escala/weights padronizados |
| **D-12** | Worktree do site auditado é `logo-email-sig` (mtime 2026-11-23) — branch específica; checkout raiz `piano-site/` só tem worktrees | §2.0 | Baseline do site pode defasar vs main (v1.20.0 de 10/12); re-pin no builder |

**Estados por frente** (legenda SPEC-PG017: VERIFIED / IMPLEMENTED_NOT_RELEASED / PARTIAL / PLANNED / NOT_IMPLEMENTED / NV):
- Tokens centralizados: web **VERIFIED** · app **VERIFIED** (+testes) · apk **VERIFIED** (Dart, 1:1 documentado) · site **PARTIAL** (3 camadas + aliases legados, sem `--ds-*`).
- Light/dark: web **VERIFIED** · app **VERIFIED** · apk **VERIFIED** (themeMode por settings) · site **VERIFIED** (data-theme + prefers-color-scheme).
- RTL: apk **VERIFIED** (nativo ar, release v1.3.0) · app **PARTIAL** (locale ar existe; sem evidência de teste RTL no HEAD) · web **NOT_IMPLEMENTED** (sem `dir="rtl"`, sem locale ar) · site **NOT_IMPLEMENTED**.
- Teclado/foco: web/app **PARTIAL** (aria-* presente; sem teste dedicado) · apk **PARTIAL** · site **PARTIAL** (Lighthouse `tabindex`).
- Leitores de tela: web/app **PARTIAL** · apk **PARTIAL** (esparso) · site **PARTIAL** (audits).
- Contraste AA verificado: site **VERIFIED** (Lighthouse error) · apk **VERIFIED** (unit tests) · web/app **NOT_IMPLEMENTED**.

## 3. Requisitos (RF)

### Catálogo e mapping
- **RF-01 — Catálogo canônico de tokens semânticos.** Documento/versionável com os nomes canônicos e valores de: cor (brand/superfície/texto/borda/accent/estado: hover/active/disabled/focus), espaçamento, tipografia (fonte, escala, weights, line-height), raio, elevação/blur (glass), sombra, motion (duração/easing/perfis), zIndex, breakpoints (onde aplicável). Escopo mínimo: os valores já existentes (§2) — a SPEC não inventa valores novos, canoniza os existentes.
- **RF-02 — Mapping por plataforma.** Tabela token canônico → implementação: web/app `--ds-*` (TS `design-system/`) · apk Dart (`lib/app/theme/`) · site SCSS (`--site-*`/`--brand-*`; aliases `--piano-*` como camada legada mapeada). Cada linha com path do arquivo-fonte e estado (VERIFIED/PARTIAL/…).
- **RF-03 — Fonte de verdade dos tokens** (decisão de freeze, §9-D2): (a) pacote `@louvorja/shared` no pnpm workspace do web (infra já existe: `pnpm-workspace.yaml` + commit `214b4c66` "add pnpm workspace config for @louvorja/shared package"), adotado por web/app e gerando artefato consumível pelo apk (JSON→Dart) e site (JSON→SCSS); ou (b) catálogo no repo `docs` + sincronização verificada por CI (diff de tokens entre frentes). A escolha define quem é o "source of truth" anti-drift (D-01/D-02).

### Paridade de modos
- **RF-04 — Light/dark por componente crítico** (lista §4): cada componente da matriz deve renderizar nos dois modos com tokens do catálogo (sem cor hardcoded de tema), incluindo estados (hover/focus/disabled) e o acento aplicado.
- **RF-05 — RTL**: apk mantém RTL nativo (`ar`); app/web definem estratégia `dir` + CSS lógico (margin/padding/border-inline) por componente crítico; site declarado N/A nesta fase (sem locale RTL — ver Fora de escopo). Critério verificável: renderização em `ar` (apk/app) sem quebra de layout nos componentes críticos.
- **RF-06 — Teclado/foco**: foco visível (`:focus-visible`/estados Flutter), ordem de tabulação lógica e atalhos documentados nos componentes críticos interativos (dialogs, players, grids de seleção).
- **RF-07 — Leitores de tela**: web/app — `aria-label`/`role`/`aria-*` em todos os interativos críticos; apk — `Semantics`/`semanticLabel` nos interativos críticos (hoje 10 ocorrências em 9 arquivos); site — manter `html-has-lang`/`image-alt`/`link-name`.
- **RF-08 — Contraste WCAG 2.2 AA**: todo par texto/fundo dos componentes críticos ≥4.5:1 (texto normal) / 3:1 (texto grande e partes de UI), em light **e** dark, com o acento aplicado. Mecanismos: apk `ensureReadableOnLight` (já existe) + teste; site Lighthouse; web/app = novo instrumento (§7).

### Gate
- **RF-09 — Matriz de paridade repo×modo×componente-crítico** (§4) com critério verificável por célula e evidência anexada (teste automatizado, Lighthouse, ou inspeção manual datada com screenshot/path). É a formalização do gate do backlog ("Light/dark/RTL, teclado, leitores de tela").
- **RF-10 — Verificação automatizada onde existir infra**: site mantém Lighthouse a11y como error; apk mantém/amplia `test/app/theme/`; web/app ganham job CI de a11y (instrumento a decidir — §9-D3) + o web adota os testes de tokens que o app já tem (`tokens/__tests__/`).

### Processo
- **RF-11 — Migração incremental**: por componente, em commits de feature — **jamais commit de "reformat" pré-existente** (regra inegociável do Rafael); aliases `--piano-*` do site e hex do web migram para tokens só quando o componente for tocado por outro motivo; nada de "big bang refactor".
- **RF-12 — Não-quebra de contratos congelados**: nenhum token/mudança visual pode alterar contrato de WS/protocolos (palco/receiver/sync) ou formato de dados (`pianolouvorja-delphi-interop`, formatos LouvorJA). Mudança visual ≠ mudança de protocolo.
- **RF-13 — Paridade de idiomas por release** (insumo para PG-028, não implementação aqui): a matriz §4 registra o idioma-alvo de cada frente por release para que a paridade RTL/i18n seja rastreável.

## 4. Matriz de paridade repo×modo×componente-crítico (proposta — validar no freeze)

Componentes críticos iniciais (derivados de §2 + issues mapeadas): **C1** Shell/navegação (AppShell/AppTitlebar/NavigationBar/site-header) · **C2** Player de mídia e controles (web/app `MediaPlayerControls`, apk player) · **C3** Projeção/Palco (web `MediaProjectionView`/`MediaSlideStage`, apk palco, `screen-transitions.css`) · **C4** Timer/Clock/Countdown · **C5** Bíblia (grids coloridos — 66 hex hardcoded em `BibleBookGrid.vue`) · **C6** Liturgia (timeline/diálogos — maiores massas de `aria-*` e hex) · **C7** Settings/Aparência (ThemeOrbitalSwitcher, acentos, glass) · **C8** Diálogos/modais (padrão compartilhado) · **C9** Onboarding/EULA · **C10** site: home/hero, download, contato/login.

| Componente | light | dark | RTL | teclado/foco | leitor de tela | contraste AA | Situação hoje (baseline) |
|---|---|---|---|---|---|---|---|
| C1 Shell/nav | preencher | preencher | preencher | preencher | preencher | preencher | web/app ✗ a11y gate; apk ✓ tokens; site ✓ lighthouse |
| C2 Player | … | … | … | … | … | … | web/app ✓ `--ds-*`; sem teste |
| C3 Projeção | … | … | … | … | … | … | apk palco ✓; web ✓ |
| C4 Timer/Clock | … | … | … | … | … | … | TimerConfigDialog 20 aria- (web) |
| C5 Bíblia | … | … | … | … | … | … | 66 hex hardcoded (web) — web#74 |
| C6 Liturgia | … | … | … | … | … | … | maior massa aria-/hex (web/app) |
| C7 Settings | … | … | … | … | … | … | acentos divergem (D-01) |
| C8 Diálogos | … | … | … | … | … | … | padrão existe (VSnackbar/dialogs) |
| C9 Onboarding/EULA | … | … | … | … | … | … | e2e eula.spec.ts (web) |
| C10 site páginas | ✓ | ✓ | N/A | parcial | ✓ lighthouse | ✓ lighthouse | ÚNICA frente com gate ativo |

> As células "preencher/…" serão preenchidas pelo builder na fase de implementação com estado + evidência (RF-09). A matriz completa com critérios por célula (o que conta como "verificado") é **deliverable do builder** validado no review — esta SPEC fixa o formato e os componentes.

## 5. Estratégia de migração incremental (resumo do RF-11)

1. **Fase 0 (builder, pós-freeze):** catálogo canônico + mapping (RF-01/02) + instrumento de verificação por repo (RF-10) — sem tocar componentes.
2. **Fase 1:** componentes críticos por ordem de risco de UX: C5 Bíblia (66 hex) → C6 Liturgia → C2/C3 player/projeção → C7 Settings (unificação de acentos se decidida) → C1/C4/C8/C9.
3. **Fase 2:** web/app job de a11y no CI + testes de tokens no web; apk ampliação de `Semantics`.
4. **Fase 3:** RTL no app/web (só se D-4 do freeze decidir incluir nesta fase; senão fica para PG-028/M4).
5. Cada fase = PRs de feature por componente → staging → review (Gauntlet/`reviewer`) → merge humano. **Zero commit de reformat isolado.**

## 6. Fora de escopo (explícito)

- **Implementação** de qualquer item (builders gated no freeze consolidado `t_c487c097`).
- **i18n de conteúdo/catálogos** (traduções, paridade de idiomas por release, novos locales) — **PG-028/M4** (a SPEC só registra RF-13 como insumo).
- **Redesign visual** — mudança de estética/valores de marca; a SPEC canoniza o existente.
- **Piano OS** (kiosk), **palco-receiver** (dumb-display), **wiki**, **docs** — fora dos 4 repos do PG-021.
- **RTL no site** (sem locale RTL; tratar em PG-028 se um dia houver ar/he no site).
- **Acessibilidade de conteúdo** (ALT text editorial, transcrições) — só instrumento/marcadores técnicos.
- **Novas fontes/pacotes de UI** (trocar Vuetify/Tailwind/ componentes base).

## 7. Critérios de aceite verificáveis (gate do PG-021)

1. **Matriz §4 completa**: 100% das células com estado + evidência; nenhuma célula marcada por memória (regra da [[MATRIZ-MATURIDADE]] §1: sem evidência = NV, não "parcial").
2. **Contraste**: pares texto/fundo dos componentes críticos ≥4.5:1 (≥3:1 texto grande/UI) em light e dark, verificados por instrumento (não estimativa de olho): site Lighthouse · apk `contrast_test.dart` (ampliado) · web/app instrumento novo rodando em CI.
3. **A11y automatizada**: site mantém `accessibility ≥ 0.9` error no Lighthouse CI; web/app têm job CI de a11y nas rotas críticas; apk tem `Semantics` nos interativos críticos (contagem > baseline 10).
4. **Tokens**: catálogo canônico versionado + mapping por plataforma com 100% dos tokens de cor/raio/spacing/motion das 4 frentes mapeados (ou N/A declarado com motivo, ex. breakpoints no app).
5. **Paridade de acentos**: catálogo unificado decidido (ou divergência documentada como decisão de produto) — fim do estado D-01.
6. **Não-regressão**: suítes existentes verdes (web vitest; app 433+138; apk 880+42 paridade i18n); nada de skipped contado como passed (07-ACCEPTANCE).
7. **Migração**: nenhum commit de reformat-only no histórico da feature; diff de WS/protocolos = zero.
8. **Trilha**: SHA + path + data para cada evidência (padrão SPEC-PG017).

## 8. Riscos

| ID | Risco | Mitigação |
|---|---|---|
| R-01 | Unificar acentos (10→N) muda visual do apk — percepção de regressão pelos usuários | Decisão humana no freeze (§9-D1); se unificar, comunicar em release notes; manter legacy como backup (padrão `accentsLegacy` já usado) |
| R-02 | Migração dos 326+ hex (web) e ~465 aliases (site) é longa — WIP excessivo | Migração só junto de feature (RF-11); ordem por componente crítico (§5); WIP máx 2 heavy (MOC §M2) |
| R-03 | RTL no web exige CSS lógico/refactor — risco de regressão de layout | Escopo RTL decidido no freeze (D-4); default = adiar web para PG-028; app/apk primeiro |
| R-04 | AA pode exigir escurecer acentos no web/app (apk já faz `ensureReadableOnLight`) — mudança visual | Mesma técnica do apk (escurece preservando matiz; teste existe); decisão de aceitar o ajuste |
| R-05 | Instrumento de a11y novo (web/app) = custo de infra/CI + falso-positivos | Escolha entre axe-playwright e lighthouse no freeze (D-3); começar como não-bloqueante e promover a error após burn-in |
| R-06 | Dupla fonte Vuetify↔`--ds-*` no web (D-08) | Vuetify restrito a VSnackbar; regra: componente Vuetify novo exige mapear tema manualmente ou não usar |
| R-07 | Worktree do site (logo-email-sig) defasado vs main | Builder re-pin no checkout main do site antes de tocar (D-12) |
| R-08 | Site sem tokens `--ds-*` — "paridade" interpretada como reescrever o site | Fora de escopo: site usa mapping (RF-02), mantendo aliases; unificação real só em redesign |

## 9. Decisões pedidas ao freeze (humano — Rafael)

1. **D1 — Catálogo de acentos**: unificar em quantos/quais? (hoje: web/app 4, apk 10, app +custom). Aceitar acento personalizado no web/apk?
2. **D2 — Fonte de verdade dos tokens**: `@louvorja/shared` (pnpm workspace do web) vs catálogo em `docs` + sincronização por CI.
3. **D3 — Instrumento de a11y web/app**: axe-playwright vs Lighthouse CI; error desde o início vs burn-in.
4. **D4 — Escopo RTL nesta fase**: só apk (nativo, já ok) + app; web adiado para PG-028? (sem locale ar no web hoje).
5. **D5 — Lista final de componentes críticos** (§4): aprovar/ajustar C1–C10.
6. **D6 — Tipografia/spacing do site**: entram no catálogo canônico agora (só documentação) ou ficam para redesign (fora de escopo)?
7. **D7 — Fate dos aliases `--piano-*`** (~465 usos): manter como camada legada mapeada (default) ou plano de migração?

## 10. Trilha de auditoria (coleta 12/12/2026, read-only)

**Método:** leitura de arquivos via read_file/search_files nos checkouts §2.0 + `.git/config`, `.git/HEAD`, `.git/logs/HEAD` (git lido direto; site = worktree com `.git` arquivo apontando para `/home/rafaelejosi/piano-site/.git/worktrees/logo-email-sig`). Nenhum teste executado; nenhuma escrita em repo. Contagens de busca são **lower bounds** (resultados truncados em 50 arquivos) e estão marcadas com "≥".

| O que | Comando/estratégia | Resultado |
|---|---|---|
| Tokens web | read `pianolouvorja/src/design-system/{tokens,themes}/*`, `composables/useThemeManager.ts` | 7 arquivos tokens + 6 themes; --ds-*; autoBrightness |
| Tokens app | read `piano-app/src/design-system/{tokens,themes}/*` | igual ao web em colors/themes; extras: custom accent, `none`, `__tests__`, screen-transitions |
| Tokens apk | read `pianolouvorja-flutter/lib/app/theme/*.dart`, `lib/app/app.dart` | 8 arquivos Dart; dark+light+accent; contrast.dart WCAG 2.1 |
| Tokens site | read `piano-site/logo-email-sig/app/assets/css/main.scss`, `app/composables/useTheme.ts` | 3 camadas (--brand/--site/--piano); dark/light |
| Consumo `--ds-*` | search content `--ds-` em `src/` | web ≥699 · app ≥716 · site 0 |
| `aria-*` | search content `aria-` em `src/` | web ≥357 · app ≥383 |
| Semântica Flutter | search `semanticLabel|Semantics\(` em `lib/` | 10 matches / 9 arquivos |
| Hex hardcoded web | search `#[0-9a-fA-F]{6}\b` em `src/modules` (glob *.vue) | ≥326 |
| RTL web/app | search `rtl|dir="rtl"` | web 0 exact (18 case-insensitive em 9 arq., falso-positivos de substring); app 15 (todas em locales `tr.ts`/`en.ts` — código de idioma, não RTL) |
| Dark site | search `prefers-color-scheme|color-scheme|.dark` em `app/` | 1 (`useTheme.ts`) |
| Locales | listing `src/locales`, `assets/translations`, `i18n/` | web 3 · app 15 · apk 15 · site 6 |
| CI a11y | search workflows `lighthouse|storybook|a11y|axe|pa11y` | site: job `a11y-lighthouse` (ci-main.yml:243); web/app: 0 matches |
| Testes tema apk | listing `test/app/theme/` | 8 arquivos (incl. contrast_test.dart AA 4.5:1) |
| Vuetify web | read `src/plugins/vuetify.ts` | só VSnackbar; defaultTheme dark |
| Insumos vault | read MOC.md, M0-BASELINE.md §1, MATRIZ-MATURIDADE §3.5/§5, 05-BACKLOG.csv, M1-PROJECTS-RECONCILIATION, 07-ACCEPTANCE-GATES | PG-021 gate/ação/issues/dependências |

**SHAs pinados:** web `214b4c665c19df6399e71f751f2fc08118c6c0cd` · app `ee9c7a2bc5893385c03b83568d01f8c468557cf0` · apk `7de7ae36becf1a2bfece2080c2d00742aab44b9b` · apk release v1.3.0 `832828243` (M0) · site worktree `logo-email-sig` (gitdir lido; HEAD do worktree não re-lido — conteúdo mtime 2026-11-23 18:47).

**Limitações declaradas:** sem execução de testes/builds (fase SPEC); contagens ≥ com truncagem de 50 arquivos; refs de datas de commit via mtime/reflog (não `git log`); site auditado em worktree de branch específica; nada afirmado sobre contraste numérico além do que os testes do apk verificam (nenhuma razão de contraste foi calculada nesta SPEC).

---

*Emissão: perfil `architect`, card `t_bed11404`, 12/12/2026. Congelada v1.1.0 em 13/12/2026 pelo gate t_c487c097 (ADJUST AND FREEZE — Emenda 1 §11 aplicada antes do congelamento). Merge/deploy = Ezequias.*

---

## 11. EMENDA 1 — Condições do Freeze M2 (2026-12-13)

> Incorporada por determinação do **Rafael** na resposta ao pedido humano único do gate `t_c487c097` (13/12/2026 ~14:20; documento-fonte integral: `~/.hermes/composer-pastes/pasted_content_2026-12-13_14-20-34-007_808896.txt`). Veredito: **ADJUST AND FREEZE** — ajustes aplicados ANTES do congelamento. Emenda versionada (v1.0.0 → v1.1.0); itens têm força de requisito. As decisões §9 ficam RESOLVIDAS conforme abaixo.

| ID | Ajuste/condição (determinação do Rafael) | Efeito vinculante / decisão resolvida |
|---|---|---|
| **EM-1** | Fonte canônica de tokens **independente de framework**, com **artefatos gerados por tecnologia** (web, desktop, APK e site) — não obrigar Flutter/Vue/Electron a consumir a mesma implementação | **Resolve D2:** catálogo canônico = **formato neutro versionado (JSON) + geradores por tecnologia**. Home: pacote `@louvorja/shared` no pnpm workspace do web (infra já existe — `pnpm-workspace.yaml`, commit `214b4c66`), usado **quando tecnicamente adequado**; geradores emitem: **TS** (web/app), **Dart** via JSON→Dart (apk), **SCSS** via JSON→SCSS (site). Cada frente consome SEU artefato gerado; nenhuma frente depende da implementação de outra (Flutter jamais importa TS); sincronização verificada por CI (diff de tokens entre catálogo e artefatos) |
| **EM-2** | Unificação semântica dos tokens **preservando o branding e as opções de personalização suportadas** | **Resolve D1:** catálogo de acentos unificado = **união das opções hoje suportadas** (os 10 do apk ⊇ os 4 do web/app: azure, sky, teal, emerald, apricot, orange default, coral, rose, violet, slate; **acento personalizado** do app permanece extensão local documentada); **nenhuma opção suportada é removida**; migração gradual com legacy backup (padrão `accentsLegacy`) e aviso em release notes (R-01) |
| **EM-3** | **axe-playwright** para testes automatizados de a11y nas interfaces compatíveis, **complementado por Lighthouse e revisão manual** | **Resolve D3:** web/app adotam axe-playwright como instrumento de a11y (começa não-bloqueante, promove a error após burn-in — R-05); site **MANTÉM** Lighthouse error-level (não substitui); revisão manual documentada nos critérios §7 |
| **EM-4** | WCAG 2.2 AA permanece **objetivo aplicável** | RF-08 inalterado; instrumentos acima são os meios de verificação |
| **EM-5** | Componentes críticos **C1–C10 aprovados** | **Resolve D5:** §4 fixado; o preenchimento da matriz por célula com estado+evidência é deliverable do builder (RF-09) |
| **EM-6** | Prontidão **estrutural** RTL agora; validação **linguística** completa na frente apropriada de internacionalização | **Resolve D4:** RTL estrutural (dir + CSS lógico) no escopo para apk (nativo ✓) e app nesta fase; web/site adiam RTL para PG-028/M4 (sem locale RTL hoje); a matriz §4 registra o idioma-alvo por frente (RF-13) |
| **EM-7** | **Tipografia atual preservada** até validação visual da convergência | **Resolve D6:** par Plus Jakarta Sans mantido intocado; escala/weights/line-height do site só DOCUMENTADOS no catálogo (RF-01); zero mudança tipográfica nesta fase |
| **EM-8** | Aliases `--piano-*` migrados **gradualmente**, com compatibilidade, **depreciação versionada e testes** | **Resolve D7:** aliases permanecem camada legada mapeada (RF-02); migração só junto de feature (RF-11); depreciação versionada com testes — nunca big bang |
| **EM-9** | **Sem redesign destrutivo** nem substituição massiva sem evidência de benefício | Reforça RF-11/§6: a SPEC canoniza o existente; mudança de valor/estética = SPEC nova com revisão |

*Aplicada e verificada pelo gate (perfil architect) em 13/12/2026 — frontmatter normalizado (YAML movido para o topo) e bumpado para `frozen` v1.1.0 APÓS esta emenda (regra ADJUST AND FREEZE). Push do vault via card mpan-dev (commit -S escopado).*