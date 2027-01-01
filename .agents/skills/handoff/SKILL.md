---
name: handoff
description: Escribe una nota de ≤30 líneas para continuar el trabajo en una sesión nueva sin arrastrar el contexto. Úsala al cerrar una tarea o cuando el contexto se sature. No implementes nada. Use when a session hands work to another agent; do not use it as a task tracker.
scope: project
---

# Handoff

## Proceso

1. Escribe en `docs/handoff/YYYY-MM-DD-<slug>.md`:
   - **Estado**: qué está hecho, qué no, en qué rama.
   - **Decisiones**: 2–5 bullets con el porqué.
   - **Siguiente paso**: la primera acción concreta.
   - **Preguntas abiertas**: lo que el humano debe decidir.
2. Máximo 30 líneas. Sin código, sin logs.
3. No repitas la spec; enlázala (`docs/specs.md#...`).

## Reglas

- No edites código ni mutes tareas externas.
- Si no sabes el estado, léelo del repo antes de escribir.
