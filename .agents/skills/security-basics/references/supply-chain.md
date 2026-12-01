# Supply chain

## Dependencias

- Lockfile versionado; instalaciones reproducibles.
- Versiones fijadas en CI y despliegue; no rangos abiertos en producción.
- Revisa scripts de instalación (`postinstall`, `build.rs`, hooks) antes de
  añadir una dependencia.
- Prefiere dependencias mantenidas, con releases y licencia compatible.
- Audita: `npm audit`, `pip-audit`, `govulncheck`, `cargo audit`, equivalente.

## CI y secretos

- Permisos mínimos del token de CI; `contents: read` por defecto.
- No ejecutes código de PRs de forks con secretos.
- No imprimas variables de entorno ni tokens.
- Fija acciones por SHA, no por tag móvil.

## Instaladores

- Evita `curl | sh` en producción.
- Si no hay alternativa: URL HTTPS, versión fija, checksum verificado.
- Descarga a archivo temporal, verifica y ejecuta; no encadenes pipes.

## Releases

- Firma o checksum de artefactos cuando el proyecto lo permita.
- Registra qué versión está desplegada y cómo revertir.
- Separa credenciales de build de credenciales de runtime.
