# Harness y composición visual

> El harness es un host; las tareas viven en el tracker externo (**Linear**). No
> acoples la vista al terminal que uses hoy.

## Principio

**Linear** es la única fuente de verdad de tareas abiertas. Los PRs y commits
registran el cierre con el trailer `Closes: <ID>`.

## Componentes

| Necesidad | Herramienta | Cómo |
| :--- | :--- | :--- |
| Chat con agentes | T3 webapp / Pi / OpenCode | T3 threads o un pane por agente |
| Tareas | Linear | Issues `PROD`/`OPS` (única cola viva) |
| PR y diff | GitHub | `just ship` imprime la URL; `merge-pr --wait` o revisión humana según política |
| Diagramas | Mermaid | Markdown en `docs/`; render en VS Code, Obsidian o GitHub |
| Decisiones | `docs/decisions/` | ADRs en `docs/decisions/NNNN-<slug>.md` (lite+) |

## T3 Code (opcional)

T3 Code webapp es otro host: server local + navegador, sin Electron. Los roles
canónicos viven en `.agents/agents/` y el proyecto trae `t3.json` con
`defaultThreadEnvMode: "local"`. En T3 el rol va en el BRIEF y el modelo, no en
un adaptador. Usa **New worktree** (`isolation: "worktree"`) cuando varios
escritores trabajen en paralelo; el default sigue en `local` para trabajo en
solitario.

El merge sigue la política escalonada de `.agents/policy.yml`: Green (`T1`) y Yellow-backend con tests auto-mergean con `merge-pr --wait` tras review y CI verde; Yellow-UI/sin tests paran en el PR; Red (`merge_protected`) exige plan explícito y `CONFIRM_PROTECTED=1 CONFIRM=merge just merge`.

## Ciclo diario

1. Lee la tarea activa en Linear.
2. Trabaja en la rama `feat/<id-lower>-<slug>` o `fix/<id-lower>-<slug>`; TDD (`just red` → `just commit`); `just gate`.
3. `just finish <ID> "<summary>"`.
4. En `lite`/`full`: un revisor fresco escribe `docs/reviews/<ID>.md` con el
   frontmatter de procedencia; el builder lo commitea literal y valida con
   `just review <ID>`. Un fix tras el `APPROVE` exige re-review y
   `reviewed_sha` al nuevo head.
5. `just ship "<msg>" [--task <ID>]`: deriva `Task`/`Lane`, incluye proof
   RED→GREEN y review; la disclosure se completa con el veredicto real.
6. Cierra la tarea en Linear y registra `Closes: <ID>` en el commit/PR.
7. Según `.agents/policy.yml`: `merge-pr --wait` para Green/Yellow-backend con tests, o `CONFIRM=merge just merge` (más `CONFIRM_PROTECTED=1` si toca `merge_protected`) para Yellow-UI/Red.
8. `just done` vuelve a `main` y limpia.

## Selftest aislado

`just selftest` y `bin/selftest.sh` son seguros de correr dentro de un hook:
crean `HOME` temporal, usan `GIT_CONFIG_GLOBAL=/dev/null`, desactivan la config
de sistema y quitan `GIT_DIR`/`GIT_INDEX_FILE` heredados. `bin/repo-guard.sh`
compara `core.bare`, `user.email` y HEAD del checkout real antes y después; si
algo cambió, el selftest falla y no deja pasar el gate. `bin/lane-check.sh`
rechaza además autores y committers `@*.invalid` en el rango del PR.

## Qué no hacer

- Dos fuentes de estado (Linear + una cola Markdown viva en Git).
- Un plugin de harness para el template.
