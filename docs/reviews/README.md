# Reviews

Un archivo por tarea: `docs/reviews/<ID>.md`. En `tiny` es opcional; en
`lite`/`full` es obligatorio.

La plantilla canónica es [`docs/_templates/review.md`](../_templates/review.md).
Cópiala y rellénala: no inventes secciones ni las fusiones.

```markdown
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

La cabecera registra base, rama, lane, builder, reviewer y fecha. El reporte
cierra con la disclosure; `bin/review-check.sh` exige `## Spec`, `## Estándares`
y `Reviewed by <modelo>, N rounds, <verdict>`.

El revisor independiente (contexto limpio) escribe el reporte con dos ejes
separados. El builder lo commitea **literal**, sin reescribir hallazgos,
veredicto ni disclosure, y valida con `just review <ID>`.

En lanes `lite` y `full`, el orden es: `just finish <ID> "<summary>"` mueve la
tarea a review; el revisor escribe este archivo; el builder lo commitea
**literal** y valida con `just review <ID>`. En `merge_checks`,
`bin/review-check.sh --range origin/main...HEAD` exige el reporte del PR.
`just finish` no exige el archivo: hacerlo antes era imposible.
