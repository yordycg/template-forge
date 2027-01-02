# AGENTS.md — Forge Workflow

> Flujo **forge**: el humano escribe el primer diseño y decide; `architect`
> interroga y revisa; `worker` ejecuta una tarea a la vez con TDD; `reviewer`
> audita con contexto limpio. Si este archivo discrepa de
> `docs/workflow-contract.md`, gana el contrato y se corrige este archivo.

## Fuentes de verdad

1. `docs/specs.md` — comportamiento, contratos, casos borde y aceptación.
2. Tracker externo (**Linear**) — única cola viva de tareas abiertas.
3. `docs/lane.md` — lane (`base`, `lite`, `full`), `docs/layout.md` y `docs/glossary.md`.
4. `.agents/codestyle.md` y `docs/non-negotiables.md` (3–5 reglas con test verificable; el builder actualiza `Estado` al cubrirlas).
5. `docs/workflow-contract.md` y `.agents/policy.yml` — decisiones, merge y rutas protegidas.

No asumas nada fuera de `docs/specs.md`: pregunta o registra un ADR en
`docs/decisions/NNNN-<slug>.md` (`lite`/`full`) antes de codear.

## Roles (detalle en `.agents/agents/*.md`)

| Rol | Responsabilidad | Límite duro |
| --- | --- | --- |
| Humano | Primer diseño, alcance, `lane`, perfil (`solo`/`team`) | Aprueba y autoriza merges humanos/protegidos |
| `architect` | `/grill`, `docs/layout.md`, slices en Linear, Fase 0 | No authora el diseño inicial ni el grueso del código |
| `worker` | Una slice a la vez (WIP=1), TDD, gates y PR | No se auto-aprueba, no se revisa, no mergea rutas protegidas |
| `reviewer` | Solo lectura, contexto limpio, `## Spec` + `## Estándares` | No edita, no delega revisión, `reviewer_model != writer_model` |

En `T3 Code` el rol va en el BRIEF y el modelo (`t3.json` por defecto usa
`local`; usa worktree solo con varios escritores en paralelo).

## Ciclo de tarea, TDD y gates

- **Presupuesto de contexto:** 1 tarea = 1 sesión. Si supera ~5 criterios o ~5
  archivos, pártela.
- **Ramas:** `feat/<id-lower>-<slug>` o `fix/<id-lower>-<slug>` (Trunk-Based,
  `main` siempre verde).
- **TDD:** obligatorio para **lógica y contratos** (exento en docs, config y
  spikes).
  1. `just red "<msg>"` (`RED=1`): commitea solo tests que fallen (no `src/`).
  2. `just commit "feat: ..."` (commitea **solo lo que está en staging**):
     mínimo en verde y refactor aparte si aporta.
- **Gates:** antes de GREEN/REFACTOR corre `just lint`, `just test` y
  `just gate` (en este repo plantilla corre `bin/self-gate.sh`; RED usa
  `just red`). Comandos completos en `just --list`.
- **Tokens:** para salida verbosa usa la skill `token-tools` (`rtk`/`fff`;
  nunca `rtk read`).

## Review, proof y merge

1. `just finish <ID> "<resumen>"` **solo imprime** los pasos de review y
   cierre; no mueve estado ni borra la tarea.
2. **Proof obligatorio:** reproduce el fallo → arregla → repite la reproducción
   → corre el flujo real → `just gate` en verde → adjunta la evidencia en el PR.
3. **Review (`lite`/`full`):** revisor fresco escribe `docs/reviews/<ID>.md`
   desde `docs/_templates/review.md` (`## Spec`, `## Estándares`, frontmatter
   de procedencia y `Reviewed by <modelo>, N rounds, <verdict>`). El builder
   lo commitea literal y valida con `just review <ID>`. Un fix de código tras
   `APPROVE` invalida el review y exige re-review con nuevo `reviewed_sha`.
   Máximo 3 rondas (5 en seguridad/datos/non-negotiables). Detalle en
   `docs/workflow-contract.md` y `.agents/agents/reviewer.md`.
4. **Cierre y PR:** publica con `just ship "<msg>" ["<body>"]`
   (acepta `TITLE="..."`; el body es literal), añade `Closes: <ID>` cuando
   aplique y cierra la tarea en Linear.
5. **Merge único (`merge-pr`):** la fuente de verdad es `.agents/policy.yml`.
   - `T1` (`docs/**`, `README.md`) y `T2` fuera de `merge_protected`: con
     `merge: auto`, `merge-pr --wait` tras CI y review verde.
   - Rutas en `merge_protected` (ver `policy.yml`): requieren plan explícito y
     `CONFIRM_PROTECTED=1 CONFIRM=merge just merge`. Sin `merge-pr`, falla sin
     fallback a `gh`.
   - Para exigir revisión humana en PRs de UI o sin tests, fija `merge: human`
     en el `policy.yml` del proyecto.
6. `just done` vuelve a `main` y limpia la rama.

## Wrappers seguros

Usa `just ship`, `just gh <args>`, `just worktree-remove <slug>` y `just merge`
(no `rm`, `git worktree remove`, `gh --repo` ni `gh pr merge` directos).

## Lanes y MCP

- **Lanes:** `just lane <lane>` y `just promote <lane>` (`base → lite → full`;
  bajar exige `--force`). `bin/lane-check.sh` bloquea placeholders en
  `just ship`/`merge_checks`.
- **Perfil:** `solo` (`integrate: direct`) por defecto; `team` (`integrate: pr`)
  al colaborar. Código es `T2` y va por PR.
- **MCP:** perfil por defecto `none` (ver reglas globales).
- **Fase 0 / entorno reproducible:** al aprobar el stack en `docs/layout.md`,
  actualiza `.devcontainer/devcontainer.json` (imagen oficial del stack) y
  define las 2–6 extensiones exactas del stack en `.vscode/extensions.json` y
  en `customizations.vscode.extensions` (`customizations.jetbrains.plugins` si
  aplica). `.editorconfig` cubre las reglas base multi-IDE.
