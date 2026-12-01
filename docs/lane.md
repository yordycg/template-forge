# Lane

> Decisión de tamaño. Se elige en el diseño y se revisa en cada gate.
> El proyecto solo crea los documentos de su lane.

lane: tiny

## Criterios

| Lane | Cuándo | Docs |
| :--- | :--- | :--- |
| **tiny** | 1 usuario, 1 flujo, <1 semana, sin auth/pagos | `specs.md`, `non-negotiables.md`, `README.md` |
| **lite** | 1–3 semanas, persistencia, 1–3 usuarios | + `glossary.md`, `05-decisions.md`, `layout.md` |
| **full** | usuarios reales, auth, dinero, datos sensibles, equipo, >1 mes | + `01-06`, `meta/00`, `meta/07` |

## Promoción

Promueve `tiny → lite → full` cuando ocurra cualquiera:

- primer usuario externo;
- auth, pagos o datos sensibles;
- deploy a producción;
- segundo contribuidor;
- más de 5 slices;
- más de un mes de trabajo.

## Regla

Al cerrar el diseño, borra los documentos que no sean de tu lane y los que
sigan vacíos. Las plantillas completas viven en `docs/_templates/`.
