# RULES.md — Protocolo de tareas (Kanvas)

La **única fuente de verdad** es `kanvas.json`. El board (`just board`) es la
vista; `just status` es la vista de terminal. No hay `tasks.yaml` ni `TASKS.md`.

---

## 1. Comandos

```bash
# Agente
just status                 # overview del board
just ready                  # tareas listas
just start <ID>             # todo -> doing
just finish <ID> "<texto>"  # doing -> review, con resumen
just note <ID> "<texto>"    # nota en la tarea
just propose <grupo> <título> "<texto>"  # propuesta (crea el grupo con `just group`)
just task <cmd>             # passthrough a kanvas.py

# Humano (en el board)
just board                  # kanvas serve
# aprobar propuestas, revisar y marcar done

# Calidad
just lint / just test / just gate
just self-gate              # solo en el repo plantilla
just selftest               # autotest de red-gate y review-check
just red "<msg>"            # commit RED: solo tests, la suite debe fallar
just commit "<msg>"         # git add -A + commit
just ship "<msg>" ["<body>"]  # commit + push + PR
CONFIRM=merge just merge    # autorización humana: gate + merge-pr
just done                   # main + pull + borrar rama
just review <ID>            # valida docs/reviews/<ID>.md (lite/full)
```

Aprobar y marcar `done` **no** se hacen por CLI: son acciones del humano en el
board.

---

## 2. Estados

| Estado | Quién lo mueve | Significado |
|---|---|---|
| `proposed` | Agente (`just propose`) | Esperando aprobación humana |
| `todo` | Humano (board) | Aprobada y lista |
| `doing` | Agente (`just start`) o humano | En curso (WIP=1) |
| `review` | Agente (`just finish -m`) | Implementada, esperando review |
| `done` | **Solo humano** (board) | Aceptada; desbloquea dependientes |

`blocked` se calcula solo.

---

## 3. Reglas

1. **WIP = 1**: una sola tarea `doing`.
2. **No self-verify**: el worker no marca `done`; lo hace el humano en el board.
   El agente no edita `kanvas.json` a `done`.
3. **Review fresco** en `lite`/`full`: el revisor escribe
   `docs/reviews/<ID>.md` con `## Spec`, `## Estándares` y la línea
   `Reviewed by <modelo>, N rounds, <verdict>`; el builder lo commitea literal y
   valida con `just review <ID>`. `just finish` solo mueve a review; el orden es
   finish → review → commit del reporte → `just review` → ship. Builder ≠
   reviewer, 3 rondas (5 por riesgo) y `merge_checks` exige el review del rango.
4. **Merge autorizado**: el worker nunca mergea. El humano autoriza y el agente
   ejecuta `merge-pr` (`CONFIRM=merge just merge`); sin autorización, para. Sin
   `merge-pr`, el target falla y no cae a `gh`.
5. **Presupuesto de contexto**: una tarea = una sesión; si no cabe, se parte.
6. **No editar `kanvas.json` a mano**: usa `just task` o `kanvas.py`.
7. **Gates antes de commit**: `just gate`; en el repo plantilla, `just self-gate`.
8. **Lane y layout**: `docs/lane.md` y `docs/layout.md`; borra docs/placeholders
   que no apliquen.
9. **Perfil**: solo (`integrate: direct`) por defecto; team (`pr`) al colaborar.
   En solo, T1 (docs/estado) directo; el código es T2 y va por PR.
