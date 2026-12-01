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
| Chat con agentes | Pi / OpenCode | Un pane por agente |
| Tareas y grafo | Kanvas | `just board` (navegador) |
| Estado en terminal | Kanvas | `just status`, `just ready` |
| PR y diff | GitHub | `just ship` imprime la URL; revisa y mergea en navegador/móvil |
| Diagramas | Mermaid | Markdown en `docs/`; render en VS Code, Obsidian o GitHub |
| Notas | `docs/` | `specs.md`, `glossary.md`, `05-decisions.md` (lite+) |

## Herdr (opcional)

Herdr hospeda panes, agentes y worktrees; no es dueño del estado. Puedes:

```bash
herdr pane split
herdr pane run "just board"
```

Si Herdr cambia, Kanvas y el navegador siguen. No escribas un plugin de Herdr
para el template.

## Ciclo diario

1. `just status` o `just board`.
2. `just start <ID>`; TDD; `just gate`.
3. `just finish <ID> "<summary>"`.
4. En `lite`/`full`: `/review` y `just review <ID>`.
5. `just ship "<msg>"`; revisa el PR en el navegador.
6. `CONFIRM=merge just merge` (humano); `just done`.
7. `just done` vuelve a `main` y limpia.

## Qué no hacer

- Dos fuentes de estado (`kanvas.json` + otro tracker).
- Un plugin de harness para el template.
- Editar `kanvas.json` a mano.

## El dashboard completo

Chat + kanban + UML + flujo + PR + diff en una sola ventana es un producto
aparte. Si la composición sigue doliendo, se construye como proyecto propio
leyendo `kanvas.json`, `docs/` y `gh`. No antes.
