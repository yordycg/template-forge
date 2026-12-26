# Harness y composición visual

> El harness es un host; el estado es el contrato (`docs/tasks.md` bajo
> `planning/v1`). No acoples la vista al terminal que uses hoy.

## Principio

`docs/tasks.md` es la única fuente de verdad de tareas abiertas (`planning/v1`).
`command-center` y `daily-index` son lectores; `gov`/`closeout` validan y
cierran tareas con el trailer `Closes: <ID>`.

## Componentes

| Necesidad | Herramienta | Cómo |
| :--- | :--- | :--- |
| Chat con agentes | T3 webapp / Pi / OpenCode | T3 threads o un pane por agente |
| Tareas y grafo | `docs/tasks.md` + `command-center` | `/today`, `/triage` (0 tokens) |
| Validación local | `agent-tools` | `just check-tasks` (`gov check`), `closeout --finish --task <ID>` |
| PR y diff | GitHub | `just ship` imprime la URL; revisa y autoriza el merge |
| Diagramas | Mermaid | Markdown en `docs/`; render en VS Code, Obsidian o GitHub |
| Decisiones | `docs/decisions/` | ADRs en `docs/decisions/NNNN-<slug>.md` (lite+) |

## Herdr (opcional)

Herdr hospeda panes, agentes y worktrees; no es dueño del estado.

## T3 Code (opcional)

T3 Code webapp es otro host: server local + navegador, sin Electron. Los roles
canónicos viven en `.agents/agents/` y el proyecto trae `t3.json` con
`defaultThreadEnvMode: "local"`. En T3 el rol va en el BRIEF y el modelo, no en
un adaptador. Usa **New worktree** (`isolation: "worktree"`) cuando varios
escritores trabajen en paralelo; el default sigue en `local` para trabajo en
solitario.

El merge no lo inicia el agente: el humano autoriza y el agente puede ejecutar
`merge-pr` o `CONFIRM=merge just merge`. Si no hay autorización, para en el PR.

## Ciclo diario

1. `just status` (lee `docs/tasks.md`) o `command-center` (`/today`).
2. Trabaja en la rama `task/<ID>`; TDD (`just red` → `just commit`); `just gate`.
3. `just finish <ID> "<summary>"`.
4. En `lite`/`full`: un revisor fresco escribe `docs/reviews/<ID>.md` con el
   frontmatter de procedencia; el builder lo commitea literal y valida con
   `just review <ID>`. Un fix tras el `APPROVE` exige re-review y
   `reviewed_sha` al nuevo head.
5. `just ship "<msg>" [--task <ID>]`: deriva `Task`/`Lane`, incluye proof
   RED→GREEN y review; la disclosure se completa con el veredicto real.
6. Cierra la tarea eliminando su línea con `closeout --finish --task <ID>` y
   registrando `Closes: <ID>` en el commit.
7. El humano autoriza el merge; `merge-pr`/`CONFIRM=merge just merge`.
8. `just done` vuelve a `main` y limpia.

## Selftest aislado

`just selftest` y `bin/selftest.sh` son seguros de correr dentro de un hook:
crean `HOME` temporal, usan `GIT_CONFIG_GLOBAL=/dev/null`, desactivan la config
de sistema y quitan `GIT_DIR`/`GIT_INDEX_FILE` heredados. `bin/repo-guard.sh`
compara `core.bare`, `user.email` y HEAD del checkout real antes y después; si
algo cambió, el selftest falla y no deja pasar el gate. `bin/lane-check.sh`
rechaza además autores y committers `@*.invalid` en el rango del PR.

## Qué no hacer

- Dos fuentes de estado (`docs/tasks.md` + otro tracker).
- Items `[x]` en `docs/tasks.md`.
- Un plugin de harness para el template.
