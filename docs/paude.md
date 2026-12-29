# Zona box (`paude`)

Cuando el repo corre dentro de la caja `paude` de `nodo1`, cambia el entorno
de ejecución pero no el método:

- **Sin T3 ni worktrees:** no hay plano de control, pairing, hilos ni
  `delegate_task`. Se trabaja con OpenCode en `tmux` dentro del contenedor.
- **Un repo por caja:** el cwd del host no se monta; el repo entra por git a
  `/pvc/workspace` y el agente commitea en `agent/*`.
- **Sin `$HOME` del host:** no hay `~/.ssh`, `~/.config/gh`, `passage`, `age`,
  PAT ni tailnet. La red solo sale por el proxy (`opencode.ai`,
  `proxy.golang.org`, `sum.golang.org`).
- **Mensajero y merge en el host:** el agente no empuja ni mergea. El timer
  cosecha `agent/*`, abre el PR con un PAT dedicado y `merge-pr` decide. T1
  puede auto-mergear; T2 y rutas protegidas paran en el PR.
- **Gate offline:** usa `just gate-box` (mismo gate sin `gov` y sin red).
  `just gate` sigue siendo el gate completo del host.
- **Secretos:** `gitleaks` en `pre-commit` es ayuda local; la barrera real es
  el gate del host y el ruleset. `opencode.json` deniega `.env`, `~/.ssh`,
  `--force` y `--no-verify`.
