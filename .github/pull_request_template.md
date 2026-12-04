Task: <ID>
Lane: <tiny|lite|full>

## What

Describe el cambio en una o dos frases.

## Why

Qué problema resuelve y por qué hace falta ahora.

## Proof

### RED

- Commit: `<sha-del-test-que-falla>`
- Comando: `just test` (o el comando puntual que reproduce el fallo)
- Fallo: salida o error que se veía antes del arreglo.

### GREEN

- Comando: `just test`
- Resultado: pasa.
- App/flujo real: qué corriste y qué viste, no solo los tests.

Sin proof, el review devuelve `request changes`.

## Review

- [ ] En `lite`/`full`, existe `docs/reviews/<ID>.md` con `## Spec` y `## Estándares`.
- [ ] El reporte sigue [`docs/_templates/review.md`](docs/_templates/review.md).
- [ ] Última línea: `Reviewed by <modelo>, N rounds, <veredicto>`.

En `tiny` el reporte es opcional; la disclosure sigue siendo obligatoria.

## Rollback

Cómo revertir: `git revert <sha>` o el paso manual concreto.

## Notes

Lo que el revisor debe saber: decisiones, límites y follow-ups.

Class: T2
