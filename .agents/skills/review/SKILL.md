---
name: review
description: Revisa el diff con contexto limpio en dos ejes separados, spec y estándares, y escribe el reporte en docs/reviews/<ID>.md. Úsala antes de que el humano marque done una tarea en lite/full. No la uses para reescribir la implementación. Use when a task is ready for fresh-context review; do not use to rewrite the implementation.
scope: project
---

# Review

## Proceso

1. Pide el ID de la tarea si no lo tienes. El reporte va a
   `docs/reviews/<ID>.md`.
2. Fija el punto de comparación (`git merge-base origin/main HEAD` o el que
   indique el humano) y captura `git diff <base>...HEAD`.
3. Identifica la spec (`docs/specs.md`), los estándares (`.agents/codestyle.md`)
   y los non-negotiables (`docs/non-negotiables.md`).
4. Ejecuta dos revisiones separadas, cada una con contexto limpio:
   - **Spec**: requisitos que faltan o están parciales, scope creep,
     comportamiento incorrecto. Cita la línea de la spec.
   - **Estándares**: violaciones del codestyle y de los non-negotiables; smells
     solo si el repo no documenta lo contrario. Si toca auth, datos, entradas,
     dependencias o tools, aplica también `security-basics`; si toca un secreto,
     `secrets-hygiene`.
5. Escribe `docs/reviews/<ID>.md` con `## Spec` y `## Estándares`, sin fusionar
   ni reordenar. Cierra con el total por eje y el peor hallazgo de cada uno.

## Reglas

- No modifiques código ni la spec.
- No inventes criterios: si falta un estándar, dilo.
- Cada hallazgo con evidencia (`archivo:línea`).
- En `lite`/`full`, `just finish <ID> "<summary>"` exige este archivo.
