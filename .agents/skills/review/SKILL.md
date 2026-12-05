---
name: review
description: Revisa el diff con contexto limpio en dos ejes separados, spec y estándares, con presupuesto de 3 rondas (5 por riesgo) y escribe el reporte en docs/reviews/<ID>.md. Úsala antes de que el humano marque done una tarea en lite/full. No la uses para reescribir la implementación ni para revisar tu propio diff. Use when a task is ready for fresh-context review; do not use to rewrite the implementation.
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
5. Verifica el **proof**: que exista la reproducción del fallo, el arreglo y la
   misma reproducción en verde, además de la app y los gates. Sin evidencia, es
   un blocker.
6. Copia [`docs/_templates/review.md`](../../../docs/_templates/review.md) a
   `docs/reviews/<ID>.md` y rellénala. Conserva el frontmatter de procedencia
   (`reviewed_sha`, `reviewer_model`, `writer_model`, `reviewer_task`,
   `verdict`, `blocking`), la cabecera (base, rama, lane, fecha), `## Spec`,
   `## Estándares`, la tabla `severidad | archivo:línea | corrección`,
   `## Verificación` (qué sí y qué no) y `## Veredicto`. Cierra con el total por
   eje, el peor hallazgo de cada uno y la línea de disclosure.

## Procedencia

- `reviewed_sha` es el SHA completo del último commit que toca código
  (`git rev-parse HEAD` justo antes de escribir el reporte). El commit que añade
  el reporte no cuenta: `review-check` lo descarta al calcular el head
  revisable.
- `reviewer_model` es el modelo real que revisa y `writer_model` el que escribió
  el diff; no pueden coincidir.
- `reviewer_task` es tu `task_id`. No puede aparecer como valor de un trailer
  `Agent-Task` en `base..HEAD`: si firma commits, el review no es independiente.
- `verdict` es `approve`, `approve with nits` o `request changes`. Con los dos
  primeros, `blocking: none`; con `request changes`, enumera los blockers y
  majors sin resolver.

## Presupuesto

- **3 rondas** por tarea; **5** solo si toca seguridad, datos, autenticación o un
  non-negotiable. Los nits no abren otra ronda.
- **Builder ≠ reviewer**: no revises el diff que escribiste; si te toca, pide un
  revisor fresco.
- **Sin revisores anidados**: no delegues la revisión.
- Cada ronda termina con veredicto: `approve`, `approve with nits` o
  `request changes`. Agotado el presupuesto sin veredicto, para y escala al
  humano.
- **Dismissals por escrito**: descartar un hallazgo exige justificarlo; sin
  justificación, sigue abierto.
- **Re-review tras APPROVE**: si después del veredicto aparece un commit de
  código, el APPROVE no cubre ese diff. Revisa solo el fix, actualiza
  `reviewed_sha` al nuevo head y el builder commitea el reporte; `just review`
  falla hasta que coincidan.

## Disclosure en el PR

La última línea del reporte y del PR:

```text
Reviewed by <modelo>, N rounds, <verdict>
```

Si no hubo review independiente: `Reviewed by none, 0 rounds, verdict: open`
(el merge de `lite`/`full` lo rechaza).

## Reglas

- No modifiques código, la spec ni el estado.
- No inventes criterios: si falta un estándar, dilo.
- Cada hallazgo con evidencia (`archivo:línea`).
- En `lite`/`full`, escribe el reporte después de `just finish`; el builder lo
  commitea **literal** (sin editar hallazgos, veredicto ni disclosure) y
  `just review <ID>` lo valida (secciones + disclosure + procedencia).
- No mergeas ni ejecutas `merge-pr`: el merge lo autoriza el humano.
