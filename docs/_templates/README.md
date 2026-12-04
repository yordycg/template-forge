# Plantillas por lane

Estos documentos no son del proyecto: son plantillas para lanes `lite` y `full`.
No los edites aquí. `just lane <lane>` copia los que falten y `docs/lane.md`
define el lane; `bin/lane-check.sh` verifica que los docs reales estén completos
y sin placeholders.

| Lane | Docs del lane | Plantillas que se copian de aquí |
| :--- | :--- | :--- |
| **tiny** | `specs.md`, `non-negotiables.md`, `README.md` | ninguno |
| **lite** | + `layout.md`, `glossary.md`, `05-decisions.md` | `05-decisions.md`; `layout.md` y `glossary.md` se escriben en `docs/` |
| **full** | + `01-discovery.md` … `06-testing.md`, `meta/00`, `meta/07` | `01-discovery.md` … `06-testing.md`, `meta/00`, `meta/07` |

`lite`/`full` no admiten placeholders ni `"yolo": true` en `kanvas.json`. Al
cerrar el diseño, retira a mano lo que no aplique: `just lane` nunca borra.
