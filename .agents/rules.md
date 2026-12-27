# RULES.md — Protocolo de tareas (`planning/v1`)

La **única fuente de verdad** de tareas abiertas es `docs/tasks.md` (`planning/v1`).
No hay `kanvas.json`, `bin/kanvas`, `tasks.yaml` ni `TASKS.md`.

---

## 1. Comandos

```bash
# Estado y validación planning/v1
just status                 # muestra docs/tasks.md
just check-tasks            # gov check (o verifica que no haya items [x])
just finish <ID> "<texto>"  # recordatorio de review (lite/full) + closeout --finish

# Calidad
just lint / just test / just gate
just self-gate              # solo en el repo plantilla
just selftest               # autotest de red-gate, review-check y lane-check
just red "<msg>"            # commit RED: solo tests, la suite debe fallar
just commit "<msg>"         # git add -A + commit
just ship "<msg>" ["<body>"]  # commit + push + PR; TITLE="..." fija el título
merge-pr --wait             # auto-merge Green/Yellow-backend tras CI verde
CONFIRM=merge just merge    # autorización humana (Yellow-UI/sin tests y Red)
just done                   # main + pull + borrar rama
just review <ID>            # valida docs/reviews/<ID>.md (lite/full)
```

---

## 2. Ciclo de vida (`planning/v1`)

- Cada tarea abierta es una línea `- [ ] [<PREFIX>-k3f9] #P0..P3 <imperative action> [meta:value ...]` en `docs/tasks.md`.
- Prohibido dejar items `[x]` o secciones de historial en `docs/tasks.md`.
- Al cerrar una tarea: elimina su línea en el mismo commit con `closeout --finish --task <ID>` y añade `Closes: <ID>` en el mensaje del commit.
- El trabajo multifase o multirrepo usa `docs/plans/<slug>.md` (ExecPlan-lite, conserva `[x]` en `Progress`).

---

## 3. Reglas

1. **WIP = 1**: una sola tarea en ejecución por worker.
2. **No self-verify**: el worker no se auto-aprueba; deja evidencia y pasa a review.
3. **Review fresco** en `lite`/`full`: el revisor escribe `docs/reviews/<ID>.md` con `## Spec`, `## Estándares`, el frontmatter de procedencia y la línea `Reviewed by <modelo>, N rounds, <verdict>`; el builder lo commitea literal y valida con `just review <ID>`.
4. **Merge escalonado**: sigue `.agents/policy.yml` (`merge: auto`). Green (`T1`) y Yellow-backend con tests (tras review + CI verde) usan `merge-pr --wait`. Yellow-UI/sin tests paran en `In Review`. Red (`merge_protected`) exige plan explícito y `CONFIRM_PROTECTED=1 CONFIRM=merge just merge`. Sin `merge-pr`, el target falla y no cae a `gh`.
5. **Presupuesto de contexto**: una tarea = una sesión; si no cabe, se parte.
6. **Gates antes de commit**: `just gate`; en el repo plantilla, `just self-gate`.
7. **Escalera `base → lite → full`**: `docs/lane.md` y `docs/layout.md`; borra docs/placeholders que no apliquen.
8. **Decisiones duraderas**: ADRs en `docs/decisions/NNNN-<slug>.md` (no `05-decisions.md`).
9. **Perfil**: solo (`integrate: direct`) por defecto; team (`pr`) al colaborar. En solo, T1 (docs/estado) directo; el código es T2 y va por PR.
