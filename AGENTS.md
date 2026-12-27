# AGENTS.md — Forge Workflow (Human design + Workers)

Este proyecto se ejecuta con el flujo **forge**: el **humano** escribe el
primer diseño y decide; el **design reviewer** (agente) lo interroga, propone
alternativas y revisa; los **workers** ejecutan una tarea a la vez con **TDD
estricto**. El estado de tareas abiertas vive en `docs/tasks.md` (`planning/v1`),
sin items `[x]`; el historial vive en Git y PRs (`Closes: <ID>`). Este archivo
es la fuente de verdad
universal para **cualquier agente** (OpenCode, Pi, Antigravity) y para la webapp
**T3 Code** como host: las reglas son agnósticas a la herramienta. Los roles
canónicos viven en `.agents/agents/`; en T3 el rol va en el BRIEF y el modelo,
no en un adaptador específico.

> **Ley local:** este `AGENTS.md` manda en los proyectos nacidos de este
> template. Un repo de aprendizaje conserva sus propias reglas (por ejemplo,
> no spoonfeeding). No se mezclan.
>
> **Estado (`planning/v1`):** `docs/tasks.md` es la única cola viva de tareas
> abiertas; `kanvas.json`, `bin/kanvas` y `05-decisions.md` están retirados.

---

## 1. Fuentes de verdad (leer en este orden)

| # | Archivo | Contenido |
|---|---------|-----------|
| 1 | `docs/specs.md` | Spec técnica: comportamiento, entradas/salidas, casos borde, criterios de aceptación. |
| 2 | `docs/lane.md` | Lane del proyecto: `base`, `lite` o `full`. |
| 3 | `docs/layout.md` | Layout elegido para el stack, con fuentes. |
| 4 | `docs/glossary.md` | Vocabulario del dominio. |
| 5 | `README.md` | Visión del proyecto terminado. |
| 6 | `.agents/codestyle.md` | Reglas de estilo obligatorias. |
| 7 | `docs/tasks.md` | Cola viva de tareas abiertas (`planning/v1`, **SSOT único**). |
| 8 | `docs/workflow-contract.md` | Las decisiones que definen el workflow. |

No hay `kanvas.json`, `tasks.yaml` ni `TASKS.md`.

**Regla:** no asumas nada que no esté en `docs/specs.md`. Si una tarea necesita
una decisión, pregúntala o documéntala en `docs/decisions/NNNN-<slug>.md` (lane
lite+) antes de codear.

---

## 2. Roles

### Humano — design owner
- Escribe **el primer diseño**: problema, usuarios, contratos, datos,
  3–5 non-negotiables y una alternativa considerada.
- Elige **lane** y **perfil** (solo/team).
- **Aprueba propuestas, revisa y marca done en el board.** Esas acciones no se
  hacen por CLI.
- Verifica y **autoriza** los merges que requieren intervención humana (**Yellow-UI/sin tests** y **Red `merge_protected`**). En **Green (`T1`)** y **Yellow-backend con tests**, el flujo automatizado ejecuta `merge-pr --wait` cuando el review y CI están en verde (`.agents/policy.yml`: `merge: auto`).

### Orquestador / coordinador (opcional en T3)

- Recibe el objetivo, lee el estado y delega en `architect`, `worker`,
  `reviewer` y `scout`.
- No authora el primer diseño ni sustituye al humano; propone tareas y verifica
  evidencia.
- Respeta la política de merge escalonada (`.agents/policy.yml`): Green y
  Yellow-backend con tests auto-mergean vía `merge-pr --wait`; Yellow-UI/sin
  tests y Red (`merge_protected`) esperan autorización humana explícita.
- En OpenCode/Pi no hace falta: puedes seguir cambiando de rol con `Tab`.

### Design reviewer (agente `architect`)
- **Interroga** el diseño del humano (`/grill`): preguntas en rondas, con una
  respuesta recomendada, hasta que no quede nada asumido.
- Propone el **lane** y el **layout**; investiga el estándar del stack en
  fuentes oficiales, las cita y las registra en `docs/layout.md`.
- Descompone en **slices verticales** demoables y propone tareas en
  `docs/tasks.md` bajo `planning/v1` (y `docs/plans/<slug>.md` para planes
  multifase). El humano aprueba el alcance.
- Ejecuta la **Fase 0 (scaffolding)**: tooling, `lint`/`test`/`dev`, layout y
  ejemplo de estilo.
- Revisa con **contexto limpio** y escribe `docs/reviews/<ID>.md` en lanes
  `lite`/`full`.
- **No** authora el primer diseño ni implementa el grueso de las features.

### Worker (agente `worker`)
- Ejecuta **UNA tarea a la vez** (WIP=1).
- Lee **solo la sección relevante** de `docs/specs.md`, más el glosario y los
  ADRs.
- Aplica **TDD estricto** y corre los **gates** antes de cada commit.
- Trabaja en la rama `feat/<id-lower>-<slug>` o `fix/<id-lower>-<slug>` (en worktree propio si hay varios escritores en paralelo); **nunca mergea** por su cuenta en `In Review` ni rutas `merge_protected`.
- Usa `planning/v1`: `just status`, `just check-tasks`, `just finish <ID> "<summary>"`
  y `closeout --finish --task <ID>` (trailer `Closes: <ID>`). Si necesitas una
  decisión, pregúntala antes de asumir.
- **Edición de archivos:** al usar `edit`, copia el bloque **exacto** del archivo
  (indentación incluida). Si el bloque no es único o no estás seguro de sus
  espacios, usa `write` con el contenido completo en lugar de adivinar. Un `edit`
  fallido cuesta un turno entero de contexto: verifica antes de reintentar.

---

## 3. TDD estricto (obligatorio, sin excepciones)

> Nada de código sin un test que falle primero. "Escribe tests que FALLEN, no implementes aún."

1. **RED** — escribe el test que falla (la feature no existe) y commitea solo
   tests con `just red "<msg>"` (`RED=1`). El hook exige que la suite falle,
   rechaza `src/` y nunca se salta con `--no-verify`.
2. **GREEN** — implementa el mínimo para que pase y commitea con
   `just commit "feat: ..."` (o `fix:`).
3. **REFACTOR** — limpia manteniendo el verde; commit aparte si aporta.

Evidencia en git: el commit `test:` (RED) va antes del `feat:`/`fix:` (GREEN).
El squash del PR conserva ambos commits como historia visible en el PR. `just
test` en verde al terminar.

---

## 4. Gates (antes de CADA commit)

1. `just lint` → sin errores.
2. `just test` → sin errores.
3. Formatear el código antes de commitear.
4. `just gate` → lint + test + `gov check` (`docs/tasks.md` sin `[x]`).

En el **repo plantilla**, `just gate` detecta el remoto y ejecuta
`bin/self-gate.sh` (bash, skills, secretos y `planning/v1`) porque sus
`lint`/`test` son stubs a propósito. En un **proyecto**, ejecuta el gate real
del stack.

En lanes `lite`/`full`, `just gate` ejecuta además `bin/lane-check.sh --warn`:
avisa de docs faltantes o placeholders sin bloquear la Fase 0. El bloqueo real
ocurre en `just ship`, `just merge` y `merge_checks` con el modo estricto.

**Selftest aislado.** `bin/selftest.sh` no hereda el entorno del hook: quita
`GIT_DIR`/`GIT_INDEX_FILE`, corre con `HOME` temporal, `GIT_CONFIG_GLOBAL=/dev/null`
y sin configuración de sistema. `bin/repo-guard.sh` mide `core.bare`,
`user.email` y HEAD del checkout real antes y después; cualquier cambio falla el
gate con el detalle del valor que cambió. Reproduce el incidente del
2026-12-04, cuando un selftest heredó `GIT_DIR`, commiteó en el checkout real y
dejó `core.bare=true` y `user.email=selftest`.

**Autores de sandbox.** `bin/lane-check.sh --range <base>...<head>` rechaza
autores y committers con email `@*.invalid`; son identidades de repos
temporales y no pueden llegar al historial. Sin `--range` usa
`origin/main...HEAD` (o `main`/`master`). `just ship` y `merge_checks` lo
aplican en modo estricto.

`just commit "<msg>"` hace `git add -A` y commitea; úsalo en vez de recordar el
`git add`.

Antes de `just finish`, adjunta la evidencia de proof (§6): reproducción del
fallo, arreglo y la misma reproducción en verde.

---

## 5. Herramientas de tokens

Dos reglas para no inundar el contexto; detalle en la skill base `token-tools`.

- **`rtk` para salida verbosa**: `rtk git status`, `rtk git log`, `rtk ls`,
  `rtk test <cmd>`. Conserva el exit code; si oculta algo que necesitas, repite
  el comando crudo. **Nunca `rtk read`** para leer código.
- **`fff` para búsquedas repetidas**: si el cliente lo expone (`find_files`,
  `grep`, `multi_grep`), úsalo tras la primera búsqueda en la sesión; para un
  disparo puntual, `rg`/`fd` es más barato.
- Si un subcomando no baja ≥30 % el output en tu caso, no lo forces: mide y usa
  el original.

### Seguridad

- Carga `security-basics` cuando el cambio cruce una frontera de confianza:
  auth, autorización, entradas, APIs, uploads, dependencias, PII o tools.
- Carga `secrets-hygiene` para crear, guardar, rotar o depurar un secreto.
- Las reglas que el proyecto no negocia van a `docs/non-negotiables.md` con un
  test que falle si se rompen.

---

## 6. Review, verify, proof y merge

El agente que escribe **no** se marca done:

1. El worker termina y deja la tarea en **Review** con
   `just finish <ID> "<summary>"`. `finish` solo mueve el estado: no exige el
   reporte.
2. En lanes `lite`/`full`, un **revisor con contexto limpio** escribe
   `docs/reviews/<ID>.md` desde `docs/_templates/review.md`, con dos secciones
   separadas (`## Spec` y `## Estándares`), el frontmatter de procedencia
   (`reviewed_sha`, `reviewer_model`, `writer_model`, `reviewer_task`,
   `verdict`, `blocking`) y la línea
   `Reviewed by <modelo>, N rounds, <verdict>`.
3. El **builder commitea el reporte literal** (sin reescribir hallazgos) y
   valida con `just review <ID>`; `bin/review-check.sh` exige el archivo no
   vacío, ambas secciones, la disclosure y la procedencia: `reviewed_sha` igual
   al head revisable, `reviewer_model != writer_model` y `reviewer_task` ausente
   de los trailers `Agent-Task` del rango.
4. `just ship "<msg>" ["<body>"] [--task <ID>]` publica la rama y el PR. Deriva
   `Task:` de `feat/<id-lower>-<slug>` / `fix/<id-lower>-<slug>` (o `--task <ID>`) y `Lane:` de `docs/lane.md`, y rellena
   `.github/pull_request_template.md` (estructura de proof RED→GREEN y review);
   la línea `Reviewed by` se completa con el veredicto real. El título sale del
   asunto del último commit salvo que pases `TITLE="<título>"`; úsalo cuando el
   commit no describa el PR (fix, merge de main, rebase).
   El body se pasa como argumento y se escribe con `printf`: es **texto
   literal**, así que backticks y `$()` no se ejecutan. No lo interpolas en la
   receta ni lo metes en `eval`.
   `just ship` y `merge_checks` corren `bin/lane-check.sh --strict`: un doc
   faltante, un placeholder o `"yolo": true` en `lite`/`full` bloquean.
   En `merge_checks`, `lite`/`full` vuelve a validar el review del rango con
   `bin/review-check.sh --range origin/main...HEAD`.
5. El **humano** aprueba cuando corresponde (Yellow-UI/sin tests o Red `merge_protected`) y marca **done** en `docs/tasks.md` vía `closeout --finish --task <ID>`.
6. El **merge** sigue la política escalonada de `.agents/policy.yml` (§6 Merge). El worker nunca mergea cambios de UI/sin tests ni rutas protegidas sin autorización humana.

`done` = aprobado en el board **y** mergeado. Si el merge falla, vuelve a review.
Si el agente necesita una decisión, `just ask <ID> "<pregunta>"`: el board
muestra “Waiting for you” y la tarea queda en espera hasta la respuesta. El
detalle de una tarea (descripción, dependencias y notas) se consulta con
`just show <ID>`.

### Procedencia del review

Un reporte no vale por existir. `bin/review-check.sh` valida el frontmatter y
falla si:

- `reviewed_sha` no es un SHA completo, no existe, no es ancestro de HEAD o no
  coincide con el **head revisable** (HEAD sin los commits que solo tocan
  `docs/reviews/`).
- `reviewer_model == writer_model`.
- `reviewer_task` aparece como valor de un trailer `Agent-Task` en `base..HEAD`.
- `verdict` no es `approve`, `approve with nits` o `request changes`, o
  `blocking` no es coherente con el veredicto.

Esto reproduce NT-02: un builder puede escribir un `COMMENTED` atribuido a otro
modelo, pero no puede declarar un revisor distinto del writer ni un SHA que no
sea el que revisó.

### Enrutado por clase

`.agents/review-policy.yaml` decide cuánto review paga un diff:

```yaml
docs-state: none          # docs/estado: gate determinista, sin LLM
code: pro-1-ronda         # código: una ronda de pro
protected: pro+humano     # rutas protegidas: pro + humano
```

`change-class --json` expone `review.class`, `review.route` y
`review.requires_llm`; `bin/review-check.sh` lo consulta antes de exigir
`docs/reviews/<ID>.md`. Un cambio de docs/estado no necesita reporte LLM: lo
validan `just gate`, `lane-check` y los checks de docs. El código y las rutas
protegidas siguen el camino normal. Sin `change-class`, review-check falla
cerrado y exige el reporte.

### Presupuesto de review

- **3 rondas** por tarea; **5** solo si toca seguridad, datos, autenticación o
  un non-negotiable. Los nits no abren otra ronda.
- **Builder ≠ reviewer**: quien escribe no revisa su diff. El revisor entra con
  contexto limpio y, si el host lo permite, con otro modelo.
- **Re-review tras APPROVE**: un fix de código posterior a `reviewed_sha`
  invalida el APPROVE. El revisor revisa solo el diff del fix, actualiza
  `reviewed_sha` al nuevo head y el builder commitea el reporte actualizado;
  `just review` y `merge_checks` fallan mientras no coincidan. No hay excepción
  por tamaño del fix ni por quién lo escribió.
- **Sin revisores anidados**: el revisor revisa el diff él mismo; no delega la
  revisión.
- Cada ronda cierra con veredicto (`approve`, `approve with nits`,
  `request changes`). Agotado el presupuesto, para y escala al humano.
- **Dismissals por escrito**: descartar un hallazgo exige una respuesta en el PR
  con el motivo (falso positivo, fuera de scope, decisión aceptada). Sin
  respuesta, el hallazgo sigue abierto.
- **Disclosure en el PR**, como última línea:
  `Reviewed by <modelo>, N rounds, <verdict>`. Si no hubo review independiente,
  `Reviewed by none (solo <modelo>)`.

### Proof (evidencia)

Sin evidencia no hay `done`; la falta de proof es un **blocker** de review.

1. **Reproduce** el fallo o el comportamiento actual antes de tocar código
   (comando, test en rojo o el error tal cual).
2. **Arregla** con el cambio mínimo.
3. **Repite la misma reproducción**: ahora pasa.
4. **Corre la app** o el flujo real afectado, no solo los tests.
5. **Verde en CI y gates**: `just gate` y los checks del PR.
6. **Adjunta la evidencia** en el PR con la plantilla: `Task`, `Lane`, `## Proof`
   con el commit RED (sha, comando y fallo), GREEN (comando y app/flujo real) y
   la `## Review` con la disclosure. Sin proof, el PR es un **blocker** de review.

### Merge (política escalonada)

Un solo camino: `merge-pr`, alineado con `.agents/policy.yml` (`merge: auto` para `T1` y `T2`, `merge_checks` y `merge_protected`), en un modelo **Trunk-Based + Worktrees** (`main` siempre verde, sin `develop`):

- **Green (`T1`: `docs/**`, `README.md`, fuera de `merge_protected`):** en `integrate: direct`, integración directa a `main`; en `integrate: pr`, `merge-pr --wait` automático con CI verde.
- **Yellow-backend con tests (`T2` fuera de `merge_protected`, con tests y CI verde):** tras review limpio (`just review <ID>` en `lite`/`full`) y CI verde, auto-merge con `merge-pr --wait`.
- **Yellow-UI / sin tests (`T2` sin cobertura automatizada):** parar en `In Review` (abrir PR con `just ship`); requiere verificación y autorización humana (`CONFIRM=merge just merge`).
- **Red (`merge_protected`: `.agents/**`, `AGENTS.md`, `docs/non-negotiables.md`, `.github/**`):** plan explícito + aprobación humana y `CONFIRM_PROTECTED=1 CONFIRM=merge just merge` (o `merge-pr --confirm-protected`).
- Si `merge-pr` no está instalado, `just merge` falla con el comando exacto; no
  hay fallback a `gh`.

### Shell y wrappers (P0.7)

El guard de bash del lead (dotfiles) deniega `rm`, `git worktree remove`,
`gh --repo`, `gh pr merge` y `git push` directos. En este repo los verbos
seguros son solo estos wrappers:

- `just ship "<msg>" "<body>"`: commit, push y PR; el body es literal.
- `just gh <args>`: gh con `GH_REPO` fijado desde `origin`; rechaza `--repo` y
  `gh pr merge`.
- `just worktree-remove <slug>`: valida raíz, ruta y rama protegida; solo quita
  worktrees mergeados, limpios y sin procesos dentro.
- `CONFIRM=merge just merge`: ruta explícita de merge con autorización humana (Yellow-UI/sin tests y Red con `CONFIRM_PROTECTED=1`). Para Green y Yellow-backend con tests, usa `merge-pr --wait`.



---

## 7. Estado (`planning/v1`)

`docs/tasks.md` es la **única fuente de verdad** de tareas abiertas (`planning/v1`).
Cada línea usa `- [ ] [<PREFIX>-k3f9] #P0..P3 <imperative action> [meta:value ...]`.
Sin items `[x]` ni secciones de historial: al cerrar una tarea, elimina su línea
en el mismo commit con `closeout --finish --task <ID>` y agrega `Closes: <ID>`
al mensaje del commit. El trabajo multifase usa `docs/plans/<slug>.md`
(ExecPlan-lite, que conserva `[x]` en `Progress`).

---

## 8. Sesión típica

1. El **humano** escribe el diseño, elige lane y perfil.
2. El **design reviewer** hace `/grill`, investiga el layout y propone tareas
   (`just batch` si son más de 3; `just propose` una a una si son pocas).
3. El **humano** aprueba las propuestas en el board; el agente no aprueba.
4. **Fase 0**: layout, `lint`/`test`/`dev` reales y ejemplo de estilo.
5. **Worker**: `just status` → `just ready` → `just start <ID>` → TDD → gates →
   `just finish <ID> "<summary>"`.
6. **Revisor fresco** (lite/full): escribe `docs/reviews/<ID>.md` con el
   frontmatter de procedencia; el builder lo commitea literal y valida con
   `just review <ID>`. Si hay un fix después del APPROVE, el revisor vuelve a
   revisar el diff del fix y actualiza `reviewed_sha`.
7. **Ship y humano**: `just ship "<msg>"`; el humano marca done en el board y
   autoriza el merge.
8. Reporte: qué hizo, qué quedó pendiente, qué decide el humano.

**Presupuesto de contexto:** una tarea = una sesión. Si tiene más de ~5
criterios de aceptación o toca más de ~5 archivos, se parte. Limpia el contexto
entre tareas y, a mitad de una, si el agente repite errores o deshace sus
cambios.

---

## 9. Commits

- [Conventional Commits](https://www.conventionalcommits.org/) en inglés (`feat:`, `fix:`, `test:`, `docs:`, `chore:`).
- **Un checkpoint significativo = un commit.** El historial de git es el plan.
- La rama de trabajo es `feat/<id-lower>-<slug>` o `fix/<id-lower>-<slug>`; el merge sigue la política escalonada (§6).
- `just ship "<msg>" ["<body>"]` publica la rama: commit, push y PR. No mergea.
- `merge-pr --wait` ejecuta el auto-merge en Green y Yellow-backend con tests; `CONFIRM=merge just merge` (más `CONFIRM_PROTECTED=1` en `merge_protected`) exige autorización humana en Yellow-UI/sin tests y Red. Si `merge-pr` falta, falla con el comando exacto y no usa `gh`. `just done` vuelve a `main` y limpia.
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
| **Reviewer** (`reviewer`) | `opencode-go/deepseek-v4-pro` | Review de solo lectura con contexto limpio |

Cambiar de modelo es editar el `model:` de `.agents/agents/*.md`; no se toca la
gobernanza. El proveedor y las credenciales viven en el nodo, no en el proyecto.

---

## 11. Notas por agente

### opencode
- Subagentes en `.agents/agents/`: `architect.md` (design reviewer), `worker.md`, `scout.md` y `reviewer.md`.
- El comando `just setup` crea automáticamente el symlink `.opencode/agent -> ../.agents/agents` (ignorado en git) para que OpenCode cargue los roles con `Tab`.
- El agente predeterminado es el worker. El humano escribe el primer diseño.

### pi
- Si el cliente expone las skills del proyecto, usa `/grill`, `/direction`,
  `/review` y `/handoff`. Si no, pídelas en lenguaje natural: el procedimiento
  está en `.agents/skills/`.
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
- La política MCP vive en la plataforma; aquí se declara el perfil del proyecto
  y los servidores de dominio.
- El agente propone; el humano decide. No instala MCP por su cuenta.

---

## 13. Must not trade off (non-negotiables)

Cada proyecto declara **3–5 reglas que no se negocian**, y cada regla tiene un
test que falla si se rompe. Si no puedes escribir ese test, la regla no es
verificable: reformúlala.

Se documentan en `docs/non-negotiables.md` y se enlazan desde `docs/specs.md §7`.
Ejemplos típicos de un backend: SQL siempre parametrizado, passwords con bcrypt,
JWT con expiración y sin tokens en logs.

Al añadir el test que protege una regla, el **builder** actualiza la columna
`Estado` de `docs/non-negotiables.md` (`pending` → `covered`) y enlaza el test.
El diseño y el texto de la regla no se tocan.

---

## 14. Lanes, layout y perfil

- **Lane** (`docs/lane.md`): `base`, `lite` o `full` (escalera `base → lite → full`).
  El proyecto solo crea los documentos de su lane; al cerrar el diseño, retira
  los que no apliquen o sigan vacíos. Las plantillas completas viven en
  `docs/_templates/`. `just lane <lane>` copia los docs que falten sin borrar
  nada y `just promote <lane>` añade el checklist; bajar de lane exige `--force`
  humano. `bin/lane-check.sh` verifica docs reales (sin placeholders) y rechaza
  items `[x]` en `docs/tasks.md`.
- **Layout** (`docs/layout.md`): decisión del proyecto, no del template. La Fase 0
  investiga el estándar del stack, cita fuentes oficiales y la registra; el humano
  aprueba. Los placeholders `src/`/`tests/` se borran si no aplican.
- **Perfil**: `solo` por defecto (`integrate: direct`, sin PR obligatorio);
  `team` cuando haya colaboración (`integrate: pr`, CODEOWNERS/approvals). En una
  empresa manda el flujo de la empresa.
- En `solo`, T1 (docs/estado) va directo (o `merge-pr --wait` si `integrate: pr`); **el código es T2** y va por PR en rama `feat/<id-lower>-<slug>` / `fix/<id-lower>-<slug>`, aplicando la política escalonada (§6). Si el proyecto es público, se despliega o toca datos, usa `integrate: pr` para todo.

---

## 15. Contrato de workflow

`docs/workflow-contract.md` contiene las decisiones vigentes. Si este archivo y
el contrato discrepan, gana el contrato y se corrige este archivo.

---

## 16. Zona box (paude)

Cuando el repo corre dentro de la caja `paude` de `nodo1` cambia el contrato, no
el método:

- **Sin T3 y sin worktrees.** No hay plano de control, pairing, hilos ni
  `delegate_task`. Se trabaja con OpenCode en `tmux` dentro del contenedor.
- **Un repo por caja.** El cwd del host no se monta; el repo entra por git a
  `/pvc/workspace` y el agente commitea en `agent/*`.
- **Sin `$HOME` del host.** No hay `~/.ssh`, `~/.config/gh`, `passage`, `age`,
  PAT ni tailnet. La red solo sale por el proxy (`opencode.ai`,
  `proxy.golang.org`, `sum.golang.org`).
- **El mensajero y el merge viven en el host.** El agente no empuja ni mergea:
  el timer cosecha `agent/*`, abre el PR con un PAT dedicado y `merge-pr`
  decide. T1 puede auto-mergear; T2 y rutas protegidas paran en el PR.
- **Gate offline.** Dentro de la caja se usa `just gate-box`: mismos checks que
  `gate` sin `gov` y sin red. `just gate` sigue siendo el gate completo del host.
- **Secretos.** `gitleaks` corre en el `pre-commit` del repo como ayuda local;
  no es enforcement. La barrera real es el gate del host y el ruleset.
  `opencode.json` deniega `.env`, `~/.ssh`, `--force` y `--no-verify`.
