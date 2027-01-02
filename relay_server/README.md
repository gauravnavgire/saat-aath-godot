# Saat-Aath (7-8) WebSocket Relay Server

A tiny Node.js WebSocket relay that lets two players **host and join directly inside itch.io (Web)** or Desktop using a **Room Code** + **Password**, without port-forwarding or `cloudflared`.

## Deploy to Fly.io
1. Install `flyctl` and log in:
   ```bash
   fly auth login
   ```
2. From the `relay_server/` directory, deploy using `fly.toml`:
   ```bash
   cd relay_server
   fly launch --copy-config --yes
   ```
   *(If `saat-aath-relay` is already taken on Fly.io, pick a unique app name when prompted or edit `app = "..."` in `fly.toml` and run `fly deploy`.)*
3. Your WebSocket Relay URL will be:
   ```text
   wss://<your-fly-app-name>.fly.dev
   ```
   The game defaults to `wss://saat-aath-relay.fly.dev` in `scripts/core/network_manager.gd` (`DEFAULT_RELAY_URL`), and you can also paste any `wss://...` URL directly into the **Relay Server URL** field in **2 Player (Online)**.

## Local Testing
```bash
cd relay_server
npm install
npm start
# Listening on ws://localhost:8910
```
