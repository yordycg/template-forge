---
name: review
description: Revisa el diff con contexto limpio en dos ejes separados, spec y estándares, sin modificar código. Úsala antes de que el humano verifique una tarea. No la uses para reescribir la implementación.
---

# Review

## Proceso

1. Fija el punto de comparación (`git merge-base origin/main HEAD` o el que
   indique el humano) y captura `git diff <base>...HEAD`.
2. Identifica la spec (`docs/specs.md`), los estándares (`.agents/codestyle.md`)
   y los non-negotiables (`docs/non-negotiables.md`).
3. Ejecuta dos revisiones separadas, cada una con contexto limpio:
   - **Spec**: requisitos que faltan o están parciales, scope creep,
     comportamiento incorrecto. Cita la línea de la spec.
   - **Estándares**: violaciones del codestyle y de los non-negotiables; smells
     solo si el repo no documenta lo contrario.
4. Presenta los hallazgos bajo `## Spec` y `## Estándares`, sin fusionarlos ni
   reordenarlos.
5. Cierra con: total por eje y el peor hallazgo de cada eje.

## Reglas

- No modifiques código ni la spec.
- No inventes criterios: si falta un estándar, dilo.
- Cada hallazgo con evidencia (`archivo:línea`).
