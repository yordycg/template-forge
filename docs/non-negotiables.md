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
- Se corre en `just test`, no en un script aparte.
- Si una regla deja de aplicar, se borra con su test; no se comenta.
