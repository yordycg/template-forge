# Contrato de workflow

> Las 10 decisiones que definen cómo funciona este template. Sustituye el
> camino por defecto T1/T2, los dos nombres de "Fase 0" y el estado
> duplicado entre `roadmap.md` y `tasks.yaml`.
>
> Vigente desde 2026-11-29. Actualizado 2026-12-01 (Kanvas y lanes).

## Alcance

- **Este repo es el método.** `dotfiles` es la plataforma (clientes, tools,
  credenciales); el template funciona con `git`, `just` y `python3`.
- **El `AGENTS.md` del repo es la ley local.** Un módulo de `learning-path`
  conserva sus reglas (no spoonfeeding); un proyecto nacido de este template
  usa las de aquí. No se mezclan.

## Decisiones

| # | Decisión | Regla |
| :--- | :--- | :--- |
| 1 | Qué es el template | Método delgado: spec, tareas, TDD, gates, review e integración. Sin orquestación de máquina ni pin. |
| 2 | Governance y dotfiles | La base de gobernanza vive en este template; `dotfiles` es la plataforma. `agent-governance` está archivado. |
| 3 | Skills base | Las 12 skills viven aquí y los proyectos podan. Las de dotfiles son repo-local, no globales. |
| 4 | `meta/` | `docs/_templates/meta/`; opcional y fuera del camino crítico: es negocio, no método. |
| 5 | "Done" | Rama `feat/<id-lower>-<slug>` / `fix/<id-lower>-<slug>` → `just gate` → review → PR con `Closes: <ID>` y cierre en Linear → **merge escalonado** (`.agents/policy.yml`). |
| 6 | Diseño | Lo escribe el humano primero; el agente grilla y revisa. Modo `fast` solo para proyectos desechables. |
| 7 | Descomposición | Slices verticales demoables. El prefactoring y la Fase 0 pueden ser horizontales. |
| 8 | Review | Contexto limpio y dos ejes (spec + estándares), más la revisión humana. El worker no se auto-revisa. |
| 9 | Recursos | Ahora: spike, direction, non-negotiables con test, grilling, glosario/ADR, presupuesto de contexto, `handoff`. Después: `gitleaks`/audit y README en clon limpio. No: breaker, feedback triage, 38 skills, segundo tracker, `/to-spec` separado. |
| 10 | Aprendizaje | Independiente. El template solo aporta design-first, ADR y review; el roadmap de arquitectura vive en `learning-path`. |

## Consecuencias

- T1/T2, worktrees y `change-class` salen del camino por defecto. Los
  scripts quedan dormidos hasta que haya paralelismo real.
- `kanvas.json` es el único estado; `tasks.yaml`, `TASKS.md` y `bin/task.py` se
  retiraron; `docs/roadmap.md` se eliminó.
- "Fase 0" significa solo scaffolding; la propuesta de negocio es `docs/_templates/meta/00`.
- `.agents/policy.yml`: `checks: [just gate]`. `05-decisions.md` es el log de
  ADRs, no estado de tareas.
- El repo plantilla usa `just self-gate`; los proyectos, `just gate`.

## Actualización 2026-12-01 — Kanvas y lanes

- El estado vive en `kanvas.json`; el board es la vista. Aprobar y marcar `done`
  son acciones del humano en el board; el agente usa `kanvas`/`just`.
- Kanvas es una dependencia instalada por `just setup`, no código vendorizado:
  `bin/kanvas` usa la copia del proyecto o `uvx`.
- `just` envuelve `kanvas`; `just finish <ID> "<summary>"` y `just review <ID>`.
- En lanes `lite`/`full`, `docs/reviews/<ID>.md` se escribe después de `finish`;
  el builder lo commitea literal y `just review <ID>` lo valida.
- Lane y layout: `docs/lane.md` y `docs/layout.md`; plantillas completas en
  `docs/_templates/`.
- Perfil `solo` por defecto (`integrate: direct`); `team` (`pr`) al colaborar.
- `src/` y `tests/` se eliminan como placeholders; el layout lo define la Fase 0.
- `just ship` publica la rama y abre el PR; el humano autoriza el merge y el
  agente puede ejecutarlo con `CONFIRM=merge just merge`; `just done` vuelve a
  `main` y limpia.
- `bin/setup` fija el título del board al nombre del proyecto y poda la historia
  del template (`docs/handoff`, `docs/retro`, `docs/diagrams` vacío).
- `just merge` exige `CONFIRM=merge`, corre `just gate` y no usa `--auto` sin
  checks requeridos.
- `done` es una acción del board; el agente no edita `kanvas.json` a `done`.
- En `solo`, T1 (docs/estado) va directo; el código es T2 y va por PR. Si el
  proyecto es público, se despliega o toca datos, usa `integrate: pr`.

## Actualización 2026-12-03 — T3 y merge autorizado

- **T3 Code webapp es un host opcional**, no parte del método. Los roles
  canónicos viven en `.agents/agents/` (`architect`, `worker`, `reviewer`,
  `scout`); en T3 el rol va en el BRIEF y el modelo, sin adaptador específico.
- `t3.json` deja `defaultThreadEnvMode: "local"` para respetar el camino por
  defecto del template. Usa **New worktree** cuando el orquestador delegue varios
  escritores en paralelo; la cola viva de tareas vive en el tracker externo (**Linear**).
- El merge deja de ser “solo el humano ejecuta”: **el humano autoriza** y el
  agente puede ejecutar `merge-pr` (si está instalado) o
  `CONFIRM=merge just merge`; sin autorización, para en el PR. El worker nunca
  mergea.
- La revisión del merge no cambia el método: specs, TDD, gates, review y gate
  humano siguen siendo la fuente de verdad.

## Actualización 2026-12-04 — P0 de template-forge

- **Merge único:** `.agents/policy.yml` declara `merge` (`human` o `auto`),
  `merge_checks` y `merge_protected`. `CONFIRM=merge just merge` corre el gate y
  ejecuta `merge-pr`; si falta, falla con el comando exacto y no hay fallback a
  `gh`. Las rutas protegidas exigen `CONFIRM_PROTECTED=1`.
- **Review con presupuesto:** 3 rondas por tarea (5 si toca seguridad o datos),
  builder ≠ reviewer, sin revisores anidados, nits sin ronda nueva, dismissals
  por escrito y `Reviewed by <modelo>, N rounds, <verdict>` en el PR.
- **Proof:** reproducir el fallo → arreglar → ver pasar la misma reproducción;
  correr la app; CI; evidencia en el PR. Sin evidencia, blocker.
- **Roles:** el reviewer canónico vive en `.agents/agents/reviewer.md` (solo
  lectura, modelo fuerte); worker/architect/scout siguen en flash. Se retiran los
  adaptadores de Copilot de `.github/` (se conserva el PR template).
- **Worktree:** `t3.json` sigue con `defaultThreadEnvMode: "local"`; con varios
  escritores, cada uno usa su worktree (`isolation: "worktree"`).

## Actualización 2026-12-04 — F8 P1: RED en git y review tras finish

- **RED en git:** `just red "<msg>"` commitea solo tests (o `RED_PATHS`) con
  `RED=1`; el hook exige que la suite falle, rechaza `src/` y no admite
  `--no-verify`. El GREEN va con `just commit`. El PR conserva `test:` antes de
  `feat:`/`fix:`.
- **Review después de finish:** `just finish` ya no exige el reporte; el revisor
  escribe `docs/reviews/<ID>.md` y el builder lo commitea literal. `just review
  <ID>` valida secciones y disclosure.
- **Merge con review:** `merge_checks` añade
  `bin/review-check.sh --range origin/main...HEAD`; un merge lite/full sin
  reporte falla.

## Actualización 2026-12-04 — F8 P4: lane verificable

- **Lane verificable:** `bin/lane-check.sh` exige los docs reales del lane
  (`lite`: specs, non-negotiables, layout, glossary, 05-decisions; `full`: además
  01–06, meta/00, meta/07), detecta placeholders (`<!--`, `<Término>`,
  `[Título corto`) y prohíbe `"yolo": true` en `lite`/`full`.
- **Gate y merge:** `just gate` avisa con `--warn`; `just ship`, `just merge` y
  `merge_checks` bloquean con el modo estricto.
- **Scaffolding y promoción:** `just lane <lane>` copia los docs que falten sin
  borrar y actualiza `docs/lane.md`; `just promote <lane>` añade el checklist.
  Bajar de lane exige `--force` humano.
- **Derivación de ship:** `bin/pr-meta.sh` extrae Task/Lane/Class y limpia el
  body; `bin/selftest.sh` cubre ramas `task/<ID>`, `--task`, body, lane inválida,
  rama no-task y la clase de `change-class`.
- **Non-negotiables:** el builder actualiza la columna `Estado` al añadir el
  test; el diseño de la regla no se toca.

## Actualización 2026-12-04 — F8 P5: gate en CI

- **Workflow mínimo:** `.github/workflows/gate.yml` ejecuta `just gate` en un
  job Ubuntu para PR y push a `main`, con `contents: read`, timeout y versiones
  fijas de `just`, `gitleaks` y `uv`.
- **Secretos en CI:** `bin/secret-scan.sh` cambia `protect --staged` por
  `detect --source .` (histórico) más `dir .` (árbol de trabajo) cuando
  `CI=true` o `GITHUB_ACTIONS=true`; así se escanea el checkout completo,
  incluidos archivos sin commitear. En local no cambia.
- **Reproducción:** `CI=true just gate`; detalle en `README.md` § CI.

## Actualización 2026-12-04 — F8 P6: ergonomía de Kanvas

- **Wrappers en el Justfile:** `just ask <ID> "<pregunta>"` (tarea en espera en
  el board), `just show <ID>` (descripción, dependencias y notas) y
  `just batch <archivo.json>` (propuestas en lote, todo o nada). `batch` falla
  con un mensaje claro si el archivo no existe.
- **Aprobación:** el agente propone con `just propose` (pocas tareas) o
  `just batch` (>3); aprobar, revisar y marcar `done` siguen siendo del humano
  en el board.
- **Docs:** `AGENTS.md`, `docs/harness.md` y
  `.agents/agents/architect.md` documentan el flujo y el cheatsheet.

## Actualización 2026-12-05 — P0.6: procedencia del review y re-review

- **Frontmatter verificable:** `docs/_templates/review.md` exige
  `reviewed_sha`, `reviewer_model`, `writer_model`, `reviewer_task`, `verdict` y
  `blocking`. `bin/review-check.sh` deja de validar solo la existencia.
- **Procedencia:** falla si `reviewed_sha` no coincide con el head revisable
  (HEAD sin commits que solo tocan `docs/reviews/`), si
  `reviewer_model == writer_model` o si `reviewer_task` aparece en un trailer
  `Agent-Task` del rango. Reproduce NT-02.
- **Re-review tras APPROVE:** un commit de código posterior a `reviewed_sha`
  invalida el APPROVE; el revisor revisa solo el diff del fix y actualiza
  `reviewed_sha`. `just review` y `merge_checks` fallan con el review obsoleto.
- **Tests:** `bin/selftest.sh` cubre modelo igual, SHA distinto, trailer del
  revisor, trailer de otra tarea y re-review tras un fix.

## Actualización 2026-12-05 — P0.7: ship literal y wrappers de shell

- **`just ship` no interpola el body:** `set positional-arguments` y
  `printf '%s\n' "$body"`; los backticks y `$()` del PR llegan literales. Un
  test de `bin/selftest.sh` crea marcadores desde el body y falla si se
  ejecutan.
- **`just gh`:** fija `GH_REPO` desde `origin`; rechaza `--repo`/`-R` y
  `gh pr merge`. Sin `origin` GitHub falla cerrado.
- **`just worktree-remove`:** único verbo para quitar worktrees; `git worktree
  remove` directo queda denegado por el guard de dotfiles.
- **`just merge` desde un worktree:** `merge-pr` actualiza `main` en el
  checkout donde esté y ya no falla al final por no poder hacer `git switch`;
  el mensaje dice dónde quedó actualizado.

## Actualización 2026-12-05 — P0.8: selftest aislado y autores

- **Sandbox del selftest:** `bin/selftest.sh` crea `HOME` temporal, exporta
  `GIT_CONFIG_GLOBAL=/dev/null`, desactiva la config de sistema y elimina
  `GIT_CONFIG_COUNT`/`GIT_CONFIG_KEY_*`/`GIT_CONFIG_VALUE_*`; además mantiene el
  `unset` de `GIT_DIR`/`GIT_INDEX_FILE` y acota la discovery con
  `GIT_CEILING_DIRECTORIES`. Ningún repo temporal lee ni escribe la identidad
  del usuario real.
- **Guarda del repo real:** `bin/repo-guard.sh` toma un snapshot de
  `core.bare`, `user.email`, `user.email.local` y HEAD antes de los tests y lo
  verifica al final; una diferencia falla el selftest. Reproduce el incidente
  del 2026-12-04 con un `GIT_DIR` heredado en un repo fixture.
- **Autores `@*.invalid`:** `bin/lane-check.sh --range <base>...<head>` falla
  si un autor o committer del rango termina en `.invalid`; los emails reales
  pasan. Sin `--range` usa `origin/main...HEAD` cuando la base existe.
  `merge_checks` lo ejecuta con el rango explícito.
- **Tests:** `bin/selftest.sh` cubre el sandbox, la guarda (repo intacto y
  corrupción detectada), autor válido, autor inválido, committer inválido y
  rango inválido.

## Actualización 2026-12-05 — P1.0/P1.1: review por clase y `ship TITLE=`

- **Review por clase:** `change-class --json` deriva
  `docs-state: none`, `code: pro-1-ronda` y `protected: pro+humano` y expone
  `review.class`, `review.route` y `review.requires_llm`; `bin/review-check.sh`
  lo consulta antes de exigir `docs/reviews/<ID>.md`. Un cambio de docs/estado no paga LLM: lo validan
  `just gate`, `lane-check` y los checks de docs. El código y las rutas
  protegidas siguen exigiendo review. Sin `change-class`, review-check falla
  cerrado.
- **Título del PR:** `just ship "<msg>" "<body>" TITLE="<título>"` usa el título
  explícito en `gh pr create`. Sin `TITLE=`, conserva el asunto del último
  commit. Evita que un fix o un merge de main nombre el PR.
- **Nombres peligrosos:** `new-forge-project` (dotfiles) ya rechaza nombres que
  empiezan por `-`, contienen `/` o empiezan por `.`; el fallo es anterior a
  clonar o crear el repo.
- **Tests:** `bin/selftest.sh` cubre docs sin reporte, código con reporte
  obligatorio, ausencia de `change-class` y `TITLE=` en `ship`.

## Actualización 2027-01-01 — Reset 2027: retiro de `docs/tasks.md`, `gov` y `closeout`

- **Cola viva única en Linear:** se retiran `docs/tasks.md` y las dependencias de `gov`/`closeout`/`command-center`/`daily-index` de scripts, `Justfile` y docs.
- **Escalera de documentación:** `base → lite → full` se mantiene; `base` exige `README.md`, `AGENTS.md` y `.agents/policy.yml`.
- **Gate Fase 0:** `bin/gate.sh` corre `gitleaks` + `skills-lint` + `check-todos` sin paso de cola Markdown.
- **`bin/self-gate.sh`:** rechaza `docs/tasks.md` como artefacto legacy junto a `kanvas.json`, `bin/kanvas` y `05-decisions.md`.

## Actualización 2026-12-26 — Fase 4 (`command-center-v3`): `planning/v1` y escalera `base → lite → full` (superseded)

- **Retiro de Kanvas y `05-decisions.md`:** se eliminan `kanvas.json`, `bin/kanvas` y `docs/_templates/05-decisions.md`.
- **Cola viva `planning/v1` (retirada en Reset 2027):** `docs/tasks.md` fue temporalmente la fuente de tareas abiertas.
- **Escalera de documentación:** `tiny → lite → full` pasa a `base → lite → full` (`base` es el default global de `workspace` + `agent-tools`; `template-forge` aporta los overlays `lite` y `full`).
- **ADRs por archivo:** las decisiones técnicas duraderas viven en `docs/decisions/NNNN-<slug>.md` (índice y plantilla en `docs/decisions/README.md`).

## Actualización 2026-12-27 — Política escalonada, ramas Trunk-Based y gate Fase 0

- **Política de merge escalonada:** se alinea con `.agents/policy.yml` (`merge: auto`): Green (`T1`) y Yellow-backend con tests auto-mergean con `merge-pr --wait` tras review y CI verde; Yellow-UI/sin tests paran en `In Review`; Red (`merge_protected`) exige plan explícito y `CONFIRM_PROTECTED=1 CONFIRM=merge just merge`.
- **Ramas Trunk-Based + Worktrees:** `main` siempre verde (sin `develop`). Las ramas de tarea usan `feat/<id-lower>-<slug>` o `fix/<id-lower>-<slug>` (retirando `task/<ID>` y `agent/<slug>`).
- **Gate mínimo Fase 0:** `bin/gate.sh` permite pasar `gitleaks` + `skills-lint` + `check-tasks` en repos recién creados sin código fuente antes de definir `lint`/`test`, y bloquea en cuanto exista código real con stubs.

## Revisión tras el piloto

- Governance: archivada; la base quedó en este template y la plataforma en
  `dotfiles`.
- Skills base: movidas (12 en el template; 4 repo-local en `dotfiles`).
- Rol `architect`: se mantiene como design reviewer; no se renombra.
