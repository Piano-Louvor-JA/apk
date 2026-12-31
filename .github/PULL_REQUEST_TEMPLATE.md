<!--
  PR Template — pianolouvorja/mobile (Flutter)
  Base: SEMPRE `staging` (org: feature → staging → main).
  Uma PR única por task completa (F0..F5) — NÃO uma PR por fase.
  Commits por fase dentro da branch feat/...
-->

## 📋 Descrição
<!-- O que muda e por quê. Link para task do PLAN.md + RF da SPEC.md. -->

## ✅ Checklist de Qualidade (obrigatório)
- [ ] `flutter analyze --fatal-warnings --no-fatal-infos` passa
- [ ] `flutter test` passa
- [ ] `flutter build apk --debug` passa (smoke)

## 🎯 Consumidores impactados (paridade api↔app↔web↔mobile)
- [ ] Nenhum (mudança isolada)
- [ ] `pianolouvorja/app` (desktop Electron) — endpoints: ____
- [ ] `pianolouvorja/web` (Vue 3) — endpoints: ____
- [ ] `pianolouvorja/api` (Hono) — endpoints: ____
- [ ] Outro: ____

## 🧪 Como testar localmente
```bash
# passos para reproduzir/validar
```
