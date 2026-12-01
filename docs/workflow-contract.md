# Contrato de workflow

> Las 10 decisiones que definen cómo funciona este template. Sustituye el
> camino por defecto T0/T1/T2, los dos nombres de "Fase 0" y el estado
> duplicado entre `roadmap.md` y `tasks.yaml`.
>
> Vigente desde 2026-11-29. Actualizado 2026-12-01 (Kanvas y lanes).

## Alcance

- **Este repo es el método.** `agent-governance` y `dotfiles` son satélites
  opcionales: el template funciona con `git`, `just` y `python3`.
- **El `AGENTS.md` del repo es la ley local.** Un módulo de `learning-path`
  conserva sus reglas (no spoonfeeding); un proyecto nacido de este template
  usa las de aquí. No se mezclan.

## Decisiones

| # | Decisión | Regla |
| :--- | :--- | :--- |
| 1 | Qué es el template | Método delgado: spec, tareas, TDD, gates, review e integración. Sin orquestación de máquina ni pin. |
| 2 | Governance y dotfiles | Congelados. Archivar o reducir se decide después del piloto, no antes. |
| 3 | Skills base | Se quedan en governance ahora; se mueven al template después del piloto. |
| 4 | `meta/` | `docs/_templates/meta/`; opcional y fuera del camino crítico: es negocio, no método. |
| 5 | "Done" | Rama `task/<ID>` → `just gate` → review → done en el board → merge humano. El agente nunca mergea a la base. |
| 6 | Diseño | Lo escribe el humano primero; el agente grilla y revisa. Modo `fast` solo para proyectos desechables. |
| 7 | Descomposición | Slices verticales demoables. El prefactoring y la Fase 0 pueden ser horizontales. |
| 8 | Review | Contexto limpio y dos ejes (spec + estándares), más la revisión humana. El worker no se auto-revisa. |
| 9 | Recursos | Ahora: spike, direction, non-negotiables con test, grilling, glosario/ADR, presupuesto de contexto, `handoff`. Después: `gitleaks`/audit y README en clon limpio. No: breaker, feedback triage, 38 skills, segundo tracker, `/to-spec` separado. |
| 10 | Aprendizaje | Independiente. El template solo aporta design-first, ADR y review; el roadmap de arquitectura vive en `learning-path`. |

## Consecuencias

- T0/T1/T2, worktrees y `change-class` salen del camino por defecto. Los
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
- En lanes `lite`/`full`, `docs/reviews/<ID>.md` es obligatorio antes de `finish`.
- Lane y layout: `docs/lane.md` y `docs/layout.md`; plantillas completas en
  `docs/_templates/`.
- Perfil `solo` por defecto (`integrate: direct`); `team` (`pr`) al colaborar.
- `src/` y `tests/` se eliminan como placeholders; el layout lo define la Fase 0.
- `just ship` publica la rama y abre el PR; el merge lo hace el humano con
  `CONFIRM=merge just merge`; `just done` vuelve a `main` y limpia.
- `bin/setup` fija el título del board al nombre del proyecto y poda la historia
  del template (`docs/handoff`, `docs/retro`, `docs/diagrams` vacío).
- `just merge` exige `CONFIRM=merge`, corre `just gate` y no usa `--auto` sin
  checks requeridos.
- `done` es una acción del board; el agente no edita `kanvas.json` a `done`.
- En `solo`, T1 (docs/estado) va directo; el código es T2 y va por PR. Si el
  proyecto es público, se despliega o toca datos, usa `integrate: pr`.

## Revisión tras el piloto

- ¿Archivar governance o reducirlo a un `core` de 30 líneas?
- ¿Mover las skills base al template?
- ¿Renombrar el rol `architect` a `designer` o `griller`?
