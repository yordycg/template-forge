# Contrato de workflow

> Las 10 decisiones que definen cómo funciona este template. Sustituye el
> camino por defecto T0/T1/T2, los dos nombres de "Fase 0" y el estado
> duplicado entre `roadmap.md` y `tasks.yaml`.
>
> Vigente desde 2026-11-29. Decisiones aprobadas; la implementación es la
> Fase B.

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
| 4 | `meta/` | Opcional y fuera del camino crítico: es negocio, no método. |
| 5 | "Done" | Rama `task/<ID>` → `just gate` → `just verify` → merge humano. El agente nunca mergea a la base. |
| 6 | Diseño | Lo escribe el humano primero; el agente grilla y revisa. Modo `fast` solo para proyectos desechables. |
| 7 | Descomposición | Slices verticales demoables. El prefactoring y la Fase 0 pueden ser horizontales. |
| 8 | Review | Contexto limpio y dos ejes (spec + estándares), más la revisión humana. El worker no se auto-revisa. |
| 9 | Recursos | Ahora: spike, direction, non-negotiables con test, grilling, glosario/ADR, presupuesto de contexto, `handoff`. Después: `gitleaks`/audit y README en clon limpio. No: breaker, feedback triage, 38 skills, segundo tracker, `/to-spec` separado. |
| 10 | Aprendizaje | Independiente. El template solo aporta design-first, ADR y review; el roadmap de arquitectura vive en `learning-path`. |

## Consecuencias (Fase B)

- T0/T1/T2, worktrees y `change-class` salen del camino por defecto. Los
  scripts quedan dormidos hasta que haya paralelismo real.
- `tasks.yaml` es el único estado. `roadmap.md` se deriva o se elimina.
- "Fase 0" significa solo scaffolding; la propuesta de negocio es `meta/00`.
- `.agents/policy.yml`: `checks: [just gate]`. `roadmap` y `05-decisions.md`
  no duplican el estado de las tareas.

## Revisión tras el piloto

- ¿Archivar governance o reducirlo a un `core` de 30 líneas?
- ¿Mover las skills base al template?
- ¿Renombrar el rol `architect` a `designer` o `griller`?
