---
name: direction
description: Compara el estado actual del repo con los criterios de aceptación de docs/specs.md y devuelve un scorecard y un to-do. Úsala cuando el trabajo crezca y no esté claro si sigue la dirección. No modifiques código. Use when the project needs a direction or a lane decision; do not use to implement features.
scope: project
---

# Direction

## Proceso

1. Lee `docs/specs.md` (criterios de aceptación), la tarea activa en Linear y el diff actual
   (`git diff <base>...HEAD` o `git status`).
2. Para cada criterio: `cumplido`, `parcial`, `falta` o `fuera de alcance`.
3. Detecta scope creep: comportamiento implementado que la spec no pide.
4. Devuelve:
   - **Scorecard**: tabla criterio → estado → evidencia (`archivo:línea`).
   - **To-do**: las 3–5 acciones que más acercan al criterio.
   - **Riesgos**: solo si los hay.

## Reglas

- No edites archivos.
- Cada afirmación con evidencia del repo.
- Si falta un criterio en la spec, dilo; no lo inventes.
