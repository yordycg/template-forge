# Lane

> Decisión de tamaño. Se elige en el diseño y se revisa en cada gate.
> `bin/lane-check.sh` verifica que los docs del lane existen, no están vacíos y
> no conservan placeholders. `just lane <lane>` copia lo que falte;
> `just promote <lane>` añade el checklist.

lane: tiny

## Criterios

| Lane | Cuándo | Docs reales (además de este archivo) |
| :--- | :--- | :--- |
| **tiny** | 1 usuario, 1 flujo, <1 semana, sin auth/pagos | `specs.md`, `non-negotiables.md`, `README.md` |
| **lite** | 1–3 semanas, persistencia, 1–3 usuarios | + `layout.md`, `glossary.md`, `05-decisions.md` |
| **full** | usuarios reales, auth, dinero, datos sensibles, equipo, >1 mes | + `01-06`, `meta/00`, `meta/07` |

## Docs de lite

`lite` exige, con contenido real y sin placeholders:

- `docs/specs.md`
- `docs/non-negotiables.md`
- `docs/layout.md`
- `docs/glossary.md`
- `docs/05-decisions.md`

`05-decisions.md` se copia de `docs/_templates/`; `layout.md` y `glossary.md`
viven en `docs/` porque se escriben durante el grilling. `just lane lite` copia
los que tengan plantilla y avisa de los que falten.

## Docs de full

`full` añade a todo lo de `lite`:

- `docs/01-discovery.md` … `docs/06-testing.md`
- `docs/meta/00-proposal-scope.md`
- `docs/meta/07-delivery-handover.md`

## Promoción

Promueve `tiny → lite → full` (nunca al revés sin `--force` humano) cuando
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
5. Corre `just gate` y revisa el board.

Bajar de lane sin `--force` falla. `just lane` nunca borra documentos.

## YOLO

`"yolo": true` en `kanvas.json` solo se permite en `tiny`. En `lite`/`full`,
`bin/lane-check.sh` falla: el tablero no puede marcar done sin gate, review y
proof. Quitar el flag es parte de la promoción.

## Regla

Al cerrar el diseño, retira a mano los documentos que no sean de tu lane y los
que sigan vacíos. Las plantillas completas viven en `docs/_templates/`.
