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

- [ ] `just ship` recibió el body literal: no se ejecutaron backticks ni `$()`.
- [ ] En `lite`/`full`, existe `docs/reviews/<ID>.md` con `## Spec` y `## Estándares`.
- [ ] El reporte sigue [`docs/_templates/review.md`](docs/_templates/review.md) y
      trae el frontmatter de procedencia (`reviewed_sha`, `reviewer_model`,
      `writer_model`, `reviewer_task`, `verdict`, `blocking`).
- [ ] `reviewed_sha` coincide con el head revisable, `reviewer_model` es distinto
      de `writer_model` y `reviewer_task` no firma commits del rango.
- [ ] Última línea: `Reviewed by <modelo>, N rounds, <veredicto>`.

En `tiny` el reporte es opcional; la disclosure sigue siendo obligatoria. Un fix
de código tras el `APPROVE` exige re-review del diff y `reviewed_sha` al nuevo
head.

## Rollback

Cómo revertir: `git revert <sha>` o el paso manual concreto.

## Notes

Lo que el revisor debe saber: decisiones, límites y follow-ups.

Class: T2
