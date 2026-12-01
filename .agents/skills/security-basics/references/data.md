# Datos y PII

## Minimizar

- No recojas un dato si no tienes una función que lo use.
- No copies datos personales a logs, analytics, fixtures ni repos.
- Separa datos de identificación de datos de comportamiento.

## Clasificar

| Clase | Ejemplo | Trato |
| :--- | :--- | :--- |
| Público | catálogo | sin restricción |
| Interno | métricas agregadas | acceso autenticado |
| Personal | email, teléfono | cifrado, acceso mínimo, retención |
| Sensible | salud, finanzas, credenciales | cifrado, auditoría, cifrado de campo |

## Cifrado

- TLS en tránsito; cifrado en reposo del volumen o de campo para sensible.
- Claves fuera del repo y rotables; no cifres con una clave que vive al lado del
  dato.
- Los backups heredan la clasificación: un backup sin cifrar es una fuga.

## Logs y errores

- Redacta tokens, cookies, headers de autorización y bodies con PII.
- Errores al usuario sin detalles internos; detalle al log seguro.
- Retención limitada y borrado verificable.

## Retención y borrado

- Define cuánto tiempo y por qué.
- Borra también réplicas, caches y backups según la política.
- Un “delete” lógico no es borrado si el dato sigue en una tabla o backup.
