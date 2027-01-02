# <Nombre del proyecto>

<!-- Cómo lucirá el proyecto terminado. Sustituye el bloque por la descripción real. -->

> **Vista final del producto:** una o dos frases del producto terminado, el problema que resuelve y para quién.
>
> **Método:** las decisiones del workflow están en
> [`docs/workflow-contract.md`](./docs/workflow-contract.md).
>
> **Estado:** la cola viva de tareas abiertas vive en el tracker externo
> (**Linear**).

## Características

- [ ] F-01: <nombre>
- [ ] F-02: <nombre>

## Requisitos

- `just`, `python3` y `git`.
- `gitleaks` para el gate de secretos.
- `gh` opcional, para `just ship` (push y PR).
- `merge-pr` para `just merge` (el gate y las rutas protegidas salen de
  `.agents/policy.yml`); sin él, `just merge` falla y no cae a `gh pr merge`.

## Instalación

```bash
just setup        # prepara el entorno y hooks
```

## Uso

```bash
# ...
```

## Estado y tareas

Las tareas abiertas viven en el tracker externo (**Linear**). El historial de
cambios vive en Git y PRs (`Closes: <ID>`).

Composición de harness y vistas: [`docs/harness.md`](./docs/harness.md).

## Lanes y layout

`docs/lane.md` declara el tamaño (`base`, `lite`, `full`) y `docs/layout.md`
registra el layout del stack con sus fuentes. Las decisiones duraderas viven en
`docs/decisions/NNNN-<slug>.md`. Las plantillas de los lanes completos viven en
`docs/_templates/`; el proyecto solo tiene los documentos de su lane.

## Extraer o promover un proyecto desde otro repo

1. Crea el repo desde `template-forge/` (`repo-create` en `nodo1` si aplica) y copia el código extraído respetando el layout del stack.
2. Declara fronteras, capas y comandos reales en `docs/layout.md` (y sustituye los stubs `lint`/`test`/`dev` del `Justfile`).
3. Ajusta `.devcontainer/devcontainer.json` (imagen oficial del stack) y `.vscode/extensions.json` (2–6 extensiones exactas del stack, replicadas en `customizations.vscode.extensions`; usa `customizations.jetbrains.plugins` si aplica). `.editorconfig` cubre las reglas base multi-IDE.
4. Reemplaza los placeholders de `docs/non-negotiables.md` por 3–5 invariantes reales con test/check ejecutable (o `bin/check-arch` / `scripts/check-arch.*`).
5. Habilita `.github/workflows/gate.yml` y verifica `CI=true just gate` en verde.
6. Protege rutas críticas de transporte, auth, ejecución y config en `merge_protected` de `.agents/policy.yml`.

## Review y merge

Una tarea, una rama `feat/<id-lower>-<slug>` o `fix/<id-lower>-<slug>` (modelo Trunk-Based con `main` siempre verde). En `lite`/`full` un revisor fresco escribe `docs/reviews/<ID>.md`
con frontmatter de procedencia (`reviewed_sha`, `reviewer_model`,
`writer_model`, `reviewer_task`, `verdict`, `blocking`), el builder lo commitea
literal y `just review <ID>` lo valida. El check exige que `reviewed_sha` sea el
head revisable, que el modelo del revisor no sea el del writer y que
`reviewer_task` no firme commits del rango. Un fix de código tras el `APPROVE`
exige re-review del diff y `reviewed_sha` al nuevo head.

El merge sigue la política escalonada de `.agents/policy.yml`: Green (`T1`) y
Yellow-backend con tests auto-mergean con `merge-pr --wait` tras review y CI
verde; Yellow-UI/sin tests paran en `In Review`; Red (`merge_protected`) exige
plan explícito y `CONFIRM_PROTECTED=1 CONFIRM=merge just merge`. Los worktrees
son opcionales y solo para paralelismo real (`git worktree add` o worktrees de
T3 Code).

`just ship "<msg>" ["<body>"]` publica la rama: commit, push y PR. `just merge`
se ejecuta como `CONFIRM=merge just merge` cuando se requiere autorización
humana: corre el gate y llama a `merge-pr` (squash + delete); las rutas
protegidas exigen `CONFIRM_PROTECTED=1`. Si `merge-pr` no está instalado, falla
con el comando exacto y no cae a `gh`. `just done` vuelve a `main` y limpia.

`just install-hooks` instala `pre-commit` (el gate), `post-checkout` (bootstrap
de worktrees vía `~/.local/bin/worktree-bootstrap`) y `post-merge` (limpieza vía
`worktree-done`). Usa `git worktree add` (o `isolation: "worktree"` en T3 Code)
para crear worktrees paralelos.

## Gobernanza

La base vive en `.agents/skills` (11 skills). El proyecto puede podar o
añadir; `AGENTS.md` es la ley local. Actualizaciones desde el template vía
`uvx copier update` (estado en `.copier-answers.yml`).

## Tests

```bash
just lint
just test
just gate
```

## CI

`.github/workflows/gate.yml` ejecuta `just gate` en un único job Ubuntu para
cada PR y cada push a `main`. Instala versiones fijas —`just` 1.56.0 y
`gitleaks` 8.30.1— y Python 3.12; no hay matriz, secretos ni
deploy, y el token es de solo lectura (`contents: read`). Las actions van
pinneadas a un SHA inmutable, no a un tag móvil.

En CI `gitleaks` usa `detect --source . --redact` para el histórico y
`dir . --redact` para el árbol de trabajo: escanea el checkout completo, porque
no existe staging. En local el gate mantiene `protect --staged`. Para
reproducir el CI:

```bash
CI=true just gate
```

Para probar la detección, usa un secreto de prueba con entropía real (un
`ghp_` de caracteres repetidos no dispara el filtro de gitleaks).
