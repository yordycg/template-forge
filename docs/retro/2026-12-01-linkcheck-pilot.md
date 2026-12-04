# Retro — piloto linkcheck-spike

**Fecha:** 2026-12-01 · **Repo:** `yordycg/linkcheck-spike` (spike desechable, 4 tareas)
**Objetivo:** validar el template, no construir producto.

## Métricas

| Métrica | Valor |
| :--- | :--- |
| Tareas | 4 (`SETUP-01`, `CORE-01`, `CORE-02`, `CLI-01`) |
| PRs | 5 (1.25 por tarea) |
| Revisiones formales | **0** |
| Commits | 15 (5 merges) |
| Cambios de archivo | 77 con repeticiones, +3109/−161 |
| Tiempo | ~55 min del primer commit al último merge |
| Turnos de usuario | 27 en toda la sesión |
| Herramientas | 247 llamadas (188 bash, 35 write, 24 edit) |
| Errores bash | 2 (gate con stubs, commit sin staging) |
| Coste de sesión | $0.96 · 36.2M tokens · deepseek-v4.1-flash |

Caveat: coste y tokens son de toda la conversación; el tiempo es del piloto.

## Qué funcionó

- TDD real: RED → GREEN en cada slice.
- Slices pequeñas y demoables; el gate detectó lo que debía.
- Clon limpio reproducible: `go test`, `testdata-clean` → 0, `testdata` → 1.
- `tasks.yaml` como SSOT y `TASKS.md` generado.
- Kanvas encaja con la máquina de estados; candidato a reemplazo.

## Fricciones

| # | Fricción | Evidencia |
| :--- | :--- | :--- |
| 1 | T2 fuerza un PR por slice | 5 PRs / 4 tareas |
| 2 | El revisor independiente no se ejecutó | 0 reviews en 5 PRs |
| 3 | `t1` no incluye `tasks.yaml`/`TASKS.md` ni specs largas | bootstrap y plan fueron T2 |
| 4 | No hay modo bootstrap | el primer push siempre es T2 |
| 5 | El gate bloquea docs antes de Fase 0 | commit de la spec rechazado |
| 6 | `just start/finish/verify` no stagean | `gc` falló sin `git add` |
| 7 | `install-hooks` no convive con `core.hooksPath` | hook global ejecuta el gate |
| 8 | `src/`/`tests/` son placeholders del template | no se usaron en Go |
| 9 | `docs/01-06` y `meta/` no aplican a tiny | quedaron vacíos |
| 10 | El template no prueba su propio tooling | bugs de gate/política a mano |

## Decisiones

- **Lanes** `tiny`/`lite`/`full`; el proyecto solo crea los docs de su lane.
- **Layout**: registro `docs/layout.md` por proyecto, sin catálogo por lenguaje; Fase 0 investiga el stack, cita fuentes, el humano aprueba.
- **Perfil** `solo`/`team` en Fase 0; default `solo`.
- **Review** obligatorio en `lite`/`full`: agente fresco, dos ejes, reporte en `docs/reviews/<ID>.md`.
- **Merge**: PR en navegador + `gh pr merge --auto --squash --delete-branch`; el agente no mergea.
- **Visual**: Kanvas como capa de estado (A), con spike previo; Herdr solo hospeda.
- **Template**: tests propios, gate path-aware, `just commit`, quitar placeholders.

## Siguiente

1. Spike de Kanvas en una copia.
2. T2 del template con lanes, layout, perfil, policy/gate y tests.
3. Automatización y composición visual.

## Nota histórica (2026-12-04)

Este texto refleja el flujo vigente el 2026-12-01. Desde el P0, el merge tiene
un solo camino: el humano autoriza y el agente ejecuta `merge-pr` (o el humano
usa `CONFIRM=merge just merge`); `gh pr merge` ya no se usa a mano. El registro
del piloto se conserva tal cual.
