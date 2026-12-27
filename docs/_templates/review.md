---
reviewed_sha: <sha completo de 40 hex>
reviewer_model: <proveedor/modelo del revisor>
writer_model: <proveedor/modelo del builder>
reviewer_task: <task_id del revisor>
verdict: approve | approve with nits | request changes
blocking: none
---

# Review <ID>

| Campo | Valor |
| :--- | :--- |
| Base | `<sha>` (`origin/main`) |
| Rama | `feat/<id-lower>-<slug>` (o `fix/...`) |
| Lane | `base` \| `lite` \| `full` |
| Fecha | `YYYY-MM-DD` |

> `reviewed_sha` es el último commit que toca código, no el commit que añade
> este reporte: `bin/review-check.sh` lo compara con el head revisable (HEAD
> sin los commits que solo tocan `docs/reviews/`). Cualquier fix posterior mueve
> el head y exige re-review. `reviewer_model` no puede ser igual a
> `writer_model`; `reviewer_task` no puede aparecer en un trailer `Agent-Task`
> del rango. `blocking` es `none` o la lista de hallazgos blocker/major sin
> resolver.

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
