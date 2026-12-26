# Lane

> Escalera compartida de documentación del track de ingeniería/ops (`planning/v1`):
> `base → lite → full`. `bin/lane-check.sh` verifica que los docs del lane existen,
> no están vacíos y no conservan placeholders. `just lane <lane>` copia lo que
> falte; `just promote <lane>` añade el checklist.

lane: base

## Criterios

| Lane | Cuándo | Docs reales (además de este archivo) |
| :--- | :--- | :--- |
| **base** | Default de todo repo (gobernanza global `workspace` + `agent-tools`) | `docs/tasks.md` (`planning/v1`), `README.md`, `AGENTS.md`, `.agents/policy.yml`; opcionales `docs/plans/`, `docs/decisions/`, `docs/archive/` |
| **lite** | Overlay forge: 1–3 semanas, persistencia, 1–3 usuarios | + `docs/specs.md`, `docs/non-negotiables.md`, `docs/layout.md`, `docs/glossary.md`, `docs/decisions/`, `docs/reviews/<ID>.md` |
| **full** | Overlay forge: usuarios reales, auth, dinero, datos sensibles, equipo, >1 mes | + `docs/01-discovery.md` … `docs/04-pseudocode.md`, `docs/06-testing.md`, `docs/handoff/`, `docs/meta/00-proposal-scope.md`, `docs/meta/07-delivery-handover.md`, CI/seguridad estricta |

## Docs de lite

`lite` exige, con contenido real y sin placeholders:

- `docs/specs.md`
- `docs/non-negotiables.md`
- `docs/layout.md`
- `docs/glossary.md`
- `docs/decisions/README.md` (más ADRs individuales `docs/decisions/NNNN-<slug>.md`)

`docs/reviews/<ID>.md` se exige por tarea en cambios de código.

## Docs de full

`full` añade a todo lo de `lite`:

- `docs/01-discovery.md` … `docs/04-pseudocode.md`
- `docs/06-testing.md`
- `docs/handoff/`
- `docs/meta/00-proposal-scope.md`
- `docs/meta/07-delivery-handover.md`

## Promoción

Promueve `base → lite → full` (nunca al revés sin `--force` humano) cuando
ocurra cualquiera:

- primer usuario externo;
- auth, pagos o datos sensibles;
- deploy a producción;
- segundo contribuidor;
- más de 5 slices;
- más de un mes de trabajo.

Al promover:

1. `just promote <lane>` copia los docs que falten, actualiza `lane:` e imprime
   el checklist.
2. Rellena cada doc con contenido real y elimina los placeholders.
3. `bash bin/lane-check.sh --lane <lane>` en verde; los commits del rango no
   pueden llevar un autor ni committer `@*.invalid`.
4. Actualiza `docs/non-negotiables.md`: cada regla con su test y su `Estado`.
5. Corre `just gate` y revisa `docs/tasks.md`.

Bajar de lane sin `--force` falla. `just lane` nunca borra documentos.

## Regla

Al cerrar el diseño, retira a mano los documentos que no sean de tu lane y los
que sigan vacíos. Las plantillas completas viven en `docs/_templates/`.
`kanvas.json`, `bin/kanvas` y `05-decisions.md` están retirados.
