# Reviews

Un archivo por tarea: `docs/reviews/<ID>.md`. En `base` es opcional; en
`lite`/`full` es obligatorio.

La plantilla canónica es [`docs/_templates/review.md`](../_templates/review.md).
Cópiala y rellénala: no inventes secciones ni las fusiones.

## Frontmatter verificable

Todo reporte `lite`/`full` empieza con estos campos:

```yaml
---
reviewed_sha: <sha completo de 40 hex>
reviewer_model: <proveedor/modelo del revisor>
writer_model: <proveedor/modelo del builder>
reviewer_task: <task_id del revisor>
verdict: approve | approve with nits | request changes
blocking: none
---
```

`bin/review-check.sh` no se limita a comprobar que el archivo exista: valida la
procedencia del review.

- `reviewed_sha` es un SHA completo, existe, es ancestro de HEAD y coincide con
  el **head revisable**: HEAD sin los commits que solo tocan `docs/reviews/`.
  Así el reporte puede commitearse después del código sin dejar de atar al
  mismo árbol.
- `reviewer_model` y `writer_model` no pueden ser iguales. GitHub puede bloquear
  la auto-aprobación, pero eso no impide que un builder escriba un reporte
  atribuido a otro modelo; el frontmatter sí lo detecta.
- `reviewer_task` no puede aparecer como valor de un trailer `Agent-Task` en
  `base..HEAD`. Si la tarea del revisor firma commits del PR, el review no es
  independiente.
- `verdict` debe ser uno de los tres valores permitidos. Con `approve` y
  `approve with nits`, `blocking` es `none` (los nits no bloquean); con
  `request changes`, `blocking` enumera los blockers/majors sin resolver.

## Re-review tras APPROVE

Un `APPROVE` no cubre código nuevo. Cualquier commit posterior a `reviewed_sha`
que no sea el propio reporte mueve el head revisable y `just review` falla con
`reviewed_sha != head`.

La regla es la misma para un fix pequeño: el revisor revisa **solo el diff del
fix**, actualiza `reviewed_sha` al nuevo head y el builder commitea el reporte
literal. No hay excepción por "es un minor" ni por "lo arregló el lead"; si el
lead escribe el fix, entra otro revisor con contexto limpio o se documenta la
excepción como `request changes` sin merge.

## Estructura

```markdown
---
reviewed_sha: <sha>
reviewer_model: <modelo>
writer_model: <modelo>
reviewer_task: <task_id>
verdict: approve
blocking: none
---

# Review <ID>

| Campo | Valor |
| :--- | :--- |
| Base | `<sha>` (`origin/main`) |
| Rama | `feat/<id-lower>-<slug>` (o `fix/...`) |
| Lane | `lite` |
| Fecha | `YYYY-MM-DD` |

## Spec
- ...

## Estándares
- ...

## Hallazgos

| Severidad | Archivo:línea | Corrección |
| :--- | :--- | :--- |
| blocker | `archivo:línea` | ... |

## Verificación

Verificado:
- `comando` → resultado.

No verificado:
- ...

## Veredicto

Reviewed by <modelo>, N rounds, <verdict>
```

La cabecera registra base, rama, lane y fecha. El reporte cierra con la
disclosure; `bin/review-check.sh` exige `## Spec`, `## Estándares`,
`Reviewed by <modelo>, N rounds, <verdict>` y el frontmatter de procedencia.

El revisor independiente (contexto limpio) escribe el reporte con dos ejes
separados, sin fusionarlos.

En lanes `lite` y `full`, el orden es: `just finish <ID> "<summary>"` mueve la
tarea a review; el revisor escribe este archivo; el builder lo commitea
**literal**, sin reescribir hallazgos, veredicto ni disclosure, y valida con
`just review <ID>`. En `merge_checks`,
`bin/review-check.sh --range origin/main...HEAD` exige el reporte del PR.
`just finish` no exige el archivo: hacerlo antes era imposible.
