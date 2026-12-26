# Living Task Queue

> Single source of truth for open tasks in this repository (`planning/v1`).
> No `[x]` items and no completed-prose sections; history lives in Git and PRs.
> Format: `- [ ] [<PREFIX>-k3f9] #P0..P3 <imperative action> [meta:value ...]`
> Close a task by removing its line in the same commit via `closeout --finish --task <ID>` and adding `Closes: <ID>` to the commit message.
