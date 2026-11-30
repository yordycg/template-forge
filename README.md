# <Nombre del proyecto>

<!-- Cómo lucirá el proyecto terminado. Sustituye el bloque por la descripción real. -->

> **Vista final del producto:** una o dos frases del producto terminado, el problema que resuelve y para quién.
>
> **Método:** las 10 decisiones del workflow están en
> [`docs/workflow-contract.md`](./docs/workflow-contract.md).

## Características

- [ ] F-01: <nombre>
- [ ] F-02: <nombre>

## Requisitos

<!-- Stack y dependencias del sistema. -->

## Instalación

```bash
# ...
```

## Uso

```bash
# ...
```

## Rama y merge

Una tarea, una rama `task/<ID>`. El agente nunca mergea a la base: deja la tarea
en `review`, el humano verifica con `just verify` y mergea. Los worktrees son
opcionales y solo para paralelismo real (`worktree-new <slug>`).

`just install-hooks` instala `pre-commit` (los gates) y `post-checkout`, que
llama a `~/.local/bin/worktree-bootstrap` al crear un worktree enlazado: copia
los `.env` ignorados, instala las dependencias del stack y ejecuta
`.herdr/worktree-bootstrap.sh` si existe. `worktree-new` es un helper global
opcional; si no lo tienes, usa `git worktree add`.

Sin el helper global, `post-checkout` no hace nada y `git worktree add` sigue
funcionando. Si el bootstrap falla, se repite a mano:

```bash
~/.local/bin/worktree-bootstrap --force "$PWD"
```

## Tareas

`tasks.yaml` es el único estado; `TASKS.md` es la vista generada. No hay
`docs/roadmap.md`: el plan vive en `tasks.yaml` (`phase`, `area`, `depends_on`).
