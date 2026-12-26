# <Nombre del proyecto>

<!-- Cómo lucirá el proyecto terminado. Sustituye el bloque por la descripción real. -->

> **Vista final del producto:** una o dos frases del producto terminado, el problema que resuelve y para quién.
>
> **Método:** las decisiones del workflow están en
> [`docs/workflow-contract.md`](./docs/workflow-contract.md).
>
> **Estado (`planning/v1`):** la cola viva de tareas abiertas vive en
> [`docs/tasks.md`](./docs/tasks.md).

## Características

- [ ] F-01: <nombre>
- [ ] F-02: <nombre>

## Requisitos

- `just`, `python3` y `git`.
- `gitleaks` para el gate de secretos.
- `gov` y `closeout` (`agent-tools`) opcionales en local para validar/cerrar tareas `planning/v1`.
- `gh` opcional, para `just ship` (push y PR).
- `merge-pr` para `just merge` (el gate y las rutas protegidas salen de
  `.agents/policy.yml`); sin él, `just merge` falla y no cae a `gh pr merge`.

## Instalación

```bash
just setup        # prepara el entorno, hooks y docs/tasks.md
just check-tasks  # valida docs/tasks.md bajo planning/v1
```

## Uso

```bash
# ...
```

## Estado y tareas

El estado vive en `docs/tasks.md` (`planning/v1`, sin items `[x]`). El historial
vive en Git y PRs (`Closes: <ID>`). Usa `just status`, `just check-tasks` y
`closeout --finish --task <ID>`.

Composición de harness y vistas: [`docs/harness.md`](./docs/harness.md).

## Lanes y layout

`docs/lane.md` declara el tamaño (`base`, `lite`, `full`) y `docs/layout.md`
registra el layout del stack con sus fuentes. Las decisiones duraderas viven en
`docs/decisions/NNNN-<slug>.md`. Las plantillas de los lanes completos viven en
`docs/_templates/`; el proyecto solo tiene los documentos de su lane.

## Review y merge

Una tarea, una rama `task/<ID>`. El agente no mergea por su cuenta: deja la tarea
en `review`; en `lite`/`full` un revisor fresco escribe `docs/reviews/<ID>.md`
con frontmatter de procedencia (`reviewed_sha`, `reviewer_model`,
`writer_model`, `reviewer_task`, `verdict`, `blocking`), el builder lo commitea
literal y `just review <ID>` lo valida. El check exige que `reviewed_sha` sea el
head revisable, que el modelo del revisor no sea el del writer y que
`reviewer_task` no firme commits del rango. Un fix de código tras el `APPROVE`
exige re-review del diff y `reviewed_sha` al nuevo head. El humano marca `done`
en el board y **autoriza** el merge. El agente puede ejecutarlo con `merge-pr` o
`CONFIRM=merge just merge` cuando tiene esa autorización; el worker nunca
mergea. Los worktrees son opcionales y solo para paralelismo real
(`worktree-new <slug>`).

`just ship "<msg>" ["<body>"]` publica la rama: commit, push y PR. `just merge`
se ejecuta como `CONFIRM=merge just merge` con autorización humana: corre el gate
y llama a `merge-pr` (squash + delete); las rutas protegidas exigen
`CONFIRM_PROTECTED=1`. Si `merge-pr` no está instalado, falla con el comando
exacto y no cae a `gh`. `just done` vuelve a `main` y limpia.

`just install-hooks` instala `pre-commit` (el gate), `post-checkout` (bootstrap
de worktrees vía `~/.local/bin/worktree-bootstrap`) y `post-merge` (limpieza vía
`worktree-done`). `worktree-new` es un helper global opcional; si no lo tienes,
usa `git worktree add`.

## Gobernanza

La base vive en `.agents/skills` (12 skills: 7 base + 5 de método). El proyecto
puede podar o añadir; `AGENTS.md` es la ley local. `just governance-diff`
compara contra `yordycg/template-forge@v0.1.0` sin aplicar cambios.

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
