# AGENTS.md — Videcoding Workflow (Architect + Workers)

Este proyecto se ejecuta con el flujo de **videcoding**: un **architect** define las especificaciones y descompone el trabajo en tareas atómicas; los **workers** las ejecutan una a una con **TDD estricto**. Este archivo es la fuente de verdad universal para **cualquier agente** (OpenCode, Pi, Antigravity): las reglas son agnósticas a la herramienta.

---

## 1. Fuentes de verdad (leer en este orden)

| # | Archivo | Contenido |
|---|---------|-----------|
| 1 | `docs/specs.md` | Spec técnica: comportamiento esperado, entradas/salidas, casos borde. |
| 2 | `README.md` | Visión del proyecto terminado (producto final). |
| 3 | `.agents/codestyle.md` | Reglas de estilo obligatorias para todo el código. |
| 4 | `docs/roadmap.md` | Plan en tareas atómicas con fases y dependencias. |
| 5 | `tasks.yaml` | Tracking de ejecución y grafo de dependencias (**SSOT único**). |
| 6 | `TASKS.md` | Vista humana y diagrama Mermaid generados automáticamente. |

**Regla:** no asumas nada que no esté en `docs/specs.md`. Si una tarea necesita una decisión, pregúntala o documéntala (ADR liviano en `docs/specs.md §7` o en `docs/05-decisions.md`) antes de codear.

---

## 2. Roles

### Architect (decide y especifica)
- Genera/refina `docs/specs.md`, `README.md`, `.agents/codestyle.md` y `docs/roadmap.md`.
- Descompone el proyecto en tareas atómicas (una tarea = un commit con test).
- Propone las tareas en `tasks.yaml` (`just task propose ...`).
- Ejecuta la **Fase 0/1**: skeleton, tooling (test runner, linter), estructura y el ejemplo de estilo heredado.
  Hasta que sustituya los stubs de `lint`/`test` en el `Justfile`, `just ready`
  y `just gate` **fallan a propósito** (`bin/check-stubs.sh`): un gate verde sin
  haber ejecutado nada es peor que un gate rojo.
- Revisa el trabajo de los workers cuando el humano lo pida.
- **No** implementa el grueso de las tareas: eso es trabajo del worker.

### Worker (ejecuta)
- Ejecuta **UNA tarea a la vez** (WIP=1).
- Lee **solo la sección relevante** de `docs/specs.md` para su tarea (curse of instructions: más contexto = peor adherencia).
- Aplica **TDD estricto** y corre los **gates** antes de cada commit.
- Actualiza el estado de la tarea con `just start <ID>` y `just finish <ID>`.
- **Edición de archivos:** al usar `edit`, copia el bloque **exacto** del archivo
  (indentación incluida). Si el bloque no es único o no estás seguro de sus
  espacios, usa `write` con el contenido completo en lugar de adivinar. Un `edit`
  fallido cuesta un turno entero de contexto: verifica antes de reintentar.

---

## 3. TDD estricto (obligatorio, sin excepciones)

> Nada de código sin un test que falle primero. "Escribe tests que FALLEN, no implementes aún."

1. **RED** — escribe el test que falla (la feature no existe).
2. **GREEN** — implementa el mínimo para que pase.
3. **REFACTOR** — limpia manteniendo el verde.

Evidencia: el test falla **antes** de implementar y pasa **después**. `just test` en verde al terminar.

---

## 4. Gates (antes de CADA commit)

1. `just lint` → sin errores.
2. `just test` → sin errores.
3. Formatear el código antes de commitear.
4. `just gate` (o el hook pre-commit) verifica lint + test + integridad del grafo en `tasks.yaml`.

---

## 5. Herramientas de tokens

Dos reglas para no inundar el contexto; detalle en la skill `token-tools` de
`agent-governance`.

- **`rtk` para salida verbosa**: `rtk git status`, `rtk git log`, `rtk ls`,
  `rtk test <cmd>`. Conserva el exit code; si oculta algo que necesitas, repite
  el comando crudo. **Nunca `rtk read`** para leer código.
- **`fff` para búsquedas repetidas**: si el cliente lo expone (`find_files`,
  `grep`, `multi_grep`), úsalo tras la primera búsqueda en la sesión; para un
  disparo puntual, `rg`/`fd` es más barato.
- Si un subcomando no baja ≥30 % el output en tu caso, no lo forces: mide y usa
  el original.

## 6. No self-verify

El agente que escribe **no** se marca done:
- Termina y deja la tarea en **Review** (cian) → `just finish <ID>`.
- El **humano** revisa y pone el **verde** (done) con `just verify <ID>`. Solo el humano.

---

## 7. Single Source of Truth (tasks.yaml)

`tasks.yaml` es la **única fuente de verdad** del estado de las tareas y sus dependencias (DAG). `TASKS.md` es una **vista derivada** (build artifact) generada automáticamente:

| Estado | Comando CLI | Quién lo ejecuta |
|--------|-------------|------------------|
| Propuesta (🟣) | `just task propose ...` | Agente architect o humano |
| Aprobada / To Do (🔴) | `just approve <ID>` | Humano (auto a ⬜ si tiene dependencias pendientes) |
| En curso (🟠) | `just start <ID>` | Worker (valida WIP=1 y dependencias en verde) |
| En revisión (🔵) | `just finish <ID>` | Worker (notifica fin de implementación) |
| Hecha (🟢) | `just verify <ID>` | **Humano** (desbloquea en cascada las dependientes) |

- **Regeneración de vistas**: Cada transición vía CLI regenera automáticamente `TASKS.md` con tablas y el diagrama Mermaid. También se puede forzar con `just render`.
- `just gate` valida que el grafo no tenga ciclos y que ninguna tarea activa viole sus dependencias.

---

## 8. Sesión típica del worker

1. `just status` → revisa métricas y estado del tablero.
2. `just ready` → elige la tarea desbloqueada lista para tomar (falla si `lint`/`test` siguen siendo stubs de la Fase 0).
3. `just start <ID>` → inicia la tarea (marca `doing`).
4. **TDD**: test rojo → implementación mínima → refactor. `just test` en verde.
5. Gates: `just lint` y `just test`. Formatear.
6. `just finish <ID>` → marca `review` y regenera vistas.
7. Commit convencional (código + `tasks.yaml` + `TASKS.md` juntos).
8. Reporta al humano: qué hizo, qué quedó pendiente, qué decide él.

---

## 9. Commits

- [Conventional Commits](https://www.conventionalcommits.org/) en inglés (`feat:`, `fix:`, `test:`, `docs:`, `chore:`).
- **Un checkpoint significativo = un commit.** El historial de git es el plan.
- No abusar de comentarios ni tokens: código autodocumentado (ver `.agents/codestyle.md`).

---

## 10. Modelos y proveedores

Un solo modelo por defecto: **`opencode-go/deepseek-v4.1-flash`**. Los roles son
conceptuales; el modelo vive en el frontmatter de cada agente y el proveedor,
las credenciales y el thinking se configuran en el nodo (`dotfiles`:
`.chezmoidata/pi.yaml`, `dot_config/opencode/opencode.jsonc`).

| Rol | Modelo por defecto | Uso |
|-----|--------------------|-----|
| **Architect** | `opencode-go/deepseek-v4.1-flash` | Spec, roadmap, Fase 0/1, review |
| **Worker** | `opencode-go/deepseek-v4.1-flash` | Implementación con TDD estricto |
| **Scout** | `opencode-go/deepseek-v4.1-flash` | Exploración/investigación |

Cambiar de modelo es editar el `model:` de `.agents/agents/*.md`; no se toca la
gobernanza. Frontera completa: `agent-governance/docs/agents-config.md`.

---

## 11. Notas por agente

### opencode
- Subagentes en `.agents/agents/`: `architect.md`, `worker.md` y `scout.md`.
- El comando `just setup` crea automáticamente el symlink `.opencode/agent -> ../.agents/agents` (ignorado en git) para que OpenCode cargue los roles con `Tab`.
- El agente predeterminado es el worker.

### pi
- Al iniciar en el proyecto, correr `/sdd-init` una vez (detecta stack y testing).
- El flujo SDD (`explore → proposal → spec → design → tasks → apply → verify → sync → archive`) se alinea con este workflow: `apply` = worker con TDD estricto, `verify` = gates.
- Asignar modelos por fase con `/gentle:models`: usa el mismo `opencode-go/deepseek-v4.1-flash` para los tres roles; no cambies de proveedor por rol.

### agy
- Antigravity detecta directamente las reglas y memoria de `.agents/` y ejecuta los targets del `Justfile`.

---

## 12. MCP profile

Perfil por defecto: **`none`**. Declara uno (`none`, `base`, `web`, `backend`,
`data`, `automation`, `embedded`) solo cuando shell + tests no basten, y copia
en el `opencode.json` del repo únicamente los servidores que ese perfil pide.

- 3–5 servidores activos, read-only y nunca contra producción.
- Secretos por variable de entorno (`{env:NAME}` en OpenCode); nunca el token literal.
- Catálogo: `agent-governance/mcp/README.md` · política: `mcp/policy.md`.
- El agente propone; el humano decide. No instala MCP por su cuenta.
