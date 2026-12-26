---
name: grill
description: Interroga al humano sobre su diseño en rondas hasta que no quede nada asumido, y actualiza glosario y ADRs. Úsala antes de aprobar una spec o descomponer tareas. No escribas código. Use when a design needs adversarial questions before coding; do not use to write code.
scope: project
---

# Grill

El humano ya escribió un diseño (10–15 líneas). Tu trabajo es interrogarlo, no
reemplazarlo.

## Proceso

1. Lee el diseño, `docs/specs.md`, `docs/glossary.md` y los ADRs en `docs/decisions/`.
2. Construye el árbol de decisiones: cada decisión abre las que dependen de ella.
3. Pregunta por rondas. En cada ronda, solo las decisiones cuyo prerrequisito ya
   está resuelto. Numera cada pregunta y da tu respuesta recomendada.
4. Los hechos los buscas tú (repo, tests, docs); las decisiones las toma el humano.
5. Actualiza `docs/glossary.md` y registra un ADR en `docs/decisions/` en cuanto se resuelva
   un término o una decisión difícil de revertir.
6. Para cuando el frente esté vacío. Resume: decisiones tomadas, supuestos,
   preguntas abiertas.

## Formato de ronda

```text
❓ Q1 — <título>: <pregunta>
➡️ <respuesta recomendada>

❓ Q2 — ...
➡️ ...
```

## Reglas

- No escribas código ni specs por tu cuenta.
- No preguntes lo que puedas comprobar.
- Una ronda no avanza hasta que el humano responda.
