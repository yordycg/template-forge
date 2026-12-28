# Non-negotiables

> 3–5 reglas que no se negocian. Cada una tiene un test que falla si se rompe.
> Si no puedes escribir ese test, la regla no es verificable: reformúlala.
> Se enlazan desde `docs/specs.md §7`.

| # | Regla | Test que la protege | Estado |
|---|-------|---------------------|--------|
| 1 | <!-- ej. SQL siempre parametrizado --> | `tests/<archivo>` | pending |
| 2 | <!-- ej. passwords con bcrypt --> | `tests/<archivo>` | pending |
| 3 | <!-- ej. JWT con expiración y sin tokens en logs --> | `tests/<archivo>` | pending |

## Cómo se verifica

- El test debe fallar si la regla se rompe; si pasa siempre, no protege nada.
- Se corre en `just test` (o en una *fitness function* invocada por `just check-arch`).
- Si una regla deja de aplicar, se borra con su test; no se comenta.

## Ejemplos por arquetipo (no copiar a ciegas; elegir 3–5 reales)

| Arquetipo | Invariante de ejemplo | Fitness function (test/check) |
|-----------|-----------------------|-------------------------------|
| Web / API | Autorización deny-by-default por recurso y CSRF cross-origin/cross-port bloqueado | Test de integración HTTP que falla con `401`/`403` ausente o `Origin` ajeno |
| CLI / Daemon | Subprocesos con `--`, sin fuga de secretos en `env`, y parser idempotente | Test unitario con args tipo `--flag` + aserción sobre `env` pasado y round-trip |
| Desktop / Mobile | Estado persistido migrable sin pérdida y núcleo libre de imports de UI/SDK | Test de migración con fixture de versión previa + check de imports en CI |
| Robótica / Embebido | Límites físicos/watchdog respetados y protocolo host↔firmware desde un único esquema | Test de simulación con comandos fuera de rango + check de contrato generado |
| Infra / Config | Cero secretos en repo/store, evaluación reproducible y sintaxis válida | `gitleaks`, evaluación/dry-run declarativo y linter de config en CI |
