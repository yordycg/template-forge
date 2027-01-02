# Launch Checklist — Día 0 (Indie MVP)

Copiar a `docs/launch-checklist.md` al pasar un proyecto de **Idea** a **Build/Prod**. Regla base: `$0/mes` fijos, sin exponer `nodo1`, y sin recolectar PII real antes de completar la checklist legal.

## 1. Repo y entorno
- [ ] Repo creado en `01-dev/` bajo la cuenta personal **`yordycg`** (no `03-work/` ni `yordycg-lab`).
- [ ] Proyecto creado en **Linear (`PROD`)** con 3 fases: `Idea + Kill date` · `Build + Horas/API` · `Prod + MRR/Post-mortem`.
- [ ] `.env.example` documentado (`SITE_URL`, `POSTHOG_KEY`, `RESEND_API_KEY`, `PRIVACY_EMAIL`); secretos reales solo en **`bws`** / CI / Cloudflare.
- [ ] CLIs de deploy (`wrangler`, `supabase`, etc.) declaradas en `flake.nix` o `mise.toml` del proyecto, no globalmente en `dotfiles`.

## 2. Hosting, dominio y correo
- [ ] Desplegado en tier gratuito externo (Cloudflare Pages/Workers + DB serverless gratuita), nunca en `nodo1`.
- [ ] DNS en **Cloudflare** (`.cl` en NIC Chile / `.com` en Cloudflare Registrar) con SSL activo.
- [ ] **Cloudflare Email Routing** (`hola@`, `soporte@`, `privacidad@`) + **Resend** con SPF/DKIM/DMARC si envía correo transaccional.
- [ ] Endpoint `/health` verificado y monitor externo gratuito de uptime configurado.

## 3. Observabilidad y control de gasto
- [ ] **PostHog Free** (o **Umami**) con hard spending limit: `pageviews`, 1 evento de activación core y `$exception` activos.
- [ ] Kill switch (feature flag o env var) para apagar funciones caras (p. ej. llamadas LLM).
- [ ] Backup automático diario configurado si hay DB con datos reales.

## 4. Legal, privacidad (Chile — Ley 21.719) y cobros
- [ ] Demo/staging usa **solo datos ficticios**.
- [ ] Antes de PII real: checklist **Ley 21.719** (`2027-10-15`, Ley 21.855) completada, `/privacy`, `/terms` y canal **ARCOP** (30 días) publicados.
- [ ] Pagos (solo al validar disposición a pagar): **Mercado Pago / Flow / Fintoc** (CL) o **Polar.sh / Paddle** (global MoR; no Lemon Squeezy ni Stripe directo en Chile).
- [ ] Fecha de revisión/kill fijada (30–60 días) y post-mortem de 3 líneas en `cofounder/killed.md` si se descarta.
