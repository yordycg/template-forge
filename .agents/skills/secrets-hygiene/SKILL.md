---
name: secrets-hygiene
description: Use when creating, storing, rotating or debugging a secret (API key, token, password, private key or .env) to keep it out of the repo, logs, argv and shell history, or when a leak is suspected. Do not use for non-secret configuration or public identifiers.
scope: base
---
<!-- base-sync: 2026-12-28 (global base: modules/agents/files/skills/secrets-hygiene/SKILL.md) -->

# Secrets hygiene

Un secreto es cualquier valor que da acceso: API keys, tokens, passwords,
claves privadas, cookies de sesión, cadenas de conexión. La regla es una:

**ningún secreto en el repo, en logs, en argv, en el historial de shell ni en un
prompt de agente.**

## 1. Dónde vive

- **Gestor de secretos** (1Password, Vault, SOPS, cloud secret manager) para
  valores que el humano o el despliegue inyectan.
- **Archivo cifrado** para lo que una herramienta necesita en disco.
- **`.env` local** solo si el runtime lo exige: `0600`, ignorado por git, nunca
  versionado ni copiado a un artefacto.
- **CI:** secretos del sistema de CI, no en el YAML ni en el Dockerfile.

Una fuente de verdad por secreto. No copies el mismo valor a `.env`, README,
CI y un mensaje de chat.

## 2. Cómo se usa

- Prefiere **stdin, variable de entorno o archivo `0600`**. Evita argv: `ps`
  muestra los argumentos.
- No imprimas el valor; si necesitas comprobarlo, compara un hash o un
  fingerprint.
- Redacta la salida de tools y logs; no vuelques el entorno completo.
- El agente conoce el **nombre** del secreto, no el valor.
- Nunca pegues un secreto en un issue, PR, chat, captura o respuesta de modelo.

## 3. Rotación

1. Crea el nuevo valor.
2. Guárdalo en el gestor o archivo cifrado.
3. Actualiza los consumidores (scripts, unidades, CI, despliegue).
4. Verifica con una llamada real.
5. Revoca el viejo.
6. Registra fecha y alcance; nunca el valor.

## 4. Fuga

- **Revoca primero, rota después.** Asume que el valor está comprometido.
- Busca en historial y artefactos (`gitleaks` o equivalente).
- Revisa backups, caches y logs: un secreto en un backup sigue expuesto.
- En un repo público, trátalo como público aunque borres el commit.

## 5. Verificación

- `git diff` y scanner de secretos antes de commitear.
- Compara hash/fingerprint en vez de imprimir.
- Prueba el consumidor con el valor nuevo.
- Revisa que el archivo tenga `0600` y el directorio `0700` si aplica.

## Checklist

- [ ] El secreto no está en el diff.
- [ ] Vive en un gestor o archivo cifrado.
- [ ] No aparece en logs, argv, historial ni prompts.
- [ ] El consumidor funciona con el valor nuevo.
- [ ] El valor viejo está revocado.
- [ ] La rotación quedó registrada sin el valor.

## Cuándo no usarla

- Configuración pública, IDs de recurso o feature flags que no dan acceso.
- Para el diseño de auth, permisos o entradas hostiles, usa `security-basics`.
