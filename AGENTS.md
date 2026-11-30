# AGENTS.md — Videcoding Workflow (Human design + Workers)

Este proyecto se ejecuta con el flujo **videcoding**: el **humano** escribe el
primer diseño y decide; el **design reviewer** (agente) lo interroga, propone
alternativas y revisa; los **workers** ejecutan una tarea a la vez con **TDD
estricto**. Este archivo es la fuente de verdad universal para **cualquier
agente** (OpenCode, Pi, Antigravity): las reglas son agnósticas a la herramienta.

> **Ley local:** este `AGENTS.md` manda en los proyectos nacidos de este
> template. Un repo de aprendizaje conserva sus propias reglas (por ejemplo,
> no spoonfeeding). No se mezclan.

---

## 1. Fuentes de verdad (leer en este orden)

| # | Archivo | Contenido |
|---|---------|-----------|
| 1 | `docs/specs.md` | Spec técnica: comportamiento, entradas/salidas, casos borde, criterios de aceptación. |
| 2 | `docs/glossary.md` | Vocabulario del dominio; una entrada por término. |
| 3 | `README.md` | Visión del proyecto terminado (producto final). |
| 4 | `.agents/codestyle.md` | Reglas de estilo obligatorias para todo el código. |
| 5 | `tasks.yaml` | Estado y grafo de dependencias de las tareas (**SSOT único**). |
| 6 | `TASKS.md` | Vista humana y diagrama Mermaid generados automáticamente. |
| 7 | `docs/workflow-contract.md` | Las 10 decisiones que definen el workflow. |

**Regla:** no asumas nada que no esté en `docs/specs.md`. Si una tarea necesita
una decisión, pregúntala o documéntala en `docs/05-decisions.md` antes de codear.

---

## 2. Roles

### Humano — design owner
- Escribe **el primer diseño**: problema, usuarios, contratos, modelo de datos,
  3–5 non-negotiables y una alternativa considerada (10–15 líneas).
- Aprueba specs y tareas (`just approve`).
- Verifica (`just verify`) y mergea. **Solo el humano mergea a la base.**

### Design reviewer (agente `architect`)
- **Interroga** el diseño del humano (`/grill`): preguntas en rondas, con una
  respuesta recomendada, hasta que no quede nada asumido.
- Propone alternativas y detecta riesgos; **no reescribe el diseño en silencio**.
- Descompone en **slices verticales** demoables y propone tareas
  (`just task propose ...`).
- Ejecuta la **Fase 0 (scaffolding)**: tooling, test runner, linter, targets
  `lint`/`test`/`dev` del Justfile, estructura y ejemplo de estilo.
- Revisa el trabajo de los workers con **contexto limpio** cuando el humano lo pida.
- **No** authora el primer diseño ni implementa el grueso de las features.

### Worker (agente `worker`)
- Ejecuta **UNA tarea a la vez** (WIP=1).
- Lee **solo la sección relevante** de `docs/specs.md` para su tarea (curse of
  instructions: más contexto = peor adherencia), más el glosario y los ADRs.
- Aplica **TDD estricto** y corre los **gates** antes de cada commit.
- Trabaja en la rama `task/<ID>`; **nunca mergea**.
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

En el **repo plantilla**, `just gate` detecta el remoto y ejecuta
`bin/self-gate.sh` (bash, Python y `tasks.yaml`) porque sus `lint`/`test` son
stubs a propósito. En un **proyecto**, ejecuta el gate real del stack.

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

---

## 6. No self-verify, review fresco y merge humano

El agente que escribe **no** se marca done:

1. El worker termina y deja la tarea en **Review** → `just finish <ID>`.
2. Antes de la verificación humana, un **revisor con contexto limpio** (`/review`)
   revisa el diff en dos ejes: contra `docs/specs.md` y contra
   `.agents/codestyle.md` y `docs/non-negotiables.md`. No comparte contexto con
   el worker.
3. El **humano** revisa, verifica con `just verify <ID>` y mergea la rama
   `task/<ID>`.

`done` = verificado por el humano **y** mergeado. Si el merge falla, la tarea
vuelve a `review`.

---

## 7. Single Source of Truth (tasks.yaml)

`tasks.yaml` es la **única fuente de verdad** del estado de las tareas y sus
dependencias (DAG). `TASKS.md` es una **vista derivada** generada
automáticamente. `docs/roadmap.md` no existe: el plan vive en `tasks.yaml`
(`phase`, `area`, `depends_on`).

| Estado | Comando CLI | Quién lo ejecuta |
|--------|-------------|------------------|
| Propuesta (🟣) | `just task propose ...` | Design reviewer o humano |
| Aprobada / To Do (🔴) | `just approve <ID>` | Humano (auto a ⬜ si tiene dependencias pendientes) |
| En curso (🟠) | `just start <ID>` | Worker (valida WIP=1 y dependencias en verde) |
| En revisión (🔵) | `just finish <ID>` | Worker (notifica fin de implementación) |
| Hecha (🟢) | `just verify <ID>` | **Humano** (desbloquea en cascada las dependientes) |

- Cada transición vía CLI regenera `TASKS.md` con tablas y el diagrama Mermaid.
  También se puede forzar con `just render`.
- `just gate` valida que el grafo no tenga ciclos y que ninguna tarea activa
  viole sus dependencias.

---

## 8. Sesión típica

1. El **humano** escribe 10–15 líneas de diseño (problema, contratos, datos,
   non-negotiables, una alternativa).
2. El **design reviewer** hace `/grill` y propone ADRs, glosario y slices
   verticales. Si hace falta, `/direction` compara el estado con la spec.
3. El **humano** aprueba (`just approve`).
4. **Fase 0 (scaffolding)**: `lint`/`test`/`dev` reales y ejemplo de estilo.
5. **Worker**: `just status` → `just ready` → `just start <ID>` → TDD → gates →
   `just finish <ID>`.
6. **Revisor fresco** (`/review`): spec + estándares, contexto limpio.
7. **Humano**: `just verify` y merge de `task/<ID>`.
8. Reporte: qué hizo, qué quedó pendiente, qué decide el humano.

**Presupuesto de contexto:** una tarea = una sesión. Si tiene más de ~5
criterios de aceptación o toca más de ~5 archivos, se parte. Limpia el contexto
entre tareas y, a mitad de una, si el agente repite errores o deshace sus
cambios. Calibra el límite con tu modelo; no hay un número universal.

---

## 9. Commits

- [Conventional Commits](https://www.conventionalcommits.org/) en inglés (`feat:`, `fix:`, `test:`, `docs:`, `chore:`).
- **Un checkpoint significativo = un commit.** El historial de git es el plan.
- La rama de trabajo es `task/<ID>`; el merge lo hace el humano.
- No abusar de comentarios ni tokens: código autodocumentado (ver `.agents/codestyle.md`).

---

## 10. Modelos y proveedores

Un solo modelo por defecto: **`opencode-go/deepseek-v4.1-flash`**. Los roles son
conceptuales; el modelo vive en el frontmatter de cada agente y el proveedor,
las credenciales y el thinking se configuran en el nodo (`dotfiles`:
`.chezmoidata/pi.yaml`, `dot_config/opencode/opencode.jsonc`).

| Rol | Modelo por defecto | Uso |
|-----|--------------------|-----|
| **Design reviewer** (`architect`) | `opencode-go/deepseek-v4.1-flash` | Grilling, design review, ADRs, Fase 0 |
| **Worker** | `opencode-go/deepseek-v4.1-flash` | Slices verticales con TDD estricto |
| **Scout** | `opencode-go/deepseek-v4.1-flash` | Exploración/investigación |

Cambiar de modelo es editar el `model:` de `.agents/agents/*.md`; no se toca la
gobernanza. Frontera completa: `agent-governance/docs/agents-config.md`.

---

## 11. Notas por agente

### opencode
- Subagentes en `.agents/agents/`: `architect.md` (design reviewer), `worker.md` y `scout.md`.
- El comando `just setup` crea automáticamente el symlink `.opencode/agent -> ../.agents/agents` (ignorado en git) para que OpenCode cargue los roles con `Tab`.
- El agente predeterminado es el worker. El humano escribe el primer diseño.

### pi
- Si el cliente expone las skills del proyecto, usa `/grill`, `/direction` y
  `/handoff`. Si no, pídelas en lenguaje natural: el procedimiento está en
  `.agents/skills/`.
- No cambies de proveedor por rol; el modelo es uno.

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

---

## 13. Must not trade off (non-negotiables)

Cada proyecto declara **3–5 reglas que no se negocian**, y cada regla tiene un
test que falla si se rompe. Si no puedes escribir ese test, la regla no es
verificable: reformúlala.

Se documentan en `docs/non-negotiables.md` y se enlazan desde `docs/specs.md §7`.
Ejemplos típicos de un backend: SQL siempre parametrizado, passwords con bcrypt,
JWT con expiración y sin tokens en logs.

---

## 14. Contrato de workflow

`docs/workflow-contract.md` contiene las 10 decisiones vigentes. Si este archivo
y el contrato discrepan, gana el contrato y se corrige este archivo.
