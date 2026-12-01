# Web y APIs

## Autenticación

- Sesión con cookie `HttpOnly`, `Secure`, `SameSite=Lax/Strict` cuando aplique.
- Tokens con expiración corta y refresh rotatorio; revocación real.
- Login y reset con respuestas y tiempos uniformes.
- 2FA para cuentas sensibles; códigos de recuperación de un solo uso.

## Autorización

- Comprueba permiso en cada endpoint y por recurso, no solo por rol.
- No confíes en IDs del cliente para decidir propiedad.
- Listados filtran por propietario/tenant en la query, no en memoria.
- Acciones administrativas con permiso explícito y auditoría.

## Entradas

- Valida tipo, longitud, rango y formato en el servidor.
- SQL parametrizado; ORM no exime de revisar queries crudas.
- Escapa HTML/JSON/atributos según contexto.
- Uploads: allowlist de tipo, tamaño, nombre generado, almacenamiento fuera del
  webroot, sin ejecución.
- SSRF: allowlist de destinos, bloquea IPs privadas/metadata, sin seguir
  redirecciones arbitrarias.
- CSRF: token o `SameSite` para acciones con cookie.
- Redirecciones: allowlist de destinos.

## Salidas y errores

- Sin stack traces ni SQL en producción.
- Headers: `Content-Security-Policy`, `X-Content-Type-Options`,
  `Referrer-Policy`, HSTS si hay TLS.
- CORS explícito; nunca `*` con credenciales.

## Abuso

- Rate limit por IP, usuario y recurso.
- Límites de tamaño y tiempo; colas con backpressure.
- Logs de seguridad sin secretos ni bodies completos.
