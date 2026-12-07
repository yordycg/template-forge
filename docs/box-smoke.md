# Smoke de la caja paude

Checklist mínimo para comprobar que el repo corre dentro del sandbox:

1. `just gate-box` termina en verde sin Kanvas y sin red.
2. `git config --global --get credential.helper` está vacío.
3. El commit va en `agent/*`; el mensajero del host abre el PR.
4. El merge no lo hace el agente: T1 puede auto-mergear por política; T2 y rutas protegidas paran.

La barrera real es el gate del host y el ruleset; el `pre-commit` con gitleaks es una ayuda local.
