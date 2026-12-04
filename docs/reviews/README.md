# Reviews

Un archivo por tarea: `<ID>.md`. En `tiny` es opcional.

El revisor independiente (contexto limpio) escribe dos secciones separadas y
cierra con la disclosure:

```markdown
## Spec
- ...

## Estándares
- ...

Reviewed by <modelo>, N rounds, <verdict>
```

No las fusiona ni las reordena.

En lanes `lite` y `full`, el orden es: `just finish <ID> "<summary>"` mueve la
tarea a review; el revisor escribe este archivo; el builder lo commitea
**literal** (sin reescribir hallazgos) y valida con `just review <ID>`. En
`merge_checks`, `bin/review-check.sh --range origin/main...HEAD` exige el
reporte del PR. `just finish` no exige el archivo: hacerlo antes era imposible.
