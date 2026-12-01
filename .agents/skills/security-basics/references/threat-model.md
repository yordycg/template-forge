# Threat model

Plantilla corta. Complétala antes de implementar una feature con frontera de
confianza; guárdala en `docs/specs.md §7` o en el ADR del proyecto.

## Plantilla

| Pregunta | Respuesta |
| :--- | :--- |
| Activos | |
| Actores | |
| Entradas que cruzan la frontera | |
| Peor caso | |
| Control que lo evita/detecta | |
| Test que lo demuestra | |

## Ejemplo: endpoint de descarga

- **Activos:** documentos privados de cada usuario.
- **Actores:** usuario autenticado, usuario anónimo, bot.
- **Entradas:** `id` del documento, cookie de sesión, cabecera `Range`.
- **Peor caso:** IDOR: un usuario descarga el documento de otro; path traversal
  en el nombre; agotamiento por descargas masivas.
- **Control:** autorización por recurso en servidor; IDs opacos; validar ruta;
  rate limit; logs sin contenido.
- **Test:** usuario A recibe 404/403 para el documento de B; ruta `../` falla.

## Regla

Si el “peor caso” no tiene un test, el control es una intención, no una defensa.
