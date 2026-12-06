# Deployment

Hosted on [Render](https://render.com) on the free plan (region: `oregon`).

| Component | Render service | Type | URL |
| --- | --- | --- | --- |
| API + worker | `realtime-notification-api` | Web service (Docker, `backend/Dockerfile`) | https://realtime-notification-api.onrender.com |
| Playground | `realtime-notification-web` | Static site (`frontend`, publish `dist`) | https://realtime-notification-web.onrender.com |

## Data stores

- **PostgreSQL** - Neon free tier database `notificationdb`. Durable source of truth: notifications, per-user `seq` allocation and `user_streams` cursors.
- **Redis** - shared Render Key Value instance. Carries the BullMQ queues (`ntf-fanout`, `ntf-email`, `ntf-webhook`, `ntf-escalation`, `ntf-maintenance`) and the pub/sub hint that wakes open SSE streams.

## Free-tier layout

The free plan does not include background workers, so the API and the BullMQ worker share one container. The container command starts both processes and exits if either one dies, which makes Render restart the pair together:

```
node -e 'const{spawn}=require("child_process");const run=f=>{const p=spawn(process.execPath,[f],{stdio:"inherit"});p.on("exit",c=>{console.error(f+" exited "+c);process.exit(c||1)})};run("dist/src/worker.js");run("dist/src/server.js")'
```

`start.sh` in `backend/` performs the same job from inside the image (migrations, then worker + API).

## Environment variables

| Key | Value |
| --- | --- |
| `DATABASE_URL` | Neon connection string, `?sslmode=require` |
| `REDIS_URL` | `redis://<key-value-id>:6379` (Render internal address) |
| `JWT_SECRET` | 48-character secret, `>= 32` chars required |
| `NODE_ENV` | `production` |
| `HOST` | `0.0.0.0` |
| `PORT` | injected by Render |
| `INSTANCE_ID` | `api-render-1` |
| `DEMO_ENABLED` | `true` (registers `/demo/config`, `/demo/token`, `/demo/notify`) |
| `DEMO_APP_ID` | `demo` |
| `CORS_ORIGIN` | `*` |

The static site carries `VITE_API_BASE=https://realtime-notification-api.onrender.com`.

## How deploys work

- Every push to `main` on `https://github.com/chetansachan/Realtime-Notification` redeploys both services (`autoDeploy: yes`).
- Deep links (`/playground`, `/docs`) work because the static-site build also emits `dist/playground/index.html` and `dist/docs/index.html` from the built `index.html`.
- Free instances sleep when idle; the first request afterwards takes 30-60 seconds. The URL does not expire.

## Verification

```bash
curl -s https://realtime-notification-api.onrender.com/health          # {"status":"ok",...}
curl -s https://realtime-notification-api.onrender.com/ready           # postgres + redis ok
curl -s https://realtime-notification-api.onrender.com/demo/config     # {"appId":"demo",...}
```

Then open the playground, wait for **Live Stream**, press **Send**, and use **Go offline + send 5** to watch gapless replay.
