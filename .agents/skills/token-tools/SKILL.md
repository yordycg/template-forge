---
name: token-tools
description: Use when a command's output or a file search would flood the context (git status/log, ls/tree, test or lint runs, big logs, repeated greps) to cut tokens with rtk and fff before falling back to the raw tool. Do not use for reading source files (rtk read destroys information) or to register rtk as an MCP server.
scope: base
---
<!-- base-sync: 2026-12-28 (global base: modules/agents/files/skills/token-tools/SKILL.md) -->

# Token tools

Dos herramientas distintas, dos mecanismos distintos. Las cifras son
orientativas: salen de uso real y varían por repositorio. Mide en tu caso antes
de confiar en una compresión.

| Herramienta | Qué es | Qué ahorra | Coste base |
| :--- | :--- | :--- | :--- |
| `rtk` | CLI proxy | Comprime salida de comandos (50–67 % en listados y estado; 32 % en `git log -N`) | 0 |
| `fff` (`fff-mcp`) | MCP server | Índice residente: menos round-trips de búsqueda | ~930 tokens/sesión |

**`rtk` no es un MCP.** No lo registres en `mcp.servers`; se usa como comando.

## rtk: qué usar y qué no

La tabla sale, en su mayoría, de uso real: media por invocación y ahorro
ponderado. Solo se recomienda lo que supera el 30 % en ambas columnas.

| Necesidad | Comando | Media / ponderado | Nota |
| :--- | :--- | --: | :--- |
| Listar un directorio | `rtk ls`, `rtk tree` | 62 % / 67 % | `tree` comparte ruta, sin medir aparte |
| Estado con salida larga | `rtk git status` **sin flags** | 67 % / 67 % | `--short` deja el 2 %: usa `git status --short` crudo |
| Historial | `rtk git log -N` **sin `--oneline`** | 32 % / 32 % | `--oneline` deja el 1 %: usa `git log --oneline` crudo |
| Commit | `rtk git commit` | 54 % / 93 % | solo si vas a leer la salida |
| Tests y lint | `rtk test <cmd>` | señal | conserva fallos y exit code |
| Ruido de un comando | `rtk err <cmd>` | señal | solo errores/avisos |
| JSON y entorno | `rtk json`, `rtk env` | sin medir | compacta, úsalo con criterio |
| Búsqueda | **no** | — | `rtk rg` 26 % y `rtk grep` 22 %: usa `rg`, `fd` o `fff` |
| Archivos | **no** | — | `rtk find` 12 %: usa `fd` |
| Leer código | **nunca `rtk read`** | 19 % | `-l aggressive` destruye el contenido |
| `git show` / `git diff` | **no** | 6–7 % | usa git crudo |

Reglas:

1. **Conserva el exit code.** `rtk test` y `rtk err` lo mantienen; si dudas, corre
   el comando crudo.
2. **Si `rtk` oculta algo que necesitas, repite crudo.** La compresión no es
   reversible.
3. **`-l aggressive` solo para logs**, nunca para fuente.
4. **Mide antes de confiar.** Si un subcomando no baja ≥30 % en tu caso, usa el
   original. No uses `rtk` con flags que ya recortan la salida.

## fff: cuándo buscar con el índice

- Tools: `find_files`, `grep`, `multi_grep` (resultados tipados con línea, estado
  git y definiciones).
- Paga desde la **segunda** búsqueda en la misma sesión: el índice tarda ~1,6 s
  en arrancar y luego responde en <1 ms.
- Úsalo para explorar un repo por nombre o patrón, y para multi-patrón.
- Para un grep puntual en terminal, `rg` sigue siendo correcto.
- Si `fff` falla o el índice no está listo, cae a `rg`/`fd` sin bloquear la tarea.
- No lo apuntes a directorios gigantes (`~`, caches); indexa el repo. fff
  **rechaza `$HOME` y la raíz** como `cwd`: si el MCP no arranca ahí, es su
  diseño, no un fallo que debas depurar.

## Qué no hacer

- No instalar `rtk` como MCP ni envolver sus comandos en un servidor.
- No usar `rtk read` para leer archivos: pierdes el contenido.
- No añadir `fff` al `opencode.json` de un proyecto si ya está en el global; el
  global es suficiente y evita duplicar tools.
