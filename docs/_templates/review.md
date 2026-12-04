# Review <ID>

| Campo | Valor |
| :--- | :--- |
| Base | `<sha>` (`origin/main`) |
| Rama | `task/<ID>` |
| Lane | `tiny` \| `lite` \| `full` |
| Builder | `<modelo>` |
| Reviewer | `<modelo>` (contexto limpio) |
| Fecha | `YYYY-MM-DD` |

## Spec

- Requisito cumplido o ausente, citando `docs/specs.md`.
- Scope creep o comportamiento incorrecto.

## Estándares

- TDD: commit `test:` (RED) anterior al `feat:`/`fix:` (GREEN).
- Gates, `.agents/codestyle.md` y `docs/non-negotiables.md`.
- Seguridad y datos, si el diff cruza esa frontera.

## Hallazgos

| Severidad | Archivo:línea | Corrección |
| :--- | :--- | :--- |
| blocker | `archivo:línea` | Acción concreta. |
| major | `archivo:línea` | Acción concreta. |
| minor | `archivo:línea` | Acción concreta. |

Si no hay hallazgos, escribe `Sin hallazgos` y enumera la evidencia revisada.

## Verificación

Verificado:

- `comando` → resultado.

No verificado:

- Qué quedó fuera y por qué.

## Veredicto

`approve` \| `approve with nits` \| `request changes`

Reviewed by <modelo>, N rounds, <veredicto>
