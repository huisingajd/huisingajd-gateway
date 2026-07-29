# huisingajd.com gateway

A tiny Caddy reverse proxy that owns the `huisingajd.com` custom domain and
routes:

- `huisingajd.com/jjapp/*` → the existing JJApp (jjfinances-backend) Railway
  service, unchanged.
- `huisingajd.com/` (and everything else) → a placeholder response, ready to
  be swapped for a real site later (either replace `handle { ... }` in the
  `Caddyfile` with `reverse_proxy` to a new service, or serve static files).

Railway does not support routing different paths of one custom domain to
different services natively — a custom domain attaches to exactly one
service. This gateway service is that one service; it fans requests out to
other services over Railway's private network.

## Why the JJApp code didn't need backend changes

This proxy uses Caddy's `handle_path`, which **strips** the `/jjapp` prefix
before forwarding. So the JJApp backend still receives plain `/`, `/api/...`,
`/assets/...` requests exactly as it does today — no backend routing changes
needed. Only the frontend build was changed, so that the HTML/JS the browser
downloads reference `/jjapp/...` (see `vite.config.js` `base` and
`.env.production`'s `VITE_API_BASE=/jjapp/api` in `backend/frontend/`).

## One-time setup

### (a) Push this folder as its own GitHub repo

```bash
cd gateway
git init
git add .
git commit -m "Add huisingajd.com gateway proxy"
# Create an empty repo on GitHub first (e.g. huisingajd/gateway), then:
git remote add origin https://github.com/<you>/<repo-name>.git
git branch -M main
git push -u origin main
```

### (b) Create a new Railway service from it

1. Open the **same Railway project** that contains the JJApp
   (`jjfinances-backend`) service.
2. Click **+ New → GitHub Repo**, select the repo you just pushed.
3. Railway will detect the `Dockerfile` in this folder automatically and
   build it — no extra config needed. Wait for the first deploy to finish
   (it'll be reachable at a temporary `*.up.railway.app` URL for now).

### (c) Set variables
   - `JJAPP_HOST` = `<jjapp-service-name>.railway.internal`
     (the exact internal hostname Railway shows under that service's
     Settings → Networking → Private Networking).
   - `JJAPP_PORT` = `${{<jjapp-service-name>.PORT}}`
     (a Railway variable reference — replace `<jjapp-service-name>` with the
     actual service name shown in your Railway dashboard, e.g. `backend` or
     `jjfinances-backend`). This makes the gateway always point at whatever
     port Railway assigns the JJApp service, even if it changes.
   - After setting these, redeploy the gateway service so it picks them up.

### (d) Move the huisingajd.com custom domain

   - On the **existing JJApp service**: Settings → Networking → remove the
     `huisingajd.com` custom domain entry (if it's currently attached there).
   - On the **new gateway service**: Settings → Networking → **+ Custom
     Domain** → add `huisingajd.com`. Railway will show a `CNAME` record
     (e.g. `xxxxx.up.railway.app`) and a `TXT` record for verification.

### (e) Update DNS (if needed)

   - In your DNS provider (wherever `huisingajd.com` is registered/managed),
     edit the existing `CNAME`/`A` record for the root domain (and `TXT`) to
     match exactly what Railway showed in step (d) for the **gateway**
     service. Both the `CNAME` and `TXT` records are required — without the
     `TXT` record you'll get 404s even once the `CNAME` resolves.
   - DNS changes can take up to ~72 hours to fully propagate, though it's
     usually much faster (minutes to a few hours).

Then visit:
   - `https://huisingajd.com/jjapp` → should load JJApp.
   - `https://huisingajd.com/` → should show the placeholder text.

## Later: adding the real site at the root

Two options:

- **Separate Railway service**: deploy the new site as its own service, then
  change the `handle { ... }` block in `Caddyfile` to
  `reverse_proxy {$NEWSITE_HOST}:{$NEWSITE_PORT}` the same way `/jjapp` does.
- **Static site**: if the new site is static HTML, `COPY` its files into this
  same Dockerfile image and use `file_server` in the `handle` block instead.

No changes to the JJApp service or its domain routing are needed either way.

## Mobile app

The Expo app talks directly to the JJApp Railway URL
(`web-production-f18fa.up.railway.app`) and does not go through
`huisingajd.com`, so it is unaffected by this change and needs no updates.
