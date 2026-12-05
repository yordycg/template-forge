# Harness y composición visual

> El harness es un host; el estado es el contrato. No acoples la vista al
> terminal que uses hoy.

## Principio

`kanvas.json` es la única fuente de verdad. Kanvas es el writer; el board y el
terminal son lectores. Si cambias de harness (Herdr, tmux, VS Code), el estado y
el board siguen.

## Componentes

| Necesidad | Herramienta | Cómo |
| :--- | :--- | :--- |
| Chat con agentes | T3 webapp / Pi / OpenCode | T3 threads o un pane por agente |
| Tareas y grafo | Kanvas | `just board` (navegador) |
| Estado en terminal | Kanvas | `just status`, `just ready`, `just show <ID>` |
| Preguntas y aprobación | Kanvas | `just ask <ID>`; aprobación en el board |
| PR y diff | GitHub | `just ship` imprime la URL; revisa y autoriza el merge |
| Diagramas | Mermaid | Markdown en `docs/`; render en VS Code, Obsidian o GitHub |
| Notas | `docs/` | `specs.md`, `glossary.md`, `05-decisions.md` (lite+) |

## Cheatsheet de Kanvas

| Acción | Comando | Quién |
| :--- | :--- | :--- |
| Ver el tablero | `just board` | humano |
| Ver detalle | `just show <ID>` | ambos |
| Preguntar y esperar | `just ask <ID> "<pregunta>"` | agente |
| Proponer una tarea | `just propose <grupo> <título> "<texto>"` | agente |
| Proponer un plan (>3) | `just batch <archivo.json>` | agente |
| Aprobar / marcar done | board | **solo humano** |

`just batch` toma `{"groups": [...], "tasks": [...]}`; es todo o nada y todo
llega como propuesta. Un plan de 4 o más tareas va en batch; con pocas, una a
una con `just propose`.

## Herdr (opcional)

Herdr hospeda panes, agentes y worktrees; no es dueño del estado. Puedes:

```bash
herdr pane split
herdr pane run "just board"
```

Si Herdr cambia, Kanvas y el navegador siguen. No escribas un plugin de Herdr
para el template.

## T3 Code (opcional)

T3 Code webapp es otro host: server local + navegador, sin Electron. Los roles
canónicos viven en `.agents/agents/` y el proyecto trae `t3.json` con
`defaultThreadEnvMode: "local"`. En T3 el rol va en el BRIEF y el modelo, no en
un adaptador. Usa **New worktree** (`isolation: "worktree"`) cuando Freya delegue
varios escritores; el default sigue en `local` para trabajo en solitario. Si el
worktree no tiene Kanvas, corre `just setup` una vez. `kanvas.json` sigue siendo
la única fuente de verdad; T3 no lo reemplaza.

El merge no lo inicia el agente: el humano autoriza y el agente puede ejecutar
`merge-pr` o `CONFIRM=merge just merge`. Si no hay autorización, para en el PR.

## Ciclo diario

1. `just status` o `just board`; `just show <ID>` si necesitas el detalle.
2. `just start <ID>`; TDD (`just red` → `just commit`); `just gate`. Si falta
   una decisión, `just ask <ID> "<pregunta>"` y espera: la tarea queda en espera
   en el board hasta la respuesta.
3. `just finish <ID> "<summary>"` (mueve a review; no exige el reporte).
4. En `lite`/`full`: un revisor fresco escribe `docs/reviews/<ID>.md` con el
   frontmatter de procedencia; el builder lo commitea literal y valida con
   `just review <ID>`. Un fix tras el `APPROVE` exige re-review y
   `reviewed_sha` al nuevo head.
5. `just ship "<msg>" [--task <ID>]`: deriva `Task`/`Lane`, incluye proof
   RED→GREEN y review; la disclosure se completa con el veredicto real. Sin
   proof es blocker. Revisa el PR en el navegador.
6. El humano marca done y autoriza el merge; el agente puede ejecutar
   `merge-pr`/`CONFIRM=merge just merge`.
7. `just done` vuelve a `main` y limpia.

## Selftest aislado

`just selftest` y `bin/selftest.sh` son seguros de correr dentro de un hook:
crean `HOME` temporal, usan `GIT_CONFIG_GLOBAL=/dev/null`, desactivan la config
de sistema y quitan `GIT_DIR`/`GIT_INDEX_FILE` heredados. `bin/repo-guard.sh`
compara `core.bare`, `user.email` y HEAD del checkout real antes y después; si
algo cambió, el selftest falla y no deja pasar el gate. `bin/lane-check.sh`
rechaza además autores y committers `@*.invalid` en el rango del PR.

## Qué no hacer

- Dos fuentes de estado (`kanvas.json` + otro tracker).
- Un plugin de harness para el template.
- Editar `kanvas.json` a mano.

## El dashboard completo

Chat + kanban + UML + flujo + PR + diff en una sola ventana es un producto
aparte. Si la composición sigue doliendo, se construye como proyecto propio
leyendo `kanvas.json`, `docs/` y `gh`. No antes.
