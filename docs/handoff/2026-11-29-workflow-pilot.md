# Handoff — workflow y piloto

**Fecha:** 2026-11-29
**Continuar:** 2026-11-30
**Estado:** T2 #5 mergeado; template coherente y gate propio activo.

## Hecho

- Contrato de 10 decisiones en `docs/workflow-contract.md`; implementado en #5.
- El humano escribe el diseño; `architect` es griller/reviewer.
- `task/<ID>` → gate → `/review` fresco → `just verify` humano → merge.
- `tasks.yaml` es el único estado; `docs/roadmap.md` eliminado.
- `bin/self-gate.sh` y hooks instalados en el checkout principal.

## Siguiente

1. Elegir un proyecto tiny real: `linkcheck`, `feed-digest` o `repo-status`.
2. Escribir 10–15 líneas de diseño a mano: problema, flujo, contratos, datos,
   3 non-negotiables, una alternativa y `revisit if`.
3. `gh repo create <nombre> --template yordycg/template-videcoding --private --clone`
4. `cd <nombre> && just setup && just install-hooks`
5. `/grill` → `just approve` → Fase 0 → primera slice vertical.
6. Medir: tiempo en proceso, gate a la primera, cambios de spec, re-splits,
   hallazgos del review y README en clon limpio.

## Abierto

- ¿Qué proyecto?
- Tras el piloto: ¿archivar governance, mover skills base al template,
  renombrar `architect`?
